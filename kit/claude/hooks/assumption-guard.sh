#!/bin/bash
# PostToolUse on Write and Edit. Notes generated visuals whose structure looks invented
# instead of measured, in code that draws:
#   i % N deciding a visual property   nothing real fails on a cycle. % 2 is left alone,
#                                      since alternating rows are a choice people make.
#   i * step as a delay                a stagger can't express a chain, because it never
#                                      knows how long anything takes.
# It never refuses, and a repeat pattern can be the whole idea: Grand Budapest symmetry is
# uniform on purpose. So this is a question for Claude to answer, not a fix to make.
command -v python3 >/dev/null 2>&1 || exit 0
read -r -d '' CODE <<'PY'
import os, re, sys
sys.path.insert(0, os.environ["HOOK_DIR"])
import hooklib

data = hooklib.payload()
ti = data.get("tool_input")
if not isinstance(ti, dict):
    sys.exit(0)
path = ti.get("file_path")
if not isinstance(path, str) or not path.lower().endswith((".js", ".jsx", ".ts", ".tsx", ".svelte", ".vue")):
    sys.exit(0)
try:
    with open(path, errors="replace") as fh:
        text = fh.read(2000000)
except OSError:
    sys.exit(0)
if not re.search(r"createElement|innerHTML|<(svg|polyline|polygon|circle|rect|path)|style\.|setAttribute|\.css|classList", text):
    sys.exit(0)
VISUAL = re.compile(r"fill|stroke|opacity|color|width|height|offset|delay|x:|y:|top|left|fail|active|highlight|variant|hidden|show", re.I)
mod, stag = [], []
for n, line in enumerate(text.splitlines(), 1):
    m = re.search(r"%\s*(\d+)\s*(===?|!==?)", line)
    if m and m.group(1) != "2" and VISUAL.search(line):
        mod.append("%d: %s" % (n, line.strip()[:90]))
    if re.search(r"(animation-?[Dd]elay|transition-?[Dd]elay|delay)\s*[:=].*\b[a-z]\w*\s*\*\s*[0-9.]+", line):
        stag.append("%d: %s" % (n, line.strip()[:90]))
out = []
if mod:
    out.append("A visual property set by a modulus, so every Nth item looks the same way: " + " | ".join(mod[:4]))
if stag:
    out.append("An index stagger used as a delay. Where stages follow each other, derive each delay from the durations before it: " + " | ".join(stag[:4]))
if out:
    hooklib.note("PostToolUse", os.path.basename(path) + ": " + " ".join(out) + " Fine if the source or the user's design is really like that. If it's only the shortest code that filled the space, go look at the real thing.")
PY
HOOK_DIR="$(cd "$(dirname "$0")" && pwd)" exec python3 -I -c "$CODE"
