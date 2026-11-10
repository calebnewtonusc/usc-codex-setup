#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
# Stop hook. Sends a reply back when it claims a verified state the evidence doesn't back.
# done-needs-proof.sh accepts any command after the last edit, on purpose. This one is
# stricter about the strongest claims, and it never calls a model:
#
#   1. "Safe to close" or "good to close" asks git. Uncommitted or unpushed work in this
#      project means it isn't.
#   2. "Verified", "all tests pass", "it works now" need a check that PASSED after the last
#      write this turn. A failing test doesn't count, and neither does reading the file back
#      or echoing the words, since none of those show the thing working.
#
# Saying it failed or wasn't checked always passes: honest bad news is the point.
# Once per reply, never on the retry.
command -v python3 >/dev/null 2>&1 || exit 0
read -r -d '' CODE <<'PY'
import os, re, subprocess, sys
sys.path.insert(0, os.environ["HOOK_DIR"])
import hooklib

data = hooklib.payload()
msg = data.get("last_assistant_message")
if data.get("stop_hook_active") or not isinstance(msg, str) or not msg:
    sys.exit(0)
low = msg.lower()
NOT_SAFE = r"(not safe to close|isn'?t safe to close|not good to close|can'?t close|cannot close|not ok to close)"
if not re.search(NOT_SAFE, low) and re.search(r"(safe to close|good to close|fine to close|ok to close|okay to close|can close (this|the) (tab|session)|we'?re good to close)", low):
    cwd = data.get("cwd") if isinstance(data.get("cwd"), str) and data.get("cwd") else os.getcwd()
    try:
        status = subprocess.run(["git", "-C", cwd, "status", "--porcelain", "--branch"], capture_output=True, text=True, timeout=3)
    except (OSError, subprocess.TimeoutExpired):
        status = None
    if status is not None and status.returncode == 0:
        lines = status.stdout.splitlines()
        dirty = [l for l in lines[1:] if not l.startswith("??")]
        ahead = "[ahead" in (lines[0] if lines else "")
        if dirty or ahead:
            hooklib.block("This reply says it's safe to close, and git says otherwise: %d uncommitted file(s)%s in this project. "
                          "He has already read it, so don't rewrite it. Commit and push if it's finished, or add one line saying what's still unsaved." % (
                              len(dirty), ", and commits not pushed" if ahead else ""))

if not re.search(r"(that'?s fixed|it'?s fixed now|it works now|now works|confirmed working|i verified|verified (that|it)|all tests pass|tests (are )?(all )?(green|passing)|everything passes|no longer (broken|fails))", low):
    sys.exit(0)
if re.search(r"\b(not (yet )?(verified|tested|run|checked)|couldn'?t (run|verify|test)|didn'?t (run|verify|test))\b", low):
    sys.exit(0)
READ_ONLY = re.compile(r"^\s*(cd [^;&|]+(&&|;)\s*)?(cat|head|tail|less|ls|grep|rg|sed -n|wc|git (status|log|diff|show)|echo|printf|true|:)(\s|$)")
last_write, passed = -1, []
for i, tool in enumerate(hooklib.turn(data.get("transcript_path"))["tools"]):
    command = hooklib.command_of(tool)
    if tool["name"] in hooklib.WRITE_TOOLS:
        last_write = i
    elif command.strip() and not tool["error"] and not READ_ONLY.search(command):
        passed.append(i)
if last_write < 0 or any(i > last_write for i in passed):
    sys.exit(0)
hooklib.block("This reply says something is fixed, verified or passing, and no check passed after the last file was written. "
              "Describing what an edit should do is a prediction. He has already read it, so don't rewrite it: run the thing (the build, the test, a look at the page) "
              "and add one short line with what it showed, or one line taking the claim back.")
PY
HOOK_DIR="$(cd "$(dirname "$0")" && pwd)" exec python3 -I -c "$CODE"
