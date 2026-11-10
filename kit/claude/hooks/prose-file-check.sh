#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
# PostToolUse hook for Write and Edit. When Claude writes a prose file (.md, .mdx,
# .txt), it reads what this write added and points out AI writing tells with line
# numbers: em dashes, the words people associate with machine writing, "it's not X,
# it's Y" reveals, recap endings. stop-slop-check.sh only reads chat replies, and the
# writing that matters is usually a file: the README, the about page, the paper.
#
# prose-check adds the shapes a word list misses (announced turns, not-X-but-Y). Those
# arrive as a quiet note. Its two noisy rules, stacked short lines and kicker endings,
# stay out of this hook: a screenplay is made of stacked short lines.
#
# It never changes the file. Code and config are skipped, and so are LICENSE and
# CHANGELOG files, anything under a raw or archive folder, code blocks, quoted lines
# and text in double quotes.
command -v python3 >/dev/null 2>&1 || exit 0
read -r -d '' CODE <<'PY'
import json, os, re, shutil, subprocess, sys
sys.path.insert(0, os.environ["HOOK_DIR"])
import hooklib

data = hooklib.payload()
ti = data.get("tool_input")
if not isinstance(ti, dict):
    sys.exit(0)
path = ti.get("file_path")
if not isinstance(path, str) or not path.lower().endswith((".md", ".mdx", ".txt")):
    sys.exit(0)
if os.path.basename(path).upper().startswith(("LICENSE", "CHANGELOG", "NOTICE")):
    sys.exit(0)
if re.search(r"/(node_modules|\.git|raw|archive)/", path):
    sys.exit(0)
parts = [ti.get("content"), ti.get("new_string")]
if isinstance(ti.get("edits"), list):
    parts += [e.get("new_string") for e in ti["edits"] if isinstance(e, dict)]
new = "\n".join(p for p in parts if isinstance(p, str))
if not new.strip():
    sys.exit(0)


def blank(m):
    return re.sub(r"[^\n]", " ", m.group(0))


text = re.sub(r"^(```|~~~).*?^\1[ \t]*$", blank, new, flags=re.M | re.S)
text = re.sub(r"`[^`\n]+`", blank, text)
text = re.sub(r"^[ \t]*>.*$", blank, text, flags=re.M)
text = re.sub(r'"[^"\n]{1,300}"|“[^”\n]{1,300}”', blank, text)
WORDS = re.compile(r"\b(delve|delves|delving|tapestry|testament to|game[- ]changer|cutting[- ]edge|seamless|"
                   r"seamlessly|leverage|leveraging|utilize|robust|streamline|empower|supercharge|unleash|"
                   r"elevate your|in today.s fast[- ]paced|it.s worth noting)\b", re.I)
REVEAL = re.compile(r"(it'?s|this is|that'?s) not (just |only |about )?[^.,;\n]{1,40}, (it'?s|but)|"
                    r"isn'?t (just |only )?about [^.,;\n]{1,40}, it'?s|^(in conclusion|ultimately|overall),", re.I)
found = []
for n, line in enumerate(text.splitlines(), 1):
    if "\u2014" in line:
        found.append("%d: em dash" % n)
    found += ['%d: "%s"' % (n, m.group(0)) for m in WORDS.finditer(line)]
    if REVEAL.search(line):
        found.append("%d: not-X-but-Y or recap phrasing" % n)
if found:
    hooklib.block("prose-file-check.sh found AI writing tells in %s (line: problem): %s. Rewrite those lines in plain "
                  "words with the same meaning. A line that names a word on purpose (a style guide listing banned "
                  "words) can stay: say so. Do not touch lines the person wrote themselves without asking."
                  % (path, "; ".join(found[:15])))
tool = shutil.which("prose-check")
if not tool:
    sys.exit(0)
try:
    out = subprocess.run([tool, "--stdin"], input=new, capture_output=True, text=True, timeout=5).stdout
except (OSError, subprocess.SubprocessError):
    sys.exit(0)
soft = []
for line in out.splitlines():
    m = re.match(r"\s*(L\d+)\s+([a-z][a-z-]+)\s+(.*)$", line)
    if m:
        soft.append("%s %s %s" % (m.group(1), m.group(2), m.group(3)[:50]))
if soft:
    hooklib.note("PostToolUse", "prose-check read %s: %s. Fix these before showing it, unless the person wrote that line "
                 "themselves." % (os.path.basename(path), "; ".join(soft[:10])))
PY
HOOK_DIR="$(cd "$(dirname "$0")" && pwd)" exec python3 -I -c "$CODE"
