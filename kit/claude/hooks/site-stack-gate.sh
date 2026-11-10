#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
# PreToolUse on Write. A whole site page written from nothing, on the Tailwind CDN or in
# the marketing shape (a nav, a footer, three or more sections), comes out looking like
# every other generated page: an eyebrow over each heading, three-card grids, tick lists.
#
# So the first such write in a session is refused until the repo has a written direction:
# a design.md or research/INDEX.md, holding the references the user chose. It never names a
# stack or a look, and plain HTML is fine. It refuses once per file per session, so
# Claude can't get stuck. Pages under 150 lines (a 404, a form) pass, since the generated
# marketing page this was written for ran 689 lines and real small pages ran 102 to 179.
command -v python3 >/dev/null 2>&1 || exit 0
read -r -d '' CODE <<'PY'
import hashlib, os, re, sys
sys.path.insert(0, os.environ["HOOK_DIR"])
import hooklib

data = hooklib.payload()
ti = data.get("tool_input")
if data.get("tool_name") != "Write" or not isinstance(ti, dict):
    sys.exit(0)
path, content = ti.get("file_path"), ti.get("content")
if not isinstance(path, str) or not isinstance(content, str) or not path.lower().endswith((".html", ".htm")):
    sys.exit(0)
lines = content.count("\n") + 1
if lines < 150:
    sys.exit(0)
low = content.lower()
base = os.path.basename(path).lower()
entry = base in ("index.html", "index.htm", "home.html", "landing.html", "landing-page.html")
navfoot = "<nav" in low and "<footer" in low
if entry and "cdn.tailwindcss.com" in low:
    why = "a site's front page on the Tailwind CDN"
elif entry and navfoot:
    why = "a site's front page"
elif navfoot and low.count("<section") >= 3:
    why = "a full marketing page"
else:
    sys.exit(0)
folder = os.path.dirname(path)
for _ in range(8):
    if any(os.path.isfile(os.path.join(folder, n)) for n in ("design.md", "DESIGN.md", "research/INDEX.md")):
        sys.exit(0)
    if os.path.isdir(os.path.join(folder, ".git")) or os.path.dirname(folder) == folder:
        break
    folder = os.path.dirname(folder)
state = os.path.expanduser("~/.claude/state")
key = hashlib.sha1((str(data.get("session_id")) + path).encode()).hexdigest()[:16]
stamp = os.path.join(state, "site-stack-" + key)
if os.path.exists(stamp):
    sys.exit(0)
try:
    os.makedirs(state, exist_ok=True)
    open(stamp, "w").close()
except OSError:
    sys.exit(0)
hooklib.deny("site-stack-gate: holding %s (%d lines). It's %s with no written direction behind it, and that's how a page "
             "ends up looking like every generated page. Ask the user for one or two references (a film, a frame, a site they "
             "loves), write what they are and what the page refuses into design.md, then write the page. Any stack is "
             "fine, plain HTML included. This asks once." % (os.path.basename(path), lines, why))
PY
HOOK_DIR="$(cd "$(dirname "$0")" && pwd)" exec python3 -I -c "$CODE"
