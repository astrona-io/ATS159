# Requests And Responses

When a web page does not load, a browser shows you very little: a blank page, or a short error. You cannot see what the browser asked for, or what the server answered. To find the problem, you need to see the whole conversation. This page shows you how HTTP works and how to read a full exchange with `curl -v`.

## What HTTP is

HTTP (Hypertext Transfer Protocol) is the application layer protocol of the web. It works in a fixed pattern: the client opens a TCP connection to the server, sends one request, and the server sends back one response. The client is the program that asks, such as a browser or `curl`. The server is the program that answers, such as nginx.

HTTP/1.1, the version this page uses, is plain text. A request and a response are lines of text that you can read. Newer versions, HTTP/2 and HTTP/3, send the same information in a binary form, but the parts are the same: a method, a path, headers, a status code and a body.

![Diagram: curl sends a request with a request line, headers and an empty line to nginx on 127.0.0.1 port 8080; nginx sends back a response with a status line, headers, an empty line and the body](images/http-exchange.svg)

## A first exchange

On your playground, nginx answers on `127.0.0.1` port `8080`. Ask it for its main page and print the whole exchange with `-v` (verbose):

```sh
curl -v http://127.0.0.1:8080/
```

```text
*   Trying 127.0.0.1:8080...
* Connected to 127.0.0.1 (127.0.0.1) port 8080
> GET / HTTP/1.1
> Host: 127.0.0.1:8080
> User-Agent: curl/8.5.0
> Accept: */*
> 
< HTTP/1.1 200 OK
< Server: nginx/1.24.0 (Ubuntu)
< Date: Tue, 01 Dec 2026 12:14:44 GMT
< Content-Type: text/html
< Content-Length: 34
< Last-Modified: Tue, 01 Dec 2026 12:14:39 GMT
< Connection: keep-alive
< ETag: "6b0eba2f-22"
< Accept-Ranges: bytes
< 
Bridge status: all systems normal
* Connection #0 to host 127.0.0.1 left intact
```

The dates and the `ETag` value are different on your playground. Everything else is the same. `curl` marks each line with its first character, and the marks tell you who said what.

## The three kinds of lines

A line that starts with `*` is a note from `curl` itself. It is not part of HTTP. Here, `curl` says that it tries the address and port, and that the TCP connection is open. These lines are useful when the connection itself fails, because then no HTTP is sent at all.

A line that starts with `>` is part of the request: data that `curl` sent to the server. A line that starts with `<` is part of the response: data that the server sent back. The text after the last `<` line is the body of the response, the page itself.

## The request

The request has three parts. The first line is the request line: `GET / HTTP/1.1`. It holds the method, the path and the HTTP version.

The method says what the client wants to do. `GET` asks for a resource, such as a page. `HEAD` asks for the same headers as `GET`, but without the body. `POST` sends data to the server, such as a form. `PUT` and `DELETE` replace and remove a resource, and APIs use them often. The path, here `/`, names the resource on the server.

After the request line come the request headers, one per line, in the form `Name: value`. `Host` names the server and the port the client wants. One server can host many websites on the same address, and the `Host` header tells it which one the client means. `User-Agent` names the client program, and `Accept` lists the types of content the client accepts; `*/*` means any type. An empty line ends the headers. A `GET` request has no body, so the request ends there.

## The response

The response has the same shape. The first line is the status line: `HTTP/1.1 200 OK`. It holds the HTTP version, a three-digit status code and a short reason phrase. The code `200` means the request worked. Programs read the code; the phrase `OK` is only for people.

The response headers follow. `Content-Type: text/html` says what kind of data the body holds, and `Content-Length: 34` says how many bytes the body has. `Server` names the server program and its version. An empty line ends the headers, and the body follows: the 34 bytes of `Bridge status: all systems normal` and a newline.

## When the method is not allowed

The server decides which methods each path accepts. Send a `POST` request to the same page with `-X`, which sets the method:

```sh
curl -v -X POST http://127.0.0.1:8080/
```

```text
*   Trying 127.0.0.1:8080...
* Connected to 127.0.0.1 (127.0.0.1) port 8080
> POST / HTTP/1.1
> Host: 127.0.0.1:8080
> User-Agent: curl/8.5.0
> Accept: */*
> 
< HTTP/1.1 405 Not Allowed
< Server: nginx/1.24.0 (Ubuntu)
< Date: Tue, 01 Dec 2026 12:14:44 GMT
< Content-Type: text/html
< Content-Length: 166
< Connection: keep-alive
< 
<html>
<head><title>405 Not Allowed</title></head>
<body>
<center><h1>405 Not Allowed</h1></center>
<hr><center>nginx/1.24.0 (Ubuntu)</center>
</body>
</html>
* Connection #0 to host 127.0.0.1 left intact
```

The request line now starts with `POST`. nginx serves files from a folder, and it does not accept `POST` for a plain file, so it answers with the status code `405` and a small error page as the body. The TCP connection worked; HTTP said no.

## When there is no server

Compare this with a port where no server listens. Ask for port `8081`:

```sh
curl -v http://127.0.0.1:8081/
```

```text
*   Trying 127.0.0.1:8081...
* connect to 127.0.0.1 port 8081 from 127.0.0.1 port 47416 failed: Connection refused
* Failed to connect to 127.0.0.1 port 8081 after 0 ms: Couldn't connect to server
* Closing connection
curl: (7) Failed to connect to 127.0.0.1 port 8081 after 0 ms: Couldn't connect to server
```

The local port `47416` is picked by the system and differs on your playground. Every line starts with `*`: there is no `>` line and no `<` line, because the TCP connection failed before any HTTP was sent. `Connection refused` means that the host answered, but no program listens on that port. This difference matters when you troubleshoot. A status code, even an error code, proves that the network and the server work. No status code at all means the problem is below HTTP.

> [!NOTE]
> On Fedora and RHEL, `curl` works the same way, and `-v` prints the same three kinds of lines. Only the version in the `User-Agent` header differs.

> [!TIP]
> **Why this matters for Cloud Native:** Kubernetes checks many containers with an HTTP request to a path such as `/healthz`, and treats a status code from 200 to 399 as healthy. When a probe fails, run the same request with `curl -v` from inside the cluster to see the status code and the body the probe got.

You now know that an HTTP exchange is one request and one response, each with a first line, headers, an empty line and an optional body. You can read them in the output of `curl -v`, and you can tell an HTTP error from a connection that never opened. The next page looks closer at the status codes and headers.

## Common pitfalls

> [!WARNING]
> - The lines that start with `*` are notes from `curl`, not part of the HTTP request or response.
> - A `4xx` or `5xx` status code is still an answer: the network and the server work, and the problem is in the request or on the server. `Connection refused` means no answer at all.
> - When the output of `curl` goes to a pipe or a file, `curl` prints a progress meter on the terminal. Add `-s` (silent) to hide it.
> - The `Host` header carries the port too, as in `127.0.0.1:8080`. A server that hosts several sites uses it to pick the site.
