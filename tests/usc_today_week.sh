#!/bin/bash
# Milestone 1, items 6 and 7: `usc week` says the hours the week needs against
# the hours the student gave, and says so when it doesn't fit. `usc today`
# prints one block and its first step. Stock python3, no Node, no network.
set -uo pipefail
ROOT="${1:-$(cd "$(dirname "$0")/.." && pwd)}"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
fail=0; ok() { echo "  ok   $1"; }; no() { echo "  FAIL $1"; fail=1; }
export HOME="$T/home" COURSEWORK_DIR="$T/cw" CHEWBACCA_USC_CONFIG="$T/usc.json" CHEWBACCA_USC_PROG=usc
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
mkdir -p "$HOME"
usc() { /usr/bin/python3 "$ROOT/bin/usc" "$@"; }
# A here-string, never printf into grep -q: under pipefail grep quitting early
# fails the printf, which failed checks at random and could pass negative ones.
has() { grep -q -e "$1" <<<"$out"; }
on() { /usr/bin/python3 -c "import datetime as d,sys; print(d.date.today()+d.timedelta(days=int(sys.argv[1])))" "$1"; }

out="$(usc today 2>&1)"; rc=$?
[ "$rc" = 1 ] && [ "$out" = "No courses yet. Run: usc lockin" ] && ok "no ledger points at lockin, one line" || no "no ledger: rc=$rc $out"

mkdir -p "$T/cw/courses"
cat > "$T/cw/courses/film-101.yml" <<YML
code: FILM 101
deliverables:
  - name: "Scene Paper"
    due: $(on 5)
    status: todo
    source: "invented"
  - name: "Quiz 3"
    due: $(on 1)
    status: todo
  - name: "Old Quiz"
    due: $(on -2)
    status: todo
  - name: "Finished Lab"
    due: $(on 1)
    status: done
  - name: "Far Exam"
    due: $(on 10)
    status: todo
YML
cat > "$T/cw/courses/danc-150.yml" <<YML
code: DANC 150
deliverables:
  - name: "Midterm"
    due: $(on 3)
    status: todo
YML

out="$(usc today)"
[ "$(printf '%s\n' "$out" | grep -c '^Your block:')" = 1 ] && ok "today prints exactly one block" || no "blocks: $out"
has '^Your block: FILM 101, Quiz 3, 1 h' && ok "the block is the soonest deadline, sized to the work" || no "pick: $out"
has '^First step: Run `usc read FILM-101`' && ok "the block has a first step naming a real command" || no "step: $out"
has 'Past due and not marked done: 1' && ok "past due is a count, never the block" || no "late: $out"
has 'Finished Lab' && no "a done item came back: $out" || ok "a done item stays out"

out="$(usc week)"
has '^This needs 11 hours.' && ok "week adds quiz 1, midterm 6, paper 4" || no "need: $out"
has 'Far Exam' && no "day 10 counted in the week: $out" || ok "day 10 isn't in the 7 days"
has 'Coming the week after: 1 due, 6 hours.' && ok "next week's load is one line" || no "next: $out"
has 'usc week --hours 15' && ok "no hours on file asks for them" || no "ask: $out"
[ ! -e "$T/usc.json" ] && ok "reading the week writes nothing" || no "week wrote config"

out="$(usc week --hours 8)"
has "It doesn't fit: you're short 3 hours. What gets cut is your call." && ok "too few hours is said out loud, the cut is theirs" || no "short: $out"
out="$(usc week --hours 42)"
has 'It fits, with 31 hours left.' && ok "enough hours says what's left" || no "fits: $out"
[ "$(usc week | grep -c 'You have 42 hours')" = 1 ] && ok "the hours stay for next time" || no "hours not kept"
out="$(usc week --hours 12)"
has "The total fits, but Midterm doesn't" && ok "a total that fits still flags a deadline the hours can't reach" || no "tight: $out"
usc week --hours 12 --json | /usr/bin/python3 -c "import json,sys; d=json.load(sys.stdin); sys.exit(0 if d['fits'] is False and d['need']==11 and d['tight']['name']=='Midterm' else 1)" \
  && ok "--json carries the same answer" || no "json"
