#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
# Stop hook. Sends a reply back when it calls a command silent or empty while a background
# job of this session hasn't reported back.
#
# Why it exists: an empty output file is a reading, not a result. A long job can print
# everything at the end, so four looks at a zero byte file can read like a silent death and
# turn into a confident wrong diagnosis. "The tests failed" is honest bad news and is never
# touched. Once per reply, never on the retry.
command -v python3 >/dev/null 2>&1 || exit 0
read -r -d '' CODE <<'PY'
import os, re, sys
sys.path.insert(0, os.environ["HOOK_DIR"])
import hooklib

data = hooklib.payload()
msg = data.get("last_assistant_message")
if data.get("stop_hook_active") or not isinstance(msg, str) or not msg:
    sys.exit(0)
if not re.search(r"produced (no|zero) (output|bytes)|no output at all|zero bytes|(dying|died|dies|failing|fails|failed) silently|silent (death|failure)|exited silently|printed nothing|output was empty|empty output file", msg, re.I):
    sys.exit(0)
if re.search(r"not (yet )?finished|still running|has not (finished|completed|reported)|hasn't (finished|completed|reported)|unfinished|too early", msg, re.I):
    sys.exit(0)
launched = reported = 0
for row in hooklib.rows(data.get("transcript_path")):
    content = (row.get("message") or {}).get("content")
    if row.get("type") == "user" and "<task-notification>" in hooklib.text_of(content):
        reported += 1
    if row.get("type") == "assistant" and isinstance(content, list):
        for b in content:
            if isinstance(b, dict) and b.get("type") == "tool_use" and isinstance(b.get("input"), dict) and b["input"].get("run_in_background") is True:
                launched += 1
if launched > reported:
    hooklib.block("This reply calls a command silent or empty, and %d background job(s) haven't reported back yet. An empty output file only means it hasn't finished printing. "
                  "Wait for the notification and answer from it, say plainly that the job hasn't finished, or, if the process is really gone, show that: the exit code, or that no matching process is alive." % (launched - reported))
PY
HOOK_DIR="$(cd "$(dirname "$0")" && pwd)" exec python3 -I -c "$CODE"
