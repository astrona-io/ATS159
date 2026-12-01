#!/usr/bin/env bash
# Grades the lab, or one outcome: validate.sh [<outcome>]
set -euo pipefail
lab="ats-159-lab-010-03-01"
if [[ "$(cat /etc/astrona-lab 2>/dev/null)" != "$lab" ]]; then
  printf 'Refusing to run outside the lab VM %s\n' "$lab" >&2
  exit 1
fi
lab_directory="$(cd "$(dirname "$0")" && pwd)"
python3 "$lab_directory/testing/check.py" "$@"
