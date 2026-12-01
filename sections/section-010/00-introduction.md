# HTTP, Load Balancing And Troubleshooting

Most traffic in a cloud native system is web traffic. A browser asks a web server for a page, one service asks another for data, and a health check asks a container whether it is alive. All of them speak HTTP. When one of these requests fails, you need to see exactly what was sent and what came back, and you need a plan to find where along the path it broke.

The section starts with HTTP itself. HTTP (Hypertext Transfer Protocol) is the protocol of the web: a client sends a request, and a server sends back a response. You read a full exchange with `curl -v`, learn the parts of a request and a response, and learn what the common status codes and headers mean.

Next, you put a server in front of other servers. A reverse proxy takes the requests of the clients and passes each one on to a web server behind it. With two or more servers behind it, the proxy is also a load balancer that spreads the requests over them. You set this up with nginx on a lab network of three hosts.

Last, you learn to troubleshoot. A connection can break at the link, at a route, at a name, at a port or at a firewall. You learn `ping`, `traceroute`, `ip route get`, `nc`, `getent`, `tcpdump` and `curl`, and you use them in a fixed order, one layer at a time, until the broken layer shows itself.

## What you will learn

When you finish this section, you will be able to:

- Read an HTTP request and response with `curl -v`: the request line, the headers, the status line and the body.
- Explain the common status codes, such as 200, 301, 404, 500, 502 and 503, and the headers `Host`, `Content-Type`, `Content-Length` and `Location`.
- Configure nginx as a reverse proxy, spread requests over two web servers with an `upstream` block, and pass on the client address in `X-Forwarded-For`.
- Tell a layer 4 load balancer from a layer 7 load balancer, and explain why a proxy answers `502 Bad Gateway`.
- Test reachability with `ping`, list the routers on a path with `traceroute`, and ask the kernel which route it uses with `ip route get`.
- Tell a dropped packet from a closed port in `tcpdump` output, and find a broken connection layer by layer.
