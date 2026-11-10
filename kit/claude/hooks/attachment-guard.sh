#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
# PreToolUse on Bash. Refuses texting a file through Messages by AppleScript from anywhere
# but ~/Pictures.
#
# Why it exists: Messages can't always read a file in Downloads or Desktop. The thread shows
# it as sent, and the other person gets something that won't open, so nobody finds out until
# they say so. Copying it to ~/Pictures first fixes that. Sending a text still needs the user's
# say-so like any message, and this hook grants nothing.
INPUT="$(cat)"
case "$INPUT" in *osascript*) ;; *) exit 0 ;; esac
command -v python3 >/dev/null 2>&1 || exit 0
read -r -d '' CODE <<'PY'
import os, re, sys
sys.path.insert(0, os.environ["HOOK_DIR"])
import hooklib, shellwords as sw

data = hooklib.payload()
cmd = sw.command_of(data)
if "osascript" not in cmd or "Messages" not in cmd:
    sys.exit(0)
paths = re.findall(r"POSIX file\s+\\?[\"']([^\"'\\]+)", cmd)
if not re.search(r"POSIX file|as alias|send\s.*\bfile\b", cmd, re.I):
    sys.exit(0)
if paths and all(re.match(r"(~|/Users/[^/]+)/Pictures/", p) for p in paths):
    sys.exit(0)
hooklib.deny("attachment-guard: Messages can show a file from here as sent while the other person can't open it. "
             "Copy it to ~/Pictures first, send it from that path, and read the thread back to check it went.")
PY
HOOK_DIR="$(cd "$(dirname "$0")" && pwd)" exec python3 -I -c "$CODE" <<<"$INPUT"
