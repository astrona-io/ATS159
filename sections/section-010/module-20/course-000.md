# Proxies And Load Balancers

A cloud native application rarely answers on its own. A request from a user first reaches a reverse proxy, and the proxy passes it to one of several copies of the application. In Kubernetes, an ingress controller and a gateway do this job. When a request fails, you need to know whether it failed at the proxy or at the server behind it.

This module builds a reverse proxy with nginx, step by step. First the proxy passes every request to one web server. Then it spreads the requests over two web servers and keeps working when one of them stops.

## What you will learn

After this module, you can:

- explain what a reverse proxy does and why it sits in front of web servers;
- write an nginx site that passes requests on with `proxy_pass`;
- explain why a proxy adds the `X-Forwarded-For` header;
- spread requests over two servers with an `upstream` block;
- explain the difference between a layer 4 and a layer 7 load balancer;
- read a `502 Bad Gateway` and the nginx error log when the servers behind a proxy stop.

## Before you start

You need the basics of HTTP: a request has a method, a path and headers, and a response has a status code and a body. You also need to know how to read the output of `curl -v` and how to open a file in `nano`.

## How this module works

The first part builds a reverse proxy in front of one web server. The second part adds a second server, spreads the requests over both, and shows what happens when servers stop.

Your playground runs Ubuntu 24.04 with two small example web servers: `web1` on `10.20.1.11` port `8080` and `web2` on `10.20.1.12` port `8080`. Each answers with its name, its address and the `X-Forwarded-For` header it received. nginx 1.24.0 is installed and running with no site, ready for the proxy you build.

<!-- astrona:playground -->
