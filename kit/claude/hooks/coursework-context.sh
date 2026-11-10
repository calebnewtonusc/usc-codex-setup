#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
# SessionStart. Puts the next school deadlines in front of Claude before the first question.
# Silent when the `coursework` command isn't installed or nothing is due, because an empty
# line every session is wasted reading. A slow ledger gets 4 seconds, then it's skipped.
command -v coursework >/dev/null 2>&1 || exit 0
command -v python3 >/dev/null 2>&1 || exit 0
read -r -d '' CODE <<'PY'
import json, os, subprocess, sys
sys.path.insert(0, os.environ["HOOK_DIR"])
import hooklib

hooklib.payload()
try:
    out = subprocess.run(["coursework", "due", "--days", "10", "--json"], capture_output=True, text=True, timeout=4).stdout
    data = json.loads(out)
except (OSError, ValueError, subprocess.TimeoutExpired):
    sys.exit(0)
if not isinstance(data, dict):
    sys.exit(0)
bits = []


def rows(key, limit):
    value = data.get(key)
    return [d for d in value if isinstance(d, dict)][:limit] if isinstance(value, list) else []


for d in rows("overdue", 3):
    bits.append("OVERDUE: %s %s (was due %s)" % (d.get("course", ""), d.get("name", ""), d.get("date", "")))
for d in rows("upcoming", 5):
    bits.append("%s %s due %s" % (d.get("course", ""), d.get("name", ""), d.get("date", "")))
if bits:
    hooklib.note("SessionStart", "School deadlines from the coursework ledger: " + "; ".join(bits) +
                 ". Run `coursework due` rather than guessing, and never state a date you didn't read.")
PY
HOOK_DIR="$(cd "$(dirname "$0")" && pwd)" exec python3 -I -c "$CODE"
