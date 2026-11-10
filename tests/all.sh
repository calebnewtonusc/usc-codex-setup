#!/bin/bash
# Runs every test in tests/ and fails if any does.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
fail=0
for t in *.sh; do
  [ "$t" = all.sh ] && continue
  echo "$t"; bash "$t" || fail=1
done
exit "$fail"
