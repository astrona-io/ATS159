# Guided Practice: Troubleshooting A Network Path

This is a playground, not a lab. Nothing is graded. Use it to follow the commands on the module pages, to break the network on purpose and to find the fault again.

## Starting state

The virtual machine runs Ubuntu 24.04. You are logged in as the user `student`, who can use `sudo`. A small routed network runs inside the VM, built with network namespaces (separate network stacks of the Linux kernel):

- `scout` is the VM itself. Its interface `lab0` has the address `10.30.1.10`, and it reaches `10.30.2.0/24` through the router `10.30.1.1`.
- `gw` is a namespace that routes between `10.30.1.0/24` and `10.30.2.0/24`.
- `beacon` is a namespace with the address `10.30.2.20`. A web server in it answers on port `80` with `Beacon online`.

The name `beacon.orbit.lab` points to `10.30.2.20` in `/etc/hosts`. To run a command inside a namespace, put `sudo ip netns exec beacon` (or `gw`) in front of it.

## Suggested exercises

1. Check the path with `ping -c 3 10.30.2.20`, `ip route get 10.30.2.20` and `traceroute -n 10.30.2.20`.
2. Fetch the page with `curl http://beacon.orbit.lab/`.
3. Point the route at a wrong router with `sudo ip route replace 10.30.2.0/24 via 10.30.1.99`, read the errors, and fix it with `sudo ip route replace 10.30.2.0/24 via 10.30.1.1`.
4. Watch a connection with `sudo tcpdump -n -i lab0 tcp port 80` in a second terminal while you run `curl`.
5. Block port `80` inside `beacon` with the `nft` commands of the pages, compare the `curl` error with a closed port, and delete the table again.
6. Change the address of `beacon.orbit.lab` in `/etc/hosts`, find the fault layer by layer, and set it back to `10.30.2.20`.

To rebuild the whole network, run `sudo systemctl restart lab-network beacon-web`. If you want a fresh start, end the playground and start it again.
