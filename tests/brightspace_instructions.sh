#!/bin/bash
# "What does the assignment actually ask" (SPEC, the week after lockin,
# Thursday): one dropbox's instructions and attachment names, read only, and
# the same fields on every `due --json` row. Invented course, fixture only.
# No pipefail: `printf | grep -q` fails at random under it when grep quits before printf finishes.
set -u
ROOT="${1:-$(cd "$(dirname "$0")/.." && pwd)}"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
fail=0; ok() { echo "  ok   $1"; }; no() { echo "  FAIL $1"; fail=1; }
PY=/usr/bin/python3
mkdir -p "$T/courses"
$PY - "$T/fx.json" <<'PY'
import datetime as d, json, sys
due = (d.datetime.now(d.timezone.utc) + d.timedelta(days=2)).strftime("%Y-%m-%dT%H:%M:%S.000Z")
folder = {"Id": 41, "Name": "Shot List 2", "DueDate": due,
          "CustomInstructions": {"Text": "", "Html": "<p>Ten shots, <b>one</b> per line.</p><p>Name each lens.\x1b[2J</p>"},
          "Attachments": [{"FileId": 5, "FileName": "template.pdf"}]}
fx = {f"/le/1.99/{ou}/dropbox/folders/": [] for ou in (900101, 900102, 900103, 900104, 900105)}
fx["/le/1.99/900106/dropbox/folders/"] = [folder]
fx["/le/1.99/900106/dropbox/folders/41/submissions/"] = [{"Submissions": []}]
fx["/le/1.75/900106/dropbox/folders/41"] = folder
fx["/le/1.75/900106/dropbox/folders/42"] = {"Id": 42, "Name": "Reflection", "DueDate": None}
json.dump(fx, open(sys.argv[1], "w"))
PY
export BRIGHTSPACE_FIXTURE="$T/fx.json" COURSEWORK_DIR="$T"
out="$($PY "$ROOT/bin/brightspace" instructions 900106 41 2>&1)"
printf '%s' "$out" | grep -q '^Shot List 2  due ' && printf '%s' "$out" | grep -q 'Ten shots, one per line. Name each lens.' \
  && printf '%s' "$out" | grep -q 'attached: template.pdf' && printf '%s' "$out" | grep -q 'brightspace files 900106 41' \
  && ok "instructions prints the dropbox's own words and what's attached" || no "instructions: $out"
printf '%s' "$out" | grep -q $'\x1b' && no "an escape sequence from the instructor's text reached the terminal"
$PY "$ROOT/bin/brightspace" instructions 900106 42 2>&1 | grep -q 'No written instructions on this dropbox.' \
  && ok "a dropbox with no instructions says so in one line" || no "empty instructions"
js="$($PY "$ROOT/bin/brightspace" due --days 7 --json 2>/dev/null)"
printf '%s' "$js" | $PY -c 'import json,sys; r=[x for x in json.load(sys.stdin) if x["name"]=="Shot List 2"][0]; assert r["instructions"].startswith("Ten shots") and r["attachments"]==["template.pdf"], r' \
  && ok "due --json carries each dropbox's instructions and attachment names" || no "due --json: $js"
exit "$fail"
