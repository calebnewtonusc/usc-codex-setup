#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
# PreToolUse on Write and Edit. Lints UI code with ux-lint before it lands on disk.
#
# Only findings that cite a standard someone else published (WCAG, MDN, W3C) can stop a
# write: a focus outline removed, an image with no alt, gradient text that fails contrast.
# Everything else is one reading of what looks generated, so it arrives as a note Claude
# can disagree with. Taste is the user's: dark, symmetrical and still are all fine here, and
# `ux-ok:` anywhere in the code lets a deliberate choice through.
command -v python3 >/dev/null 2>&1 || exit 0
command -v ux-lint >/dev/null 2>&1 || exit 0
read -r -d '' CODE <<'PY'
import os, re, shutil, subprocess, sys, tempfile
sys.path.insert(0, os.environ["HOOK_DIR"])
import hooklib

data = hooklib.payload()
ti = data.get("tool_input")
if not isinstance(ti, dict):
    sys.exit(0)
path = ti.get("file_path")
if not isinstance(path, str) or not path.lower().endswith((".tsx", ".jsx", ".vue", ".svelte", ".astro", ".html", ".css", ".scss")):
    sys.exit(0)
if re.search(r"/(node_modules|dist|\.next|fixtures)/", path):
    sys.exit(0)
parts = [ti.get("content"), ti.get("new_string")]
if isinstance(ti.get("edits"), list):
    parts += [e.get("new_string") for e in ti["edits"] if isinstance(e, dict)]
body = "\n".join(p for p in parts if isinstance(p, str))
if not body.strip() or "ux-ok:" in body:
    sys.exit(0)
tmp = None
try:
    fd, tmp = tempfile.mkstemp(suffix=os.path.splitext(path)[1])
    with os.fdopen(fd, "w") as fh:
        fh.write(body)
    out = subprocess.run([shutil.which("ux-lint"), tmp, "--fix-help"], capture_output=True, text=True, timeout=8).stdout
except (OSError, subprocess.SubprocessError):
    sys.exit(0)
finally:
    if tmp and os.path.exists(tmp):
        os.remove(tmp)
out = out.replace(tmp, os.path.basename(path))
blocking = [l for l in out.splitlines() if l.startswith("HIGH [EXTERNAL]")]
if blocking:
    hooklib.deny("ux-guard: not writing %s. These break a published standard:\n%s\n\n%s\n\nIf it's a deliberate choice "
                 "The user made, put ux-ok: in a comment and say why." % (os.path.basename(path), "\n".join(blocking[:8]), out[-1200:]))
advice = [l for l in out.splitlines() if re.match(r"(HIGH|MED|LOW) \[", l)]
if advice:
    hooklib.note("PreToolUse", "ux-lint, one reading and never binding, since the look is the user's call: " + " | ".join(a[:140] for a in advice[:5]))
PY
HOOK_DIR="$(cd "$(dirname "$0")" && pwd)" exec python3 -I -c "$CODE"
