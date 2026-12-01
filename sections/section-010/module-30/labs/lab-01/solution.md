# Find Three Faults Between Two Hosts — Solution

You solve this lab on `scout` with `ip`, `ping`, `getent`, `nano`, `nc` and `curl`, and on `beacon` with `nft`. Keep `astrona submit --watch` running in a second terminal: it grades the lab again and again while you work and records nothing. Each check passes as you finish its task.

The page of `beacon` holds a token that is different in every attempt. This walkthrough shows `Beacon online 1a2b3c4d`; your page shows its own token. The name of the lab interface of `scout` depends on the VM, so the walkthrough does not print it.

## Step 1: look at the starting state

Move into the work folder and check the layers from the bottom up. Start with the link and the address:

```sh
cd ~/fix-159-010-03-01
ip -br address
```

One interface is `UP` with the address `10.30.1.10/24`; that is the lab interface. The link and the address are fine. Next, test the path to the lab address of `beacon`:

```sh
ping -c 2 10.30.1.20
```

```text
PING 10.30.1.20 (10.30.1.20) 56(84) bytes of data.
64 bytes from 10.30.1.20: icmp_seq=1 ttl=64 time=0.106 ms
64 bytes from 10.30.1.20: icmp_seq=2 ttl=64 time=0.091 ms

--- 10.30.1.20 ping statistics ---
2 packets transmitted, 2 received, 0% packet loss, time 1065ms
rtt min/avg/max/mdev = 0.091/0.098/0.106/0.007 ms
```

`beacon` answers on the local network. Now test the service address:

```sh
ping -c 3 10.30.2.20
```

```text
PING 10.30.2.20 (10.30.2.20) 56(84) bytes of data.
From 10.30.1.10 icmp_seq=1 Destination Host Unreachable
From 10.30.1.10 icmp_seq=2 Destination Host Unreachable
From 10.30.1.10 icmp_seq=3 Destination Host Unreachable

--- 10.30.2.20 ping statistics ---
3 packets transmitted, 0 received, +3 errors, 100% packet loss, time 2031ms
pipe 3
```

`Destination Host Unreachable` from `scout` itself points to the route. Ask the kernel which route it uses:

```sh
ip route get 10.30.2.20
```

The line starts with `10.30.2.20 via 10.30.1.99`. No machine has the address `10.30.1.99`, so the packets go nowhere. That is the first fault.

## Step 2: fix the route (check `route-fixed`)

Send the traffic for `10.30.2.0/24` to `beacon`:

```sh
sudo ip route replace 10.30.2.0/24 via 10.30.1.20
ping -c 3 10.30.2.20
```

```text
PING 10.30.2.20 (10.30.2.20) 56(84) bytes of data.
64 bytes from 10.30.2.20: icmp_seq=1 ttl=64 time=0.039 ms
64 bytes from 10.30.2.20: icmp_seq=2 ttl=64 time=0.041 ms
64 bytes from 10.30.2.20: icmp_seq=3 ttl=64 time=0.060 ms

--- 10.30.2.20 ping statistics ---
3 packets transmitted, 3 received, 0% packet loss, time 2034ms
rtt min/avg/max/mdev = 0.039/0.046/0.060/0.009 ms
```

`ip route get 10.30.2.20` now starts with `10.30.2.20 via 10.30.1.20`.

## Step 3: fix the name (check `name-fixed`)

Look up the name the way programs do:

```sh
getent hosts beacon.orbit.lab
```

```text
10.30.2.99      beacon.orbit.lab
```

The name gives a wrong address. That is the second fault. Open the hosts file in `nano`:

```sh
sudo nano /etc/hosts
```

Change the line for `beacon.orbit.lab` so that it reads:

```text
10.30.2.20      beacon.orbit.lab
```

Save with Ctrl+O and Enter, and leave `nano` with Ctrl+X. Check it:

```sh
getent hosts beacon.orbit.lab
```

```text
10.30.2.20      beacon.orbit.lab
```

## Step 4: find the firewall (check `firewall-fixed`)

The path and the name work now. Test the port by address:

```sh
curl --max-time 3 http://10.30.2.20/
nc -zv -w 3 10.30.2.20 80
```

```text
curl: (28) Connection timed out after 3001 milliseconds
nc: connect to 10.30.2.20 port 80 (tcp) timed out: Operation now in progress
```

`beacon` answers `ping` but port `80` times out, not refused. Something drops the packets: a firewall on `beacon`. Open a shell on `beacon` and list its firewall rules:

```sh
ssh beacon
sudo nft list ruleset
```

The output holds this table:

```text
table inet guard {
	chain input {
		type filter hook input priority filter; policy accept;
		tcp dport 80 drop
	}
}
```

The rule `tcp dport 80 drop` drops every packet to port `80`. That is the third fault. The table holds no other rule, so delete it, and go back to `scout`:

```sh
sudo nft delete table inet guard
exit
```

## Step 5: test the whole path (check `end-to-end`)

On `scout`, fetch the page by address and by name:

```sh
curl http://10.30.2.20/
curl http://beacon.orbit.lab/
```

```text
Beacon online 1a2b3c4d
Beacon online 1a2b3c4d
```

Both work. The route, the name and the firewall are fixed.

## Step 6: submit

When `astrona submit --watch` shows every check passing, stop it with Ctrl+C and run `astrona submit`. This grades the lab for real, ends the attempt and removes the lab.

## Common pitfalls

> [!WARNING]
> - Do not start at the top. `curl` fails the same way for all three faults; check the route, then the name, then the port.
> - `dig` skips `/etc/hosts`. Use `getent hosts` to see the address `curl` gets.
> - Do not flush every firewall rule on `beacon` with `nft flush ruleset`. Delete only the table that drops port `80`.
> - The commands `sudo nft ...` must run on `beacon`, after `ssh beacon`. On `scout` there is no such table.
