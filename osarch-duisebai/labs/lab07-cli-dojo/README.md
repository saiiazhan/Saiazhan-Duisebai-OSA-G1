# Lab 7 — CLI dojo

Pair: Duisebay / Issaev         Driver first half: Duisebay
Machine: MacBook Pro (host), Windows 11 Pro build 26300 (ARM64) guest DESKTOP-75SKQU6 in VMware Fusion
Date: 29.11.2026

## What I did

The whole session ran in one PowerShell window on the Windows guest, opened as Administrator.
No graphical tool was used: no Settings, no Control Panel, no Task Manager, no Explorer, no MMC
snap-ins. Every answer below is a command typed at the prompt. The times in the table come from
`Get-History` of that same window (see [evidence/command-history.txt](evidence/command-history.txt)),
not from memory:

```powershell
Get-History | ForEach-Object { '{0:HH:mm:ss}  {1}' -f $_.StartExecutionTime, $_.CommandLine }
```

Setup:

```powershell
New-Item C:\lab7 -ItemType Directory -Force
cd C:\lab7
Set-ExecutionPolicy -Scope Process Bypass
```

Challenges 16–20 are wrapped in [scripts/collect-evidence.ps1](scripts/collect-evidence.ps1), which
prints every command before running it and writes the output to the evidence file:

```powershell
.\collect-evidence.ps1
```

The two challenges that need documentation (19 and 20) could not be done from memory. After the
first run I went through the built-in help, not the browser, to understand both commands. These
are the commands at 21:33–21:40 in the history.

**19 — scheduled task.** I did not remember how a scheduled task is built in PowerShell.
`Get-Command -Module ScheduledTasks` showed that it takes three steps: an action
(`New-ScheduledTaskAction`), a trigger (`New-ScheduledTaskTrigger`) and the registration
(`Register-ScheduledTask`). `Get-Help New-ScheduledTaskTrigger -Parameter Daily` showed that
`-Daily` needs `-At`.

```powershell
Get-Command -Module ScheduledTasks
Get-Help Register-ScheduledTask -Examples
Get-Help New-ScheduledTaskTrigger -Parameter Daily
```

**20 — NTFS permissions.** `icacls /?` explained the syntax `user:(flags)right`. `(OI)` is object
inherit, so files inside get the permission. `(CI)` is container inherit, so subfolders get it.
`RX` is read and execute. In the output the new rule `DESKTOP-75SKQU6\dojo:(OI)(CI)(RX)` has no
`(I)`, because it was set on `C:\dojo` directly and not inherited from `C:\`.

```powershell
icacls /?
```

## Result

Solved: **20 / 20**. The two documentation challenges are marked *(docs)*.

| # | Challenge | Command | Time |
|---|-----------|---------|------|
| 1 | Show the Windows edition, version and build number | `Get-CimInstance Win32_OperatingSystem \| Select-Object Caption, Version, BuildNumber` | 21:15:10 |
| 2 | Show the computer name and the current user | `hostname; whoami` | 21:15:14 |
| 3 | Show the IPv4 address and default gateway of every adapter | `Get-NetIPConfiguration \| Select-Object InterfaceAlias, IPv4Address, IPv4DefaultGateway` | 21:15:19 |
| 4 | Free and total space on C: in GB | `Get-Volume -DriveLetter C \| Select-Object DriveLetter, @{n='FreeGB';e={[math]::Round($_.SizeRemaining/1GB,1)}}, @{n='SizeGB';e={[math]::Round($_.Size/1GB,1)}}` | 21:15:24 |
| 5 | How long has the machine been up? | `(Get-Date) - (Get-CimInstance Win32_OperatingSystem).LastBootUpTime` | 21:15:35 |
| 6 | Top 5 processes by memory, in MB | `Get-Process \| Sort-Object WorkingSet64 -Descending \| Select-Object -First 5 Name, Id, @{n='MB';e={[math]::Round($_.WorkingSet64/1MB,1)}}` | 21:15:40 |
| 7 | Services set to start automatically that are not running | `Get-CimInstance Win32_Service -Filter "StartMode='Auto' AND State<>'Running'" \| Select-Object Name, State` | 21:15:44 |
| 8 | Create `C:\dojo` with ten empty files `file01.txt` … `file10.txt` | `1..10 \| ForEach-Object { New-Item ("C:\dojo\file{0:D2}.txt" -f $_) -ItemType File -Force }` | 21:15:50 |
| 9 | Rename every `.txt` in `C:\dojo` to `.log` in one command | `Get-ChildItem C:\dojo\*.txt \| Rename-Item -NewName { $_.Name -replace '\.txt$','.log' }; Get-ChildItem C:\dojo` | 21:15:54 |
| 10 | The five largest files under `C:\Windows\Logs` | `Get-ChildItem C:\Windows\Logs -Recurse -File -ErrorAction SilentlyContinue \| Sort-Object Length -Descending \| Select-Object -First 5 FullName, @{n='MB';e={[math]::Round($_.Length/1MB,2)}}` | 21:16:01 |
| 11 | List local accounts, whether they are enabled, and their last logon | `Get-LocalUser \| Select-Object Name, Enabled, LastLogon` | 21:16:11 |
| 12 | Create local user `dojo` and add it to the Users group | `$pw = Read-Host -AsSecureString 'Password'; New-LocalUser -Name dojo -Password $pw -FullName 'CLI Dojo'; Add-LocalGroupMember -SID S-1-5-32-545 -Member dojo` | 21:16:23 |
| 13 | The three most recently installed updates | `Get-HotFix \| Sort-Object InstalledOn -Descending -ErrorAction SilentlyContinue \| Select-Object -First 3 HotFixID, Description, InstalledOn` | 21:17:20 |
| 14 | Every listening TCP port and the name of the process that owns it | `Get-NetTCPConnection -State Listen \| Select-Object LocalAddress, LocalPort, OwningProcess, @{n='Process';e={(Get-Process -Id $_.OwningProcess).Name}} \| Sort-Object LocalPort` | 21:33:25 |
| 15 | The last 10 errors in the System event log | `Get-WinEvent -FilterHashtable @{LogName='System'; Level=2} -MaxEvents 10 \| Select-Object TimeCreated, Id, ProviderName, @{n='Message';e={($_.Message -split "`n")[0]}}` | 21:33:29 |
| 16 | Allow inbound ping (ICMPv4 echo request) through the firewall | `New-NetFirewallRule -DisplayName 'Dojo - Allow ICMPv4 echo' -Direction Inbound -Protocol ICMPv4 -IcmpType 8 -Action Allow` | 21:06:10 |
| 17 | Which services run inside the largest `svchost.exe`? | `$p = (Get-Process svchost \| Sort-Object WorkingSet64 -Descending \| Select-Object -First 1).Id; Get-CimInstance Win32_Service -Filter "ProcessId=$p" \| Select-Object ProcessId, Name, DisplayName; tasklist /svc /fi "PID eq $p"` | 21:06:14 |
| 18 | Export the installed programs (name, version, publisher) to CSV | `Get-ItemProperty 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*','HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*' \| Where-Object DisplayName \| Select-Object DisplayName, DisplayVersion, Publisher \| Sort-Object DisplayName -Unique \| Export-Csv C:\dojo\software.csv -NoTypeInformation -Encoding UTF8` | 21:06:14 |
| 19 | *(docs)* Scheduled task that writes C: free space to a log every day at 09:00 | `$a = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument '-NoProfile -WindowStyle Hidden -Command "Get-Date \| Out-File -Append C:\dojo\disk.log; Get-Volume -DriveLetter C \| Out-File -Append C:\dojo\disk.log"'; $t = New-ScheduledTaskTrigger -Daily -At 9am; Register-ScheduledTask -TaskName DojoDiskReport -Action $a -Trigger $t; Start-ScheduledTask DojoDiskReport` | 21:06:14 |
| 20 | *(docs)* Give `dojo` read-only access to `C:\dojo`, inherited by everything inside, and show the ACL | `icacls C:\dojo /grant 'dojo:(OI)(CI)RX'; icacls C:\dojo` | 21:17:36 |

