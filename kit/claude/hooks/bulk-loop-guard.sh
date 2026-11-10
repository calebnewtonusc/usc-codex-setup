#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
# PreToolUse on Bash. Refuses an AppleScript or JXA script that walks a whole app collection
# (every person, message, note, event, track, file) one item at a time, reading properties
# inside the loop.
#
# Why it exists: each read in that loop is its own round trip to the app, so the cost is
# items times fields. One such loop over Contacts was still running at 5 minutes, and the
# bulk read of the same data took 3.7 seconds. A loop over a few ids already in hand can
# carry `per-item:` in a comment. A wrong one only costs time, so that word is fine.
INPUT="$(cat)"
case "$INPUT" in *osascript*) ;; *) exit 0 ;; esac
command -v python3 >/dev/null 2>&1 || exit 0
read -r -d '' CODE <<'PY'
import os, re, sys
sys.path.insert(0, os.environ["HOOK_DIR"])
import hooklib, shellwords as sw

data = hooklib.payload()
cmd = sw.command_of(data)
if "osascript" not in cmd or "per-item:" in cmd:
    sys.exit(0)
# A script run from a file is read too. It may be one this command just wrote.
src = cmd
for path in re.findall(r"osascript(?:\s+-l\s+\w+)?\s+([^\s;&|<>-][^\s;&|<>]*\.(?:js|scpt|applescript))", cmd):
    path = os.path.expanduser(path.strip("\"'"))
    try:
        if os.path.getsize(path) < 200000:
            with open(path, errors="replace") as fh:
                src += "\n" + fh.read()
    except OSError:
        pass
COLL = r"(?:people|persons|messages|notes|reminders|events|tracks|files|items|chats|contacts|mailboxes|rows|records)"
hit = None
# AppleScript: repeat with p in people / in every person
for m in re.finditer(r"repeat\s+with\s+(\w+)\s+in\s+(?:\(?\s*)?(?:(?:the\s+)?(?:every\s+\w+(?:\s+\w+)?|" + COLL + r"))\b", src, re.I):
    body = src[m.end():m.end() + 4000]
    end = re.search(r"\bend\s+repeat\b", body, re.I)
    body = body[:end.start()] if end else body
    if re.search(r"\b[\w ]{1,40}\s+of\s+" + re.escape(m.group(1)) + r"\b", body, re.I):
        hit = m.group(0)
        break
# JXA: for (const p of C.people()) { p.firstName() } or people()[i].name()
if not hit:
    m = re.search(r"for\s*\(\s*(?:const|let|var)?\s*(\w+)\s+of\s+[\w.$]*\." + COLL + r"\(\)\s*\)", src)
    if m and re.search(r"\b" + re.escape(m.group(1)) + r"\.\w+\(\)", src[m.end():m.end() + 4000]):
        hit = m.group(0)
if not hit:
    m = re.search(r"\." + COLL + r"(?:\(\))?\[\s*\w+\s*\]\.\w+\(\)", src)
    hit = m.group(0) if m else None
if hit:
    hooklib.deny("bulk-loop-guard: this script reads one item at a time across a whole collection (" + " ".join(hit.split())[:80] + "). "
                 "Every read is its own round trip, so it runs for minutes. Read each property for every item in one go and filter in memory: "
                 "JXA `const p = Application(\"Contacts\").people; const ids = p.id(), last = p.lastName();`, or AppleScript "
                 "`get last name of every person`. A loop over a few ids you already have can carry `# per-item:`.")
PY
HOOK_DIR="$(cd "$(dirname "$0")" && pwd)" exec python3 -I -c "$CODE" <<<"$INPUT"
