#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
# UserPromptSubmit hook. Two things before real work: a strategy opinion gets tested
# instead of obeyed, and the work names what would prove it wrong.
#
# Why the first: AI is a yes man by default. It will reorganize a whole project on one
# passing line. A take is a hypothesis, whoever said it. A fact about the user's own life
# isn't a take, and they're right about those.
#
# Why the second: a checklist makes the look of thinking cheaper, not rarer. So this asks
# for the one answer that can't be faked by sounding friendly, a result that would show
# the approach was wrong. A hook can see that it was written, never that it was believed.
#
# Why no word list: an earlier version sorted messages by keyword and called a sweep of
# some files "debug" because it said "wrong" somewhere. The model reading the message
# judges it instead. Context only, never blocks. To turn it off, run `kit off method-guard.sh`.
command -v python3 >/dev/null 2>&1 || exit 0
read -r -d '' CODE <<'PY'
import os, sys
sys.path.insert(0, os.environ["HOOK_DIR"])
import hooklib

data = hooklib.payload()
prompt = data.get("prompt")
if not isinstance(prompt, str):
    sys.exit(0)
prompt = hooklib.clean_prompt(prompt)
# Under 12 characters is "ok go" or "yes". Guessed, never measured.
if len(prompt) < 12 or prompt.startswith(("/", "<")) or prompt.startswith(hooklib.MACHINE):
    sys.exit(0)
hooklib.note("UserPromptSubmit",
             "If this message carries a take in any wording (a strategy, design, pricing or priority "
             "opinion, the user's or anyone's), it's a hypothesis: open with your own read and what would "
             "settle it. Their creative calls stay theirs, so give the read and then do what they decide. A "
             "fact about their own life or work isn't a take, they're right on those. Before real work, pick "
             "the process that fits (debug, experiment, research, creative, decision, build), read "
             "`method <name>`, and say in one sentence what result would prove this the wrong approach.")
PY
HOOK_DIR="$(cd "$(dirname "$0")" && pwd)" exec python3 -I -c "$CODE"