Times for 16–19 are from the first run of the script (21:06), when they first worked. Challenge 20
failed in that run and was solved at 21:17:36 in the second run, after challenge 12 created the
user. The evidence file is from that second, final run: it also includes the CSV fix for 18. That is
why its `Time:` lines for 16–19 say 21:17.

## What did not work the first time

**1. The evidence script did nothing.**
What I saw: running `collect-evidence.ps1` only printed the `C:\lab7` folder listing again.
What it turned out to be: I had copied the setup commands from my notes after copying the script, so
`Get-Clipboard | Set-Content .\collect-evidence.ps1` wrote those three commands into the .ps1
instead of the script.
What I did: wrote the script into the file with a here-string (`@' ... '@ | Set-Content`) and
checked the first line with `Get-Content .\collect-evidence.ps1 -TotalCount 2`.

**2. Cyrillic text became `??????????` in the CSV (challenge 18).**
What I saw: the publisher names in `software.csv` were question marks.
What it turned out to be: in Windows PowerShell 5.1 `Export-Csv` writes ASCII by default.
What I did: added `-Encoding UTF8` and re-ran.

**3. `Get-HotFix | Sort-Object InstalledOn` threw an error (challenge 13).**
What I saw: a red `Sort-Object` error saying the string could not be parsed as DateTime, followed by
the result anyway.
What it turned out to be: one update has an install date PowerShell cannot parse, so the
`InstalledOn` property throws for that one entry. The others were sorted fine.
What I did: added `-ErrorAction SilentlyContinue` to `Sort-Object` (21:16:31 → 21:17:20).

**4. Challenge 20 failed on the first run.**
What I saw: `icacls : dojo: No mapping between account names and security IDs was done.`
What it turned out to be: user `dojo` did not exist yet, because I ran the script before challenge 12.
What I did: created the user (challenge 12, 21:16:23) and re-ran the script (21:17:28).

**5. `pbpaste` not recognized.**
What I saw: `pbpaste : The term 'pbpaste' is not recognized` in PowerShell.
What it turned out to be: I typed the macOS command for copying the evidence to the host into the
Windows guest instead of the Mac Terminal.
What I did: ran `Get-Content ... | Set-Clipboard` on the guest and `pbpaste > ...` in Terminal on the Mac.

**6. `Get-Help` failed with "A parameter cannot be found that matches parameter name 'ExamplesGet-Help'".**
What I saw: the red error at 21:38:14 in the history.
What it turned out to be: I pasted the same command several times into one line without pressing
Enter, so the parameter name became `-ExamplesGet-Help...`.
What I did: cleared the line and ran the command once. The same help had already worked at 21:33:38.

## Evidence

- [evidence/output-for-five-hardest.txt](evidence/output-for-five-hardest.txt) — commands and real output for challenges 16–20 from the final run, with the host name, user, OS build and a time stamp per challenge
- [evidence/command-history.txt](evidence/command-history.txt) — `Get-History` of the session window, with the start time of every command; the times in the table come from here
- [scripts/collect-evidence.ps1](scripts/collect-evidence.ps1) — the script that produced the evidence file
