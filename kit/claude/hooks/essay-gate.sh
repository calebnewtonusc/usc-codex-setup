#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
# PreToolUse on Bash, Write and Edit. Refuses to put a paper's worth of prose somewhere
# when it reads as generated. It fires on a Google Doc write through `gws docs`, and on
# Write to a file named like a paper (essay, paper, response, statement, reflection).
#
#   150+ words: `slop-check --essay` has to score under 20. A hand-written section a
#   reader trusted scored 9, and a generated half of the same paper that scored 6 on the
#   plain check got called "the slop version" and scored 48 here. So 20 sits between.
#   300+ words, about a double-spaced page: a *SPEC*.md or *OUTLINE*.md from the last 24
#   hours has to exist. A section generated whole five times read worse each time, and
#   the one that held up came from a spec of what each paragraph does.
#
# Short edits pass untouched. Ordinary notes, screenplays and READMEs never reach it.
INPUT="$(cat)"
case "$INPUT" in
  *'"Write"'*|*gws*) ;;
  *) exit 0 ;;
esac
command -v python3 >/dev/null 2>&1 || exit 0
command -v slop-check >/dev/null 2>&1 || exit 0
read -r -d '' CODE <<'PY'
import json, os, re, shutil, subprocess, sys, time
sys.path.insert(0, os.environ["HOOK_DIR"])
import hooklib

data = hooklib.payload()
ti = data.get("tool_input")
if not isinstance(ti, dict):
    sys.exit(0)
tool_name = data.get("tool_name")
text, where = "", ""
if tool_name == "Write":
    path = ti.get("file_path")
    content = ti.get("content")
    if not isinstance(path, str) or not isinstance(content, str):
        sys.exit(0)
    base = os.path.basename(path).lower()
    if not base.endswith((".md", ".txt")) or re.search(r"spec|outline|notes|readme", base):
        sys.exit(0)
    if not re.search(r"essay|paper|response|statement|reflection|\bwp\d", base):
        sys.exit(0)
    text, where = content, os.path.basename(path)
elif tool_name == "Bash":
    cmd = ti.get("command")
    if not isinstance(cmd, str) or not re.search(r"gws[^|;&]*docs", cmd) or not re.search(r"batchUpdate|\+write", cmd):
        sys.exit(0)
    blobs, out = [], []
    for p in re.findall(r"\$\(cat\s+([^)\s]+)\)", cmd):
        try:
            blobs.append(open(os.path.expandvars(os.path.expanduser(p.strip("'\"")))).read())
        except OSError:
            pass
    blobs += [m.group(1) for m in re.finditer(r"--json\s+'((?:[^']|'\\'')*)'", cmd)]
    out += [m.group(1) or m.group(2) for m in re.finditer(r"--text\s+(?:'([^']*)'|\"([^\"]*)\")", cmd)]
    for b in blobs:
        try:
            doc = json.loads(b)
        except ValueError:
            continue
        for r in doc.get("requests", []) if isinstance(doc, dict) else []:
            if isinstance(r, dict) and isinstance(r.get("insertText"), dict):
                out.append(str(r["insertText"].get("text", "")))
            if isinstance(r, dict) and isinstance(r.get("replaceAllText"), dict):
                out.append(str(r["replaceAllText"].get("replaceText", "")))
    text, where = "\n".join(out), "a Google Doc"
else:
    sys.exit(0)
words = len(text.split())
if words < 150:
    sys.exit(0)


def has_spec():
    """Bounded walk. Running out of time counts as found, since a slow disk is no reason to refuse."""
    dirs = [data.get("cwd") if isinstance(data.get("cwd"), str) else "", os.path.dirname(str(ti.get("file_path") or "")),
            os.path.expanduser("~/Downloads"), os.path.expanduser("~/coursework"), os.path.expanduser("~/brain")]
    budget, cutoff = time.time() + 1.5, time.time() - 86400
    for d in dirs:
        if not d or not os.path.isdir(d):
            continue
        top = d.rstrip("/").count("/")
        for root, subs, files in os.walk(d):
            subs[:] = [s for s in subs if not s.startswith(".") and s != "node_modules"]
            if root.count("/") - top >= 3:
                subs[:] = []
            if time.time() > budget:
                return True
            for f in files:
                if re.search(r"(spec|outline)[^/]*\.md$", f, re.I):
                    try:
                        if os.path.getmtime(os.path.join(root, f)) >= cutoff:
                            return True
                    except OSError:
                        pass
    return False


if words >= 300 and not has_spec():
    hooklib.deny("essay-gate: this puts %d words of prose into %s and no spec or outline (a *SPEC*.md or *OUTLINE*.md "
                 "from the last 24 hours) sits behind it. Don't generate a paper whole. Break the model text into what "
                 "each paragraph does, map verified facts onto those jobs, draft one paragraph at a time, then check "
                 "each one. See the research-the-craft rule." % (words, where))
try:
    out = subprocess.run([shutil.which("slop-check"), "--stdin", "--essay", "--issues"], input=text, capture_output=True,
                         text=True, timeout=5).stdout
    score = int(out.split()[0])
except (OSError, ValueError, IndexError, TypeError, subprocess.SubprocessError):
    sys.exit(0)
if score >= 20:
    hooklib.deny("essay-gate: this puts %d words of prose into %s and `slop-check --essay` scores it %d, where 20 is the "
                 "rewrite line.\n%s\nOpen and close paragraphs on facts, quote one source and say what it shows, and "
                 "write with the user's own material." % (words, where, score, "\n".join(out.splitlines()[1:12])))
PY
printf '%s' "$INPUT" | HOOK_DIR="$(cd "$(dirname "$0")" && pwd)" python3 -I -c "$CODE"
