#!/bin/bash
# Record how a restic job ended, for node_exporter's textfile collector.
#
#   record-result.sh <task> <directory>
#
# Run by ExecStopPost=, which systemd runs whether the job worked or not, with
# the outcome in SERVICE_RESULT. A failure in ExecStartPost= counts too. The
# units ignore this script's own failures ("-"): it must never fail a backup.
set -euo pipefail

task=$1
dir=$2
file=$dir/restic_$task.prom
now=$(date +%s)

if [ "${SERVICE_RESULT:-unknown}" = success ]; then
  ok=1
  last_success=$now
else
  ok=0
  # Keep the last success from the previous file, if there was one.
  last_success=$(sed -n 's/^k0s_restic_last_success_timestamp_seconds{.*} \([0-9]\{1,\}\)$/\1/p' \
    "$file" 2>/dev/null || true)
fi

# Write aside and rename, so a scrape never reads half a file. The collector
# ignores names that don't end in .prom.
tmp=$(mktemp "$dir/.restic_$task.XXXXXX")
trap 'rm -f "$tmp"' EXIT
{
  echo '# HELP k0s_restic_last_run_timestamp_seconds When the job last ended.'
  echo '# TYPE k0s_restic_last_run_timestamp_seconds gauge'
  echo "k0s_restic_last_run_timestamp_seconds{task=\"$task\"} $now"
  echo '# HELP k0s_restic_last_run_success Whether the last run worked (1) or not (0).'
  echo '# TYPE k0s_restic_last_run_success gauge'
  echo "k0s_restic_last_run_success{task=\"$task\"} $ok"
  if [ -n "$last_success" ]; then
    echo '# HELP k0s_restic_last_success_timestamp_seconds When the job last ended well.'
    echo '# TYPE k0s_restic_last_success_timestamp_seconds gauge'
    echo "k0s_restic_last_success_timestamp_seconds{task=\"$task\"} $last_success"
  fi
} > "$tmp"
chmod 0644 "$tmp"
mv -f "$tmp" "$file"
