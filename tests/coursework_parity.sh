#!/bin/bash
# bin/coursework-python must say exactly what bin/coursework (Node) says, so a
# Mac with no Node gets the same answers (SPEC piece 3). Runs both on the same
# invented ledgers, every command, text and --json, and compares stdout,
# stderr and exit code. Skips when Node isn't installed, since there's nothing
# to compare against.
#
#   bash tests/coursework_parity.sh            the fixtures below
#   PARITY_LEDGER=dir bash tests/...           also any ledger you point it at
set -uo pipefail
ROOT="${1:-$(cd "$(dirname "$0")/.." && pwd)}"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
fail=0; ok() { echo "  ok   $1"; }; no() { echo "  FAIL $1"; fail=1; }
PY=/usr/bin/python3
command -v node >/dev/null || { echo "  skip no Node here, nothing to compare against"; exit 0; }

# An invented student, dates relative to today so overdue, today and the
# week all have something in them.
mkdir -p "$T/a/courses" "$T/b/courses" "$T/c/courses" "$T/empty"
$PY - "$T" <<'PY'
import datetime as d, sys
T = sys.argv[1]
day = lambda n: (d.date.today() + d.timedelta(days=n)).isoformat()
wd = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
tday = wd[d.date.today().weekday()]
tmrw = wd[(d.date.today().weekday() + 1) % 7]
open(T + "/a/semester.yml", "w").write('''term: "Fall 2026"   # a comment
starts: 2026-08-24
ends: 2026-12-04
''')
open(T + "/a/courses/film-101.yml", "w").write('''﻿code: FILM 101
title: Intro to Moving Image
instructor:
  name: Prof. Imaginary Person
  office_hours: "Tue 2-4pm, Room 12"
meets:
  - {days: [%s, %s], start: "10:00", end: "11:50", room: "SCA 108", label: lecture}
  - days: [%s]
    start: "9:00"
    end: "9:50"
    room: Lab B
absences:
  allowed: 3
  used: 1
  penalty: one third of a letter grade per absence
  tardy_rule: three tardies make one absence
policies:
  late: >-
    Ten percent off per day,
    up to three days. # a hash in prose stays

    After that, zero.
  attendance: |
    Sign in at the door.
    Every session.
  ai: never shown
grading:
  - {name: Shot list, weight: 15, score: 92}
  - {name: Short film, weight: 40}
  - name: Critiques
    weight: 25
    score: 17
    max: 20
  - {name: Final, weight: 20}
deliverables:
  - {
      name: Shot list for the one-minute film,
      due: %s,
      type: assignment,
      weight: 15,
      source: "syllabus p. 3",
      status: done,
    }
  - {name: "Storyboard, rough", due: %s, notes: "11:59pm, Brightspace dropbox", source: "syllabus p. 3"}
  - {name: Critique 2, due: %s, at: "2:30", points: 20, source: "syllabus p. 4"}
  - {name: Overdue reflection, due: %s, source: "syllabus p. 4"}
  - {name: Long name that runs well past the thirty eight column pad so it gets cut, due: %s}
  - {name: Final cut, due: %s, type: exam, weight: 20, source: "syllabus p. 5"}
  - {name: Someday item}
  - {name: Bad date, due: 2027-02-30}
  - just a string
''' % (tday, tmrw, tday, day(-3), day(0), day(1), day(-2), day(3), day(40)))
open(T + "/a/courses/danc-150.yml", "w").write('''code: DANC 150
title: Studio Practice
meets: {days: [Tue], start: "13:00", end: "14:20", room: Kaufman 101}
absences: {allowed: 2, used: 2, makeup: "attend a showcase and write one page"}
grading:
  - {name: Participation, points: 100, score: 88}
  - {name: Showcase, points: 200}
  - {name: Journal, points: 50, score: 45}
deliverables:
  - {name: Showcase, due: %s, type: exam, source: "syllabus p. 2"}
  - {name: Journal week 9, due: %s, source: "syllabus p. 2", status: Done}
''' % (day(10), day(5)))
open(T + "/a/courses/writ-140.yml", "w").write('''code: WRIT 140
title: Writing and Critical Reasoning
grading_model: contract
contract_note: "B for meeting every contract item."
absences: {ungraded: true}
deliverables:
  - {name: Portfolio, due: %s, source: "syllabus p. 1"}
''' % day(14))
open(T + "/a/courses/notes.txt", "w").write("not a course\n")
# b: a grace window, inline courses in semester.yml, weights that don't add up
open(T + "/b/semester.yml", "w").write('''term: Spring 2027
assume_done_after_days: 2
courses:
  - code: MUSC 120
    title: Songwriting
    grading:
      - {name: Songs, weight: 70, score: 81.25}
      - {name: Final song, weight: 40}
    deliverables:
      - {name: Song 1, due: %s, source: "syllabus p. 1"}
      - {name: Song 2, due: %s, source: "syllabus p. 1"}
      - {name: Song 3, due: %s, source: "syllabus p. 1"}
''' % (day(-9), day(-1), day(2)))
# c: a ledger that can't parse
open(T + "/c/courses/x.yml", "w").write("code: X 1\ncode: X 2\n")
PY

