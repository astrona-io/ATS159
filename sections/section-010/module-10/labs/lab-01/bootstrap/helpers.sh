# Helper functions for the setup and solution scripts of a networking lab.
# The scripts run inside the lab VM as the VM administrator user (astrona),
# which has passwordless sudo. The learner logs in as student, so every file
# in the workspace is written as student.

student_home=/home/student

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

# Create an empty workspace folder that student owns: new_workspace <path>
new_workspace() {
  sudo rm -rf "$1"
  as_student mkdir -p "$1"
}

# Run a command on another VM of the lab as student (the grading VM has an
# SSH key for the other VMs): on_vm <vm> <shell command>
on_vm() {
  local vm="$1"
  shift
  as_student ssh -o BatchMode=yes -o ConnectTimeout=5 "$vm" "$@"
}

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

# A small web page served by nginx on one port: serve_page <name> <listen> <text>
# writes /var/www/<name>/index.html and the site /etc/nginx/sites-enabled/<name>.
serve_page() {
  local name="$1" listen="$2" text="$3"
  printf '%s\n' "$text" | root_file "/var/www/$name/index.html"
  root_file "/etc/nginx/sites-enabled/$name" <<SITE
server {
    listen $listen;
    root /var/www/$name;
    index index.html;
}
SITE
}

# Reload or start nginx after a configuration change: restart_nginx
restart_nginx() {
  sudo nginx -t -q
  sudo systemctl enable --quiet nginx
  sudo systemctl restart nginx
}

# --- The lab DNS server ---------------------------------------------------
# CoreDNS is a DNS server in one binary. The pinned release is checked
# against its published SHA-256 before use. It answers only on the lab
# addresses of the dummy interface lab-dns (10.53.0.0/24), never on the
# network, and reads its zone files from /etc/coredns.
coredns_version=1.15.0
coredns_sha256_amd64=2495c5b8f3fab6d0a336c397f1227b75406d86e6ec7125744a29df9e936ab8cd
coredns_sha256_arm64=73a5bf107c9791d57741ccd59ad138ab00bcd5bb3f62e2e28c999f5c047334a4

install_coredns() {
  local arch checksum
  if [[ "$(coredns -version 2>/dev/null | head -n 1)" != "CoreDNS-$coredns_version" ]]; then
    case "$(dpkg --print-architecture)" in
      amd64) arch=amd64 checksum="$coredns_sha256_amd64" ;;
      arm64) arch=arm64 checksum="$coredns_sha256_arm64" ;;
      *) printf 'Unsupported architecture for CoreDNS\n' >&2; return 1 ;;
    esac
    curl -fsSL --retry 5 -o /tmp/coredns.tgz \
      "https://github.com/coredns/coredns/releases/download/v$coredns_version/coredns_${coredns_version}_linux_$arch.tgz"
    echo "$checksum  /tmp/coredns.tgz" | sha256sum -c --quiet -
    sudo tar -xzf /tmp/coredns.tgz -C /usr/local/bin coredns
    rm -f /tmp/coredns.tgz
  fi
  getent passwd coredns >/dev/null ||
    sudo useradd --system --no-create-home --shell /usr/sbin/nologin coredns
  sudo mkdir -p /etc/coredns
}

# Give the dummy interface lab-dns the addresses the lab DNS servers listen
# on, now and after a reboot: dns_addresses <address/prefix>...
dns_addresses() {
  local address
  {
    printf '[NetDev]\nName=lab-dns\nKind=dummy\n'
  } | root_file /etc/systemd/network/10-lab-dns.netdev
  {
    printf '[Match]\nName=lab-dns\n\n[Network]\n'
    for address in "$@"; do
      printf 'Address=%s\n' "$address"
    done
  } | root_file /etc/systemd/network/10-lab-dns.network
  sudo ip link add lab-dns type dummy 2>/dev/null || true
  for address in "$@"; do
    sudo ip address replace "$address" dev lab-dns
  done
  sudo ip link set lab-dns up
}

# Start CoreDNS with /etc/coredns/Corefile as the systemd service coredns.
start_coredns() {
  root_file /etc/systemd/system/coredns.service <<'UNIT'
[Unit]
Description=CoreDNS, the lab DNS server
After=network-online.target

[Service]
User=coredns
AmbientCapabilities=CAP_NET_BIND_SERVICE
ExecStart=/usr/local/bin/coredns -conf /etc/coredns/Corefile
Restart=always

[Install]
WantedBy=multi-user.target
UNIT
  sudo systemctl daemon-reload
  sudo systemctl enable --quiet coredns
  sudo systemctl restart coredns
  local attempt
  for attempt in $(seq 1 30); do
    if dig +time=1 +tries=1 @"${1:-10.53.0.1}" . SOA >/dev/null 2>&1; then
      return 0
    fi
    sleep 1
  done
  printf 'The lab DNS server did not start\n' >&2
  return 1
}

# --- Several VMs ------------------------------------------------------------
# Wait until another lab VM answers over SSH: wait_for_vm <vm>
wait_for_vm() {
  local attempt
  for attempt in $(seq 1 60); do
    if on_vm "$1" true >/dev/null 2>&1; then
      return 0
    fi
    sleep 2
  done
  printf 'Timed out waiting for the lab VM %s\n' "$1" >&2
  return 1
}
