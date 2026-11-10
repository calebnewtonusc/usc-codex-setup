#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
# Stop hook. When the user's last message corrected Claude, the turn has to save the lesson
# somewhere the next session reads, or say why there's nothing to save.
#
# Why it exists: a correction that lives only in a chat is gone when the chat ends, and
# then the person has to make the same correction again. Saved means one of these this
# turn: `brain lesson`, or a write to ~/brain, ~/.claude/rules, skills, hooks, agents or
# commands, CLAUDE.md, AGENTS.md, or a test file. Otherwise the reply has to say
# "No new lesson:" and why, which is the right answer for a one-off typo.
#
# The test for a correction is narrow on purpose (lessonlib.py). A false hit sends a reply
# back for nothing, and that's what gets a hook turned off.
#
# To turn it off, run `kit off lesson-check.sh`. It skips `claude -p`, where a program is
# reading the answer, and it lets the retry through, so it can't loop.
[ "${CLAUDE_CODE_ENTRYPOINT:-}" = "sdk-cli" ] && exit 0
command -v python3 >/dev/null 2>&1 || exit 0
read -r -d '' CODE <<'PY'
import os, sys
sys.path.insert(0, os.environ["HOOK_DIR"])
import hooklib, lessonlib

data = hooklib.payload()
if data.get("stop_hook_active"):
    sys.exit(0)
turn = hooklib.turn(data.get("transcript_path"))
if not lessonlib.is_correction(turn["prompt"]):
    sys.exit(0)
cwd = data.get("cwd") if isinstance(data.get("cwd"), str) else ""
if any(lessonlib.saves_lesson(t, cwd) for t in turn["tools"]):
    sys.exit(0)
last = data.get("last_assistant_message")
if lessonlib.said_no_lesson(turn["texts"] + ([last] if isinstance(last, str) else [])):
    sys.exit(0)
hooklib.block(
    "The user just corrected this, and nothing from this turn will reach the next session. Run "
    "`brain lesson \"<what happened>\" --rule \"<what to do next time>\"`, or add a test if a test "
    "can catch it. If it was a one-off with nothing to carry forward, say \"No new lesson:\" and "
    "why. They have already read your reply, so don't repeat it: add one line saying what you saved.")
PY
HOOK_DIR="$(cd "$(dirname "$0")" && pwd)" exec python3 -I -c "$CODE"
