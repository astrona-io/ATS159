# Look Inside A Connection With tcpdump

`ping` proves that packets reach a host, but a web server listens on a TCP port, and ICMP says nothing about ports. A host can answer `ping` while its web page fails. To find out why, you test the port itself and, when the result is unclear, you watch the packets. This page uses `nc` to test a port and `tcpdump` to read a TCP connection.

## nc: is the port open?

`nc` (netcat) opens a TCP connection to a port. With `-z` it sends no data, and with `-v` it prints the result.

```console
$ nc -zv 10.30.2.20 80
Connection to 10.30.2.20 80 port [tcp/http] succeeded!
```

A program accepts connections on port `80` of `beacon`. Try a port where nothing listens:

```console
$ nc -zv 10.30.2.20 8080
nc: connect to 10.30.2.20 port 8080 (tcp) failed: Connection refused
```

`Connection refused` is a clear answer: the host is up, and it says no program listens on that port.

## The TCP handshake in tcpdump

`tcpdump` prints the packets that pass an interface. It needs root. The option `-n` prints addresses and ports as numbers, `-i lab0` picks the interface, and the filter `tcp port 80` keeps only that traffic. Start it in a second terminal:

```console
$ sudo tcpdump -n -i lab0 tcp port 80
tcpdump: verbose output suppressed, use -v[v]... for full protocol decode
listening on lab0, link-type EN10MB (Ethernet), snapshot length 262144 bytes
```

In the first terminal, fetch the page with `curl -s http://10.30.2.20/`. `tcpdump` prints one line per packet. These are the first four lines, shortened at the `options` part:

```text
12:29:10.936608 IP 10.30.1.10.47590 > 10.30.2.20.80: Flags [S], seq 251759085, win 64240, options [...], length 0
12:29:10.936671 IP 10.30.2.20.80 > 10.30.1.10.47590: Flags [S.], seq 4219849378, ack 251759086, win 65160, options [...], length 0
12:29:10.936686 IP 10.30.1.10.47590 > 10.30.2.20.80: Flags [.], ack 1, win 63, options [...], length 0
12:29:10.936731 IP 10.30.1.10.47590 > 10.30.2.20.80: Flags [P.], seq 1:74, ack 1, win 63, options [...], length 73: HTTP: GET / HTTP/1.1
```

Each line has a time, the source address and port, an arrow, the destination address and port, and the TCP flags. The first three lines are the TCP handshake:

- `[S]` (SYN): `scout` asks to open a connection from its port `47590` to port `80`.
- `[S.]` (SYN-ACK): `beacon` agrees. The dot means the ACK flag is set.
- `[.]` (ACK): `scout` confirms. The connection is open.

The fourth line carries data (`[P.]`, push): 73 bytes, and `tcpdump` shows that they start with `GET / HTTP/1.1`. The response and the close of the connection follow, with `[F.]` (FIN) packets from both sides. Stop `tcpdump` with Ctrl+C.

![Diagram: three cases of a TCP connection. Open port: SYN, SYN-ACK, ACK. Closed port: SYN, then RST. Blocked port: SYN, SYN again, SYN again, no answer](images/tcp-open-closed-blocked.svg)

## A closed port: the reset

Watch port `8080` with `sudo tcpdump -n -i lab0 tcp port 8080` and run `curl http://10.30.2.20:8080/`:

```console
$ curl http://10.30.2.20:8080/
curl: (7) Failed to connect to 10.30.2.20 port 8080 after 0 ms: Couldn't connect to server
```

`tcpdump` shows two packets:

```text
12:29:13.268837 IP 10.30.1.10.58512 > 10.30.2.20.8080: Flags [S], seq 1749866536, win 64240, options [...], length 0
12:29:13.268879 IP 10.30.2.20.8080 > 10.30.1.10.58512: Flags [R.], seq 0, ack 1749866537, win 0, length 0
```

`beacon` answers the SYN with `[R.]`, a reset (RST). The kernel of `beacon` sends it because no program listens on the port. The answer is fast: `after 0 ms`.

## A blocked port: silence

A firewall often drops packets without an answer. Add such a rule inside the `beacon` namespace with `nft`, the command-line tool of nftables, the Linux firewall. The three commands create a table `guard`, a chain `input` for packets that arrive, and a rule that drops TCP packets to port `80`:

```console
$ sudo ip netns exec beacon nft add table inet guard
$ sudo ip netns exec beacon nft add chain inet guard input '{ type filter hook input priority filter; policy accept; }'
$ sudo ip netns exec beacon nft add rule inet guard input tcp dport 80 drop
```

`ping` still works, because the rule drops only TCP port `80`:

```console
$ ping -c 2 10.30.2.20
PING 10.30.2.20 (10.30.2.20) 56(84) bytes of data.
64 bytes from 10.30.2.20: icmp_seq=1 ttl=63 time=0.045 ms
64 bytes from 10.30.2.20: icmp_seq=2 ttl=63 time=0.047 ms

--- 10.30.2.20 ping statistics ---
2 packets transmitted, 2 received, 0% packet loss, time 1035ms
rtt min/avg/max/mdev = 0.045/0.046/0.047/0.001 ms
```

`curl` now waits. The option `--max-time 3` stops it after three seconds:

```console
$ curl --max-time 3 http://10.30.2.20/
curl: (28) Connection timed out after 3002 milliseconds
```

`tcpdump` on port `80` shows only SYN packets, the same `seq` each time, about one second apart:

```text
12:29:16.670741 IP 10.30.1.10.47606 > 10.30.2.20.80: Flags [S], seq 2422194429, win 64240, options [...], length 0
12:29:17.700408 IP 10.30.1.10.47606 > 10.30.2.20.80: Flags [S], seq 2422194429, win 64240, options [...], length 0
12:29:18.724432 IP 10.30.1.10.47606 > 10.30.2.20.80: Flags [S], seq 2422194429, win 64240, options [...], length 0
```

No SYN-ACK and no reset come back. The client sends the SYN again and again until it gives up. `nc` reports the same:

```console
$ nc -zv -w 3 10.30.2.20 80
nc: connect to 10.30.2.20 port 80 (tcp) timed out: Operation now in progress
```

A timeout on a port of a host that answers `ping` points to a firewall. To see the rule, run `sudo ip netns exec beacon nft list table inet guard`. Remove it with:

```console
$ sudo ip netns exec beacon nft delete table inet guard
```

`curl -s http://10.30.2.20/` prints `Beacon online` again.

> [!NOTE]
> On Fedora and RHEL, `tcpdump` and `nc` (from the `nmap-ncat` package) work the same, but the `nc` messages are worded differently. firewalld manages nftables there; use `sudo firewall-cmd --list-all` to see its rules.

> [!TIP]
> **Why this matters for Cloud Native:** a Kubernetes NetworkPolicy that blocks traffic usually drops the packets, so a client sees a timeout, not a refusal. A `Connection refused` from a pod address means the program in the pod does not listen on that port.

You can now test a port with `nc -zv`, read the TCP handshake in `tcpdump`, and tell the three results apart: an open port completes the handshake, a closed port answers with a reset at once, and a blocked port stays silent until the client times out.

## Common pitfalls

> [!WARNING]
> - `tcpdump` without `-n` looks up names for every address, which is slow and can hide the real addresses.
> - Without a filter, `tcpdump` on a busy interface prints too much. Filter by host or port, such as `tcp port 80`.
> - `Connection refused` and `Connection timed out` are different faults. Refused: nothing listens. Timed out: something drops the packets, or the host is down.
> - Do not leave a test firewall rule in place. List the rules with `nft list ruleset` and delete what you added.
