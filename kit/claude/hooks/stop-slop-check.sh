#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
# Stop hook. Reads the reply Claude just wrote and scores it with slop-check and
# prose-check: em dashes, the words people associate with machine writing, bold
# labels on every paragraph, colon reveals, recap endings.
#
# It never sends a reply back. By the time a Stop hook runs, the reply is already on
# the screen, so a refusal only puts a second copy under the first, and a reworded
# duplicate costs more than one em dash does. What it finds goes in a pending file,
# and voice-remind.sh puts that in front of Claude before the next reply is written.
#
# Code, quoted lines, double-quoted text and any word the user used themself don't count:
# if they ask what "delve" means, the answer gets to say delve. It calls no model.
command -v python3 >/dev/null 2>&1 || exit 0
read -r -d '' CODE <<'PY'
import json, os, re, shutil, subprocess, sys
sys.path.insert(0, os.environ["HOOK_DIR"])
import hooklib

data = hooklib.payload()
if data.get("stop_hook_active"):
    sys.exit(0)
tool = shutil.which("slop-check")
if not tool:
    sys.exit(0)
turn = hooklib.turn(data.get("transcript_path"))
msg = data.get("last_assistant_message")
if not isinstance(msg, str) or not msg.strip():
    msg = "\n\n".join(turn["texts"][-1:])
if not msg.strip():
    sys.exit(0)


def blank(m):
    return re.sub(r"[^\n]", " ", m.group(0))


text = re.sub(r"^(```|~~~).*?^\1[ \t]*$", blank, msg, flags=re.M | re.S)
text = re.sub(r"`[^`\n]+`", blank, text)
text = re.sub(r"^[ \t]*>.*$", blank, text, flags=re.M)
text = re.sub(r'"[^"\n]{1,300}"|“[^”\n]{1,300}”', blank, text)

# Score above this means it's worth saying. One em dash is 40, one banned word about 8,
# so a lone soft word stays quiet. Carried over from the check this replaces.
MAX = 10
prompt = turn["prompt"].lower()
found = []
try:
    out = subprocess.run([tool, "--stdin", "--chat", "--json"], input=text, capture_output=True, text=True, timeout=5)
    report = json.loads(out.stdout)[0]
    if report.get("score", 0) > MAX:
        found = [f for f in report.get("findings", [])
                 if str(f.get("text", "")).lower().strip() not in prompt or len(str(f.get("text", "")).strip()) < 3]
except (OSError, ValueError, IndexError, KeyError, TypeError, AttributeError, subprocess.SubprocessError):
    sys.exit(0)
lines = ["%s: %s" % (f.get("rule"), str(f.get("text", "")).strip()[:50]) for f in found[:6]]
prose = shutil.which("prose-check")
if prose:
    try:
        out = subprocess.run([prose, "--stdin", "--chat"], input=text, capture_output=True, text=True, timeout=5)
        for line in out.stdout.splitlines():
            m = re.match(r"\s*(?:L\d+)?\s+([a-z][a-z-]+)\s+(['\"].*)$", line)
            if m and m.group(1) not in ("em-dash", "banned-word"):
                lines.append("%s: %s" % (m.group(1), m.group(2)[:50]))
    except (OSError, subprocess.SubprocessError):
        pass
if not lines:
    sys.exit(0)
state = os.path.expanduser("~/.claude/state")
try:
    os.makedirs(state, exist_ok=True)
    with open(os.path.join(state, "voice-flags.pending"), "a") as fh:
        fh.write("\n".join(lines[:8]) + "\n")
except OSError:
    pass
PY
HOOK_DIR="$(cd "$(dirname "$0")" && pwd)" exec python3 -I -c "$CODE"
