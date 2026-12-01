#!/usr/bin/env bash
# Checks that the example state is in place. Grades nothing.
set -euo pipefail
ip route get 10.30.2.20 | grep -q 'via 10.30.1.1 dev lab0'
curl -fsS --max-time 5 http://beacon.orbit.lab/ | grep -qx 'Beacon online'
command -v traceroute >/dev/null
