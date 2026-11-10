#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
# SessionStart. Puts what the user wrote in ~/brain/NOW.md in front of Claude before the first
# question, and says when it's stale, so nobody has to remember to ask. Quiet when the file
# is missing or still the empty template: an unfilled heading isn't a fact.
command -v python3 >/dev/null 2>&1 || exit 0
read -r -d '' CODE <<'PY'
import os, re, sys, time
sys.path.insert(0, os.environ["HOOK_DIR"])
import hooklib

hooklib.payload()
path = os.path.expanduser("~/brain/NOW.md")
try:
    with open(path, errors="replace") as fh:
        text = fh.read(20000)
    age = (time.time() - os.stat(path).st_mtime) / 86400
except OSError:
    sys.exit(0)
filled = [l for l in text.splitlines() if l.strip() and not l.lstrip().startswith("#")]
if not filled:
    sys.exit(0)
body = re.sub(r"\n{2,}", "\n", text).strip()[:1500]
stale = " It hasn't changed in %d days, so check it with them before relying on it." % age if age > 14 else ""
hooklib.note("SessionStart", "From ~/brain/NOW.md, the user's own notes on what's going on." + stale +
             " If they say something different, they're right and the file is stale, so fix the file. Keep this private: it never goes in anything that ships.\n" + body)
PY
HOOK_DIR="$(cd "$(dirname "$0")" && pwd)" exec python3 -I -c "$CODE"
