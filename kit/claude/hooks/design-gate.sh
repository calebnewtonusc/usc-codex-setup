#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
# Stop hook. When this turn edited a page, renders it and sends Claude back if it's
# broken in a real browser: an uncaught error, a failed load, nothing drawn at all, or
# (with Playwright) a page that scrolls sideways at phone width.
#
# It has no taste. A near-black page with one small title passes. A page has to draw
# nothing at all to count as blank, so a dark theater look is never the problem.
#
# ui-proof does the looking, with Playwright or a Chrome already on the Mac. No browser,
# no check, and it stays quiet. A page it can't reach goes in the pending file instead,
# since nothing's wrong with the reply. `kit off design-gate.sh` turns it off. It only
# reads files this turn touched, so a shell session costs nothing.
command -v python3 >/dev/null 2>&1 || exit 0
command -v ui-proof >/dev/null 2>&1 || exit 0
read -r -d '' CODE <<'PY'
import hashlib, json, os, re, shutil, subprocess, sys, urllib.request
sys.path.insert(0, os.environ["HOOK_DIR"])
import hooklib

data = hooklib.payload()
if data.get("stop_hook_active"):
    sys.exit(0)
turn = hooklib.turn(data.get("transcript_path"))
edited = []
for t in turn["tools"]:
    if t["name"] in hooklib.WRITE_TOOLS:
        p = hooklib.path_of(t)
        if p.lower().endswith((".html", ".htm", ".css", ".jsx", ".tsx", ".vue", ".svelte")) and os.path.exists(p) \
                and not re.search(r"/(node_modules|dist|\.next|tests?/fixtures)/", p) and p not in edited:
            edited.append(p)
if not edited:
    sys.exit(0)
root = os.path.dirname(edited[0])
for _ in range(5):
    if any(os.path.exists(os.path.join(root, m)) for m in ("index.html", "package.json", ".git")):
        break
    root = os.path.dirname(root)
url = ""
marker = os.path.join(root, ".design-gate-url")
if os.path.isfile(marker):
    try:
        url = open(marker).read().split()[0]
    except (OSError, IndexError):
        url = ""
if not url and not os.path.exists(os.path.join(root, "package.json")):
    # A plain page opens straight from disk, with no server to find.
    pages = [p for p in edited if p.lower().endswith((".html", ".htm"))]
    index = os.path.join(root, "index.html")
    page = pages[0] if pages else (index if os.path.exists(index) else "")
    url = "file://" + page if page else ""
if not url:
    try:
        os.makedirs(os.path.expanduser("~/.claude/state"), exist_ok=True)
        with open(os.path.expanduser("~/.claude/state/voice-flags.pending"), "a") as fh:
            fh.write("A page changed last turn and nobody looked at it: no URL. Start it, and put the URL in %s so the check can see it.\n" % marker)
    except OSError:
        pass
    sys.exit(0)
slug = hashlib.sha1(root.encode()).hexdigest()[:12]
out_dir = os.path.expanduser("~/.claude/state/ui-proof/" + slug)
try:
    r = subprocess.run([shutil.which("ui-proof"), "capture", url, "--out", out_dir, "--timeout", "20"],
                       capture_output=True, text=True, timeout=60)
except (OSError, subprocess.SubprocessError):
    sys.exit(0)
overflow = False
try:
    with open(os.path.join(out_dir, "receipt.json")) as fh:
        overflow = bool((json.load(fh).get("horizontal_overflow") or {}).get("mobile"))
except (OSError, ValueError, AttributeError):
    pass
if r.returncode == 3 or (r.returncode == 0 and not overflow):
    sys.exit(0)
if r.returncode not in (0, 1):
    sys.exit(0)
lines = [l.strip() for l in r.stdout.splitlines() if re.match(r"\s*(error|http|blank|overflow) \[", l)]
hooklib.block("You edited a page and it's broken in a real browser (%s): %s. Screenshots: %s. The user has already read "
              "your reply, so don't repeat it. Fix this, look at the screenshots, and say what changed in one line. If "
              "the page is meant to start empty (a slow fade in from black), say so and leave it."
              % (url, "; ".join(lines[:6]) or "see the receipt", out_dir))
PY
HOOK_DIR="$(cd "$(dirname "$0")" && pwd)" exec python3 -I -c "$CODE"
