#!/usr/bin/env bash
# Runs inside the playground VM as the astrona user (Proxies And Load Balancers). astrona copies
# only this file into the VM, so the helper functions are inlined below.
set -euo pipefail
getent passwd student >/dev/null || { printf 'The VM has no student user\n' >&2; exit 1; }

# Helper functions from scripts/ci/lab-files/vm-helpers.sh.
student_home=/home/student

# The Ubuntu 24.04 packages a lab may install, pinned to the version in the
# noble release pocket, which never changes. The Ubuntu cloud image already
# ships iproute2, ping, tracepath, curl, dig, nc, nft, ufw and tcpdump, so
# only these are installed, and only when the command is missing. apt checks
# them against the signed package lists of the Ubuntu archive.
declare -A pinned_packages=(
  [ipcalc]="ipcalc=0.51-1"
  [traceroute]="traceroute=1:2.1.5-1"
  [nginx]="nginx=1.24.0-2ubuntu7 nginx-common=1.24.0-2ubuntu7"
)

# Run a command as student, with student's HOME.
as_student() {
  sudo -u student -H "$@"
}

# Write standard input to a file that student owns, creating its folders:
# student_file <path> [mode]
student_file() {
  local path="$1" mode="${2:-0644}"
  as_student mkdir -p "$(dirname "$path")"
  as_student tee "$path" >/dev/null
  as_student chmod "$mode" "$path"
}

# Write standard input to a file that root owns: root_file <path> [mode]
root_file() {
  local path="$1" mode="${2:-0644}"
  sudo mkdir -p "$(dirname "$path")"
  sudo tee "$path" >/dev/null
  sudo chmod "$mode" "$path"
}

# Install pinned packages by the command they provide: ensure_commands <command>...
ensure_commands() {
  local name missing=()
  for name in "$@"; do
    if ! command -v "$name" >/dev/null 2>&1; then
      # shellcheck disable=SC2206  # a package list is space-separated
      missing+=(${pinned_packages[$name]})
    fi
  done
  [[ ${#missing[@]} -eq 0 ]] && return 0
  local attempt
  for attempt in 1 2 3; do
    if sudo DEBIAN_FRONTEND=noninteractive apt-get update -qq &&
      sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends \
        -o Dpkg::Options::=--force-confold "${missing[@]}" >/dev/null; then
      return 0
    fi
    sleep 10
  done
  printf 'Could not install %s\n' "${missing[*]}" >&2
  return 1
}

# Install nginx stopped, with its default site removed, so the lab writes
# its own site: ensure_nginx
ensure_nginx() {
  if ! command -v nginx >/dev/null 2>&1; then
    # Do not start nginx during the install; the lab starts it when ready.
    printf '#!/bin/sh\nexit 101\n' | sudo tee /usr/sbin/policy-rc.d >/dev/null
    sudo chmod 0755 /usr/sbin/policy-rc.d
    ensure_commands nginx
    sudo rm -f /usr/sbin/policy-rc.d
  fi
  sudo rm -f /etc/nginx/sites-enabled/default
}

# Reload or start nginx after a configuration change: restart_nginx
restart_nginx() {
  sudo nginx -t -q
  sudo systemctl enable --quiet nginx
  sudo systemctl restart nginx
}

# --- The playground -------------------------------------------------------
# Two example web servers, web1 and web2: small Python 3.12 programs (no
# download) that answer every request with their name, their address and the
# X-Forwarded-For header they received. They listen on 10.20.1.11:8080 and
# 10.20.1.12:8080, two addresses of the dummy interface lab0, so the pages
# can use one address per server. nginx is installed and running with no
# site, ready for the reverse proxy the pages build.
root_file /etc/systemd/network/10-lab0.netdev <<'UNIT'
[NetDev]
Name=lab0
Kind=dummy
UNIT
root_file /etc/systemd/network/10-lab0.network <<'UNIT'
[Match]
Name=lab0

[Network]
Address=10.20.1.11/24
Address=10.20.1.12/24
UNIT
sudo ip link add lab0 type dummy 2>/dev/null || true
sudo ip address replace 10.20.1.11/24 dev lab0
sudo ip address replace 10.20.1.12/24 dev lab0
sudo ip link set lab0 up
root_file /usr/local/lib/backend-web.py <<'PY'
"""An example web server: answers every GET with its name, its address and
the X-Forwarded-For header it received. Usage: backend-web.py <name> <address>"""
import http.server
import sys

NAME, ADDRESS = sys.argv[1], sys.argv[2]


class Handler(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        forwarded = self.headers.get('X-Forwarded-For', '')
        body = f'Served by {NAME} ({ADDRESS})\nX-Forwarded-For: {forwarded}\n'.encode()
        self.send_response(200)
        self.send_header('Content-Type', 'text/plain')
        self.send_header('Content-Length', str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *args):
        pass


http.server.HTTPServer((ADDRESS, 8080), Handler).serve_forever()
PY
for server in web1:10.20.1.11 web2:10.20.1.12; do
  name=${server%%:*} address=${server#*:}
  root_file "/etc/systemd/system/backend-$name.service" <<UNIT
[Unit]
Description=$name, an example web server of the playground on $address:8080
After=network.target

[Service]
DynamicUser=yes
ExecStart=/usr/bin/python3 /usr/local/lib/backend-web.py $name $address
Restart=always

[Install]
WantedBy=multi-user.target
UNIT
done
sudo systemctl daemon-reload
sudo systemctl enable --quiet backend-web1 backend-web2
sudo systemctl restart backend-web1 backend-web2
ensure_nginx
restart_nginx
# Fail the start when a web server does not answer as the module pages show.
for attempt in $(seq 1 30); do
  if curl -fsS http://10.20.1.11:8080/ 2>/dev/null | grep -q '^Served by web1' &&
    curl -fsS http://10.20.1.12:8080/ 2>/dev/null | grep -q '^Served by web2'; then
    exit 0
  fi
  sleep 1
done
printf 'The example web servers did not start\n' >&2
exit 1
