#!/bin/bash
# After lockin, Brightspace keeps moving: new work gets posted and dropboxes get
# handed in. `usc sync` shows both and writes only with --apply. Also covers
# `usc add`, `usc setup` and the commands Hall doesn't have. No network.
set -u
ROOT="${1:-$(cd "$(dirname "$0")/.." && pwd)}"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
fail=0; ok() { echo "  ok   $1"; }; no() { echo "  FAIL $1"; fail=1; }
has() { grep -qF -- "$1" <<<"$out"; }
PY=/usr/bin/python3
export HOME="$T/home" CHEWBACCA_CHROME_DIR="$T/chrome" BRIGHTSPACE_STATE="$T/state" BRIGHTSPACE_DELAY=0,0 CHEWBACCA_NO_OPEN=1 \
  CHEWBACCA_USC_PROG=usc COURSEWORK_DIR="$T/home/coursework" CHEWBACCA_USC_CONFIG="$T/home/.hall/usc.json"
unset CHEWIE_CHROME_PROFILE CHEWBACCA_ROOT
mkdir -p "$HOME" "$T/chrome"
usc() { $PY "$ROOT/bin/usc" "$@"; }
L="$COURSEWORK_DIR/courses/film-101.yml"
tree() { (cd "$COURSEWORK_DIR" && find . -type f -exec cksum {} + | sort); }
fixture() {  # calendar rows and dropbox rows, as python literals
$PY - "$T/fx.json" "$1" "$2" <<'PY'
import ast, datetime as d, json, sys
now = d.datetime.now(d.timezone.utc)
iso = lambda n: (now + d.timedelta(days=n)).strftime("%Y-%m-%dT%H:%M:%S.000Z")
E = {"Items": [{"OrgUnit": {"Id": 901, "Name": "20263_50001 FILM-101: Intro to Film", "Code": "20263_50001"}, "Access": {"IsActive": True}}],
     "PagingInfo": {"HasMoreItems": False}}
fx = {"/lp/1.63/enrollments/myenrollments/": E, "/lp/1.43/enrollments/myenrollments/?orgUnitTypeId=3&pageSize=100": E,
      "/le/1.99/901/calendar/events/myEvents/": {"Objects": [{"Title": t, "StartDateTime": iso(n)} for t, n in ast.literal_eval(sys.argv[2])]},
      "/le/1.99/901/content/toc": {"Modules": []}, "/le/1.75/901/quizzes/": {"Objects": []}}
folders = []
for i, (name, n, handed) in enumerate(ast.literal_eval(sys.argv[3]), 70):
    folders.append({"Id": i, "Name": name, "DueDate": iso(n)})
    fx[f"/le/1.99/901/dropbox/folders/{i}/submissions/"] = [{"Submissions": [{"Id": 1}] if handed else []}]
fx["/le/1.99/901/dropbox/folders/"] = folders
json.dump(fx, open(sys.argv[1], "w"))
PY
}
export BRIGHTSPACE_FIXTURE="$T/fx.json"
fixture '[("Scene Paper", 3), ("Quiz 2", 5)]' '[("Scene Paper", 3, False)]'

out="$(usc setup 2>&1)"; rc=$?
[ "$rc" = 0 ] && has "Brightspace is signed in, 1 course section(s). Next: usc lockin" && ok "usc setup says signed in and the next step" || no "setup: rc=$rc $out"
has "chewbacca-api" && no "setup still reaches for a missing tool: $out"
out="$(usc --hall parkside 2>&1)"; rc=$?
[ "$rc" = 2 ] && [ "$out" = "Dining menus aren't in Hall yet." ] && ok "dining says it isn't in Hall, no IndexError" || no "hall: rc=$rc $out"
out="$(usc today --hall evk 2>&1)"; [ $? = 2 ] && has "aren't in Hall" && ok "same for today --hall" || no "today hall: $out"

out="$(usc sync 2>&1)"; [ $? = 1 ] || [ -n "$out" ]; has "No courses yet" && ok "sync before lockin points at lockin" || no "sync early: $out"
usc lockin --apply > /dev/null 2>&1
[ -f "$L" ] && ok "lockin seeded the ledger" || no "no ledger"
out="$(usc sync)"; has "Your ledger already matches Brightspace." && ok "nothing new reads as matching" || no "match: $out"

