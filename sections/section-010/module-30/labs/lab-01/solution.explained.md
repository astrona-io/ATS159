---
title: Why Each Step Works
order: 1
summary: Why each fault breaks the path, and what each check tests.
---

# Why Each Step Works

This page explains why each planted fault breaks the path and what each check tests. Read it after you finished the lab, or when a check stays red and you want to know why.

## Two VMs and a service address

`scout` and `beacon` share the network `10.30.1.0/24`. `beacon` also has the service address `10.30.2.20` on a dummy interface, `svc0`: an interface with no cable that only holds addresses. `scout` has no address in `10.30.2.0/24`, so it needs a route that sends packets for that network to `beacon` at `10.30.1.20`. Linux on `beacon` accepts packets for any of its own addresses, whatever interface they arrive on.

## The route

The planted route sent packets for `10.30.2.0/24` to `10.30.1.99`. Before it sends a packet to a next hop, `scout` must learn the MAC address of that hop with ARP (Address Resolution Protocol). Nobody answers for `10.30.1.99`, so `ping` reports `Destination Host Unreachable` from `scout` itself. `ip route replace` changes the next hop in one step. The `route-fixed` check runs `ip route get 10.30.2.20`, looks for `via 10.30.1.20`, and sends one `ping`.

## The name

Programs on Linux look names up through the `hosts` line of `/etc/nsswitch.conf`: first the file `/etc/hosts`, then DNS. A line in `/etc/hosts` wins over any DNS server. The planted line gave `10.30.2.99`. The `name-fixed` check runs `getent hosts beacon.orbit.lab` and compares the address with `10.30.2.20`.

## The firewall

The table `guard` on `beacon` has a chain on the `input` hook, which sees every packet that arrives for `beacon`. Its rule drops TCP packets to port `80` without an answer, so the client sends its SYN again and again and times out. A closed port would answer with a reset and give `Connection refused` at once. The rule never touches port `22`, so SSH keeps working. The `firewall-fixed` check reads the page from its file on `beacon` over SSH, fetches `http://10.30.1.20/` from `scout`, and compares the two. It uses the lab address, so it does not depend on the route or the name.

## The whole path

The `end-to-end` check fetches `http://beacon.orbit.lab/` from `scout` and compares the answer with the page on `beacon`. It passes only when the name, the route and the firewall are all fixed.
