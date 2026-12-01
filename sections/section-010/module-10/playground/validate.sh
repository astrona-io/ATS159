#!/usr/bin/env bash
# Checks that the example state is in place. Grades nothing.
set -euo pipefail
test "$(curl -fsS http://127.0.0.1:8080/)" = "Bridge status: all systems normal"
test "$(curl -fsSL http://127.0.0.1:8080/logbook)" = "Logbook: no entries today"
test "$(curl -fsS http://127.0.0.1:8080/api/health)" = '{"status":"ok"}'
