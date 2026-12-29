#!/bin/bash
# Test roles/restic/files/record-result.sh in a temporary directory. No root.
set -euo pipefail

script=$(cd "$(dirname "$0")/.." && pwd)/roles/restic/files/record-result.sh
dir=$(mktemp -d)
trap 'rm -rf "$dir"' EXIT
file=$dir/restic_backup.prom
fail() { echo "FAIL: $1" >&2; cat "$file" >&2 || true; exit 1; }
value() { sed -n "s/^k0s_restic_$1{task=\"backup\"} //p" "$file"; }

# First run ever fails: a result, but no invented success time.
SERVICE_RESULT=exit-code "$script" backup "$dir"
[ "$(value last_run_success)" = 0 ] || fail "a failed run should read 0"
[ -z "$(value last_success_timestamp_seconds)" ] || fail "no success has happened yet"

SERVICE_RESULT=success "$script" backup "$dir"
[ "$(value last_run_success)" = 1 ] || fail "a good run should read 1"
[ "$(value last_success_timestamp_seconds)" = "$(value last_run_timestamp_seconds)" ] \
  || fail "a good run should set the success time"

# A later failure, twice over, keeps the last success time.
sed -i 's/^\(k0s_restic_last_success_timestamp_seconds{.*}\) .*/\1 1000/' "$file"
SERVICE_RESULT=exit-code "$script" backup "$dir"
SERVICE_RESULT=timeout "$script" backup "$dir"
[ "$(value last_run_success)" = 0 ] || fail "a failed run should read 0"
[ "$(value last_success_timestamp_seconds)" = 1000 ] || fail "a failure lost the last success time"
[ "$(value last_run_timestamp_seconds)" -gt 1000 ] || fail "a failure should update the run time"

# Outside systemd there is no result, so it must not count as a success.
env -u SERVICE_RESULT "$script" backup "$dir"
[ "$(value last_run_success)" = 0 ] || fail "an unknown result should read 0"

[ "$(stat -c %a "$file")" = 644 ] || fail "node_exporter could not read the file"
[ "$(find "$dir" -type f | wc -l)" = 1 ] || fail "left a temporary file behind"
echo PASS
