# Summary

HTTP is the protocol of the web. A client opens a TCP connection to a server, sends one request and gets back one response. In HTTP/1.1 both are plain text, and `curl -v` prints all of it. Lines that start with `>` are the request, lines that start with `<` are the response, and lines that start with `*` are notes from `curl` itself.

A request starts with the request line: a method such as `GET`, `HEAD` or `POST`, a path such as `/`, and the HTTP version. Headers follow, one per line, such as `Host`, which names the site and the port. A response starts with the status line: the version, a three-digit status code and a reason phrase. Its headers, such as `Content-Type` and `Content-Length`, describe the body that follows the empty line.

The first digit of a status code gives its class: `2xx` success, `3xx` redirection, `4xx` client error and `5xx` server error. A `301` sends the client to the address in `Location`. A `404` means the server has nothing at the path, and a `502` means a proxy got no valid answer from the server behind it. Any status code proves that the network and the server answered; `Connection refused` means that no HTTP was exchanged at all.

Key facts to remember:

- `curl -v`: the whole exchange. `curl -I`: the headers of a `HEAD` request. `curl -i`: the headers and the body of a `GET` request.
- `curl -L` follows a redirect; `curl -f` makes a script fail on an HTTP error.
- `Content-Type` names the kind of body, such as `text/html` or `application/json`.
- HTTPS is the same HTTP inside a TLS connection, usually on port `443`.

<!-- astrona:playground:destroy -->
