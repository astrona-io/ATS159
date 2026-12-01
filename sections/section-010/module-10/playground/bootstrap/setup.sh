#!/usr/bin/env bash
# Runs inside the playground VM as the astrona user (HTTP Basics). astrona copies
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
# The example web server: nginx 1.24.0 on 127.0.0.1:8080 only, with a status
# page, a log page, a redirect from /logbook to /logs/ and a JSON answer.
ensure_nginx
printf 'Bridge status: all systems normal\n' | root_file /var/www/bridge/index.html
printf 'Logbook: no entries today\n' | root_file /var/www/bridge/logs/index.html
root_file /etc/nginx/sites-enabled/bridge <<'SITE'
server {
    listen 127.0.0.1:8080;
    root /var/www/bridge;
    index index.html;
    location = /logbook {
        return 301 /logs/;
    }
    location = /api/health {
        default_type application/json;
        return 200 "{\"status\":\"ok\"}\n";
    }
}
SITE
restart_nginx
# Fail the start when the pages do not answer as the module pages show.
for attempt in $(seq 1 30); do
  if [[ "$(curl -fsS http://127.0.0.1:8080/ 2>/dev/null)" == "Bridge status: all systems normal" ]]; then
    exit 0
  fi
  sleep 1
done
printf 'nginx did not start\n' >&2
exit 1