out="$(usc week --hours 500 2>&1)"; rc=$?
[ "$rc" = 2 ] && has '168' && ok "more hours than a week has is refused" || no "500: rc=$rc $out"

usc hours "Midterm" 2 > /dev/null
grep -q '^    hours: 2$' "$T/cw/courses/danc-150.yml" && ok "usc hours writes on the item" || no "hours file: $(cat "$T/cw/courses/danc-150.yml")"
usc week --hours 42 | grep -q 'Midterm  2 h$' && ok "a given number loses its ~" || no "given: $(usc week)"
out="$(usc hours Midterm abc 2>&1)"; [ $? = 2 ] && ok "hours has to be a number" || no "abc: $out"

before="$(cat "$T/cw/courses/film-101.yml")"
out="$(usc done quiz 2>&1)"; rc=$?
[ "$rc" = 1 ] && has 'matches 2 things' && [ "$before" = "$(cat "$T/cw/courses/film-101.yml")" ] \
  && ok "an ambiguous name changes nothing and lists the options" || no "ambiguous: rc=$rc $out"
out="$(usc done nope 2>&1)"; [ $? = 1 ] && [ "$before" = "$(cat "$T/cw/courses/film-101.yml")" ] && ok "no match changes nothing" || no "nope: $out"
usc done "Quiz 3" > /dev/null
usc today | grep -q '^Your block: DANC 150, Midterm' && ok "finishing one moves today on to the next" || no "next: $(usc today)"
grep -q 'source: "invented"' "$T/cw/courses/film-101.yml" && [ "$(grep -c 'status: done' "$T/cw/courses/film-101.yml")" = 2 ] \
  && [ "$(grep -c 'status: todo' "$T/cw/courses/film-101.yml")" = 3 ] && ok "done changes that one status and no other line" || no "file: $(cat "$T/cw/courses/film-101.yml")"
[ "$(COURSEWORK_DIR="$T/cw" /usr/bin/python3 "$ROOT/bin/coursework-python" due --days 7 --json | grep -c 'Quiz 3')" = 0 ] \
  && ok "coursework due agrees it's finished" || no "coursework still shows Quiz 3"

printf 'code: X\ncode: Y\n' > "$T/cw/courses/bad.yml"
out="$(usc today 2>&1)"; rc=$?
[ "$rc" = 1 ] && has 'bad.yml:2' && ! has Traceback \
  && ok "a broken ledger is one line, no traceback" || no "bad: rc=$rc $out"
rm "$T/cw/courses/bad.yml"

out="$(usc --help 2>&1)"
has 'usc week' && has '^usage: usc ' && ok "--help shows both halves of usc" || no "help: $out"
out="$(usc read --help 2>&1)"
has '^usage: usc ' && ok "other commands still reach the shared tool" || no "routing: $out"
out="$(usc 2>&1)"; has '^Your block:' && ok "plain usc is today" || no "bare: $out"
out="$(usc --json today 2>&1)"; has '"block"' && ok "--json can come first" || no "json first: $out"

# What review broke on 2026-11-05. Each ledger parsed before the write, and the
# old line edit printed Done and either broke it or changed the wrong row.
one() { rm -f "$T/cw/courses/"*.yml; cat > "$T/cw/courses/a.yml"; }
readable() { /usr/bin/python3 "$ROOT/bin/coursework-python" due --days 400 > /dev/null 2>&1; }
due1="$(on 1)"; due2="$(on 2)"
closes() {  # label, name to finish, then the text that has to still be there
  usc done "$2" > /dev/null 2>"$T/err"; rc=$?
  if [ "$rc" = 0 ] && readable && ! /usr/bin/python3 "$ROOT/bin/coursework-python" due --days 400 | grep "$2" > /dev/null && { [ -z "${3:-}" ] || grep -qF "$3" "$T/cw/courses/a.yml"; }
  then ok "$1"; else no "$1: rc=$rc $(cat "$T/err") $(cat "$T/cw/courses/a.yml")"; fi
}
one <<YML
code: A 1
deliverables:
  - name: Blank
    due: $due1

    status: todo
