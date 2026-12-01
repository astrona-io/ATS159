---
title: Why Each Step Works
order: 1
summary: What each line of the proxy does, and what the checks compare.
---

# Why Each Step Works

This page explains what each part of the solution does and what each check compares. Read it after you finished the lab, or when a check stays red and you want to know why.

## Three VMs and two networks

The lab has three VMs. `relay` has one network interface on the network of `web1` (`10.20.1.0/24`) and one on the network of `web2` (`10.20.2.0/24`). It reaches both web servers directly, without a router. The web servers cannot reach each other; only `relay` sees both. This is a common layout: the load balancer is the only machine that clients and backends both reach.

## The proxy

`listen 80` makes nginx accept connections on port `80`. `proxy_pass http://backends` sends each request to the group named in the `upstream` block, and nginx opens its own TCP connection to the chosen web server. The `proxy-port` check sends a request to `http://127.0.0.1/` on `relay` and passes when the answer is the page of `web1` or `web2`, with the token of this attempt.

## Round robin

An `upstream` block with no other method uses round robin: each request goes to the next server of the group. The `zone` line puts the turn in memory that all nginx worker processes share, so the requests alternate even when nginx runs several workers. The `both-backends` check sends ten requests to port `80` and passes when the answers include the tokens of both web servers.

## X-Forwarded-For

The web servers see a connection from `relay`, not from the client. `proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for` adds the address of the client to that header. The web servers print the header they get, so the `forwarded-for` check reads it from the answer of the proxy and passes when it holds `127.0.0.1`, the address of `curl` on `relay`.

## Enabled and active

`systemctl enable` creates the link that starts nginx at boot, and `--now` also starts it at once. The `enabled` check passes when `systemctl is-active nginx` prints `active` and `systemctl is-enabled nginx` prints `enabled`.
