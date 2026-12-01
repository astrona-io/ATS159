#!/usr/bin/env bash
# The reference solution. Runs inside the lab VM from /opt/astrona-lab, as
# the astrona user; every command the learner types runs as student.
set -euo pipefail
lab="ats-159-lab-010-03-01"
if [[ "$(cat /etc/astrona-lab 2>/dev/null)" != "$lab" ]]; then
  printf 'Refusing to run outside the lab VM %s\n' "$lab" >&2
  exit 1
fi
lab_directory="$(cd "$(dirname "$0")/.." && pwd)"
source "$lab_directory/bootstrap/helpers.sh"
workspace=/home/student/fix-159-010-03-01
# Runs on scout, the grading VM. Each fix is one command, from the bottom
# layer up.
# Fault 1: the route to 10.30.2.0/24 goes through beacon.
sudo ip route replace 10.30.2.0/24 via 10.30.1.20
# Fault 2: beacon.orbit.lab gives 10.30.2.20.
sudo sed -i 's/^[0-9.]*\([[:space:]]\+beacon\.orbit\.lab\)$/10.30.2.20\1/' /etc/hosts
# Fault 3: remove the firewall table on beacon that drops port 80.
wait_for_vm beacon
on_vm beacon 'sudo nft delete table inet guard'