YML
closes "a blank line inside the row" Blank
one <<YML
code: A 1
deliverables:
  - name: Comment
    due: $due1
# moved by the prof
    status: todo
YML
closes "a column 0 comment inside the row" Comment "# moved by the prof"
one <<YML
code: A 1
deliverables:
  - name: Nested
    due: $due1
    rubric:
      status: draft
    status: todo
YML
closes "a nested status stays, the row's own changes" Nested "status: draft"
one <<YML
code: A 1
deliverables:
  - name: Noted
    due: $due1
    notes: |
      status: ask the TA

      second paragraph
    status: todo
YML
closes "a note that says status stays" Noted "status: ask the TA"
one <<YML
code: A 1
deliverables:
  - name: Noted
    due: $due1
    notes: |
      first

      second
YML
usc hours Noted 2 > /dev/null; readable && grep -q '^    hours: 2' "$T/cw/courses/a.yml" && ok "hours goes after a two paragraph note" || no "note hours: $(cat "$T/cw/courses/a.yml")"
one <<YML
code: A 1
grading:
  - name: Midterm
    weight: 30
deliverables:
  - name: Midterm
    due: $due1
    status: todo
YML
usc done Midterm > /dev/null; [ "$(/usr/bin/python3 "$ROOT/bin/coursework-python" due --days 30 --json | grep -c Midterm)" = 0 ] && [ "$(sed -n 4p "$T/cw/courses/a.yml")" = "    weight: 30" ] && [ "$(sed -n 5p "$T/cw/courses/a.yml")" = "deliverables:" ] \
  && ok "a grading row of the same name is left alone" || no "grading: $(cat "$T/cw/courses/a.yml")"
one <<YML
code: A 1
deliverables:
  - name: Response
    due: $(on -20)
    status: done
    hours: 9
  - name: Response
    due: $due1
    status: todo
    hours: 1
  - name: Response
    due: $due2
    status: todo
    hours: 5
YML
out="$(usc week --hours 40)"; has '^This needs 6 hours.' && ok "same-named rows keep their own hours" || no "own hours: $out"
out="$(usc done Response)"; has "due " && [ "$(grep -c 'status: done' "$T/cw/courses/a.yml")" = 2 ] && [ "$(sed -n 9p "$T/cw/courses/a.yml")" = "    status: done" ] \
  && ok "a repeated name closes the soonest unfinished row" || no "repeat: $out $(cat "$T/cw/courses/a.yml")"
one <<YML
code: A 1
deliverables:
  - name: Twin
    due: $due1
  - name: Twin
    due: $due1
YML
before="$(cat "$T/cw/courses/a.yml")"; out="$(usc done Twin 2>&1)"; rc=$?
[ "$rc" = 1 ] && has 'unchanged' && [ "$before" = "$(cat "$T/cw/courses/a.yml")" ] && ok "two identical rows refuse and write nothing" || no "twin: rc=$rc $out"
one <<YML
code: A 1
deliverables:
  - { name: Flow, due: $due1 }
YML
before="$(cat "$T/cw/courses/a.yml")"; out="$(usc done Flow 2>&1)"; rc=$?
[ "$rc" = 0 ] && grep -q 'status: done' "$T/cw/courses/a.yml" && readable && ok "a row written on one line gets edited too" || no "flow: rc=$rc $out $(cat "$T/cw/courses/a.yml")"
one <<YML
code: A 1
deliverables:
  - { name: "Flow Two", due: $due1, status: todo, notes: "status: leave this" }
  - { name: "Flow Two v2", due: $due2, status: todo }
