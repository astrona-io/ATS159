# Reverse Proxies

Users should not need to know which machine runs a web application. If they did, you could not move the application, add a second copy, or take one copy down for an update without telling every user. A reverse proxy solves this. It is one fixed address that receives the requests and passes them on to the real web servers. This page builds one with nginx.

## What a reverse proxy does

A reverse proxy is a server that receives HTTP requests from clients and sends each one on to another server, called the backend or the upstream server. It then sends the answer of the backend back to the client. The client talks only to the proxy. It never opens a connection to the backend.

![Diagram: curl sends a request to nginx on port 80; nginx opens a second connection to web1 on 10.20.1.11 port 8080 and sends the answer back to curl](images/reverse-proxy.svg)

So one request through a proxy uses two TCP connections: one from the client to the proxy, and one from the proxy to the backend. This matters when you troubleshoot. Each connection can fail on its own, and each side logs only the connection it sees.

A forward proxy is the other kind. It sits next to the clients and sends their requests out to the internet, for example in a company network. This module is about reverse proxies only.

## The backend on its own

Start with the backend. Your playground runs the example web server `web1` on `10.20.1.11` port `8080`. Ask it directly with `curl`:

```console
$ curl http://10.20.1.11:8080/
Served by web1 (10.20.1.11)
X-Forwarded-For: 
```

The server prints its name and address. The second line shows the `X-Forwarded-For` header it received, and it is empty, because `curl` does not send that header.

Now ask port `80` of the same machine, where the proxy will listen:

```console
$ curl -v http://127.0.0.1/
*   Trying 127.0.0.1:80...
* connect to 127.0.0.1 port 80 from 127.0.0.1 port 38278 failed: Connection refused
* Failed to connect to 127.0.0.1 port 80 after 0 ms: Couldn't connect to server
* Closing connection
curl: (7) Failed to connect to 127.0.0.1 port 80 after 0 ms: Couldn't connect to server
```

nginx runs, but it has no site yet, so nothing listens on port `80`. The connection is refused before any HTTP is sent.

## Pass requests on with proxy_pass

nginx reads extra site files from `/etc/nginx/conf.d/`, every file that ends in `.conf`. Open a new file in `nano` with `sudo nano /etc/nginx/conf.d/relay.conf` and add this site:

```nginx
server {
    listen 80;
    location / {
        proxy_pass http://10.20.1.11:8080;
    }
}
```

The `server` block is one site. `listen 80` makes nginx accept connections on port `80` on every address of the machine. The `location /` block matches every path, and `proxy_pass` sends each request to the backend at that address.

Before nginx uses a changed file, check the whole configuration with `nginx -t`:

```console
$ sudo nginx -t
nginx: the configuration file /etc/nginx/nginx.conf syntax is ok
nginx: configuration file /etc/nginx/nginx.conf test is successful
```

Then load the new configuration with `sudo systemctl reload nginx`. A reload starts new nginx worker processes with the new configuration and lets the old ones finish their requests, so no request is lost. Now ask port `80` again:

```console
$ curl http://127.0.0.1/
Served by web1 (10.20.1.11)
X-Forwarded-For: 
```

The answer comes from `web1`, but `curl` talked only to nginx. `ss -tlnp` shows which programs listen on which ports; it shortens long lines here:

```console
$ sudo ss -tlnp
State  Recv-Q Send-Q Local Address:Port Peer Address:PortProcess
LISTEN 0      511          0.0.0.0:80        0.0.0.0:*    users:(("nginx",pid=4389,fd=19),...)
LISTEN 0      5         10.20.1.12:8080      0.0.0.0:*    users:(("python3",pid=4347,fd=3))
LISTEN 0      5         10.20.1.11:8080      0.0.0.0:*    users:(("python3",pid=4346,fd=3))
```

nginx listens on port `80` on all addresses (`0.0.0.0`). The two backends listen on port `8080`, each on its own address.

## Tell the backend who the client is

The backend sees a connection from nginx, not from the user. Every request seems to come from the proxy, so the backend cannot log the real client or limit requests per client. The fix is a request header. The `X-Forwarded-For` header lists the client address and every proxy the request passed through.

nginx does not add it by default. Add one line to the `location` block of `relay.conf`:

```nginx
server {
    listen 80;
    location / {
        proxy_pass http://10.20.1.11:8080;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    }
}
```

`proxy_set_header` sets a header on the request that nginx sends to the backend. The variable `$proxy_add_x_forwarded_for` holds the `X-Forwarded-For` header the client sent, if any, with the client address added at the end. Run `sudo nginx -t`, reload nginx and ask again:

```console
$ curl http://127.0.0.1/
Served by web1 (10.20.1.11)
X-Forwarded-For: 127.0.0.1
```

The backend now knows that the client was `127.0.0.1`. When the client already sends the header, for example because another proxy sits in front, nginx adds to the list:

```console
$ curl -H 'X-Forwarded-For: 192.0.2.7' http://127.0.0.1/
Served by web1 (10.20.1.11)
X-Forwarded-For: 192.0.2.7, 127.0.0.1
```

The first address is the original client. Each proxy adds the address it received the request from. A client can write anything in this header, so a backend should trust only the addresses its own proxies added.

## The response comes from the proxy

Look at the response headers with `curl -sv -o /dev/null`, which prints the exchange and throws the body away:

```console
$ curl -sv -o /dev/null http://127.0.0.1/
*   Trying 127.0.0.1:80...
* Connected to 127.0.0.1 (127.0.0.1) port 80
> GET / HTTP/1.1
> Host: 127.0.0.1
> User-Agent: curl/8.5.0
> Accept: */*
> 
< HTTP/1.1 200 OK
< Server: nginx/1.24.0 (Ubuntu)
< Date: Tue, 01 Dec 2026 12:23:08 GMT
< Content-Type: text/plain
< Content-Length: 55
< Connection: keep-alive
< 
{ [55 bytes data]
* Connection #0 to host 127.0.0.1 left intact
```

The `Server` header says `nginx`, even though `web1` made the body. A proxy can change headers in both directions. To learn which backend answered, you need the body, a header the backend adds, or the logs of the backend.

To undo the proxy, remove the file with `sudo rm /etc/nginx/conf.d/relay.conf` and reload nginx. Port `80` then refuses connections again.

> [!NOTE]
> On Fedora and RHEL, install nginx with `sudo dnf install nginx` and start it with `sudo systemctl enable --now nginx`. nginx reads `/etc/nginx/conf.d/*.conf` there as well. SELinux blocks nginx from opening connections to backends until you run `sudo setsebool -P httpd_can_network_connect 1`.

> [!TIP]
> **Why this matters for cloud native:** an ingress controller in Kubernetes is a reverse proxy, often nginx itself. Its configuration is generated from Ingress objects, but it still uses `proxy_pass` and `X-Forwarded-For` underneath. Pods behind it see the address of the ingress controller unless they read that header.

You can now put nginx in front of a web server with `proxy_pass`, check the configuration with `nginx -t`, reload it without losing requests, and pass the client address on with `X-Forwarded-For`. A request through a proxy uses two connections, and the proxy can change the headers of both.

## Common pitfalls

> [!WARNING]
> - A file in `/etc/nginx/conf.d/` must end in `.conf`, or nginx ignores it.
> - Always run `sudo nginx -t` before a reload. A reload with a broken file keeps the old configuration, and a restart with a broken file stops nginx.
> - Without `proxy_set_header X-Forwarded-For`, every request seems to come from the proxy.
> - The `Server` header of a proxied response names the proxy, not the backend. Do not use it to find out which server answered.
