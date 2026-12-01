---
title: Common Mistakes
order: 2
summary: The mistakes that keep a check red in this lab, and how to fix each one.
---

# Common Mistakes

Each mistake below keeps one or more checks red. After each fix, run `sudo nginx -t` and `sudo systemctl reload nginx`.

## Every check stays red

Nothing answers on port `80`. Either nginx is not running, or the site file is not read. Run `systemctl is-active nginx`. If it prints `inactive` or `failed`, run `sudo nginx -t`: it names the file and the line with the error. Check that the file name ends in `.conf` and that it is in `/etc/nginx/conf.d/`.

## The both-backends check stays red

Only one web server gets requests. Check that the `upstream` block has a `server` line for each of `10.20.1.11:8080` and `10.20.2.12:8080`, and that `proxy_pass` names the block, `http://backends`, not the address of one server. Also check that both servers answer directly with `curl http://10.20.1.11:8080/` and `curl http://10.20.2.12:8080/`.

## The forwarded-for check stays red

The web servers print `forwarded-for=` with nothing after it. The `location` block needs `proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;`. Check the spelling of the header name and of the variable, and reload nginx.

## The enabled check stays red

nginx runs but does not start at boot, or it was started by hand with `sudo nginx`. Stop a hand-started nginx with `sudo nginx -s quit`, then run `sudo systemctl enable --now nginx`.

## A 502 Bad Gateway

The proxy works, but it cannot reach a web server. Read the last lines of `/var/log/nginx/error.log` with `sudo tail /var/log/nginx/error.log`. A `connect() failed` line names the address nginx tried; check it for a typing mistake.
