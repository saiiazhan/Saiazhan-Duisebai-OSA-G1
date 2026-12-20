# Ticket 3 — Network fault diagnosis

## 1. What was asked

From: Madina S. (Accounts)  
Subject: internet not working on the new machines

> The intern cannot open the shared folder and says the internet is
> broken. I checked on my machine and everything is fine. Both new
> computers have the problem. It was working on Friday. Please fix
> today, we have reporting.

## 2. What was actually needed

The request describes two symptoms, not a diagnosis. Access to a shared folder and access to the internet are different services: either can fail while the other still works. Madina's working computer suggests the fault may be local to the new machines, but does not prove it.

I would ask for the shared folder's address, exact error message, whether access by IP works, whether other websites or applications fail, and whether network settings or permissions changed since Friday. I would also ask whether the two machines use the same network.

For this practice, I used my existing Windows and Ubuntu virtual machines in VMware Fusion on macOS. Both initially worked, so I deliberately simulated two different faults: an incorrect DNS server on Windows and removal of the active default route on Ubuntu. This differs from the brief's supplied faulty VMs; instructor approval of this substitution is not established. I tested connectivity and name resolution; the shared folder's address and permissions were not supplied, so access to that folder was not verified.

## 3. What I did

### Baseline

Both VMs received addresses via DHCP on the same IPv4 subnet, 172.16.151.0/24. Windows had 172.16.151.148 and Ubuntu had 172.16.151.150. Both had a route via 172.16.151.2 and could reach each other, the gateway, 8.8.8.8 and google.com with no packet loss during the initial tests.

### Ubuntu

I simulated a missing default route using:

```bash
sudo ip route del default
```

The local machine and gateway still replied, but external pings returned `Network is unreachable`. The routing table no longer contained a default route. I restored it with:

```bash
sudo ip route add default via 172.16.151.2 dev enp2s0
```

I used the actual gateway and interface from the baseline instead of guessing or reinstalling the network adapter. The external IP responded again. Both a manually added default route and a DHCP route appeared, suggesting that DHCP also restored the route. After reboot, the DHCP route was present and google.com answered all four pings. The fault was only in the active routing table, not a persistent configuration file, so changing Netplan was unnecessary.

### Windows

I simulated a DNS configuration fault by assigning the documentation address 192.0.2.1 as a static DNS server on the Ethernet interface:

```cmd
netsh interface ipv4 set dnsservers name="Ethernet" source=static address=192.0.2.1 validate=no
ipconfig /flushdns
```

Local connectivity still worked, but the configured DNS server timed out. The ping to 8.8.8.8 also failed unexpectedly; 1.1.1.1 then returned three of four replies. The IPv4 default route remained present. A direct DNS query to 172.16.151.2 returned an IP address, confirming that the original resolver could answer. I did not attribute the separate packet loss to DNS.

To restore the original configuration, the intended repair was:

```cmd
netsh interface ipv4 set dnsservers name="Ethernet" source=dhcp
ipconfig /flushdns
```

The final screenshot confirms DNS was back on DHCP at 172.16.151.2, name resolution succeeded, and google.com replied four times with no packet loss. The successful repair invocation itself is not visible in that screenshot. DHCP was preferable to hard-coding a public resolver because it restores the original network configuration. A dedicated CMD post-reboot result is still needed to demonstrate persistence unambiguously.

Some Windows tests were run as native command-line programs from an elevated PowerShell session before switching to CMD. The transcript identifies this rather than claiming every test was run from CMD.

See [Windows transcript](transcript-windows.md) and [Linux transcript](transcript-linux.md).

### Explanation and shell comparison

See [three-sentence explanation for Madina](explanation.md). Bash's `ip route` was more concise than Windows' `route print`, and made the missing default route easy to spot. CMD's `nslookup` and `netsh` were useful for distinguishing a resolver failure from an IP connectivity problem.

## 4. Evidence

These are the planned filenames for the screenshots to be copied into the evidence folder. Each supports the stated observation.

- [01-baseline-ip.png](evidence/01-baseline-ip.png) — DHCP addresses of both VMs.
- [02-baseline-ping.png](evidence/02-baseline-ping.png) — initial ping results, including external addresses.
- [03-baseline-routes.png](evidence/03-baseline-routes.png) — original routing tables and gateway.
- [04-linux-fault.png](evidence/04-linux-fault.png) — missing default route and failed external pings.
- [05-linux-repair.png](evidence/05-linux-repair.png) — route restoration, successful external IP ping and mistyped hostname command.
- [06-linux-after-reboot.png](evidence/06-linux-after-reboot.png) — DHCP route and working hostname ping after restart.
- [07-windows-dns-before.png](evidence/07-windows-dns-before.png) — original DNS server assigned by DHCP.
- [08-windows-fault-local.png](evidence/08-windows-fault-local.png) — simulated static DNS and working local connection.
- [09-windows-fault-dns.png](evidence/09-windows-fault-dns.png) — failed DNS queries and unexpected external packet loss.
- [10-windows-route-check.png](evidence/10-windows-route-check.png) — default route still exists.
- [11-windows-dns-check.png](evidence/11-windows-dns-check.png) — direct query to original resolver succeeds; incorrect static DNS confirmed.
- [12-windows-restored.png](evidence/12-windows-restored.png) — DHCP DNS restored, DNS lookup and hostname ping succeed.

## 5. What I would do differently

I would first confirm the instructor's fault scenario and ask for the actual shared folder address. I would record the full terminal output as text as well as screenshots, use elevated CMD throughout on Windows, and test more than one external IP before drawing conclusions about a failed ping. I would also capture the final Windows post-reboot checks explicitly in CMD.

## AI Usage Declaration

| AI Tool | Purpose |
|---|---|
| ChatGPT | Used as a learning assistant to explain networking concepts, guide troubleshooting, interpret results, and assist. I executed all commands and collected evidence myself. |
