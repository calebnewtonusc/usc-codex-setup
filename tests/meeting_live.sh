#!/bin/bash
# The live call on a bare Mac's python: what was heard stays data, a private call
# goes nowhere, and every command answers with nothing recording.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
H="$(mktemp -d)"; trap 'rm -rf "$H"' EXIT
PY=/usr/bin/python3; [ -x "$PY" ] || PY=python3
"$PY" "$ROOT/tests/test_meeting_live.py" >"$H/out" 2>&1 || { grep -v '^ok' "$H/out"; echo "  FAIL live call tests"; exit 1; }
HOME="$H" "$PY" "$ROOT/bin/meeting-live" status >/dev/null; [ $? -eq 3 ] || { echo "  FAIL status with no call should exit 3"; exit 1; }
HOME="$H" "$PY" "$ROOT/bin/room-capture" status >/dev/null 2>&1 || { echo "  FAIL room-capture status"; exit 1; }
echo "  ok   the live call runs on the Mac's own python"
