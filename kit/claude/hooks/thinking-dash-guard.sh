#!/bin/bash
# Stop and PostToolUse. Em dashes in Claude's thinking, which the user can read in the app.
# The reply check only sees the reply, so nothing else reads this. Thinking can't be
# rewritten once it's on screen and a refusal only adds a duplicate, so it never refuses.
#   Stop         queues the count for voice-remind.sh to raise next turn.
#   PostToolUse  says so right away, since a long turn can run an hour with no Stop.
#                One transcript read per 20 seconds per session, so a tool call every
#                few seconds never rereads a long file.
command -v python3 >/dev/null 2>&1 || exit 0
read -r -d '' CODE <<'PY'
import hashlib, json, os, re, sys, time
sys.path.insert(0, os.environ["HOOK_DIR"])
import hooklib

data = hooklib.payload()
if data.get("stop_hook_active"):
    sys.exit(0)
path = data.get("transcript_path")
if not isinstance(path, str) or not os.path.isfile(path):
    sys.exit(0)
event = data.get("hook_event_name") if data.get("hook_event_name") == "PostToolUse" else "Stop"
state = os.path.expanduser("~/.claude/state")
session = re.sub(r"[^A-Za-z0-9_-]", "", str(data.get("session_id") or "nosession"))[:80] or "nosession"
mark = os.path.join(state, "thinking-dash-" + session) if event == "PostToolUse" else ""
THROTTLE = 20
try:
    os.makedirs(state, exist_ok=True)
    if mark and os.path.exists(mark) and time.time() - os.path.getmtime(mark) < THROTTLE:
        sys.exit(0)
    last_seen = open(mark).read().strip() if mark and os.path.exists(mark) else ""
    # 2 MB is plenty of recent thinking and keeps this quick on a 100 MB transcript.
    with open(path, "rb") as fh:
        fh.seek(0, 2)
        fh.seek(max(0, fh.tell() - 2000000))
        lines = fh.read().splitlines()
except OSError:
    sys.exit(0)
turn, since, newest = [], [], last_seen
passed = not last_seen
for raw in lines:
    try:
        rec = json.loads(raw)
    except ValueError:
        continue
    if not isinstance(rec, dict):
        continue
    rid = rec.get("uuid") or hashlib.sha1(raw).hexdigest()[:16]
    if hooklib.human_text(rec):
        turn = []
    elif rec.get("type") == "assistant":
        content = (rec.get("message") or {}).get("content")
        for part in content if isinstance(content, list) else []:
            if isinstance(part, dict) and part.get("type") == "thinking":
                text = str(part.get("thinking") or "")
                turn.append(text)
                if passed:
                    since.append(text)
                newest = rid
    if last_seen and rid == last_seen:
        passed = True
if last_seen and not passed:
    since = turn
if mark:
    try:
        with open(mark, "w") as fh:
            fh.write(newest or "")
    except OSError:
        pass
hits = [t for t in (since if event == "PostToolUse" else turn) if "\u2014" in t or "\u2013" in t]
if not hits:
    sys.exit(0)
count = sum(t.count("\u2014") + t.count("\u2013") for t in hits)
if event == "PostToolUse":
    hooklib.note("PostToolUse", "%d em dash(es) in your thinking just now. The user can read thinking, so use commas and periods there too." % count)
try:
    with open(os.path.join(state, "voice-flags.pending"), "a") as fh:
        fh.write("%d em dash(es) in your thinking: use commas and periods there too.\n" % count)
except OSError:
    pass
PY
HOOK_DIR="$(cd "$(dirname "$0")" && pwd)" exec python3 -I -c "$CODE"
