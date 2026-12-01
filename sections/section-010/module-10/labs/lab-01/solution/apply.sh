#!/usr/bin/env bash
# The reference solution. Runs inside the lab VM from /opt/astrona-lab, as
# the astrona user; every command the learner types runs as student.
set -euo pipefail
lab="ats-159-lab-010-01-01"
if [[ "$(cat /etc/astrona-lab 2>/dev/null)" != "$lab" ]]; then
  printf 'Refusing to run outside the lab VM %s\n' "$lab" >&2
  exit 1
fi
lab_directory="$(cd "$(dirname "$0")/.." && pwd)"
source "$lab_directory/bootstrap/helpers.sh"
workspace=/home/student/exchange-159-010-01-01
# Read each value with curl, as the learner does, and write the answer file.
url=http://127.0.0.1:8080
status=$(as_student curl -s -o /dev/null -w '%{http_code}' "$url/dispatch")
location=$(as_student curl -s -o /dev/null -w '%{redirect_url}' "$url/old")
content_type=$(as_student curl -s -o /dev/null -w '%{content_type}' "$url/manifest")
relay_id=$(as_student curl -sI "$url/" | tr -d '\r' | awk -F': ' 'tolower($1) == "x-relay-id" {print $2}')
student_file "$workspace/exchange.txt" <<ANSWERS
status=$status
location=$location
content-type=$content_type
relay-id=$relay_id
ANSWERS