n=0; diffs=0
cmp_run() {  # ledger dir, then coursework args
  local dir="$1"; shift
  n=$((n + 1))
  (cd "$T" && COURSEWORK_DIR="$dir" node "$ROOT/bin/coursework" "$@" >"$T/n.out" 2>"$T/n.err"; echo "$?" >"$T/n.rc")
  (cd "$T" && COURSEWORK_DIR="$dir" $PY "$ROOT/bin/coursework-python" "$@" >"$T/p.out" 2>"$T/p.err"; echo "$?" >"$T/p.rc")
  for f in out err rc; do
    if ! cmp -s "$T/n.$f" "$T/p.$f"; then
      diffs=$((diffs + 1))
      no "coursework $* ($(basename "$dir")): $f differs"
      diff "$T/n.$f" "$T/p.$f" | head -8 | sed 's/^/      /'
    fi
  done
}

every() {  # every command against one ledger
  local L="$1"
  for a in "" "--json"; do
    cmp_run "$L" due $a
    cmp_run "$L" due --days 60 $a
    cmp_run "$L" today $a
    cmp_run "$L" week $a
    cmp_run "$L" week --days 21 $a
    cmp_run "$L" attendance $a
    cmp_run "$L" grade $a
    cmp_run "$L" grade --target 90 $a
    cmp_run "$L" show $a
  done
  cmp_run "$L" check
}

every "$T/a"
every "$T/b"
L="$T/a"
for c in film film101 "FILM 101" danc writ "moving image"; do
  cmp_run "$L" attendance "$c"; cmp_run "$L" grade "$c" --target 95; cmp_run "$L" show "$c" --json
done
cmp_run "$L" attendance nope
cmp_run "$L" grade nope
cmp_run "$L" show nope
cmp_run "$L" policy film
cmp_run "$L" policy film late
cmp_run "$L" policy film ai
cmp_run "$L" policy film --json
cmp_run "$L" policy film attendance --json
cmp_run "$L" policy film missing
cmp_run "$L" policy nope
cmp_run "$L" due --days abc
cmp_run "$L" due --days
cmp_run "$L" bogus
cmp_run "$L" help
cmp_run "$T/c" due
cmp_run "$T/missing" due
cmp_run "$T/empty" check
cmp_run "$T/empty" due

# ics carries the time it was made, so compare everything but DTSTAMP.
(cd "$T" && COURSEWORK_DIR="$L" node "$ROOT/bin/coursework" ics --out "$T/n.ics" >/dev/null)
(cd "$T" && COURSEWORK_DIR="$L" $PY "$ROOT/bin/coursework-python" ics --out "$T/p.ics" >/dev/null)
if cmp -s <(grep -v '^DTSTAMP' "$T/n.ics") <(grep -v '^DTSTAMP' "$T/p.ics") && [ -s "$T/p.ics" ]; then
  ok "ics writes the same calendar file, folded lines and all"
else
  no "ics differs: $(diff <(grep -v '^DTSTAMP' "$T/n.ics") <(grep -v '^DTSTAMP' "$T/p.ics") | head -5)"
fi

if [ -n "${PARITY_LEDGER:-}" ] && [ -d "$PARITY_LEDGER" ]; then
  every "$PARITY_LEDGER"
  for c in $(COURSEWORK_DIR="$PARITY_LEDGER" node "$ROOT/bin/coursework" show --json | $PY -c 'import json,sys; print(" ".join(str(c.get("code","")).replace(" ","") for c in json.load(sys.stdin)))'); do
    cmp_run "$PARITY_LEDGER" attendance "$c"; cmp_run "$PARITY_LEDGER" grade "$c"; cmp_run "$PARITY_LEDGER" policy "$c" --json
  done
fi

# `days: Thu` as one bare word: Node's `show` used to die on it with a
# TypeError while `today` and `week` read it fine.
mkdir -p "$T/d/courses"
printf 'code: ARTS 110\nmeets: {days: Thu, start: "15:00", end: "17:50", room: Studio 4}\n' > "$T/d/courses/arts.yml"
before=$diffs
cmp_run "$T/d" show; cmp_run "$T/d" week --days 7
COURSEWORK_DIR="$T/d" $PY "$ROOT/bin/coursework-python" show 2>&1 | grep -q 'meets   Thu 15:00-17:50 Studio 4' && [ "$diffs" = "$before" ] \
  && ok "both copies print a meeting whose days is one bare word" || no "show on days: Thu: $(COURSEWORK_DIR="$T/d" node "$ROOT/bin/coursework" show 2>&1 | tail -3)"

[ "$diffs" -eq 0 ] && ok "python and Node agree on all $n runs: stdout, stderr and exit code"

# The python copy needs nothing past the python3 every Mac ships with.
PATH=/usr/bin:/bin COURSEWORK_DIR="$L" /usr/bin/python3 "$ROOT/bin/coursework-python" due >/dev/null 2>&1 \
  && ok "runs on /usr/bin/python3 with nothing else on PATH" || no "coursework-python needs more than stock python3"
exit "$fail"