YML
usc done "Flow Two" > /dev/null; grep -q 'name: "Flow Two", due: '"$due1"', status: done, notes: "status: leave this"' "$T/cw/courses/a.yml" && grep -q 'Flow Two v2.*status: todo' "$T/cw/courses/a.yml" && ok "only that row's own status changes" || no "flow two: $(cat "$T/cw/courses/a.yml")"
one <<YML
code: A 1
deliverables:
  - { name: "Odd }", due: $due1 }
YML
before="$(cat "$T/cw/courses/a.yml")"; usc done "Odd }" > /dev/null 2>&1; readable && ok "a brace inside a name can't break the ledger" || no "odd: $(cat "$T/cw/courses/a.yml")"
printf 'code: A 1\r\ndeliverables:\r\n  - name: Crlf\r\n    due: %s\r\n    status: todo\r\n' "$due1" > "$T/cw/courses/a.yml"
usc done Crlf > /dev/null; [ "$(grep -c $'\r$' "$T/cw/courses/a.yml")" = 5 ] && grep -q 'status: done' "$T/cw/courses/a.yml" && ok "Windows line endings stay" || no "crlf: $(od -c "$T/cw/courses/a.yml" | head -3)"
printf 'code: A 1\n# Caf\xe9 notes\ndeliverables:\n  - name: Latin\n    due: %s\n    status: todo\n' "$due1" > "$T/cw/courses/a.yml"
usc done Latin > /dev/null; grep -q 'status: done' "$T/cw/courses/a.yml" && LC_ALL=C grep -q $'Caf\xe9' "$T/cw/courses/a.yml" && ok "a byte that isn't UTF-8 survives the write" || no "latin"
ls -A "$T/cw/courses" | grep usc-tmp > /dev/null && no "a temp file was left" || ok "no temp file left behind"

# Same name in two courses, and whole-word matching.
rm -f "$T/cw/courses/"*.yml
printf 'code: FILM 101\ndeliverables:\n  - name: Quiz 3\n    due: %s\n  - name: Collaboration Essay\n    due: %s\n' "$due1" "$due2" > "$T/cw/courses/a.yml"
printf 'code: DANC 150\ndeliverables:\n  - name: Quiz 3\n    due: %s\n' "$due2" > "$T/cw/courses/b.yml"
out="$(usc done 'Quiz 3' 2>&1)"; [ $? = 1 ] && has "usc done 'FILM 101 Quiz 3'" && ok "a shared name lists a command that works" || no "shared: $out"
out="$(usc today)"; has "usc done 'FILM 101 Quiz 3'" && ok "today prints the command that works" || no "today shared: $out"
usc done 'FILM 101 Quiz 3' > /dev/null; grep -q 'status: done' "$T/cw/courses/a.yml" && ! grep -q 'status: done' "$T/cw/courses/b.yml" && ok "course plus name closes that course's row" || no "qualified: $(cat "$T/cw/courses/a.yml")"
out="$(usc done lab 2>&1)"; [ $? = 1 ] && has 'Nothing unfinished' && ok "lab doesn't match Collaboration" || no "lab: $out"
out="$(usc done '' 2>&1)"; [ $? = 1 ] && has 'Say which' && ok "an empty name closes nothing" || no "empty: $out"
out="$(usc hours Collaboration 0.00001 2>&1)"; [ $? = 2 ] && ok "hours too small to store is refused" || no "tiny: $out"

# Odd values read as data, never a traceback.
rm -f "$T/cw/courses/"*.yml
printf 'code: 101\ndeliverables:\n  - name: 2026\n    due: %s\n  - name: abc\n    due: %s\n  - name: [a, b]\n    due: %s\n    hours: 2\n' "$due1" "$due1" "$due1" > "$T/cw/courses/a.yml"
printf 'code: B 2\ndeliverables: 5\n' > "$T/cw/courses/b.yml"
out="$(usc today 2>&1)"; ! has Traceback && has '^Your block:' && ok "numbers and lists as names don't crash today" || no "odd today: $out"
out="$(usc week --hours 10 2>&1)"; ! has Traceback && ok "or the week" || no "odd week: $out"
out="$(usc done 2026 2>&1)"; ! has Traceback && ok "or done" || no "odd done: $out"

