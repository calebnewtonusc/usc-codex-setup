#!/bin/bash
# The kit inside Hall: install into scratch homes, with and without a profile, plus the name scan.
cd "$(dirname "$0")/.." || exit 1
fail=0
bash kit/tests/smoke.sh || fail=1
bash kit/tests/name-scan.sh || fail=1
exit "$fail"
