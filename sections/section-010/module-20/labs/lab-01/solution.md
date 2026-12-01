# Put A Load Balancer In Front Of Two Web Servers — Solution

You solve this lab on `relay` with `curl`, `nano` and `systemctl`. Keep `astrona submit --watch` running in a second terminal: it grades the lab again and again while you work and records nothing. Each check passes as you finish its task.

Each web server answers with its name and a token that is different in every attempt. This walkthrough shows the tokens `5e0c91d4` and `a73b2f08`; your servers send their own.

## Step 1: look at the starting state

Move into the work folder and ask each web server directly:

```sh
cd ~/proxy-159-010-02-01
curl http://10.20.1.11:8080/
curl http://10.20.2.12:8080/
```

```text
web1 5e0c91d4 forwarded-for=
web2 a73b2f08 forwarded-for=
```

Both servers answer. Each prints its name, its token and the `X-Forwarded-For` header it received, which is empty because `curl` sends none. Now ask port `80` on `relay`:

```sh
curl http://127.0.0.1/
```

```text
curl: (7) Failed to connect to 127.0.0.1 port 80 after 0 ms: Couldn't connect to server
```

nginx is stopped, so nothing listens on port `80`.

## Step 2: write the proxy (checks `proxy-port`, `both-backends` and `forwarded-for`)

Open a new site file in `nano`:

```sh
sudo nano /etc/nginx/conf.d/relay.conf
```

Add this content:

```nginx
upstream backends {
    zone backends 64k;
    server 10.20.1.11:8080;
    server 10.20.2.12:8080;
}

server {
    listen 80;
    location / {
        proxy_pass http://backends;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    }
}
```

Save with Ctrl+O and Enter, and leave `nano` with Ctrl+X. The `upstream` block lists both web servers (task 2), `listen 80` and `proxy_pass` make the proxy (task 1), and `proxy_set_header` adds the client address (task 3). Check the configuration:

```sh
sudo nginx -t
```

```text
nginx: the configuration file /etc/nginx/nginx.conf syntax is ok
nginx: configuration file /etc/nginx/nginx.conf test is successful
```

## Step 3: start nginx and enable it at boot (check `enabled`)

Start nginx now and enable it at boot in one command:

```sh
sudo systemctl enable --now nginx
```

```text
Synchronizing state of nginx.service with SysV service script with /usr/lib/systemd/systemd-sysv-install.
Executing: /usr/lib/systemd/systemd-sysv-install enable nginx
```

Check both states:

```sh
systemctl is-active nginx
systemctl is-enabled nginx
```

```text
active
enabled
```

## Step 4: test the load balancer

Send four requests to port `80`:

```sh
for i in 1 2 3 4; do curl -s http://127.0.0.1/; done
```

```text
web1 5e0c91d4 forwarded-for=127.0.0.1
web2 a73b2f08 forwarded-for=127.0.0.1
web1 5e0c91d4 forwarded-for=127.0.0.1
web2 a73b2f08 forwarded-for=127.0.0.1
```

The requests take turns between `web1` and `web2`, and each web server got the client address `127.0.0.1` in `X-Forwarded-For`.

## Step 5: submit

When `astrona submit --watch` shows every check passing, stop it with Ctrl+C and run `astrona submit`. This grades the lab for real, ends the attempt and removes the lab.

To undo the proxy, run `sudo systemctl disable --now nginx` and `sudo rm /etc/nginx/conf.d/relay.conf`.

## Common pitfalls

> [!WARNING]
> - A site file in `/etc/nginx/conf.d/` must end in `.conf`, or nginx ignores it.
> - `sudo systemctl start nginx` runs nginx now but does not enable it at boot. Use `enable --now`.
> - After a later change to `relay.conf`, run `sudo nginx -t` and then `sudo systemctl reload nginx`.
> - `web2` is on another network than `web1`. Use its own address, `10.20.2.12`, not `10.20.1.12`.
