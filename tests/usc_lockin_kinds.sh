#!/bin/bash
# Lockin keeps work apart from places to be: an exam, a reading and a workshop
# aren't the same row. Hiding real work is the costly mistake, so the hand-in
# titles below have to stay deliverables even with an event word in them.
set -uo pipefail
ROOT="${1:-$(cd "$(dirname "$0")/.." && pwd)}"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
fail=0; ok() { echo "  ok   $1"; }; no() { echo "  FAIL $1"; fail=1; }
has() { grep -qF -- "$1" <<<"$out"; }
PY=/usr/bin/python3
export HOME="$T/home" CHEWBACCA_CHROME_DIR="$T/chrome" BRIGHTSPACE_STATE="$T/state" BRIGHTSPACE_DELAY=0,0 CHEWBACCA_NO_OPEN=1 CHEWBACCA_USC_PROG=usc
unset COURSEWORK_DIR CHEWIE_CHROME_PROFILE CHEWBACCA_ROOT BRIGHTSPACE_FIXTURE
mkdir -p "$HOME" "$T/chrome"
$PY - "$T/fx.json" <<'PY'
import datetime as d, json, sys
now = d.datetime.now(d.timezone.utc)
iso = lambda n: (now + d.timedelta(days=n)).strftime("%Y-%m-%dT%H:%M:%S.000Z")
E = {"Items": [{"OrgUnit": {"Id": 901, "Name": "20263_50001 WRIT-140: Writing", "Code": "20263_50001"}, "Access": {"IsActive": True}}],
     "PagingInfo": {"HasMoreItems": False}}
rows = [("Thesis Workshop", 1), ("Workshop Draft Due", 2), ("Midterm", 3), ("Weekly review quiz #3", 4), ("Chapter 2 Reading", 5),
        ("Peer Review response", 6), ("Office Hours with Dana", 7), ("Lab 4", 8), ("Final Essay", 9), ("Lecture 12 Reflection", 10)]
json.dump({"/lp/1.63/enrollments/myenrollments/": E, "/lp/1.43/enrollments/myenrollments/?orgUnitTypeId=3&pageSize=100": E,
           "/le/1.99/901/calendar/events/myEvents/": {"Objects": [{"Title": t, "StartDateTime": iso(n)} for t, n in rows]},
           "/le/1.99/901/content/toc": {"Modules": []}}, open(sys.argv[1], "w"))
PY
export BRIGHTSPACE_FIXTURE="$T/fx.json"
usc() { $PY "$ROOT/bin/usc" "$@"; }
out="$(usc lockin 2>&1)"
due="$(sed -n '/^Due first/,/^On your calendar/p' <<<"$out")"
cal="$(sed -n '/^On your calendar/,/Start with/p' <<<"$out")"
grep -q "Thesis Workshop" <<<"$due" && no "a workshop is in Due first: $out" || ok "a workshop isn't in Due first"
grep -q "Thesis Workshop" <<<"$cal" && grep -q "Office Hours with Dana" <<<"$cal" && ok "events still show, as nothing to hand in" || no "calendar: $out"
has "Start with: WRIT-140 Workshop Draft Due" && ok "the first thing to start on is real work" || no "start: $out"
grep "Midterm" <<<"$due" | grep -q " exam " && ok "exams are tagged apart" || no "exam tag: $due"
grep "Chapter 2 Reading" <<<"$due" | grep -q " reading " && ok "readings are tagged apart" || no "reading tag: $due"
usc lockin --apply > /dev/null 2>&1
L="$HOME/coursework/courses/writ-140.yml"
$PY - "$ROOT" "$L" > "$T/rows" <<'PY'
import importlib.machinery, importlib.util, sys
sys.dont_write_bytecode = True
l = importlib.machinery.SourceFileLoader("c", sys.argv[1] + "/bin/coursework-python")
m = importlib.util.module_from_spec(importlib.util.spec_from_loader("c", l)); l.exec_module(m)
doc = m.read(sys.argv[2])
for d in doc["deliverables"]: print("D", d["type"], d["name"])
for e in doc.get("calendar_events", []): print("E", e["name"])
PY
want="D assignment Workshop Draft Due
D exam Midterm
D quiz Weekly review quiz #3
D reading Chapter 2 Reading
D assignment Peer Review response
D lab Lab 4
D assignment Final Essay
D assignment Lecture 12 Reflection
E Thesis Workshop
E Office Hours with Dana"
[ "$(cat "$T/rows")" = "$want" ] && ok "the ledger keeps every hand-in, typed, and files events apart" || no "rows: $(cat "$T/rows")"
out="$(COURSEWORK_DIR="$HOME/coursework" $PY "$ROOT/bin/coursework-python" due --days 30 2>&1)"
has "Thesis Workshop" && no "coursework due lists a workshop: $out" || ok "coursework due only lists work"
has "Workshop Draft Due" && ok "and still lists the draft" || no "due: $out"
out="$(COURSEWORK_DIR="$HOME/coursework" CHEWBACCA_USC_CONFIG="$T/u.json" usc today)"; has "Your block: WRIT 140, Workshop Draft Due" && ok "usc today picks real work" || no "today: $out"

# An escape sequence in a course or calendar title stays off the screen and out of the ledger.
rm -rf "$HOME/coursework"
$PY - "$T/fx.json" <<'PY'
import json, sys
fx = json.load(open(sys.argv[1]))
fx["/le/1.99/901/calendar/events/myEvents/"]["Objects"][0]["Title"] = "Bad\x1b]52;c;AAAA\x07 Workshop"
fx["/le/1.99/901/calendar/events/myEvents/"]["Objects"][1]["Title"] = "Bad\x1b[2J Draft"
for key in ("/lp/1.63/enrollments/myenrollments/", "/lp/1.43/enrollments/myenrollments/?orgUnitTypeId=3&pageSize=100"):
    fx[key]["Items"][0]["OrgUnit"]["Name"] = "20263_50001 WRIT-140: Writ\x1b[31ming"
json.dump(fx, open(sys.argv[1], "w"))
PY
usc lockin > "$T/lock" 2>&1
LC_ALL=C grep -q $'\033' "$T/lock" && no "lockin printed an escape: $(od -c "$T/lock" | head -4)" || ok "lockin prints no escape byte from a title"
grep -q "Workshop" "$T/lock" && grep -q "Draft" "$T/lock" && ok "and still shows those rows" || no "rows gone: $(cat "$T/lock")"
usc lockin --apply > /dev/null 2>&1
LC_ALL=C grep -q $'\033' "$L" && no "the ledger stored an escape" || ok "the ledger stores no escape byte"
exit "$fail"
