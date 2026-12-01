#!/usr/bin/env bash
# Runs inside the lab VM from /opt/astrona-lab, as the astrona user.
# Builds the starting state of the lab.
set -euo pipefail
lab="ats-159-lab-010-01-01"
if [[ "$(cat /etc/astrona-lab 2>/dev/null)" != "$lab" ]]; then
  printf 'Refusing to run outside the lab VM %s\n' "$lab" >&2
  exit 1
fi
lab_directory="$(cd "$(dirname "$0")/.." && pwd)"
source "$lab_directory/bootstrap/helpers.sh"
workspace=/home/student/exchange-159-010-01-01
# The web server relay-web: nginx on 127.0.0.1:8080 only. The status code of
# /dispatch, the redirect target of /old, the type of /manifest and the value
# of the X-Relay-Id header differ in every attempt, so the answers must be
# read from the server.
ensure_nginx
statuses=(403 404 410)
types=(application/json text/plain text/csv)
status=${statuses[RANDOM % 3]}
type=${types[RANDOM % 3]}
target="/logs-$(od -An -N3 -tx1 /dev/urandom | tr -d ' \n')/"
relay_id="$(od -An -N4 -tx1 /dev/urandom | tr -d ' \n')"
printf 'Relay status: online\n' | root_file /var/www/relay-web/index.html
printf 'Relay logs\n' | root_file "/var/www/relay-web$target/index.html"
root_file /etc/nginx/sites-enabled/relay-web <<SITE
server {
    listen 127.0.0.1:8080;
    root /var/www/relay-web;
    index index.html;
    add_header X-Relay-Id $relay_id always;
    location = /dispatch {
        return $status;
    }
    location = /old {
        return 301 $target;
    }
    location = /manifest {
        default_type $type;
        return 200 "crew=4\n";
    }
}
SITE
restart_nginx
new_workspace "$workspace"
# Fail the start when the server does not answer as the task describes.
for attempt in $(seq 1 30); do
  if [[ "$(curl -fsS http://127.0.0.1:8080/ 2>/dev/null)" == "Relay status: online" ]]; then
    exit 0
  fi
  sleep 1
done
printf 'relay-web did not start\n' >&2
exit 1
