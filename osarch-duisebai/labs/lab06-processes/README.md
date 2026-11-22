# Lab 6 — Live processes and memory pressure

Pair: Duisebai / <partner surname>         Driver first half: <surname>
Machine: MacBook Pro 2026, Apple Silicon (macOS 26.3.1), VMware Fusion;
guests: Ubuntu Server 26.10 arm64 (kernel 7.3.0-10-generic, 2 vCPU, 5.3 GiB RAM), Windows 11 ARM64
Date: 23.11.2026

## What I did

### 1. One process, three tools

I used `ping 8.8.8.8` as the process because the same program runs on both guests.

Linux guest:

```bash
ping 8.8.8.8 > /dev/null &          # PID 24743
htop                                # t = tree view, / = search "ping"
bash scripts/process-linux.sh 24743
sudo ls -l /proc/24743/fd >> evidence/process-linux.txt
```

Windows guest, in PowerShell started as Administrator:

```powershell
ping -t 8.8.8.8                     # PING.EXE, PID 11008
```

- **Task Manager → Details:** added the columns Handles, Threads and Commit size.
- **Process Explorer** (`procexp64a.exe`, the ARM64 build): restarted with *File → Show Details for All Processes*, added the Handle Count and Threads columns, and used Ctrl+H for the handle list.

Text evidence for the Windows side:

```powershell
Get-CimInstance Win32_Process -Filter "ProcessId=11008" |
  fl Name,ProcessId,ParentProcessId,HandleCount,ThreadCount,WorkingSetSize,PrivatePageCount
```

### 2. Memory pressure on the Linux guest

```bash
sudo fallocate -l 2G /swapfile
sudo chmod 600 /swapfile
sudo mkswap /swapfile
sudo swapon /swapfile
bash scripts/run-pressure.sh        # free -h every 2 s + memhog.py + kernel log
```

`memhog.py` allocates 64 MB chunks and writes to every page, so the memory is really used.

### 3. The same class of event on Windows

```powershell
$a=@(); while($true){ $a += ,(New-Object byte[] 200MB); "{0} MB" -f ($a.Count*200) }
Get-WinEvent -FilterHashtable @{LogName='System';ProviderName='Microsoft-Windows-Resource-Exhaustion-Detector'} -MaxEvents 3 |
  fl TimeCreated,Id,Message
```

## Result

### Three-tool comparison (ping)

| Figure | Task Manager (Win) | Process Explorer (Win) | htop / `/proc` (Linux) |
|---|---|---|---|
| PID | 11008 | 11008 | 24743 |
| Parent | **not shown** (no such column) | `powershell.exe` 9160 (tree) | `-bash` 1860 (tree); `systemd → login → bash → ping` |
| Private memory | Commit size **1 116 K** | Private Bytes **1 116 K** | PRIV **152 K** (= `RssAnon`) |
| Resident memory | Memory (private working set) **692 K** | Working Set **7 256 K** | RES **3 080 K** (= `VmRSS`) |
| Virtual size | — | — | VIRT **9 588 K** |
| Handles / FDs | Handles **89** | Handle Count **89** | **5** file descriptors (needs `sudo`) |
| Threads | **4** | **4** | **1** |

`Win32_Process` agrees with Process Explorer. It reports WorkingSetSize 7 262 208 B ≈ 7 092 K, PrivatePageCount 1 142 784 B = 1 116 K, HandleCount 89 and ParentProcessId 9160.

### Where the tools disagreed

1. **The same number under two names.** Task Manager calls 1 116 K "Commit size". Process Explorer calls the same figure "Private Bytes".
2. **"Memory" means different things.** Task Manager's default *Memory* column shows **692 K**, which is only the *private* part of the working set. Process Explorer's *Working Set* shows **7 256 K**, ten times more, because it includes shared DLL pages. htop has a third view: RES 3 080 K (resident), of which only PRIV 152 K is private. The rest is the shared `ping` binary and libc.
3. **The parent process.** Task Manager has no parent column at all. Process Explorer and htop both show it in their trees. Process Explorer also shows a sibling, `conhost.exe` (1840), which is the console host. Linux has no equivalent: there the terminal is the kernel's `tty1`, visible as FD 0 and FD 2.
4. **Handles vs file descriptors.** The Windows handle count of 89 includes directories, registry keys, events, a mutant and sections. The Linux list holds only 5 FDs: `/dev/tty1` ×2, `/dev/null` and 2 sockets. The two counts are not comparable.
5. **Threads.** The Windows PING.EXE has 4 threads and the Linux `ping` has 1.

### Memory pressure (Linux), from `evidence/memory-pressure.txt`

| Time (UTC) | used | free | available | swap used | memhog had |
|---|---|---|---|---|---|
| Before, 20:09:41 | 458 Mi | 4.2 Gi | 4.8 Gi | 0 B | — |
| During, 20:10:05 | 4.6 Gi | 135 Mi | 707 Mi | 0 B | ≈4.4 GB |
| During, 20:10:13 | 5.2 Gi | 105 Mi | 61 Mi | 882 Mi | ≈5.8 GB |
| During (peak), 20:10:19 | 5.2 Gi | 81 Mi | 35 Mi | **1.9 Gi** | 6 976 MB |
| After 5 s, 20:10:26 | 347 Mi | 5.0 Gi | 4.9 Gi | 20 Mi | killed |
| After 30 s, 20:10:51 | 348 Mi | 5.0 Gi | 4.9 Gi | 20 Mi | — |