# Week 6: a new quiz, a new workshop, and the paper handed in.
fixture '[("Scene Paper", 3), ("Quiz 2", 5), ("Pop Quiz 9", 6), ("Thesis Workshop", 2)]' '[("Scene Paper", 3, True), ("Treatment Doc", 9, False)]'
before="$(tree)"
out="$(usc sync)"
has "Pop Quiz 9" && has "Treatment Doc" && ok "new calendar items and new dropboxes both show" || no "new: $out"
has "Thesis Workshop" && no "a workshop came in as work: $out" || ok "events stay out"
grep -A3 "still open here" <<<"$out" | grep -q "Scene Paper" && ok "a handed in dropbox shows as finished" || no "closing: $out"
has "Nothing written" && [ "$before" = "$(tree)" ] && ok "without --apply it writes nothing" || no "scan wrote"
out="$(usc sync --apply)"; has "Saved 3 change(s)." && ok "--apply saves all three" || no "apply: $out"
grep -q 'Pop Quiz 9' "$L" && grep -q 'source: "Brightspace, read' "$L" && ok "new rows carry a source" || no "row: $(cat "$L")"
out="$(usc today)"; has "Scene Paper" && no "a finished paper is still the block: $out" || ok "today stops showing the handed in paper"
out="$($PY "$ROOT/bin/coursework-python" due --days 30 2>&1)"; has "Pop Quiz 9" && has "Treatment Doc" && ! has "Scene Paper" && ok "coursework reads the synced ledger" || no "due: $out"
before="$(tree)"; out="$(usc sync --apply)"; has "already matches" && [ "$before" = "$(tree)" ] && ok "a rerun changes nothing" || no "rerun: $out $(diff <(echo "$before") <(tree))"

# A submitted dropbox only closes on an exact name, never a look-alike.
cat >> "$L" <<'Y'
Y
fixture '[]' '[("Scene Paper Rewrite", -1, True)]'
before="$(tree)"; out="$(usc sync)"; has "still open here" && no "a look-alike name would close a row: $out" || ok "a similar name closes nothing"
[ "$before" = "$(tree)" ] || no "scan wrote"

# The same title on a different date stays open, and says why.
printf 'code: "FILM 101"\ndeliverables:\n  - name: "Weekly Response"\n    due: 2030-03-01\n    status: todo\n' > "$L"
fixture '[]' '[("Weekly Response", 2, True)]'
out="$(usc sync --apply)"; grep -A1 "doesn't match" <<<"$out" | grep -q "Weekly Response" && grep -q "status: todo" "$L" && ok "a submitted row on another date stays open and gets listed" || no "date: $out $(cat "$L")"
printf 'code: "FILM 101"\ndeliverables:\n  - name: "Weekly Response"\n    due: %s\n    status: todo\n' "$($PY -c 'import datetime as d; print((d.datetime.now(d.timezone.utc)+d.timedelta(days=2)).astimezone().date())')" > "$L"
out="$(usc sync --apply)"; grep -q "status: done" "$L" && ok "the same row on the same local date closes" || no "same date: $out $(cat "$L")"

# Course matching: exact wins, an ambiguous prefix writes nothing.
printf 'code: "FILM 101L"\ndeliverables: []\n' > "$COURSEWORK_DIR/courses/film-101l.yml"
fixture '[("Exact One", 3)]' '[]'
usc sync --apply > /dev/null; grep -q "Exact One" "$L" && ! grep -q "Exact One" "$COURSEWORK_DIR/courses/film-101l.yml" && ok "an exact course beats a longer look-alike" || no "exact course: $(cat "$L")"
mv "$L" "$T/keep.yml"; printf 'code: "FILM 101X"\ndeliverables: []\n' > "$COURSEWORK_DIR/courses/film-101x.yml"; before="$(tree)"
fixture '[("Nowhere", 3)]' '[]'
out="$(usc sync --apply)"; has "No single ledger file for: FILM 101" && [ "$before" = "$(tree)" ] && ok "two look-alike courses write nothing" || no "ambiguous: $out"
rm "$COURSEWORK_DIR/courses/film-101l.yml" "$COURSEWORK_DIR/courses/film-101x.yml"; mv "$T/keep.yml" "$L"

