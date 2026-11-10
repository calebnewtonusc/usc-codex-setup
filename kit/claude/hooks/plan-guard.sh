#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
# PreToolUse hook on Write and Edit. Refuses a write that skips the phase the project's own
# plan is on.
#
# Why it exists: writing a plan was never the hard part. A plan opens on a measuring phase,
# nobody runs it, the building starts, and a day later everything built turns out wrong.
# A plan is prose, and prose doesn't fail. So a plan can carry a machine readable block:
#
#   <!-- PLAN-GATES
#   phase 1 Measure it
#   requires notes/measurements.md
#   allows notes/ scripts/
#   -->
#
# It walks the phases in order. The first phase whose `requires` files aren't all there is
# the active one, and a write outside its `allows` is refused. PLAN.md itself is always
# writable, since fixing a wrong phase is the way out.
#
# It only checks that the files exist, never that they're any good. No PLAN.md, or one
# without the block, means this does nothing. To turn it off, run `kit off plan-guard.sh`.
command -v python3 >/dev/null 2>&1 || exit 0
read -r -d '' CODE <<'PY'
import os, re, sys
sys.path.insert(0, os.environ["HOOK_DIR"])
import hooklib

data = hooklib.payload()
tool = data.get("tool_input")
if not isinstance(tool, dict):
    sys.exit(0)
target = tool.get("file_path") or tool.get("notebook_path")
if not isinstance(target, str) or not target:
    sys.exit(0)
if not os.path.isabs(target):
    cwd = data.get("cwd")
    if not isinstance(cwd, str):
        sys.exit(0)
    target = os.path.join(cwd, target)
# Normalized, so docs/../src/app.js can't pass as being under docs/.
target = os.path.normpath(os.path.expanduser(target))

root, text, folder = "", "", os.path.dirname(target)
# 8 levels reaches the top of any project I've seen. Guessed, never measured.
for _ in range(8):
    try:
        with open(os.path.join(folder, "PLAN.md"), encoding="utf-8", errors="replace") as fh:
            found = fh.read()
    except OSError:
        found = ""
    if re.search(r"(?m)^<!-- PLAN-GATES", found):
        root, text = folder, found
        break
    if os.path.dirname(folder) == folder:
        break
    folder = os.path.dirname(folder)
if not root:
    sys.exit(0)
rel = os.path.relpath(target, root)
if rel in ("PLAN.md", "PLAN.commit.json", "PLAN.review.json"):
    sys.exit(0)
block = re.search(r"(?ms)^<!-- PLAN-GATES(.*?)^-->", text)
if not block:
    sys.exit(0)
phases, cur = [], None
for line in block.group(1).splitlines():
    line = line.strip()
    if not line or line.startswith("#"):
        continue
    parts = line.split(None, 2)
    if parts[0] == "phase" and len(parts) >= 2:
        cur = {"n": parts[1], "name": parts[2] if len(parts) > 2 else "", "requires": [], "allows": []}
        phases.append(cur)
    elif cur is not None and parts[0] in ("requires", "allows"):
        cur[parts[0]] = line.split()[1:]
for phase in phases:
    missing = [r for r in phase["requires"] if not os.path.exists(os.path.join(root, r))]
    if not missing:
        continue
    if any(rel == a or rel.startswith(a if a.endswith("/") else a + "/") for a in phase["allows"]):
        sys.exit(0)
    hooklib.deny(
        f"plan-guard: {root}/PLAN.md is still on phase {phase['n']}, \"{phase['name']}\", and this "
        f"write is outside it.\n  writing   {rel}\n  missing   {' '.join(missing)}\n"
        f"  writable  {' '.join(phase['allows']) or '(nothing listed)'}\n"
        "Make the missing file, or edit PLAN.md if the phase itself is wrong. Don't route around it "
        "by writing somewhere else.")
sys.exit(0)
PY
HOOK_DIR="$(cd "$(dirname "$0")" && pwd)" exec python3 -I -c "$CODE"
