#!/usr/bin/env bash
# Checks that the example state is in place. Grades nothing.
set -euo pipefail
curl -fsS http://10.20.1.11:8080/ | grep -q '^Served by web1 (10.20.1.11)$'
curl -fsS http://10.20.1.12:8080/ | grep -q '^Served by web2 (10.20.1.12)$'
systemctl is-active --quiet nginx
