#!/bin/bash
# Milestone 1: an invented student's fresh Mac goes install, lockin, a full week.
# Each numbered section is the same numbered item in SPEC.md's Milestone 1.
#
# No Node, Homebrew or Chewbacca on PATH, no network, no real Chrome profile.
# Brightspace is a fixture, Chrome is a scratch folder, `open` and `osascript`
# are fakes that log. PDF text still comes from the real PDFKit, because a fresh
# Mac has it and a fake would prove nothing about reading a syllabus.
#
# "Sunday" is whatever day this runs. HALL_TODAY walks the weekdays after it,
# so every date is relative and the test passes on any day of the year.
set -uo pipefail
ROOT="${1:-$(cd "$(dirname "$0")/.." && pwd)}"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
fail=0; ok() { echo "  ok   $1"; }; no() { echo "  FAIL $1"; fail=1; }
has() { grep -qF -- "$1" <<<"$out"; }
PY=/usr/bin/python3
export SHELL=/bin/zsh HOME="$T/home" CHEWBACCA_CHROME_DIR="$T/chrome" BRIGHTSPACE_STATE="$T/state" \
  BRIGHTSPACE_DELAY=0,0 CHEWBACCA_CHROME_SAFE_KEY=fake-safe-storage CHEWBACCA_SIGNIN_WAIT=1
unset COURSEWORK_DIR CHEWIE_CHROME_PROFILE CHEWBACCA_ROOT CHEWBACCA_BRAIN_DIR CHEWBACCA_NO_OPEN BRIGHTSPACE_FIXTURE HALL_TODAY
mkdir -p "$HOME" "$T/chrome/Profile 2" "$T/fake"
: > "$T/opened"
printf '#!/bin/sh\necho "open $*" >> "%s/opened"\n' "$T" > "$T/fake/open"
printf '#!/bin/sh\necho "osascript $*" | tr "\\n" " " >> "%s/opened"; echo >> "%s/opened"; echo 4242\n' "$T" "$T" > "$T/fake/osascript"
chmod +x "$T/fake/open" "$T/fake/osascript"
on() { $PY -c "import datetime as d,sys; print(d.date.today()+d.timedelta(days=int(sys.argv[1])))" "$1"; }
tree() { (cd "$HOME/coursework" && find . -type f -exec cksum {} + | sort); }

# ── 1. Install puts usc, coursework, brightspace, hall on PATH and nothing else
PATH=/usr/bin:/bin:/usr/sbin:/sbin bash "$ROOT/install.sh" > "$T/install.log" 2>&1 || no "install.sh failed: $(cat "$T/install.log")"
export PATH="$T/fake:$HOME/.local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
[ "$(ls "$HOME/.local/bin" | tr '\n' ' ')" = "brightspace coursework hall meeting-live room-capture usc " ] && ok "1. install adds exactly usc, coursework, brightspace and hall" || no "1. installed: $(ls "$HOME/.local/bin")"
missing=1; for tool in node npm brew chewbacca; do command -v "$tool" > /dev/null && { missing=0; no "1. $tool is reachable, so this isn't a fresh Mac"; }; done
[ "$missing" = 1 ] && ok "1. no Node, Homebrew or Chewbacca to lean on"

# ── The student's Chrome and Brightspace ─────────────────────────────────────
$PY - "$T/chrome/Profile 2/Cookies" <<'PY'
import hashlib, sqlite3, subprocess, sys, time
key = hashlib.pbkdf2_hmac("sha1", b"fake-safe-storage", b"saltysalt", 1003, 16)
pt = b"\xff" * 32 + b"invented-session"
pt += bytes([16 - len(pt) % 16]) * (16 - len(pt) % 16)
blob = b"v10" + subprocess.run(["/usr/bin/openssl", "enc", "-e", "-aes-128-cbc", "-K", key.hex(),
                                "-iv", (b" " * 16).hex(), "-nopad"], input=pt, capture_output=True, check=True).stdout
