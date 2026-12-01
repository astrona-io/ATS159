# Guided Practice: Read An HTTP Exchange

This is a playground, not a lab. Nothing is graded. Use it to follow the commands on the module pages and to read real HTTP requests and responses.

## Starting state

The virtual machine runs Ubuntu 24.04 with `curl` 8.5.0. You are logged in as the user `student`. The web server nginx 1.24.0 listens on the address `127.0.0.1` and the port `8080`. It serves a status page at `/`, a log page at `/logs/`, a redirect at `/logbook` and a JSON answer at `/api/health`.

## Suggested exercises

1. Print a whole exchange with `curl -v http://127.0.0.1:8080/` and mark the request line, the status line and the body.
2. Print only the headers with `curl -I http://127.0.0.1:8080/` and find `Content-Type` and `Content-Length`.
3. Ask for `/logbook` with `curl -i`, read the `Location` header, and follow it with `curl -L`.
4. Ask for a path that does not exist, such as `/crew`, and read the status code.
5. Send a `POST` request with `curl -v -X POST http://127.0.0.1:8080/` and read the status code.
6. Ask for port `8081` with `curl -v` and compare the output with an HTTP error.

Nothing you do here can break a lab. If you want a fresh start, end the playground and start it again.