What happened:

- **Swap.** Swap stayed at 0 B until free RAM dropped to about 135 Mi at 20:10:05. After that the kernel started paging out: `vmstat` `so` reached **276 316 KB/s** at 20:10:13, and swap filled to 1.9 Gi of 2 Gi in about 12 seconds. 20 Mi stayed in swap after the run.
- **Responsiveness.** The 2-second samples kept arriving on time, and memhog's `step_took` only rose from 0.03 s to 0.09 s. On a Mac SSD the swap was fast enough that the guest console stayed usable. I expected it to freeze, and it did not.
- **The process.** At 20:10:20, with about 7 GB allocated (5.3 GB RAM + 2 GB swap all used), the kernel killed memhog. It exited with code **137** (SIGKILL).

The kernel's own record, from `evidence/kernel-log-extract.txt`:

```text
Nov 22 20:10:20 saia kernel: python3 invoked oom-killer: gfp_mask=0x140cca(GFP_HIGHUSER_MOVABLE|__GFP_COMP), order=0, oom_score_adj=0
Nov 22 20:10:20 saia kernel: Free swap  = 8kB
Nov 22 20:10:20 saia kernel: Out of memory: Killed process 24878 (python3) total-vm:7294656kB, anon-rss:5164136kB, file-rss:1116kB, shmem-rss:0kB, UID:1000 pgtables:14236kB oom_score_adj:0
```

The OOM killer chose `python3` (rss 1 291 313 pages, the largest by far). It left `ping` (24743) and `bash` running. `systemd-oomd` logged nothing, so the kernel acted, not the userspace daemon.

### Windows equivalent, from `evidence/windows-memory-events.txt`

```text
TimeCreated : 23.11.2026 1:40:45
Id          : 2004  (Microsoft-Windows-Resource-Exhaustion-Detector)
Message     : Нехватка виртуальной памяти в системе успешно обнаружена. Наибольший объем виртуальной памяти
              был выделен следующим программам: для powershell.exe (6372) выделено 8480243712 байт, для MsMpEng.exe (612)
              выделено 335171584 байт и для msedge.exe (11124) выделено 182702080 байт.
```

The two systems handle the same event differently:

- **Linux** killed the process (SIGKILL, no warning to the process).
- **Windows** killed nothing. It grew the page file, logged a warning that names the top consumers, and returned an error to the program. My PowerShell loop got `System.OutOfMemoryException` at about 8 000 MB and kept running.

Also, the Linux log is in UTC (`Nov 22 20:10`) and the Windows log is in local time (`23.11.2026 1:40`). Both are the same night, Almaty UTC+5.

## What did not work the first time

1. **`ls /proc/24743/fd` → Permission denied**, even though `ping` ran as my own user `saia`.
   - Cause: `ping` gets the `cap_net_raw` capability at exec. The kernel then marks the process non-dumpable, so `/proc/<pid>/fd` belongs to root (`lrwx------ 1 root root`).
   - Fix: `sudo ls -l /proc/24743/fd`.
2. **Process Explorer showed an empty Handles pane for PING.EXE.**
   - Cause: I had started PowerShell as Administrator, so PING.EXE ran elevated, while Process Explorer did not, and Windows did not let it open the elevated process.
   - Fix: *File → Show Details for All Processes*, which restarts Process Explorer as admin.
3. **The first `Get-WinEvent ... Id=2004` returned the wrong event:** "Сведения ОС успешно зарегистрированы в журнале". Event ID 2004 is reused by a different provider.
   - Fix: filter by `ProviderName='Microsoft-Windows-Resource-Exhaustion-Detector'`. There were no such events yet, so I created the pressure myself.
4. **htop showed `Swp 0K/0K`:** the guest had no swap at all, so it would have gone straight to OOM without swapping.
   - Fix: created a 2 GB `/swapfile`. It is not in `/etc/fstab`, so after a reboot swap was 0 % again.
5. **After a reboot the Linux guest changed its IP** from `172.16.151.129` to `172.16.151.150`, and `scp` timed out until I checked it with `hostname -I`.

## Evidence

- [evidence/htop.png](evidence/htop.png): `ping` 24743 in htop, tree view `login → -bash → ping`.
- [evidence/task-manager.png](evidence/task-manager.png): PING.EXE 11008 in Task Manager → Details, with Handles, Threads and Commit size.
- [evidence/process-explorer.png](evidence/process-explorer.png): the same PID in Process Explorer (admin), with Handle Count and the handle list.
- [evidence/process-linux.txt](evidence/process-linux.txt): `ps`, `/proc/24743/status`, `pstree`, and the FD list (with sudo).
- [evidence/process-windows.txt](evidence/process-windows.txt): `Win32_Process` for 11008: parent 9160, 89 handles, 4 threads.
- [evidence/memory-pressure.txt](evidence/memory-pressure.txt): `free -h`, `swapon` and `vmstat` before, during (every 2 s) and after.
- [evidence/memhog-output.txt](evidence/memhog-output.txt): allocation log up to 7 040 MB, where the process was killed.
- [evidence/kernel-log-extract.txt](evidence/kernel-log-extract.txt): the OOM killer's full record from `journalctl -k`.
- [evidence/windows-memory-events.txt](evidence/windows-memory-events.txt): Event 2004 from Resource-Exhaustion-Detector.
- [scripts/](scripts/): the scripts used: `run-pressure.sh`, `memhog.py`, `process-linux.sh` and others.
