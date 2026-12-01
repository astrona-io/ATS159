# Troubleshooting Toolkit

"The network is down" is the most common report in operations, and it is almost never true as said. Usually one thing is wrong: a cable or interface, a route, a name, a firewall rule or the program itself. Each of these breaks at a different layer, and each gives a different error. When you check the layers in order, from the bottom up, the error tells you where to look.

This module teaches the tools for each layer and an order to use them in. You use `ping`, `ip route get` and `traceroute` for the path, `nc` and `tcpdump` for the connection, `getent` for names and `curl` for the application.

## What you will learn

After this module, you can:

- test a path with `ping`, `ip route get`, `traceroute` and `tracepath`;
- tell `Network is unreachable` from `Destination Host Unreachable`;
- test a TCP port with `nc -zv`;
- read the TCP handshake in `tcpdump` output;
- tell a closed port (refused) from a blocked port (timed out);
- find a fault layer by layer: link, address, route, name, port and application.

## Before you start

You need to know what an IP address, a subnet and a route are, and how to read the output of `ip address` and `ip route`. You also need to know that HTTP runs on a TCP connection, usually to port `80`.

## How this module works

The first part tests the path to a host. The second part looks inside one TCP connection with `tcpdump`. The third part puts the tools in order and uses them to find planted faults.

Your playground runs Ubuntu 24.04 with a small routed network inside the VM. The VM itself is the client `scout` on `10.30.1.10`. The router `gw` connects it to `10.30.2.0/24`, where the web server `beacon` answers on `10.30.2.20` port `80`. The name `beacon.orbit.lab` points to it.

<!-- astrona:playground -->
