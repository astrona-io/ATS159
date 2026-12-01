#!/usr/bin/env bash
# The reference solution. Runs inside the lab VM from /opt/astrona-lab, as
# the astrona user; every command the learner types runs as student.
set -euo pipefail
lab="ats-159-lab-010-02-01"
if [[ "$(cat /etc/astrona-lab 2>/dev/null)" != "$lab" ]]; then
  printf 'Refusing to run outside the lab VM %s\n' "$lab" >&2
  exit 1
fi
lab_directory="$(cd "$(dirname "$0")/.." && pwd)"
source "$lab_directory/bootstrap/helpers.sh"
workspace=/home/student/proxy-159-010-02-01
# Runs on relay, the grading VM: the reverse proxy in front of both web
# servers, with the client address in X-Forwarded-For.
root_file /etc/nginx/conf.d/relay.conf <<'SITE'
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
SITE
restart_nginx