c = sqlite3.connect(sys.argv[1])
c.execute("create table cookies(host_key text, name text, encrypted_value blob, last_access_utc int)")
c.execute("insert into cookies values (?,?,?,?)", ("brightspace.usc.edu", "d2lSessionVal", blob, int(time.time() * 1e6)))
c.commit()
PY
$PY - "$T/fixture.json" <<'PY'
import datetime as d, json, sys
now = d.datetime.now(d.timezone.utc)
iso = lambda days: (now + d.timedelta(days=days)).strftime("%Y-%m-%dT%H:%M:%S.000Z")
enr = lambda i, n: {"OrgUnit": {"Id": i, "Name": n, "Code": n.split()[0]}, "Access": {"IsActive": True}}
cal = lambda *rows: {"Objects": [{"Title": t, "StartDateTime": iso(n)} for t, n in rows]}
grade = lambda n, a, b: {"GradeObjectName": n, "PointsNumerator": a, "PointsDenominator": b, "DisplayedGrade": f"{a} / {b}"}
news = lambda t, x, n: {"Title": t, "Body": {"Text": x, "Html": ""}, "StartDate": iso(n), "IsPublished": True}
def topic(i, title, url):
    return {"TopicId": i, "Title": title, "TypeIdentifier": "File", "Url": url}
def pdf(lines):
    # A real PDF with an xref table, which PDFKit insists on.
    body = "BT /F1 11 Tf 14 TL 50 740 Td " + " ".join(f"({l}) Tj T*" for l in lines) + " ET"
    objs = ["<< /Type /Catalog /Pages 2 0 R >>", "<< /Type /Pages /Kids [3 0 R] /Count 1 >>",
            "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Contents 4 0 R /Resources << /Font << /F1 5 0 R >> >> >>",
            f"<< /Length {len(body)} >>\nstream\n{body}\nendstream", "<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>"]
    out, offs = "%PDF-1.4\n", []
    for i, o in enumerate(objs, 1):
        offs.append(len(out)); out += f"{i} 0 obj\n{o}\nendobj\n"
    x = len(out)
    out += f"xref\n0 {len(objs) + 1}\n0000000000 65535 f \n" + "".join(f"{o:010d} 00000 n \n" for o in offs)
    return out + f"trailer << /Size {len(objs) + 1} /Root 1 0 R >>\nstartxref\n{x}\n%%EOF\n"
E = {"Items": [enr(801, "20263_40001 FILM-101: Intro to Film"), enr(802, "20263_40002 BISC-120: General Biology"),
               enr(803, "20263_40003 BISC-120: General Biology"), enr(804, "20263_40004 PSYC-100: Intro Psych"),
               enr(700, "20253_39999 GESM-120: Last Spring")], "PagingInfo": {"HasMoreItems": False}}
syllabus = pdf(["FILM 101 Introduction to Film", "Tue Thu 10:00am-11:20am SCA 108", "Office hours Wed 1-2pm SCA 210",
                "Students are allowed 2 absences.", "Grading", "Scene Paper 30%", "Midterm 30%", "Final Film 40%", "Total 100%"])
