#!/usr/bin/env bash
# Runs inside the lab VM from /opt/astrona-lab, as the astrona user.
# Builds the starting state of the lab.
set -euo pipefail
lab="ats-159-lab-010-02-01"
if [[ "$(cat /etc/astrona-lab 2>/dev/null)" != "$lab" ]]; then
  printf 'Refusing to run outside the lab VM %s\n' "$lab" >&2
  exit 1
fi
lab_directory="$(cd "$(dirname "$0")/.." && pwd)"
source "$lab_directory/bootstrap/helpers.sh"
workspace=/home/student/proxy-159-010-02-01
# Each VM builds its own part of the lab. vm/install-<vm>.sh writes the VM's
# name to /etc/astrona-lab-vm.
vm="$(cat /etc/astrona-lab-vm)"
case "$vm" in
  web1 | web2)
    # A web server on port 8080 that answers every request with its name, a
    # token that differs in every attempt, and the X-Forwarded-For header it
    # received. The grader reads the token from the server itself.
    ensure_nginx
    token="$(od -An -N4 -tx1 /dev/urandom | tr -d ' \n')"
    root_file /etc/nginx/sites-enabled/backend <<SITE
server {
    listen 8080;
    default_type text/plain;
    location / {
        return 200 "$vm $token forwarded-for=\$http_x_forwarded_for\n";
    }
}
SITE
    restart_nginx
    ;;
  relay)
    # nginx is installed but stopped and disabled, with no site. The learner
    # writes the proxy and starts nginx.
    new_workspace "$workspace"
    ensure_nginx
    sudo systemctl disable --now --quiet nginx
    ;;
  *)
    printf 'Unknown lab VM %s\n' "$vm" >&2
    exit 1
    ;;
esac
