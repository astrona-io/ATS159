# Status Codes And Headers

A response always starts with a status code, and the code is the fastest way to know what went wrong. A `404` and a `502` both mean "no page", but they point to very different problems. This page explains the classes of status codes, the headers that matter most when you troubleshoot, and the `curl` options that show only the parts you need.

## Five classes of status codes

A status code has three digits, and the first digit gives its class. You can read the meaning of a code you have never seen from its first digit alone.

- `1xx` (informational): the server got the request and the exchange goes on. You rarely see these.
- `2xx` (success): the request worked. `200 OK` is the most common code of all.
- `3xx` (redirection): the resource is somewhere else. The `Location` header says where.
- `4xx` (client error): the request is wrong. The client must change it before it tries again.
- `5xx` (server error): the request may be fine, but the server failed to answer it.

The codes you meet most often are these:

| Code | Reason phrase | What it means |
|---|---|---|
| `200` | OK | The request worked, and the body holds the result. |
| `301` | Moved Permanently | The resource has a new address, given in `Location`. |
| `302` | Found | The resource is at another address for now, given in `Location`. |
| `403` | Forbidden | The server understood the request and refuses it. |
| `404` | Not Found | The server has nothing at this path. |
| `405` | Not Allowed | The path does not accept this method. |
| `500` | Internal Server Error | The server program failed while it worked on the request. |
| `502` | Bad Gateway | A proxy got no valid answer from the server behind it. |
| `503` | Service Unavailable | The server is overloaded or down for maintenance. |
| `504` | Gateway Timeout | A proxy waited too long for the server behind it. |

nginx prints `Not Allowed` for `405`; the HTTP standard uses the phrase `Method Not Allowed`. Only the code counts.

![Diagram: the first digit of a status code gives its class: 2xx success, 3xx redirection, 4xx client error, 5xx server error, with an example code for each](images/status-classes.svg)

## Show only the headers

The body of a page can be long, and often you only need the status line and the headers. `curl -I` sends a `HEAD` request, so the server sends the headers without the body:

```sh
curl -I http://127.0.0.1:8080/
```

```text
HTTP/1.1 200 OK
Server: nginx/1.24.0 (Ubuntu)
Date: Tue, 01 Dec 2026 12:14:39 GMT
Content-Type: text/html
Content-Length: 34
Last-Modified: Tue, 01 Dec 2026 12:14:39 GMT
Connection: keep-alive
ETag: "6b0eba2f-22"
Accept-Ranges: bytes
```

`Content-Length` still says 34, the size the body would have. Some servers and APIs do not support `HEAD`, or answer it in another way than `GET`. In that case, use `curl -i`, which sends a normal `GET` request and prints the headers before the body.

## A redirect

The playground has a page at `/logbook` that moved. Ask for it with `-i`:

```sh
curl -i http://127.0.0.1:8080/logbook
```

```text
HTTP/1.1 301 Moved Permanently
Server: nginx/1.24.0 (Ubuntu)
Date: Tue, 01 Dec 2026 12:14:44 GMT
Content-Type: text/html
Content-Length: 178
Location: http://127.0.0.1:8080/logs/
Connection: keep-alive

<html>
<head><title>301 Moved Permanently</title></head>
<body>
<center><h1>301 Moved Permanently</h1></center>
<hr><center>nginx/1.24.0 (Ubuntu)</center>
</body>
</html>
```

The status code `301` says the page moved, and the `Location` header gives the new address. The small HTML body is only for old browsers. `curl` does not follow a redirect on its own. Add `-L` (location) to follow it:

```sh
curl -L http://127.0.0.1:8080/logbook
```

```text
Logbook: no entries today
```

`curl -L` sent a second request to `http://127.0.0.1:8080/logs/` and printed its body. With `-v` as well, you would see both exchanges, one after the other.

## A missing page

Ask for a path that does not exist, and print only the exchange with `-sv -o /dev/null`. `-s` hides the progress meter, and `-o /dev/null` throws the body away:

```sh
curl -sv -o /dev/null http://127.0.0.1:8080/crew
```

```text
*   Trying 127.0.0.1:8080...
* Connected to 127.0.0.1 (127.0.0.1) port 8080
> GET /crew HTTP/1.1
> Host: 127.0.0.1:8080
> User-Agent: curl/8.5.0
> Accept: */*
> 
< HTTP/1.1 404 Not Found
< Server: nginx/1.24.0 (Ubuntu)
< Date: Tue, 01 Dec 2026 12:14:45 GMT
< Content-Type: text/html
< Content-Length: 162
< Connection: keep-alive
< 
{ [162 bytes data]
* Connection #0 to host 127.0.0.1 left intact
```

`404` is a client error: the server is fine, and it has nothing at `/crew`. The line `{ [162 bytes data]` is a note from `curl` that it received the 162-byte body and did not print it.

## The type of the body

`Content-Type` tells the client how to read the body. Web pages use `text/html`, plain text uses `text/plain`, and APIs often use `application/json`. The playground has a small JSON answer at `/api/health`:

```sh
curl -i http://127.0.0.1:8080/api/health
```

```text
HTTP/1.1 200 OK
Server: nginx/1.24.0 (Ubuntu)
Date: Tue, 01 Dec 2026 12:14:39 GMT
Content-Type: application/json
Content-Length: 16
Connection: keep-alive

{"status":"ok"}
```

A server can also send headers of its own. Their names are free, and many teams use them for a request ID or a version number. HTTP header names are not case-sensitive: `content-type` and `Content-Type` are the same header.

## HTTP and HTTPS

Everything on this page used plain HTTP on port `8080`. Real websites use HTTPS: the same HTTP requests and responses, sent inside an encrypted TLS (Transport Layer Security) connection, usually on port `443`. With `curl -v` against an HTTPS address, you see extra `*` lines about the TLS connection and the certificate before the first `>` line. The request and the response themselves look the same.

> [!NOTE]
> On Fedora and RHEL, the default nginx page and the `Server` header show a different version, but the status codes and headers mean the same on every system.

> [!TIP]
> **Why this matters for cloud native:** the status code tells you which side to look at. A `4xx` code from a Kubernetes service points to the request or the path you used. A `502` or `503` from an ingress controller points to the pods behind it: they are not ready, or they do not listen on the port the service names.

You now know the five classes of status codes, the headers `Host`, `Content-Type`, `Content-Length` and `Location`, and how to see them with `curl -I`, `curl -i` and `curl -L`. With these, you can tell in one command whether a request worked, moved, was wrong, or hit a broken server.

## Common pitfalls

> [!WARNING]
> - `curl` does not follow redirects by default. A `301` with an empty-looking result means you need `-L`, or you need the address in `Location`.
> - `curl -I` sends `HEAD`, not `GET`. Some servers answer `HEAD` differently; use `curl -i` to see the headers of a real `GET`.
> - `4xx` codes are client errors and `5xx` codes are server errors. Do not restart a server because of a `404`.
> - `curl` exits with status 0 even for a `404` or a `500`. Add `-f` (fail) when a script must stop on an HTTP error.