fx = {
  "/lp/1.63/enrollments/myenrollments/": E,
  "/lp/1.43/enrollments/myenrollments/?orgUnitTypeId=3&pageSize=100": E,
  "/le/1.99/801/calendar/events/myEvents/": cal(("Scene Paper", 5)),
  "/le/1.99/802/calendar/events/myEvents/": cal(("Weekly Quiz 6", 2), ("Midterm 2", 8)),
  "/le/1.99/803/calendar/events/myEvents/": cal(("Lab 7 Prelab", 3)),
  "/le/1.99/804/calendar/events/myEvents/": cal(("Chapter 5 Reading", 1), ("Discussion Post 4", 4)),
  "/le/1.99/700/calendar/events/myEvents/": cal(("Last spring essay", 2)),
  "/le/1.99/801/content/toc": {"Modules": [{"Title": "Course Info", "Topics": [
      topic(9001, "FILM 101 Syllabus", "/c/syllabus.pdf"), topic(9002, "Montage notes", "/c/montage.txt")], "Modules": []}]},
  "/le/1.99/802/content/toc": {"Modules": [{"Title": "Slides", "Topics": [topic(9101, "Cell notes", "/c/cell.txt")], "Modules": []}]},
  "/le/1.99/803/content/toc": {"Modules": []},
  "/le/1.99/804/content/toc": {"Modules": [{"Title": "Notes", "Topics": [topic(9201, "Memory notes", "/c/memory.txt")], "Modules": []}]},
  "/le/1.99/801/content/topics/9001/file": syllabus,
  "/le/1.99/801/content/topics/9002/file": "Montage review: cuts make meaning\n",
  "/le/1.99/802/content/topics/9101/file": "Cell review: the membrane is a barrier\n",
  "/le/1.99/804/content/topics/9201/file": "Memory review: encoding, storage, retrieval\n",
  "/le/1.75/801/dropbox/folders/": [{"Id": 51, "Name": "Scene Paper"}],
  "/le/1.75/801/dropbox/folders/51": {"Id": 51, "Name": "Scene Paper", "CustomInstructions": {"Text": "Analyze one scene in 800 words.", "Html": ""}},
  "/le/1.75/802/dropbox/folders/": [], "/le/1.75/804/dropbox/folders/": [],
  "/le/1.75/803/dropbox/folders/": [{"Id": 52, "Name": "Lab 7 Prelab"}],
  "/le/1.75/803/dropbox/folders/52": {"Id": 52, "Name": "Lab 7 Prelab", "CustomInstructions": {"Text": "Answer the prelab questions.", "Html": ""}},
  "/le/1.99/801/news/": [news("Screening moved", "The screening is in SCA 112.", -1)],
  "/le/1.99/802/news/": [news("Midterm 2 room", "Midterm 2 is in SGM 123.", -2)],
  "/le/1.99/803/news/": [],
  "/le/1.99/804/news/": [news("Groups posted", "Team 7 is Jordan and Sam.", -3)],
  "/le/1.99/801/grades/values/myGradeValues/": [],  # released on Friday, below
  "/le/1.99/802/grades/values/myGradeValues/": [], "/le/1.99/803/grades/values/myGradeValues/": [],
  "/le/1.99/804/grades/values/myGradeValues/": [],
}
json.dump(fx, open(sys.argv[1], "w"))
PY
export BRIGHTSPACE_FIXTURE="$T/fixture.json"

# ── 2. `usc lockin` lists their courses and what's due first, writes nothing ─
out="$(usc lockin 2>&1)"
has "FILM-101" && has "BISC-120" && has "PSYC-100" && ! has "GESM" && ok "2. lockin lists three current courses, never last term's" || no "2. courses: $out"
has "Start with: PSYC-100 Chapter 5 Reading" && ok "2. lockin names what's due first" || no "2. first: $out"
[ ! -e "$HOME/coursework/courses" ] && [ ! -e "$HOME/coursework/slides" ] && ok "2. lockin writes nothing" || no "2. wrote: $(ls -R "$HOME/coursework")"

