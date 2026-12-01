#!/usr/bin/env bash
# Runs inside the playground VM as the astrona user (Troubleshooting Toolkit). astrona copies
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

# --- The playground -------------------------------------------------------
# A small routed network inside this one VM, built with network namespaces
# (separate network stacks of the Linux kernel). The VM itself is the client
# scout. The namespace gw is a router between 10.30.1.0/24 and 10.30.2.0/24,
# and the namespace beacon is a web server on 10.30.2.20 port 80.
#
#   scout (lab0 10.30.1.10) -- (gw0 10.30.1.1) gw (gw1 10.30.2.1) -- (svc0 10.30.2.20) beacon
#
# The systemd service lab-network builds it at every boot, and beacon-web
# serves "Beacon online" from beacon with Python 3.12 from the image.
ensure_commands traceroute
root_file /usr/local/sbin/lab-network <<'SCRIPT'
#!/usr/bin/env bash
# Builds the playground network: scout (this VM), the router gw and the web
# server beacon. Safe to run again: it removes the old network first.
set -euo pipefail
ip netns del gw 2>/dev/null || true
ip netns del beacon 2>/dev/null || true
ip link del lab0 2>/dev/null || true
ip netns add gw
ip netns add beacon
ip link add lab0 type veth peer name gw0 netns gw
ip link add svc0 netns beacon type veth peer name gw1 netns gw
ip address add 10.30.1.10/24 dev lab0
ip link set lab0 up
ip route replace 10.30.2.0/24 via 10.30.1.1
ip netns exec gw ip link set lo up
ip netns exec gw ip address add 10.30.1.1/24 dev gw0
ip netns exec gw ip address add 10.30.2.1/24 dev gw1
ip netns exec gw ip link set gw0 up
ip netns exec gw ip link set gw1 up
ip netns exec gw sysctl -qw net.ipv4.ip_forward=1
ip netns exec beacon ip link set lo up
ip netns exec beacon ip address add 10.30.2.20/24 dev svc0
ip netns exec beacon ip link set svc0 up
ip netns exec beacon ip route add default via 10.30.2.1
SCRIPT
sudo chmod 0755 /usr/local/sbin/lab-network
printf 'Beacon online\n' | root_file /srv/beacon/index.html
root_file /etc/systemd/system/lab-network.service <<'UNIT'
[Unit]
Description=The playground network: scout, the router gw and the web server beacon
After=network.target

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/usr/local/sbin/lab-network

[Install]
WantedBy=multi-user.target
UNIT
root_file /etc/systemd/system/beacon-web.service <<'UNIT'
[Unit]
Description=beacon, the example web server of the playground on 10.30.2.20:80
Requires=lab-network.service
After=lab-network.service

[Service]
ExecStart=/usr/sbin/ip netns exec beacon /usr/bin/python3 -m http.server 80 --bind 10.30.2.20 --directory /srv/beacon
Restart=always

[Install]
WantedBy=multi-user.target
UNIT
# The name beacon.orbit.lab, for the pages on name lookups.
sudo sed -i '/beacon\.orbit\.lab/d' /etc/hosts
printf '10.30.2.20      beacon.orbit.lab\n' | sudo tee -a /etc/hosts >/dev/null
sudo systemctl daemon-reload
sudo systemctl enable --quiet lab-network beacon-web
sudo systemctl restart lab-network
sudo systemctl restart beacon-web
# Fail the start when beacon does not answer as the module pages show.
for attempt in $(seq 1 30); do
  if curl -fsS --max-time 2 http://10.30.2.20/ 2>/dev/null | grep -qx 'Beacon online'; then
    exit 0
  fi
  sleep 1
done
printf 'The web server beacon did not start\n' >&2
exit 1
