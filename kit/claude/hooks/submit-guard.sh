#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
# PreToolUse on Bash and browser tools. Refuses turning in coursework (Brightspace, Canvas,
# Gradescope, Blackboard) unless the user's own message this turn says to submit it.
#
# Why it exists: turning in graded work can't be taken back and it's their name on it. An
# agent trying to be helpful will move to submit a finished draft without being told.
# Reading grades, due dates and files is never refused, only submitting.
#
# It reads what a tool call says, so a click at bare screen coordinates shows it nothing.
# Their word is the only way through. There is no file to touch, since an agent could touch it.
INPUT="$(cat)"
shopt -s nocasematch
case "$INPUT" in *brightspace*|*d2l*|*instructure*|*canvas*|*gradescope*|*blackboard*) ;; *) exit 0 ;; esac
shopt -u nocasematch
command -v python3 >/dev/null 2>&1 || exit 0
read -r -d '' CODE <<'PY'
import json, os, re, sys
sys.path.insert(0, os.environ["HOOK_DIR"])
import hooklib, shellwords as sw

data = hooklib.payload()
tool = data.get("tool_name")
tool_input = data.get("tool_input")
if not isinstance(tool, str) or not isinstance(tool_input, dict):
    sys.exit(0)
LMS = re.compile(r"brightspace|d2l|instructure|canvas\.|gradescope|blackboard", re.I)
SUBMIT = re.compile(r"folder_submit_files|dropbox_submit|submitassignment|add a file|\"submit\"|\bupload|\bturn in\b", re.I)
hit = False
if tool == "Bash":
    cmd = sw.command_of(data)
    for w, seg in sw.simple_commands(cmd):
        head = os.path.basename(w[0]).lower()
        # The school tools the kit installs have their own submit commands.
        if head in ("brightspace", "usc", "hall") and {"submit", "post"} & set(a.lower() for a in w[1:]):
            hit = True
        # Plain text about Brightspace isn't a submission. An HTTP call with a body is.
        if head in ("curl", "wget", "http") and LMS.search(seg) and re.search(
                r"-X\s*POST|--request\s+POST|--form|--data|\s-d\s|\s-F\s|\s-T\s|--upload-file", seg):
            hit = True
    if "requests.post" in cmd and LMS.search(cmd):
        hit = True
elif tool.startswith("mcp__"):
    blob = json.dumps(tool_input)
    if LMS.search(blob) and SUBMIT.search(blob):
        hit = True
    if "upload_file" in tool and LMS.search(blob):
        hit = True
if not hit:
    sys.exit(0)
if sw.asked(data, r"\b(submit|turn (it |this |that )?in|hand (it |this |that )?in)\b"):
    sys.exit(0)
hooklib.deny("submit-guard: this turns in coursework, and the user hasn't said to. It can't be taken back and it's their name on it. "
             "Don't retry or route around this. Tell them it's ready, and it goes through once they say submit.")
PY
HOOK_DIR="$(cd "$(dirname "$0")" && pwd)" exec python3 -I -c "$CODE" <<<"$INPUT"