# ── 3. `usc lockin --apply` seeds, pulls and fills, and a rerun changes nothing
out="$(usc lockin --apply 2>&1)" || no "3. lockin --apply failed: $out"
[ "$(ls "$HOME/coursework/courses" | tr '\n' ' ')" = "bisc-120.yml film-101.yml psyc-100.yml " ] && ok "3. a ledger per course" || no "3. ledgers: $(ls "$HOME/coursework/courses")"
grep -q 'Lab 7 Prelab' "$HOME/coursework/courses/bisc-120.yml" && ok "3. the lab merges into its course" || no "3. lab: $(cat "$HOME/coursework/courses/bisc-120.yml")"
[ "$(find "$HOME/coursework/slides" -type f -not -name .manifest.json | wc -l | tr -d ' ')" = 4 ] && ok "3. every visible file pulled" || no "3. files: $(find "$HOME/coursework/slides" -type f)"
oh="$(coursework show film --json | $PY -c 'import json,sys; i=json.load(sys.stdin)[0]["instructor"]; print(i["office_hours"], "|", i["office_hours_source"])' 2>&1)"
[ "$oh" = "Wed 1-2pm SCA 210 | FILM 101 Syllabus.pdf, page 1" ] && ok "3. office hours come from the syllabus, with the page" || no "3. office hours: $oh"
before="$(tree)"; usc lockin --apply > /dev/null 2>&1
[ "$before" = "$(tree)" ] && ok "3. a rerun changes nothing" || no "3. rerun changed: $(diff <(echo "$before") <(tree))"

# ── 4. Signed out: one BLOCKED line and one sign-in page, once across two runs
[ -s "$T/opened" ] && no "4. a page opened while signed in: $(cat "$T/opened")"
SAVED="$CHEWBACCA_CHROME_DIR"; export CHEWBACCA_CHROME_DIR="$T/chrome-out"
mkdir -p "$T/chrome-out/Profile 3"
printf '{"profile":{"info_cache":{"Default":{"user_name":"me@gmail.com"},"Profile 3":{"user_name":"trojan@usc.edu"}}}}' > "$T/chrome-out/Local State"
( unset BRIGHTSPACE_FIXTURE; usc lockin > "$T/out1" 2>&1; echo $? > "$T/rc1"; usc lockin > /dev/null 2>&1 )
out="$(cat "$T/out1")"
[ "$(cat "$T/rc1")" = 3 ] && [ "$(grep -c '^BLOCKED' <<<"$out")" = 1 ] && ok "4. signed out is one BLOCKED line" || no "4. signed out: rc=$(cat "$T/rc1") $out"
[ "$(grep -c 'brightspace.usc.edu' "$T/opened")" = 1 ] && ok "4. one sign-in page, once across two runs" || no "4. opened: $(cat "$T/opened")"
export CHEWBACCA_CHROME_DIR="$SAVED"

# ── 5. `coursework due`, `grade` and `attendance` run with no Node ───────────
out="$(coursework due --days 14 2>&1)"; rc=$?
[ "$rc" = 0 ] && has "Chapter 5 Reading" && ok "5. coursework due runs" || no "5. due: rc=$rc $out"
out="$(coursework grade film 2>&1)"; rc=$?; [ "$rc" = 0 ] && has "FILM 101" && ! has "85.0%" && ok "5. coursework grade runs, with nothing released yet" || no "5. grade: rc=$rc $out"
grep -q 'name: "Final Film"' "$HOME/coursework/courses/film-101.yml" && ok "5. the syllabus filled the grading parts" || no "5. grading: $(cat "$HOME/coursework/courses/film-101.yml")"
out="$(coursework attendance film --json 2>&1)"; rc=$?
[ "$rc" = 0 ] && [ "$($PY -c 'import json,sys; print(json.load(sys.stdin)[0]["allowed"])' <<<"$out" 2>&1)" = 2 ] && ok "5. coursework attendance knows the 2 free absences from the syllabus" || no "5. attendance: rc=$rc $out"

# ── 6. Sunday: the hours the week needs against the hours they gave ──────────
out="$(usc week)"; has "This needs 8 hours." && has "usc week --hours" && ok "6. the week adds up, then asks for their hours" || no "6. ask: $out"
has "Midterm 2" && no "6. next week's midterm counted in this week: $out"
has "Coming the week after: 1 due, 6 hours." && ok "6. next week's midterm is still on the screen" || no "6. next week: $out"
out="$(usc week --hours 5)"; has "It doesn't fit: you're short 3 hours." && ok "6. says so when it doesn't fit" || no "6. short: $out"
out="$(usc week --hours 20)"; has "It fits, with 12 hours left." && ok "6. says so when it fits" || no "6. fits: $out"

