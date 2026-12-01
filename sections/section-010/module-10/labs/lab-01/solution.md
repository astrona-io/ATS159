# Read Status Codes And Headers With curl — Solution

You solve this lab with `curl` and a text editor. Keep `astrona submit --watch` running in a second terminal: it grades the lab again and again while you work and records nothing. Each check passes as you finish its task.

The status code, the redirect target, the content type and the `X-Relay-Id` value are different in every attempt. This walkthrough shows the values `404`, `http://127.0.0.1:8080/logs-3fa29c/`, `application/json` and `9c41e07b`; use the values your server sends.

## Step 1: look at the starting state

Move into the work folder and print the headers of the main page:

```sh
cd ~/exchange-159-010-01-01
curl -I http://127.0.0.1:8080/
```

```text
HTTP/1.1 200 OK
Server: nginx/1.24.0 (Ubuntu)
Date: Tue, 01 Dec 2026 12:21:05 GMT
Content-Type: text/html
Content-Length: 21
Last-Modified: Tue, 01 Dec 2026 12:21:05 GMT
Connection: keep-alive
ETag: "6b0ebbb1-15"
X-Relay-Id: 9c41e07b
Accept-Ranges: bytes
```

The server answers. The last but one header is `X-Relay-Id`, which you need for task 4.

## Step 2: read the status code of /dispatch (check `status-code`)

```sh
curl -I http://127.0.0.1:8080/dispatch
```

```text
HTTP/1.1 404 Not Found
Server: nginx/1.24.0 (Ubuntu)
Date: Tue, 01 Dec 2026 12:21:05 GMT
Content-Type: text/html
Content-Length: 162
Connection: keep-alive
X-Relay-Id: 9c41e07b
```

The status code is the number in the status line: here `404`. Your server can send another code.

## Step 3: read the Location header of /old (check `redirect-location`)

```sh
curl -I http://127.0.0.1:8080/old
```

```text
HTTP/1.1 301 Moved Permanently
Server: nginx/1.24.0 (Ubuntu)
Date: Tue, 01 Dec 2026 12:21:05 GMT
Content-Type: text/html
Content-Length: 178
Location: http://127.0.0.1:8080/logs-3fa29c/
Connection: keep-alive
X-Relay-Id: 9c41e07b
```

The value of `Location` is the address after `Location: `.

## Step 4: read the Content-Type of /manifest (check `content-type`)

```sh
curl -I http://127.0.0.1:8080/manifest
```

```text
HTTP/1.1 200 OK
Server: nginx/1.24.0 (Ubuntu)
Date: Tue, 01 Dec 2026 12:21:05 GMT
Content-Type: application/json
Content-Length: 7
Connection: keep-alive
X-Relay-Id: 9c41e07b
```

The value is `application/json` here.

## Step 5: write the answers (checks `status-code`, `redirect-location`, `content-type` and `custom-header`)

Open `exchange.txt` in `nano` with `nano exchange.txt` and add these lines, with your own values:

```text
status=404
location=http://127.0.0.1:8080/logs-3fa29c/
content-type=application/json
relay-id=9c41e07b
```

Save with Ctrl+O and Enter, and leave `nano` with Ctrl+X. Print the file to check it:

```sh
cat exchange.txt
```

## Step 6: submit

When `astrona submit --watch` shows every check passing, stop it with Ctrl+C and run `astrona submit`. This grades the lab for real, ends the attempt and removes the lab.

This lab changes nothing on the server. To start again, delete the answer file with `rm exchange.txt`.

## Common pitfalls

> [!WARNING]
> - `curl` without `-I`, `-i` or `-v` prints only the body. The status code and the headers are not in that output.
> - Do not follow the redirect with `-L` for task 2. The `Location` header belongs to the `301` response of `/old`.
> - Do not copy the values of this walkthrough. Your server sends its own values.
