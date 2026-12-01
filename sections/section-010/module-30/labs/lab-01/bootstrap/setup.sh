#!/usr/bin/env bash
# Runs inside the lab VM from /opt/astrona-lab, as the astrona user.
# Builds the starting state of the lab.
set -euo pipefail
lab="ats-159-lab-010-03-01"
if [[ "$(cat /etc/astrona-lab 2>/dev/null)" != "$lab" ]]; then
  printf 'Refusing to run outside the lab VM %s\n' "$lab" >&2
  exit 1
fi
lab_directory="$(cd "$(dirname "$0")/.." && pwd)"
source "$lab_directory/bootstrap/helpers.sh"
workspace=/home/student/fix-159-010-03-01
# Each VM builds its own part of the lab. vm/install-<vm>.sh writes the VM's
# name to /etc/astrona-lab-vm.
vm="$(cat /etc/astrona-lab-vm)"
case "$vm" in
  beacon)
    # The service address 10.30.2.20 on the dummy interface svc0, now and
    # after a reboot. Packets for it arrive on the lab interface, so scout
    # needs a route to 10.30.2.0/24 through 10.30.1.20.
    printf '[NetDev]\nName=svc0\nKind=dummy\n' | root_file /etc/systemd/network/10-svc0.netdev
    printf '[Match]\nName=svc0\n\n[Network]\nAddress=10.30.2.20/24\n' | root_file /etc/systemd/network/10-svc0.network
    sudo ip link add svc0 type dummy 2>/dev/null || true
    sudo ip address replace 10.30.2.20/24 dev svc0
    sudo ip link set svc0 up
    # The web page holds a token that differs in every attempt; the grader
    # reads it from this file over SSH.
    ensure_nginx
    serve_page beacon 80 "Beacon online $(od -An -N4 -tx1 /dev/urandom | tr -d ' \n')"
    restart_nginx
    # Fault 3: a firewall table that drops TCP port 80. Port 22 stays open.
    sudo nft delete table inet guard 2>/dev/null || true
    sudo nft add table inet guard
    sudo nft add chain inet guard input '{ type filter hook input priority filter; policy accept; }'
    sudo nft add rule inet guard input tcp dport 80 drop
    ;;
  scout)
    new_workspace "$workspace"
    # Fault 1: the route to 10.30.2.0/24 points to 10.30.1.99, where no
    # machine answers.
    sudo ip route replace 10.30.2.0/24 via 10.30.1.99
    # Fault 2: the name beacon.orbit.lab gives a wrong address.
    sudo sed -i '/beacon\.orbit\.lab/d' /etc/hosts
    printf '10.30.2.99      beacon.orbit.lab\n' | sudo tee -a /etc/hosts >/dev/null
    ;;
  *)
    printf 'Unknown lab VM %s\n' "$vm" >&2
    exit 1
    ;;
esac
