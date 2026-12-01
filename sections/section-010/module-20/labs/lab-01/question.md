# Put A Load Balancer In Front Of Two Web Servers

You are logged in to the VM `relay`. Two web servers answer on port `8080`: `web1` on `10.20.1.11` and `web2` on `10.20.2.12`. nginx is installed on `relay`, but it is stopped and has no site. Your work folder is `~/proxy-159-010-02-01`.

1. Make nginx on `relay` answer on port `80` and pass each request to the web servers.
2. Spread the requests over both `web1` and `web2`.
3. Pass the client address to the web servers in the `X-Forwarded-For` header.
4. Make sure nginx on `relay` runs now and starts again at boot.

You are done when `astrona submit --watch` shows every check passing. Do not change the web servers on `web1` and `web2`.
