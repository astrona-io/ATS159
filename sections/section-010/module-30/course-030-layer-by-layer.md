# Find A Fault Layer By Layer

When a web page does not load, it is tempting to try fixes at random: restart the server, reboot the client, change a setting. Random fixes waste time and can hide the real fault. A better way is to test each layer of the network in order, from the bottom up. Each test either passes, so you move up, or fails, and then you know the layer of the fault. This page gives that order and uses it on two faults.

## The order of the checks

Each layer depends on the one below it. A name lookup is useless if no route exists, and a route is useless if the interface is down. So you start at the bottom:

![Diagram: six checks from bottom to top. Link: ip -br link. Address: ip -br address. Route: ip route get and ping. Name: getent hosts. Port: nc -zv and tcpdump. Application: curl -v](images/layer-by-layer.svg)

| Layer | Question | Command | A failure looks like |
| --- | --- | --- | --- |
| Link | Is the interface up? | `ip -br link` | `DOWN`, no `LOWER_UP` |
| Address | Does it have the right address? | `ip -br address` | no address, or a wrong subnet |
| Route | Does a route reach the host? | `ip route get`, `ping` | `Network is unreachable`, `Destination Host Unreachable` |
| Name | Does the name give the right address? | `getent hosts` | no answer, or a wrong address |
| Port | Does the port accept connections? | `nc -zv`, `tcpdump` | `Connection refused`, a timeout |
| Application | Does the program answer correctly? | `curl -v` | a `4xx` or `5xx` status code |

Test with the IP address first, then with the name. If the address works and the name does not, the fault is in the name lookup.

## A fault at the link layer

Take the interface down to see what a link fault looks like:

```console
$ sudo ip link set lab0 down
```

`ip -br link` shows the state at once:

```console
$ ip -br link show lab0
lab0@if3         DOWN           2a:af:0a:ef:be:ba <BROADCAST,MULTICAST> 
```

The state is `DOWN`, and the flags have no `UP` and no `LOWER_UP`. When an interface goes down, the kernel removes its routes, so the tests above it fail too:

```console
$ ping -c 2 10.30.2.20
ping: connect: Network is unreachable
$ ip route get 10.30.2.20
RTNETLINK answers: Network is unreachable
```

If you started with `ping`, you might look for a missing route. The link check finds the real cause first. Bring the interface back up with `sudo ip link set lab0 up`. Then add the route again, because it was removed with the interface: `sudo ip route replace 10.30.2.0/24 via 10.30.1.1`. Now `ip -br link` shows the flags of a working interface:

```console
$ ip -br link show lab0
lab0@if3         UP             2a:af:0a:ef:be:ba <BROADCAST,MULTICAST,UP,LOWER_UP> 
```

`UP` means the interface is switched on. `LOWER_UP` means the cable, or the other end of the virtual cable, is connected.

## A fault in the name lookup

Now plant a name fault. Open `/etc/hosts` with `sudo nano /etc/hosts` and change the address of `beacon.orbit.lab` to `10.30.2.99`. The last line of the file is now:

```console
$ tail -n 1 /etc/hosts
10.30.2.99      beacon.orbit.lab
```

The user reports that `http://beacon.orbit.lab/` does not load:

```console
$ curl --max-time 3 http://beacon.orbit.lab/
curl: (28) Connection timed out after 3002 milliseconds
```

Check the layers in order. The link and the address of `lab0` are fine. The route to the address of `beacon` works, and so does the page by address:

```console
$ curl --max-time 3 http://10.30.2.20/
Beacon online
```

So the path, the port and the program all work. Only the name is left. `getent hosts` looks the name up the same way programs do, through `/etc/hosts` and then DNS:

```console
$ getent hosts beacon.orbit.lab
10.30.2.99      beacon.orbit.lab
```

The name gives a wrong address. `curl -v` shows the same fact in its first lines:

```console
$ curl -v --max-time 3 http://beacon.orbit.lab/
* Host beacon.orbit.lab:80 was resolved.
* IPv6: (none)
* IPv4: 10.30.2.99
*   Trying 10.30.2.99:80...
* Connection timed out after 3002 milliseconds
* Closing connection
curl: (28) Connection timed out after 3002 milliseconds
```

Set the address back to `10.30.2.20` in `/etc/hosts`. `getent hosts beacon.orbit.lab` then prints `10.30.2.20`, and `curl http://beacon.orbit.lab/` prints `Beacon online`.

## Keep notes as you go

Write down each check and its result. When you hand a problem to another team, a short list such as "link up, route via 10.30.1.1 works, ping works, port 80 times out, ping still works" tells them the fault is a firewall in front of port `80`. It also stops you from testing the same layer twice.

> [!NOTE]
> On Fedora and RHEL, every command on this page works the same. Names also go through `/etc/hosts` first and DNS second, as set in `/etc/nsswitch.conf`.

> [!TIP]
> **Why this matters for Cloud Native:** the same order works in Kubernetes. Is the pod running and does it have an IP address? Does the service name resolve (`getent hosts` or `nslookup` in a debug pod)? Does the port accept connections, or does a NetworkPolicy drop them? Only then look at the logs of the application.

You can now check a network problem in a fixed order: link, address, route, name, port and application. Each failed check names the layer of the fault, and testing by address before testing by name separates name faults from path faults.

## Common pitfalls

> [!WARNING]
> - Do not start at the top. A `curl` timeout can come from a down link, a wrong route, a wrong name or a firewall.
> - `dig` asks a DNS server directly and skips `/etc/hosts`. Use `getent hosts` to see the address a program really gets.
> - Bringing an interface back up does not bring back a route you added by hand. Check `ip route` after you fix a link.
> - Fix one thing at a time, then test again. Several changes at once hide which one was the fix.
