# Test The Path With ping And traceroute

When a program cannot reach a server, the first question is whether packets reach the server at all. If they do not, no setting in the program can help. This page tests the path from `scout` to `beacon` with four tools: `ping`, `ip route get`, `traceroute` and `tracepath`. It then breaks the route on purpose and reads the errors.

![Diagram: scout on 10.30.1.10 sends packets through the router gw (10.30.1.1 and 10.30.2.1) to beacon on 10.30.2.20](images/test-path.svg)

## Start from your own machine

Before you test a remote host, look at your own side. `ip -br address` prints one line per interface: its name, its state and its addresses.

```console
$ ip -br address show lab0
lab0@if3         UP             10.30.1.10/24 fe80::28af:aff:feef:beba/64 
```

The interface `lab0` is `UP` and has the address `10.30.1.10/24`. The `@if3` part means it is one end of a virtual cable (a veth pair). `ip route` shows where packets go:

```console
$ ip route
10.30.1.0/24 dev lab0 proto kernel scope link src 10.30.1.10 
10.30.2.0/24 via 10.30.1.1 dev lab0 
```

The first route is the local subnet, reached directly. The second sends packets for `10.30.2.0/24` to the router `10.30.1.1`.

## ping: does the host answer?

`ping` sends ICMP (Internet Control Message Protocol) echo requests and waits for echo replies. The option `-c 3` stops after three requests.

```console
$ ping -c 3 10.30.2.20
PING 10.30.2.20 (10.30.2.20) 56(84) bytes of data.
64 bytes from 10.30.2.20: icmp_seq=1 ttl=63 time=0.074 ms
64 bytes from 10.30.2.20: icmp_seq=2 ttl=63 time=0.038 ms
64 bytes from 10.30.2.20: icmp_seq=3 ttl=63 time=0.023 ms

--- 10.30.2.20 ping statistics ---
3 packets transmitted, 3 received, 0% packet loss, time 2039ms
rtt min/avg/max/mdev = 0.023/0.045/0.074/0.021 ms
```

Every request got a reply, so the path works in both directions. `time` is the round-trip time. `ttl` (time to live) counts down by one at every router: Linux starts it at `64`, so `63` means the reply passed one router.

A ping that fails does not always mean the host is down. Many firewalls drop ICMP, so a host can serve web pages and still ignore `ping`. A working ping proves the path; a failed ping only tells you to look further.

## ip route get: which way will a packet go?

`ip route get` asks the kernel which route it would use for one address. It sends nothing.

```console
$ ip route get 10.30.2.20
10.30.2.20 via 10.30.1.1 dev lab0 src 10.30.1.10 uid 1000 
    cache 
```

The packet would go to the router `10.30.1.1` (`via`), out of `lab0` (`dev`), with `10.30.1.10` as its source address (`src`). When a host has several interfaces and routes, this one line tells you which of them applies.

## traceroute and tracepath: where does the path stop?

`traceroute` lists every router on the path. It sends packets with a `ttl` of 1, then 2, and so on. Each router that drops a packet because its `ttl` reached zero sends back an ICMP message, and that reveals its address. The option `-n` prints addresses without looking up names. `traceroute` is not installed on Ubuntu by default; the playground has it.

```console
$ traceroute -n 10.30.2.20
traceroute to 10.30.2.20 (10.30.2.20), 30 hops max, 60 byte packets
 1  10.30.1.1  0.187 ms  0.138 ms  0.130 ms
 2  10.30.2.20  0.122 ms  0.108 ms  0.099 ms
```

Hop 1 is the router `gw`, and hop 2 is `beacon` itself. Each hop shows three times, one per probe. A `*` instead of a time means no answer came back for that probe. When the list ends in rows of `*`, the path stops after the last hop that answered.

`tracepath` does the same job, needs no extra package and needs no root:

```console
$ tracepath -n 10.30.2.20
 1?: [LOCALHOST]                      pmtu 1500
 1:  10.30.1.1                                             0.025ms 
 1:  10.30.1.1                                             0.007ms 
 2:  10.30.2.20                                            0.038ms reached
     Resume: pmtu 1500 hops 2 back 2 
```

It also prints the path MTU (`pmtu`), the largest packet that passes the whole path.

## Two different errors

When no route matches, the kernel refuses to send at all:

```console
$ ping -c 2 10.30.9.9
ping: connect: Network is unreachable
```

`Network is unreachable` comes from your own machine. Look at `ip route`: a route or a default route is missing.

A route can also point to a wrong router. Break the route on purpose with a router address that does not exist:

```console
$ sudo ip route replace 10.30.2.0/24 via 10.30.1.99
```

`ip route get` shows the wrong router at once:

```console
$ ip route get 10.30.2.20
10.30.2.20 via 10.30.1.99 dev lab0 src 10.30.1.10 uid 1000 
    cache 
```

Now `ping` gives a different error:

```console
$ ping -c 3 10.30.2.20
PING 10.30.2.20 (10.30.2.20) 56(84) bytes of data.
From 10.30.1.10 icmp_seq=1 Destination Host Unreachable
From 10.30.1.10 icmp_seq=2 Destination Host Unreachable
From 10.30.1.10 icmp_seq=3 Destination Host Unreachable

--- 10.30.2.20 ping statistics ---
3 packets transmitted, 0 received, +3 errors, 100% packet loss, time 2038ms
pipe 3
```

`Destination Host Unreachable` from your own address (`From 10.30.1.10`) means your machine had a route, but nothing on the local network answered for the next hop. The neighbour table, which holds the MAC (Media Access Control) address learned for each local IP address, confirms it:

```console
$ ip neigh show dev lab0
10.30.1.1 lladdr b2:3e:1f:d9:07:ca REACHABLE 
10.30.1.99 FAILED 
```

The real router `10.30.1.1` has a MAC address. `10.30.1.99` is `FAILED`: no machine answered for it. Put the right router back:

```console
$ sudo ip route replace 10.30.2.0/24 via 10.30.1.1
```

> [!NOTE]
> On Fedora and RHEL, `ping`, `tracepath` and `ip` work the same. Install `traceroute` with `sudo dnf install traceroute`.

> [!TIP]
> **Why this matters for Cloud Native:** inside a pod, `ip route` and `ip route get` work the same way. A pod usually has one default route through its node. When a pod cannot reach a service, `ip route get` and `ping` from a debug container tell you whether the problem is the path or the program.

You can now test a path with `ping`, see the chosen route with `ip route get`, list the routers with `traceroute` or `tracepath`, and tell a missing route (`Network is unreachable`) from a wrong or dead next hop (`Destination Host Unreachable`).

## Common pitfalls

> [!WARNING]
> - A failed `ping` does not prove that a host is down. Many firewalls drop ICMP; test the real port too.
> - `traceroute` rows of `*` at the end do not always mean a broken path. Some routers and hosts never answer the probes.
> - `ip route replace` changes the route until the next reboot or network restart. A permanent route belongs in the network configuration (netplan on Ubuntu).
> - `Destination Host Unreachable` from your own address points at your route or your local network, not at the remote host.
