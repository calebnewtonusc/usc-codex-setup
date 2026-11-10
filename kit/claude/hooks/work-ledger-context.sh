#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
# SessionStart. Shows the open items in ~/brain/LOOPS.md, the kit's list of what the user said
# they'd do, so a task saved in one session comes back in the next without them asking. That
# file is already the to-do store in rules/memory.md, so there's no second list to keep.
# Items count as open above any heading with "done" in it. Quiet when there are none.
command -v python3 >/dev/null 2>&1 || exit 0
read -r -d '' CODE <<'PY'
import os, re, sys
sys.path.insert(0, os.environ["HOOK_DIR"])
import hooklib

hooklib.payload()
try:
    with open(os.path.expanduser("~/brain/LOOPS.md"), errors="replace") as fh:
        lines = fh.read(40000).splitlines()
except OSError:
    sys.exit(0)
items = []
for line in lines:
    if re.match(r"\s*#+\s.*\bdone\b", line, re.I):
        break
    m = re.match(r"\s*[-*]\s+(\[ \]\s+)?(.+)", line)
    if m and not re.match(r"\[[xX]\]", m.group(2)):
        items.append(m.group(2).strip())
if items:
    extra = " (and %d more in ~/brain/LOOPS.md)" % (len(items) - 8) if len(items) > 8 else ""
    hooklib.note("SessionStart", "Open loops the user said they'd do: " + "; ".join(i[:120] for i in items[:8]) + extra + ". Bring one up only if it bears on what they ask.")
PY
HOOK_DIR="$(cd "$(dirname "$0")" && pwd)" exec python3 -I -c "$CODE"