# ── 7. Every weekday: one block and its first step ───────────────────────────
n=0
for want in "PSYC 100, Chapter 5 Reading" "BISC 120, Weekly Quiz 6" "BISC 120, Lab 7 Prelab" "PSYC 100, Discussion Post 4" "FILM 101, Scene Paper"; do
  n=$((n + 1)); export HALL_TODAY="$(on "$n")"
  out="$(usc today 2>&1)"
  if [ "$(grep -c '^Your block:' <<<"$out")" = 1 ] && has "Your block: $want" && [ "$(grep -c '^First step:' <<<"$out")" = 1 ]; then
    ok "7. weekday $n: one block, $want"
  else
    no "7. weekday $n wanted $want: $out"
  fi
  # The first step has to work when pasted, the part a screen check can't see.
  cmd="$(grep '^First step:' <<<"$out" | sed -n 's/^[^`]*`\([^`]*\)`.*/\1/p')"
  if [ -n "$cmd" ]; then
    if result="$(eval "$cmd" 2>&1)" && [ -n "$result" ]; then ok "7. weekday $n: its first step runs: $cmd"; else no "7. weekday $n: \`$cmd\` failed: $result"; fi
  fi
  done_cmd="$(grep '^Finished it?' <<<"$out" | sed 's/^Finished it? Run: //')"
  eval "$done_cmd" > /dev/null 2>"$T/err" || no "7. weekday $n: \`$done_cmd\` failed: $(cat "$T/err")"
done
unset HALL_TODAY
out="$(usc today)"; has "Your block: BISC 120, Midterm 2" && ok "7. a finished week leaves the midterm next" || no "7. after: $out"

# ── 8. Mid-week: news and search answer from every course ────────────────────
out="$(brightspace news --days 7 2>&1)"
has "SCA 112" && has "SGM 123" && has "Team 7" && ok "8. brightspace news reads every course" || no "8. news: $out"
out="$(usc read --find review 2>&1)"
has "FILM-101/" && has "BISC-120/" && has "PSYC-100/" && ok "8. usc read --find answers from every course, naming the file" || no "8. find: $out"

# ── 9. Friday: released scores land on the ledger, and the grade adds up ─────
$PY - "$BRIGHTSPACE_FIXTURE" <<'PY'
import json, sys
fx = json.load(open(sys.argv[1]))
fx["/le/1.99/801/grades/values/myGradeValues/"] = [{"GradeObjectName": "Scene Paper", "PointsNumerator": 85, "PointsDenominator": 100, "DisplayedGrade": "85 / 100"}]
json.dump(fx, open(sys.argv[1], "w"))
PY
out="$(usc grades --apply 2>&1)"; has "scored" && ok "9. usc grades --apply writes the released score" || no "9. grades: $out"
grep -q 'score: 85' "$HOME/coursework/courses/film-101.yml" && ok "9. the 85 is on the ledger" || no "9. ledger: $(cat "$HOME/coursework/courses/film-101.yml")"
out="$(coursework grade film 2>&1)"; has "85.0%" && ok "9. coursework grade adds it up" || no "9. grade: $out"
before="$(tree)"; usc grades --apply > /dev/null 2>&1; [ "$before" = "$(tree)" ] && ok "9. a rerun writes nothing" || no "9. grades rerun changed the ledger"

# ── 10. Nothing is keyed to one real person ──────────────────────────────────
out="$(bash "$ROOT/tests/portable.sh" "$ROOT" 2>&1)" && ok "10. tests/portable.sh finds no real person's ids, paths or names" || no "10. $out"
extra="$(ls -A "$HOME" | grep -vxE '\.local|\.hall|\.claude|coursework|\.zshrc')"
[ -z "$extra" ] && ok "10. nothing written outside ~/.hall, ~/coursework, ~/.local/bin and ~/.zshrc" || no "10. wrote: $extra"
exit "$fail"
