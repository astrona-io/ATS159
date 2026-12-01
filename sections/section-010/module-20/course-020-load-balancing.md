# Load Balancing

One web server is a single point of failure: when it stops, every user gets an error. It also has a limit on how many requests it can answer. The answer is to run several copies of the same server and to let the proxy spread the requests over them. This is load balancing. This page turns the reverse proxy into a load balancer and shows what happens when servers stop.

## Two backends in an upstream block

A load balancer is a proxy that sends each request to one server from a group. In nginx, the group is an `upstream` block. It has a name and one `server` line for each backend. `proxy_pass` then names the group instead of one address.

![Diagram: requests to nginx on port 80 go to the upstream group backends, which sends them in turn to web1 on 10.20.1.11 and web2 on 10.20.1.12](images/load-balancing.svg)

Open `/etc/nginx/conf.d/relay.conf` in `nano` with `sudo` and replace its content with this:

```nginx
upstream backends {
    zone backends 64k;
    server 10.20.1.11:8080;
    server 10.20.1.12:8080;
}

server {
    listen 80;
    location / {
        proxy_pass http://backends;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    }
}
```

The `upstream` block is named `backends` and lists both servers. `proxy_pass http://backends` sends each request to one of them. The `zone` line gives the group 64 kilobytes of memory that all nginx worker processes share. Without it, each worker process keeps its own turn, and a machine with several workers does not alternate as evenly.

Check and reload:

```console
$ sudo nginx -t
nginx: the configuration file /etc/nginx/nginx.conf syntax is ok
nginx: configuration file /etc/nginx/nginx.conf test is successful
```

Run `sudo systemctl reload nginx`. Then send four requests in a row. The `for` loop runs `curl` four times, and `head -n 1` keeps the first line of each answer:

```console
$ for i in 1 2 3 4; do curl -s http://127.0.0.1/ | head -n 1; done
Served by web1 (10.20.1.11)
Served by web2 (10.20.1.12)
Served by web1 (10.20.1.11)
Served by web2 (10.20.1.12)
```

The requests take turns. This method is called round robin, and it is the default of nginx. Other methods exist: `least_conn` sends each request to the server with the fewest open connections, and `ip_hash` always sends one client to the same server.

## Give one server more requests

Servers are not always the same size. The `weight` option sends more requests to a bigger server. With `server 10.20.1.11:8080 weight=3;` in the `upstream` block, `web1` gets three requests for every one that `web2` gets:

```console
$ for i in 1 2 3 4 5 6 7 8; do curl -s http://127.0.0.1/ | head -n 1; done
Served by web1 (10.20.1.11)
Served by web1 (10.20.1.11)
Served by web2 (10.20.1.12)
Served by web1 (10.20.1.11)
Served by web1 (10.20.1.11)
Served by web1 (10.20.1.11)
Served by web2 (10.20.1.12)
Served by web1 (10.20.1.11)
```

Six of the eight requests went to `web1`. nginx spreads the turns of the bigger server out, so the order is not a strict pattern. Remove `weight=3` and reload to go back to equal turns.

## When one backend stops

Stop `web2` with `sudo systemctl stop backend-web2` and send four requests again:

```console
$ for i in 1 2 3 4; do curl -s http://127.0.0.1/ | head -n 1; done
Served by web1 (10.20.1.11)
Served by web1 (10.20.1.11)
Served by web1 (10.20.1.11)
Served by web1 (10.20.1.11)
```

Every request still works. When nginx cannot connect to `web2`, it tries the next server of the group, and the client never sees the failure. The nginx error log at `/var/log/nginx/error.log` records it:

```console
$ sudo tail -n 1 /var/log/nginx/error.log
2026/12/01 12:23:26 [error] 4640#4640: *19 connect() failed (111: Connection refused) while connecting to upstream, client: 127.0.0.1, server: , request: "GET / HTTP/1.1", upstream: "http://10.20.1.12:8080/", host: "127.0.0.1"
```

The line names the client, the request and the backend address that refused the connection. After a failure, nginx stops sending requests to that server for 10 seconds by default, then tries it again.

## When every backend stops

Now stop `web1` too, with `sudo systemctl stop backend-web1`, and look at the full response with `curl -i`:

```console
$ curl -i http://127.0.0.1/
HTTP/1.1 502 Bad Gateway
Server: nginx/1.24.0 (Ubuntu)
Date: Tue, 01 Dec 2026 12:23:26 GMT
Content-Type: text/html
Content-Length: 166
Connection: keep-alive

<html>
<head><title>502 Bad Gateway</title></head>
<body>
<center><h1>502 Bad Gateway</h1></center>
<hr><center>nginx/1.24.0 (Ubuntu)</center>
</body>
</html>
```

`502 Bad Gateway` means that the proxy works, but it got no valid answer from any backend. The error log says why:

```console
$ sudo tail -n 2 /var/log/nginx/error.log
2026/12/01 12:23:26 [error] 4635#4635: *26 connect() failed (111: Connection refused) while connecting to upstream, client: 127.0.0.1, server: , request: "GET / HTTP/1.1", upstream: "http://10.20.1.11:8080/", host: "127.0.0.1"
2026/12/01 12:23:26 [error] 4635#4635: *26 no live upstreams while connecting to upstream, client: 127.0.0.1, server: , request: "GET / HTTP/1.1", upstream: "http://backends/", host: "127.0.0.1"
```

`no live upstreams` means that nginx marked every server of the group as down. The fix is on the backends, not on the proxy. Start both again with `sudo systemctl start backend-web1 backend-web2`, and the requests work again.

Compare this with a `Connection refused` from `curl`. A refused connection means nothing listens on the port of the proxy. A `502` means the proxy listens and answers, and the problem is behind it.

## Layer 4 and layer 7 load balancing

nginx in this page is a layer 7 load balancer. It reads each HTTP request, so it can choose a backend by the path or a header, add headers such as `X-Forwarded-For`, and answer with an HTTP status code of its own such as `502`.

A layer 4 load balancer works with TCP connections only. It picks a backend for each new connection and copies the bytes in both directions, without reading HTTP. It is faster and works for any TCP protocol, such as a database, but it cannot read paths or headers, and it cannot send a `502`; a failed backend shows up as a closed or refused connection. nginx can do this too, with a `stream` block instead of an `http` site.

> [!NOTE]
> On Fedora and RHEL, the nginx configuration and the `upstream` block are the same. The error log is at `/var/log/nginx/error.log` as well, and `sudo journalctl -u nginx` shows messages from the service itself.

> [!TIP]
> **Why this matters for Cloud Native:** a Kubernetes Service is a layer 4 load balancer: kube-proxy spreads TCP connections over the pods. An ingress controller or a gateway is a layer 7 load balancer in front of it. A `502` or `503` from the ingress means the pods behind it did not answer, so look at the pods, not at the ingress.

You can now spread requests over a group of servers with an `upstream` block, give a server more weight, and read what nginx does when one or all servers stop. A `502` with `no live upstreams` in the error log points at the backends.

## Common pitfalls

> [!WARNING]
> - `proxy_pass http://backends;` must use the exact name of the `upstream` block. With another name, `nginx -t` treats it as a host name and fails with `host not found in upstream`.
> - Without a `zone` line, each nginx worker process keeps its own turn, and requests do not always alternate.
> - A `502 Bad Gateway` comes from the proxy, but the fault is behind it. Read `/var/log/nginx/error.log` before you change the proxy.
> - nginx hides a stopped backend from the client by retrying the next server. Check the error log, or one backend can be down for days without anyone noticing.
