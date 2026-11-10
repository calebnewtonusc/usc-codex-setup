#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
# Stop hook. A turn that pushes code saves what the work taught, in the same turn.
#
# Why it exists: the moment work ships is when the lesson is freshest and when everyone
# moves on, so the person ends up being the one who remembers to ask. It fires when this
# turn ran `git push` and the session changed files after its last lesson write. Then it
# asks once for `brain lesson`, a test or a rule, or "No new lesson:" and why.
#
# A push that failed, a dry run, or a commit message that merely mentions pushing doesn't
# count. To turn it off, run `kit off learn-on-land.sh`. It skips `claude -p`, and it lets
# the retry through, so it can't loop.
[ "${CLAUDE_CODE_ENTRYPOINT:-}" = "sdk-cli" ] && exit 0
command -v python3 >/dev/null 2>&1 || exit 0
read -r -d '' CODE <<'PY'
import os, sys
sys.path.insert(0, os.environ["HOOK_DIR"])
import hooklib, lessonlib

data = hooklib.payload()
if data.get("stop_hook_active"):
    sys.exit(0)
path = data.get("transcript_path")
turns = lessonlib.session_turns(path)
pushed = any(not t["error"] and lessonlib.runs_git_push(hooklib.command_of(t)) for t in turns[-1])
if not pushed:
    sys.exit(0)
cwd = data.get("cwd") if isinstance(data.get("cwd"), str) else ""
changed_since_lesson = False
for tool in (t for turn in turns for t in turn):
    if lessonlib.saves_lesson(tool, cwd):
        changed_since_lesson = False
    elif tool["name"] in hooklib.WRITE_TOOLS and not tool["error"]:
        changed_since_lesson = True
if not changed_since_lesson:
    sys.exit(0)
last = data.get("last_assistant_message")
texts = hooklib.turn(path)["texts"] + ([last] if isinstance(last, str) else [])
if lessonlib.said_no_lesson(texts):
    sys.exit(0)
hooklib.block(
    "This turn pushed code, and the session changed files after its last lesson. Save what the "
    "work taught while it's fresh: `brain lesson \"<what happened>\" --rule \"<what to do next "
    "time>\"`, or a test for a mechanical failure. If there's truly nothing new, say \"No new "
    "lesson:\" and why. Don't repeat your reply: add one line saying what you saved.")
PY
HOOK_DIR="$(cd "$(dirname "$0")" && pwd)" exec python3 -I -c "$CODE"
