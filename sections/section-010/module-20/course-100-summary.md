# Summary

A reverse proxy receives HTTP requests from clients and sends each one on to a backend server. The client talks only to the proxy, so you can move, add or update backends without telling the users. One request through a proxy uses two TCP connections, one on each side of the proxy, and each can fail on its own.

In nginx, a `server` block with `listen 80` and `proxy_pass` makes a reverse proxy. You check every change with `sudo nginx -t` and load it with `sudo systemctl reload nginx`. The backend sees the proxy as its client, so the proxy passes the real client address in the `X-Forwarded-For` header with `proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for`.

A load balancer sends each request to one server from a group. In nginx, the group is an `upstream` block, and `proxy_pass` names it. The default method is round robin, `weight` gives a server more turns, and a `zone` line lets all worker processes share one turn. When a backend refuses a connection, nginx tries the next one and writes the failure to `/var/log/nginx/error.log`. When every backend is down, the client gets `502 Bad Gateway` and the log says `no live upstreams`.

Key facts to remember:

- `502 Bad Gateway` means the proxy works but got no valid answer from the backends; `Connection refused` means nothing listens on the port you asked.
- A layer 7 load balancer reads HTTP and can use paths and headers; a layer 4 load balancer only passes TCP connections on.
- A Kubernetes Service balances at layer 4; an ingress controller balances at layer 7.

<!-- astrona:playground:destroy -->
