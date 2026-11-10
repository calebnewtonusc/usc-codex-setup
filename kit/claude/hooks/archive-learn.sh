#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
# UserPromptSubmit hook. When the user is done with a session, the session saves what it
# taught before it closes, without them having to ask.
#
# Why it matches no words: people say they're done a hundred ways, and a word list misses
# most of them while tripping on "archive this email". So this asks the model that's
# already reading their message to judge what it means. Context only, never blocks.
#
# To turn it off, run `kit off archive-learn.sh`.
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
if not prompt or prompt.startswith(("/", "<")) or prompt.startswith(hooklib.MACHINE):
    sys.exit(0)
hooklib.note("UserPromptSubmit",
             "If this message means the user is finished with this session, in any wording, get it ready "
             "before you answer: each correction from this session becomes `brain lesson` or a test, "
             "what changed goes in ~/brain/NOW.md, and stray drafts get cleaned up. Then say in one "
             "line that it's ready to close. Judge the meaning: 'peace' and 'I'm closing this' are yes, "
             "'peace of mind' and 'close the tab in Chrome' are no.")
PY
HOOK_DIR="$(cd "$(dirname "$0")" && pwd)" exec python3 -I -c "$CODE"
