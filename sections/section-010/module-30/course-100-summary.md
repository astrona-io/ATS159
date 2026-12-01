# Summary

A network fault is easiest to find from the bottom up. First check that the interface is up and has the right address. Then check that a route reaches the host, that the name gives the right address, that the port accepts connections, and only then that the program answers correctly. Each failed check names the layer of the fault, and testing by address before testing by name separates name faults from path faults.

`ping` tests whether a host answers, and `ip route get` shows which route the kernel would use. `traceroute` and `tracepath` list the routers on the path. `Network is unreachable` means your machine has no route; `Destination Host Unreachable` from your own address means the next hop did not answer on the local network, which `ip neigh` shows as `FAILED`.

`nc -zv` tests a TCP port, and `tcpdump` shows the packets. An open port completes the handshake of SYN, SYN-ACK and ACK. A closed port answers the SYN with a reset at once, which gives `Connection refused`. A port behind a firewall that drops packets gives no answer, and the client times out while the host still answers `ping`.

Key facts to remember:

- Link `ip -br link`, address `ip -br address`, route `ip route get`, name `getent hosts`, port `nc -zv`, application `curl -v`.
- Refused: nothing listens on the port. Timed out: something drops the packets, or the host is down.
- A failed `ping` does not prove a host is down; many firewalls drop ICMP.

<!-- astrona:playground:destroy -->
