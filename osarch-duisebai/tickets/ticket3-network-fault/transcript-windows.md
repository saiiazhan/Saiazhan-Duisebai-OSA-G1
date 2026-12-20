# Windows diagnostic transcript

Environment: Windows in VMware Fusion; Ethernet interface. Tests began in CMD, some native utilities were run from PowerShell, and the later diagnostic checks were run in CMD launched from an elevated PowerShell session. The DNS fault was deliberately simulated.

| Command | Expected | Got | Concluded |
| --- | --- | --- | --- |
| `ipconfig /all` | Valid IP, gateway and DNS | 172.16.151.148/24; DHCP enabled; gateway and DNS 172.16.151.2 | Initial configuration present. |
| `ping 172.16.151.150` | Four replies | 4/4, 0% loss; repeated with same result | Ubuntu reachable. |
| `ping 172.16.151.2` | Four replies | 4/4, 0% loss | Gateway reachable. |
| `ping 8.8.8.8` | Four replies | 4/4, 0% loss, avg 132 ms | External IP works before fault. |
| `ping google.com` | Resolve name and receive replies | 142.251.110.138, 4/4, 0% loss, avg 126 ms | DNS and external ping work. |
| `route print` | Default route through gateway | 0.0.0.0/0 via 172.16.151.2 | Original IPv4 route correct. |
| `netsh interface ipv4 show dnsservers` | DHCP DNS | Ethernet DNS via DHCP: 172.16.151.2 | Record original settings. |
| First attempt to set DNS (non-elevated CMD) | Apply settings | Administrator privileges required | Dead end: modifying adapter configuration requires elevation. |
| `netsh interface ipv4 set dnsservers name="Ethernet" source=static address=192.0.2.1 validate=no` | Set deliberately invalid DNS | No error in elevated PowerShell; later checks confirm address | Fault injection. |
| `ipconfig /flushdns` | Clear DNS cache | Cache successfully cleared | Cached results should not mask fault. |
| `ping 172.16.151.150` | Local replies | 4/4, 0% loss | Local connection works. |
| `ping 172.16.151.2` | Gateway replies | 4/4, 0% loss | Gateway reachable. |
| `ping 8.8.8.8` | External IP replies despite bad DNS | 0/4, 100% loss | Unexpected result; numeric ping does not require DNS. Investigate routing and another IP. |
| `ping google.com` | Name resolution fails | Host google.com not found | Suspect DNS. |
| `nslookup google.com` | Configured resolver does not answer | Server 192.0.2.1, DNS request timed out | Configured DNS is failing. |
| Attempt to set DNS to DHCP (duplicated command text) | Change DNS source | Invalid syntax; netsh displayed help | Dead end: pasted commands were joined; configuration was not proven changed. |
| `cmd` | Enter CMD | Windows command prompt opened | Continue Windows diagnostics in CMD. |
| `route print -4` | Default route present | 0.0.0.0/0 via 172.16.151.2 | Missing default route is not supported by the evidence. |
| `ping 1.1.1.1` | External IP replies | 3/4, 25% loss, avg 123 ms | External connectivity exists, though there is packet loss. |
| `nslookup google.com 172.16.151.2` | Original resolver answers | Server 172.16.151.2, returned 142.251.110.138 | Direct query bypasses incorrect configured DNS; original resolver works. |
| `netsh interface ipv4 show dnsservers` | Static incorrect DNS | 192.0.2.1 | Misconfiguration confirmed. |
| Intended repair: `netsh interface ipv4 set dnsservers name="Ethernet" source=dhcp` and `ipconfig /flushdns` | Restore DHCP DNS and clear cache | Successful invocation not captured; subsequent check confirms DHCP DNS | Correct configuration restored; exact successful command execution not independently shown. |
| `netsh interface ipv4 show dnsservers` | DNS via DHCP | 172.16.151.2 via DHCP | Original DNS configuration restored. |
| `nslookup google.com` | DNS resolves | Server 172.16.151.2; returned 142.250.182.238 | DNS resolution working again. |
| `ping google.com` | Four replies | 4/4, 0% loss, avg 480 ms | External hostname reachable, although latency is high. |

The final evidence is from PowerShell and does not itself establish that Windows was restarted. The original cause of numeric-IP packet loss was not established. A CMD post-reboot check is recommended before submission.
