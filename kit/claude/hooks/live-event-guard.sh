#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
# PreToolUse on Bash. Nothing ships while the user is standing in front of a room. If the
# school ledger has a presentation, exam, quiz or critique from 30 minutes ago through two
# hours on, a push or deploy is refused.
#
# Why it exists: a tool changed under someone minutes before they present is a tool they
# have never seen. Anything learned during the event goes in the next version, told to them
# in chat. Silent when the `coursework` command isn't installed. It goes through when their
# own message this turn says to push or deploy.
INPUT="$(cat)"
case "$INPUT" in *push*|*deploy*|*railway*|*vercel*|*publish*|*release*) ;; *) exit 0 ;; esac
command -v coursework >/dev/null 2>&1 || exit 0
command -v python3 >/dev/null 2>&1 || exit 0
read -r -d '' CODE <<'PY'
import json, os, subprocess, sys
from datetime import datetime, timedelta
sys.path.insert(0, os.environ["HOOK_DIR"])
import hooklib, shellwords as sw

data = hooklib.payload()
cmd = sw.command_of(data)
if not cmd:
    sys.exit(0)
ships = False
for w, seg in sw.simple_commands(cmd):
    head, a = os.path.basename(w[0]), w[1:]
    call = sw.git_call(w, None)
    if (call and call[0] == "push") or (head == "railway" and a[:1] and a[0] in ("up", "redeploy")) \
            or (head == "vercel" and (not a or a[0] == "deploy" or "--prod" in a)) \
            or (head == "gh" and a[:2] == ["release", "create"]) or (head == "npm" and a[:1] == ["publish"]) \
            or (head == "wrangler" and a[:1] and a[0] in ("deploy", "publish")):
        ships = True
if not ships:
    sys.exit(0)
try:
    out = subprocess.run(["coursework", "today", "--json"], capture_output=True, text=True, timeout=3).stdout
    due = json.loads(out).get("due", [])
except (OSError, ValueError, subprocess.TimeoutExpired, AttributeError):
    sys.exit(0)
now = datetime.now()
for item in due if isinstance(due, list) else []:
    if not isinstance(item, dict) or item.get("type") not in ("presentation", "exam", "quiz", "critique", "screening", "defense"):
        continue
    try:
        h, m = (int(x) for x in str(item.get("at")).split(":")[:2])
    except ValueError:
        continue
    start = now.replace(hour=h, minute=m, second=0, microsecond=0)
    if start - timedelta(minutes=30) <= now <= start + timedelta(minutes=120):
        if sw.asked(data, r"\b(push|deploy|ship|publish|release)\b"):
            sys.exit(0)
        hooklib.deny("live-event-guard: refusing to ship. The user has " + str(item.get("name", "a graded event"))[:70] + " at " + str(item.get("at")) + " today, "
                     "and a tool changed around that is one they have never seen. Write the fix down, tell them in chat, and ship it after. It goes through if they say to.")
PY
HOOK_DIR="$(cd "$(dirname "$0")" && pwd)" exec python3 -I -c "$CODE" <<<"$INPUT"
