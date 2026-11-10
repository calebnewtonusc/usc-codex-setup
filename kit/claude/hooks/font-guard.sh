#!/bin/bash
# PreToolUse on Write, Edit and Bash. Refuses code that asks for a macOS font that's
# downloadable but not on this Mac. Asking for one by name makes macOS put a "Downloading
# font" window over whatever the user is doing. The trigger is the name in code, so the name
# is what this stops. Only code is read, and prose that mentions a typeface is left alone.
# `font-ok:` in the content lets one through, for a font they asked to install.
INPUT="$(cat 2>/dev/null)"
# Every check needs the word "font", so this skips Python on a plain `ls`.
case "$INPUT" in *[Ff][Oo][Nn][Tt]*) ;; *) exit 0 ;; esac
command -v python3 >/dev/null 2>&1 || exit 0
read -r -d '' CODE <<'PY'
import json, os, sys
sys.path.insert(0, os.environ["HOOK_DIR"])
import hooklib, font_check

d = hooklib.payload()
ti = d.get("tool_input")
if not isinstance(ti, dict):
    sys.exit(0)
CODE_EXT = (".css", ".scss", ".html", ".htm", ".js", ".mjs", ".jsx", ".ts", ".tsx", ".svg",
            ".swift", ".py", ".sh", ".json", ".vue")
tool = d.get("tool_name")
if tool == "Bash":
    text = str(ti.get("command") or "")
elif tool in ("Write", "Edit", "MultiEdit"):
    if not str(ti.get("file_path") or "").lower().endswith(CODE_EXT):
        sys.exit(0)
    parts = [ti.get("content"), ti.get("new_string")]
    if isinstance(ti.get("edits"), list):
        parts += [e.get("new_string") for e in ti["edits"] if isinstance(e, dict)]
    text = "\n".join(str(p) for p in parts if p)
else:
    sys.exit(0)
if not text or "font-ok:" in text:
    sys.exit(0)
hits = font_check.mentions(text)
if hits:
    hooklib.deny("font-guard: %s is a macOS font that isn't installed on this Mac. Asking for it pops a \"Downloading "
                 "font\" window over their work. Use an installed font, or bundle a web font file with the project. If "
                 "The user asked for this font, put font-ok: in the content." % ", ".join(sorted(set(hits))[:5]))
PY
printf '%s' "$INPUT" | HOOK_DIR="$(cd "$(dirname "$0")" && pwd)" python3 -I -c "$CODE"