# usc add, for what Brightspace can't see.
out="$(usc add 'FILM 101' 'Lab talk in class' 2030-01-15)"; has "Added: FILM 101, Lab talk in class, due" && ok "usc add adds work Brightspace doesn't have" || no "add: $out"
grep -A4 'Lab talk in class' "$L" | grep -q "source: \"added by you" && ok "and says who added it" || no "add row: $(cat "$L")"
out="$($PY "$ROOT/bin/coursework-python" check 2>&1)"; has "error" && no "check after add: $out"
before="$(tree)"
out="$(usc add 'FILM 101' 'Bad date' 11/06/2030 2>&1)"; [ $? = 2 ] && [ "$before" = "$(tree)" ] && ok "a bad date adds nothing" || no "bad date: $out"
out="$(usc add NOPE 'x' 2030-01-15 2>&1)"; [ $? = 1 ] && has "Yours: FILM 101" && [ "$before" = "$(tree)" ] && ok "an unknown course names the real ones" || no "bad course: $out"
out="$(usc add 'FILM 101' '   ' 2030-01-15 2>&1)"; [ $? = 2 ] && [ "$before" = "$(tree)" ] && ok "an empty name adds nothing" || no "empty: $out"
printf 'code: DANC 1\ndeliverables: []\ntitle: Dance\n' > "$COURSEWORK_DIR/courses/danc-1.yml"
out="$(usc add 'DANC 1' 'First row' 2030-01-15)"; $PY "$ROOT/bin/coursework-python" due --days 99999 2>&1 | grep -q "First row" && grep -q '^title: Dance' "$COURSEWORK_DIR/courses/danc-1.yml" && ok "add works on an empty list" || no "empty list: $out $(cat "$COURSEWORK_DIR/courses/danc-1.yml")"
printf 'code: "DANC 2"\r\ndeliverables:\r\n  - name: One\r\n    due: 2030-01-01\r\ntitle: Two\r\n' > "$COURSEWORK_DIR/courses/danc-2.yml"
out="$(usc add 'DANC 2' 'Second' 2030-01-15)"; [ "$(grep -c $'\r$' "$COURSEWORK_DIR/courses/danc-2.yml")" = 10 ] && $PY "$ROOT/bin/coursework-python" due --days 99999 2>&1 | grep -q Second && ok "add keeps Windows line endings and lands before the next key" || no "crlf add: $out $(od -c "$COURSEWORK_DIR/courses/danc-2.yml" | head -4)"
printf 'code: DANC 3\nassignments:\n  - name: Old\n    due: 2030-01-01\n' > "$COURSEWORK_DIR/courses/danc-3.yml"; before="$(tree)"
out="$(usc add 'DANC 3' 'New' 2030-01-15 2>&1)"; [ $? = 1 ] && [ "$before" = "$(tree)" ] && ok "add refuses a course on the assignments key" || no "assignments: $out"
rm "$COURSEWORK_DIR/courses/danc-3.yml"
printf 'term: Fall\ncourses:\n  - code: DANC 4\n    deliverables:\n      - name: Old\n        due: 2030-01-01\n' > "$COURSEWORK_DIR/semester.yml"; before="$(tree)"
out="$(usc add 'DANC 4' 'New' 2030-01-15 2>&1)"; [ $? = 1 ] && [ "$before" = "$(tree)" ] && ok "add refuses an inline course in semester.yml" || no "inline: $out $(cat "$COURSEWORK_DIR/semester.yml")"
rm "$COURSEWORK_DIR/semester.yml"
ls -A "$COURSEWORK_DIR/courses" | grep usc-tmp > /dev/null && no "temp left behind" || ok "no temp file left behind"

out="$(usc week --hours 10)"; has "In-class work and syllabus-only dates can be missing" && ok "the week says what it can't see" || no "honest: $out"
out="$(usc lockin 2>&1)"; has "In-class work and syllabus-only dates can be missing" && ok "so does lockin" || no "lockin honest: $out"

# Signed out: sync says so plainly, and the macOS warning shows once, before any dialog.
unset BRIGHTSPACE_FIXTURE
out="$(usc sync 2>&1)"; rc=$?; [ "$rc" = 3 ] && has "Run: usc setup" && ! has Traceback && ok "signed out sync points at setup" || no "signed out: rc=$rc $out"
out="$(CHEWBACCA_SIGNIN_WAIT=1 usc setup 2>&1)"; has "Click Allow, not Always Allow" && has "all of Chrome's cookies" && ! has Traceback && ok "the first read warns about the macOS dialog, honestly" || no "note: $out"
out="$(CHEWBACCA_SIGNIN_WAIT=1 usc lockin 2>&1)"; has "Always Allow" && no "the warning repeated: $out" || ok "and only once"
exit "$fail"
