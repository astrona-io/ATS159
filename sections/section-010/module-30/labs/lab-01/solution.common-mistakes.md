---
title: Common Mistakes
order: 2
summary: The mistakes that keep a check red in this lab, and how to fix each one.
---

# Common Mistakes

Each mistake below keeps one or more checks red. Fix one thing at a time and test again.

## The route-fixed check stays red

Run `ip route get 10.30.2.20`. The line must show `via 10.30.1.20`. A route added with `ip route add` fails when a route for `10.30.2.0/24` already exists; use `ip route replace`. A route to `10.30.2.20/32` alone also works for the check, but the task asks for the whole network.

## The name-fixed check stays red

Run `getent hosts beacon.orbit.lab`. If it still prints `10.30.2.99`, the old line is still in `/etc/hosts`, maybe twice. Open the file with `sudo nano /etc/hosts` and keep one line: `10.30.2.20      beacon.orbit.lab`.

## The firewall-fixed check stays red

Run `curl --max-time 3 http://10.30.1.20/` on `scout`. A timeout means the table that drops port `80` is still on `beacon`. Run `ssh beacon`, then `sudo nft list ruleset`, and delete the table that holds `tcp dport 80 drop` with `sudo nft delete table inet guard`. If you ran `nft` on `scout`, it changed nothing on `beacon`.

## The end-to-end check stays red

This check needs the other three. When they pass and this one does not, run `curl -v http://beacon.orbit.lab/` and read the first lines: they show the address `curl` used.

## SSH to beacon stops working

A rule that drops all TCP traffic, or a `policy drop` without an exception for port `22`, blocks SSH as well. End the lab and start it again; the lab cannot be graded without SSH to `beacon`.
