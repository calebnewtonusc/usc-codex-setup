#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
# PreToolUse on Bash. Refuses a commit, tag, PR, issue or release whose text credits an AI:
# a Co-Authored-By trailer naming a model, or "Generated with Claude Code".
#
# Why it exists: rules/git.md says the work goes out under the user's name, and Claude Code's
# own default asks for that trailer, so the rule alone loses whenever the two meet. A human
# co-author is fine.
INPUT="$(cat)"
case "$INPUT" in *commit*|*" tag"*|*notes*|*gh\ *) ;; *) exit 0 ;; esac
command -v python3 >/dev/null 2>&1 || exit 0
read -r -d '' CODE <<'PY'
import os, re, sys
sys.path.insert(0, os.environ["HOOK_DIR"])
import hooklib, shellwords as sw

data = hooklib.payload()
cmd = sw.command_of(data)
if not cmd:
    sys.exit(0)
ATTR = re.compile(r"co-authored-by:[^<]*<[^>]*(anthropic\.com|openai\.com|cursor\.(com|sh)|copilot)[^>]*>"
                  r"|co-authored-by:\s*(claude|chatgpt|gpt|codex|gemini|copilot)([ -](opus|sonnet|haiku|code|pro|flash|[0-9][0-9.]*))+\s*<"
                  r"|generated with \[?claude", re.I)
cwd = data.get("cwd") if isinstance(data.get("cwd"), str) else ""
writes = False
files = []
for w, seg in sw.simple_commands(cmd):
    head = os.path.basename(w[0])
    call = sw.git_call(w, None)
    if call and call[0] in ("commit", "tag", "notes"):
        writes = True
        a = call[1]
        files += [a[i + 1] for i, x in enumerate(a[:-1]) if x in ("-F", "--file")]
        files += [x.split("=", 1)[1] for x in a if x.startswith("--file=")]
    if head == "gh" and w[1:2] and w[1] in ("pr", "issue", "release"):
        writes = True
        a = w[2:]
        files += [a[i + 1] for i, x in enumerate(a[:-1]) if x == "--body-file"]
        files += [x.split("=", 1)[1] for x in a if x.startswith("--body-file=")]
if not writes:
    sys.exit(0)
text = cmd
for f in files:
    try:
        with open(os.path.join(cwd, sw.expand(f)), errors="replace") as fh:
            text += "\n" + fh.read(200000)
    except OSError:
        pass
if ATTR.search(text):
    hooklib.deny("attribution-guard: this message credits an AI (a Co-Authored-By trailer naming a model, or Generated with Claude Code). "
                 "This goes out under the user's name, so drop that line and run it again.")
PY
HOOK_DIR="$(cd "$(dirname "$0")" && pwd)" exec python3 -I -c "$CODE" <<<"$INPUT"
