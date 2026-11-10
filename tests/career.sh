#!/bin/bash
# Runs the pytest suites of the career tools under career/. A tool whose
# Python deps aren't installed prints skip with the missing module, so a
# skip never reads as a pass. Set CAREER_PY to a python with the deps.
set -uo pipefail
cd "$(dirname "$0")/../career" || exit 1
PY="${CAREER_PY:-python3}"
fail=0
for d in career-monitors networking-engine internship-scanner; do
  out="$(cd "$d" && "$PY" -m pytest -q 2>&1)"; rc=$?
  missing="$(printf '%s\n' "$out" | grep -o "No module named '[^']*'" | sort -u | head -1)"
  if [ "$rc" -eq 0 ]; then
    echo "  ok   $d: $(printf '%s\n' "$out" | tail -1)"
  elif [ -n "$missing" ]; then
    echo "  skip $d: $missing (pip install -r career/$d/requirements.txt)"
  else
    echo "  FAIL $d"; printf '%s\n' "$out" | tail -15 | sed 's/^/    /'; fail=1
  fi
done
exit "$fail"
