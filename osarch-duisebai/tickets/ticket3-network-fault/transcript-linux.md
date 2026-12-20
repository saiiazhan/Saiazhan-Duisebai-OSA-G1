# Linux diagnostic transcript

Environment: Ubuntu in VMware Fusion; interface `enp2s0`. The missing route was deliberately simulated on an initially working VM. Observations are from the actual terminal output.

| Command | Expected | Got | Concluded |
| --- | --- | --- | --- |
| `ip addr` | Interface up and an IPv4 address | enp2s0 UP, 172.16.151.150/24, dynamic | Local IP configuration present. |
| `ping -c 4 172.16.151.148` | Four replies | 4/4, 0% loss | Windows reachable. |
| `ping -c 4 172.16.151.2` | Four replies | 4/4, 0% loss | Gateway reachable. |
| `ping -c 4 8.8.8.8` | Four replies | 4/4, 0% loss, avg 94.270 ms | External IP reachable before the fault. |
| `ping -c 4 google.com` | Resolve name and receive replies | 142.251.110.139, 4/4, 0% loss | Name resolution and external ping work. |
| `ip route` | Default route via gateway | default via 172.16.151.2 dev enp2s0 proto dhcp, metric 1024 | Baseline route provided by DHCP. |
| `sudo ip route del default` | Delete active default route | No error; later route table confirms absence | Fault injection, not a discovered production fault. |
| `ping -c 4 172.16.151.148` | Local host still responds | 4/4, 0% loss, avg 0.307 ms | Local subnet remains reachable. |
| `ping -c 4 172.16.151.2` | Gateway still responds | 4/4, 0% loss, avg 0.222 ms | Gateway is reachable locally. |
| `ping -c 4 8.8.8.8` | External connection fails | Network is unreachable | OS cannot route the external destination. |
| `ping -c 4 google.com` | External ping fails | Network is unreachable | Failure also occurs with a hostname; this does not prove a DNS fault. |
| `ip route` | Default route absent | Local subnet and gateway link routes only | Missing default route confirmed. |
| `sudo ip route add default via 172.16.151.2 dev enp2s0` | Restore route | No error | Manual route added to the active table. |
| `ip route` | Default route present | Two default routes: manual and DHCP (metric 1024) | DHCP also appears to have restored its route. |
| `ping -c 4 8.8.8.8` | Four replies | 4/4, 0% loss, avg 116.835 ms | External IP connectivity restored. |
| `ping ping -c 4 google.com` | Intended: test hostname | ping: ping: Temporary failure in name resolution | Dead end: extra word made ping try to resolve the wrong name; not evidence of a new DNS fault. |
| Reboot | Original DHCP configuration returns | New login screen and route output | Manual active-table changes are not required after restart. |
| `ip route` | DHCP default route present | default via 172.16.151.2 dev enp2s0 proto dhcp | Original routing configuration restored. |
| `ping -c 8.8.8.8` | Intended: test external IP | invalid argument: '8.8.8.8' | Dead end: omitted packet count after -c; not a connectivity failure. |
| `ping -c 4 google.com` | Resolve name and receive replies | 142.251.110.113, 4/4, 0% loss, avg 105.257 ms | External connectivity and name resolution work after restart. |
