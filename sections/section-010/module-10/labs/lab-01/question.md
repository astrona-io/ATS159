# Read Status Codes And Headers With curl

The web server `relay-web` runs on the VM and listens on `http://127.0.0.1:8080`. Your work folder is `~/exchange-159-010-01-01`. Write each answer to `exchange.txt` in the work folder, one `key=value` line each.

1. Send a `GET` request to `/dispatch` and write its status code on a line `status=<code>`.
2. Send a request to `/old` and write the value of its `Location` header on a line `location=<value>`.
3. Send a request to `/manifest` and write the value of its `Content-Type` header on a line `content-type=<value>`.
4. `relay-web` adds the header `X-Relay-Id` to every response. Write its value on a line `relay-id=<value>`.

You are done when `astrona submit --watch` shows every check passing. Read every value from the server, and do not change the nginx configuration.
