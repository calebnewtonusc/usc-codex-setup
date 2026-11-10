#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
# PreToolUse hook on Write and Edit. A big plan's Status only becomes COMMITTED when a
# person's own last message commits to it, and then this writes plan-check's receipt.
#
# Why it exists: an agent marking its own plan "committed" makes the commit mean nothing.
# Only files shaped like a big plan count (they have "## Riskiest assumptions"), so a doc
# that happens to say COMMITTED is left alone.
#
# It reads their words with a short list, so it refuses plenty of real yeses ("ship it",
# "looks good") and asks them to say it plainly. That's on purpose: one more ask costs a
# sentence, and a wrong commit costs weeks.
#
# It stops an honest mistake, not a forger. A shell command can write the word (plan-check
# then fails it for having no receipt), and a hand-written receipt would pass both.
# To turn it off, run `kit off plan-commit-guard.sh`.
command -v python3 >/dev/null 2>&1 || exit 0
read -r -d '' CODE <<'PY'
import json, os, re, subprocess, sys, time
sys.path.insert(0, os.environ["HOOK_DIR"])
import hooklib, plan_core

data = hooklib.payload()
tool = data.get("tool_input")
if not isinstance(tool, dict):
    sys.exit(0)
path = tool.get("file_path")
new = tool["content"] if "content" in tool else tool.get("new_string")
if not isinstance(path, str) or not path or not isinstance(new, str):
    sys.exit(0)
COMMIT = re.compile(r"(?m)^\s*COMMITTED\b")
SIGN = re.compile(r"(?i)\bcommitted by\b")
if not COMMIT.search(new) and not SIGN.search(new):
    sys.exit(0)
try:
    with open(path, errors="replace") as fh:
        before = fh.read()
except OSError:
    before = ""
old = tool.get("old_string")
after = new if "content" in tool else before.replace(old if isinstance(old, str) else "", new, 1)
if "## Riskiest assumptions" not in after:
    sys.exit(0)
status = plan_core.section(after, "status")
if not COMMIT.search(status) or status == plan_core.section(before, "status"):
    sys.exit(0)  # the word is elsewhere, or this write doesn't change who committed


def refuse(why):
    hooklib.deny(f"plan-commit-guard: refusing to mark {os.path.basename(path)} COMMITTED. {why} "
                 "Show the user the chosen shape, its bets and the one-way doors, and let them say "
                 "\"I commit to this plan\".")


if data.get("agent_id") or os.environ.get("CLAUDE_CODE_SESSION_ATTENDED") == "0":
    refuse("A subagent or an unattended session can't commit for a person.")
said = hooklib.turn(data.get("transcript_path"))["prompt"]
if not said:
    refuse("No message from a person was found.")
# Has to open a sentence and not be a question, so "before I commit to this plan" and
# "should I commit to this plan?" don't count. "Commit", "commit this" and "commit to the
# repo" are about git, so they have to name the plan or say "I commit" outright.
YES = re.compile(r"^(?:(?:yes|yep|yeah|ok|okay|alright|sure|great)[,!. ]+)*(?:"
                 r"(?:i'?m |i am |we'?re |we are |i |we |let'?s )?commit(?:ting)? to "
                 r"(?:(?:this|that|the|our|my) plan\b|it\b|this[.! ]*$)"
                 r"|(?:i|we) commit[.! ]*$)", re.I)
sentences = [s.strip() for s in re.findall(r"[^.!?\n]+[.!?]*", said.replace("’", "'"))]
if not any(YES.match(s) and not s.endswith("?") for s in sentences):
    refuse(f"Their last message doesn't commit to it: {said[:80]!r}.")
try:
    who = subprocess.run(["git", "-C", os.path.dirname(os.path.abspath(path)), "config", "user.name"],
                         capture_output=True, text=True, timeout=3).stdout.strip() or "unknown"
except (OSError, subprocess.SubprocessError):
    who = "unknown"
core = plan_core.core_hash(after)
try:
    with open(plan_core.receipt_path(path)) as fh:
        receipt = json.load(fh)
    if not isinstance(receipt, dict):
        receipt = {}
except (OSError, ValueError):
    receipt = {}
# A changed core starts the signatures over: everyone agreed to something else.
signers = receipt.get("signers", []) if receipt.get("core") == core else []
signers = [s for s in signers if isinstance(s, dict) and s.get("who") != who]
signers.append({"who": who, "said": said[:500], "at": time.time()})
# If this fails, plan-check says the receipt is missing, which is the honest outcome.
hooklib.safe_write(plan_core.receipt_path(path), json.dumps({"core": core, "signers": signers}, indent=1))
sys.exit(0)
PY
HOOK_DIR="$(cd "$(dirname "$0")" && pwd)" exec python3 -I -c "$CODE"