# Float error and dates it can't read.
rm -f "$T/cw/courses/"*.yml
printf 'code: A 1\ndeliverables:\n  - name: One\n    due: %s\n    hours: 1.1\n  - name: Two\n    due: %s\n    hours: 2.2\n' "$(on 6)" "$(on 6)" > "$T/cw/courses/a.yml"
out="$(usc week --hours 3.3)"; has '^It fits' && ! has 'e-' && ok "float error isn't a shortfall" || no "float: $out"
printf 'code: A 1\ndeliverables:\n  - name: Whole\n    due: %s\n    hours: 61\n' "$(on 6)" > "$T/cw/courses/a.yml"
out="$(usc week --hours 61)"; has '^It fits' && ok "61 hours fits 61 hours due on day 7" || no "61: $out"
printf 'code: A 1\ndeliverables:\n  - name: Timed\n    due: 2026-11-06 23:59\n  - name: American\n    due: 11/07/2026\n' > "$T/cw/courses/a.yml"
out="$(usc week --hours 10)"; has 'no date I can read: 2' && ok "a date it can't read is said, never silently zero" || no "dates: $out"

# A title is someone else's text, and first steps get pasted into a shell.
printf 'code: A 1\ndeliverables:\n  - name: Budget $(touch %s/pwned) Memo\n    due: %s\n' "$T" "$due1" > "$T/cw/courses/a.yml"
out="$(usc today)"; line="$(grep '^First step' <<<"$out" | sed 's/^[^`]*`//;s/`.*$//')"
( brightspace() { printf '%s\n' "$@"; }; eval "$line" > /dev/null )
[ ! -e "$T/pwned" ] && ok "a title can't run when the first step is pasted" || no "ran: $line"

# An escape sequence in a title never reaches the terminal, and the printed
# command still finishes the row.
printf 'code: A 1\ndeliverables:\n  - name: "Esc\033]52;c;AAAA\007 Quiz"\n    due: %s\n    status: todo\n' "$due1" > "$T/cw/courses/a.yml"
out="$(usc today 2>&1)"; has '^Your block:' && ! LC_ALL=C grep -q $'\033' <<<"$out" && ! LC_ALL=C grep -q $'\007' <<<"$out" && ok "control bytes in a title don't print" || no "escape: $(od -c <<<"$out" | head -5)"
out="$(usc done nope 2>&1)"; ! LC_ALL=C grep -q $'\033' <<<"$out" && ok "or reach stderr" || no "stderr escape"
line="$(usc today | grep '^Finished' | sed 's/^Finished it? Run: //')"
( eval "$line" > /dev/null 2>"$T/err" ); [ "$(grep -c 'status: done' "$T/cw/courses/a.yml")" = 1 ] && LC_ALL=C grep -q $'\033' "$T/cw/courses/a.yml" && ok "the printed command closes the row and the ledger keeps its text" || no "esc done: $line $(cat "$T/err")"

# Two rows that print the same: the command today prints closes the row today showed.
printf 'code: A 1\ndeliverables:\n  - name: "Quiz\033 3"\n    due: %s\n    status: todo\n  - name: "Quiz 3"\n    due: %s\n    status: todo\n' "$due1" "$due2" > "$T/cw/courses/a.yml"
line="$(usc today | grep '^Finished' | sed 's/^Finished it? Run: //')"
( eval "$line" > /dev/null 2>"$T/err" ); [ "$(sed -n 5p "$T/cw/courses/a.yml")" = "    status: done" ] && [ "$(sed -n 8p "$T/cw/courses/a.yml")" = "    status: todo" ] \
  && ok "rows that print the same close in the order today shows them" || no "lookalike: $line $(cat "$T/err") $(cat "$T/cw/courses/a.yml")"
exit "$fail"
