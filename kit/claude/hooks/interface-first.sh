#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
# PreToolUse on Write. A whole UI page waits until the interface skill has been loaded
# this session. Every other check judges the parts, and none asks what the page should
# be. A study app skipped that question and shipped as tabs over a grid of cards.
#
# Writes under 150 lines and all edits pass, so a one-line fix never meets this. It
# refuses once per session, so Claude can never get stuck behind it.
command -v python3 >/dev/null 2>&1 || exit 0
read -r -d '' CODE <<'PY'
import os, re, sys
sys.path.insert(0, os.environ["HOOK_DIR"])
import hooklib

data = hooklib.payload()
ti = data.get("tool_input")
if data.get("tool_name") != "Write" or not isinstance(ti, dict):
    sys.exit(0)
path, content = ti.get("file_path"), ti.get("content")
if not isinstance(path, str) or not isinstance(content, str):
    sys.exit(0)
if not path.lower().endswith((".html", ".htm", ".tsx", ".jsx", ".vue", ".svelte")):
    sys.exit(0)
# 150 lines: the page behind this ran 700+, and a component stub or a fixture isn't a page.
lines = content.count("\n") + 1
if lines < 150:
    sys.exit(0)
session = re.sub(r"[^A-Za-z0-9_-]", "", str(data.get("session_id") or ""))[:80]
if not session:
    sys.exit(0)
SKILLS = r"(interface|interface-presets|design-refusals|cinematic-scroll|clone-site)"
transcript = data.get("transcript_path")
if isinstance(transcript, str) and os.path.isfile(transcript):
    try:
        with open(transcript, "rb") as fh:
            fh.seek(0, 2)
            fh.seek(max(0, fh.tell() - 3000000))
            tail = fh.read().decode("utf-8", "replace")
        if re.search(r"skills/%s\b|\"skill\": ?\"%s\"" % (SKILLS, SKILLS), tail):
            sys.exit(0)
    except OSError:
        sys.exit(0)
state = os.path.expanduser("~/.claude/state")
stamp = os.path.join(state, "interface-first-" + session)
if os.path.exists(stamp):
    sys.exit(0)
try:
    os.makedirs(state, exist_ok=True)
    open(stamp, "w").close()
except OSError:
    sys.exit(0)
hooklib.deny("Load the interface skill before writing this page (%d lines, %s). Then, before any markup, name what kind of "
             "thing it is, who reads it, and what the content is as itself (the film, the program, the contact sheet). "
             "The user keeps the creative calls, so bring them the options. This asks once."
             % (lines, os.path.basename(path)))
PY
HOOK_DIR="$(cd "$(dirname "$0")" && pwd)" exec python3 -I -c "$CODE"
