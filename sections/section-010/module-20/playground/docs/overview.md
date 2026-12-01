# Guided Practice: A Reverse Proxy And A Load Balancer

This is a playground, not a lab. Nothing is graded. Use it to follow the commands on the module pages and to build a reverse proxy in front of two web servers.

## Starting state

The virtual machine runs Ubuntu 24.04. You are logged in as the user `student`, who can use `sudo`. Two small example web servers run on the VM: `web1` on `10.20.1.11` port `8080` and `web2` on `10.20.1.12` port `8080`. Each answers with its name, its address and the `X-Forwarded-For` header it received. They run as the systemd services `backend-web1` and `backend-web2`.

nginx 1.24.0 is installed and running, but it has no site yet. The pages add the proxy in `/etc/nginx/conf.d/relay.conf`.

## Suggested exercises

1. Ask each web server directly with `curl http://10.20.1.11:8080/` and `curl http://10.20.1.12:8080/`.
2. Write a reverse proxy on port `80` that passes every request to `web1`, test it with `sudo nginx -t`, reload nginx and run `curl http://127.0.0.1/`.
3. Add `proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;` and compare the answer.
4. Put both servers in an `upstream` block and send four requests in a row.
5. Stop one server with `sudo systemctl stop backend-web2`, send requests again, and read `/var/log/nginx/error.log`.
6. Stop both servers and read the status code the proxy sends. Start them again with `sudo systemctl start backend-web1 backend-web2`.

Nothing you do here can break a lab. If you want a fresh start, end the playground and start it again.
