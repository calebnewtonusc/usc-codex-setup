#!/bin/bash
# A USC student on a fresh Mac with only Chrome: install.sh -> their courses ->
# every lecture file -> what's due -> signed out, with no Chewbacca anywhere.
# Ported from Chewbacca's tests/usc_student_e2e.sh, whose comments say what
# each wall was on 2026-10-10. No network, no real Chrome profile, no USC
# system: Brightspace is a fixture, Chrome is a scratch folder, `open` and
# `osascript` are fakes that log.
# No pipefail: `printf | grep -q` fails at random under it when grep quits before printf finishes.
set -u
ROOT="${1:-$(cd "$(dirname "$0")/.." && pwd)}"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
fail=0; ok() { echo "  ok   $1"; }; no() { echo "  FAIL $1"; fail=1; }
NODE_DIR="$(dirname "$(command -v node)")"
export SHELL=/bin/zsh HOME="$T/home" CHEWBACCA_NO_RUNTIME=1 CHEWBACCA_CHROME_DIR="$T/chrome" \
  BRIGHTSPACE_STATE="$T/state" BRIGHTSPACE_DELAY=0,0
mkdir -p "$HOME/.local/bin" "$T/chrome" "$T/fake"
unset COURSEWORK_DIR CHEWIE_CHROME_PROFILE CHEWBACCA_ROOT CHEWBACCA_BRAIN_DIR
# Stock macOS python3 first, the one a fresh Mac has, and an `open` that logs.
printf '#!/bin/sh\necho "$*" >> "%s/opened"\n' "$T" > "$T/fake/open"; chmod +x "$T/fake/open"
# Never the real osascript: it would put a tab in the developer's own Chrome.
printf '#!/bin/sh\necho "osascript $*" | tr "\\n" " " >> "%s/opened"; echo >> "%s/opened"; echo 4242\n' "$T" "$T" > "$T/fake/osascript"; chmod +x "$T/fake/osascript"
: > "$T/opened"
export PATH="$T/fake:$HOME/.local/bin:/usr/bin:/bin:/usr/sbin:/sbin:$NODE_DIR"

# 1. Install: six commands on PATH, nothing else.
PATH=/usr/bin:/bin:/usr/sbin:/sbin bash "$ROOT/install.sh" > "$T/install.log" 2>&1 || no "install.sh exited non-zero: $(tail -3 "$T/install.log")"
grep -q "Next: usc lockin" "$T/install.log" && ok "install ends on the one next command" || no "install log: $(cat "$T/install.log")"
[ "$(ls "$HOME/.local/bin" | tr '\n' ' ')" = "brightspace coursework hall meeting-live room-capture usc " ] && ok "install puts usc, brightspace, coursework and hall on PATH, nothing else" \
  || no "commands installed: $(ls "$HOME/.local/bin")"
command -v chewbacca >/dev/null && no "a chewbacca command is reachable from the student's PATH"
help="$(usc --help 2>&1)"
printf '%s' "$help" | grep -q '^usage: usc ' && ! printf '%s' "$help" | grep -q 'chewbacca' \
  && ok "usc --help names the command the student has, not chewbacca usc" || no "usc --help: $help"
food="$(usc food 2>&1)"; rc=$?
[ "$rc" = 2 ] && printf '%s' "$food" | grep -q "isn't in this install yet" \
  && ok "usc food says it isn't in Hall yet instead of a python traceback" || no "usc food: rc=$rc $food"
# Claude finds Hall's guide, and someone else's folder of that name stays theirs.
[ -s "$HOME/.claude/skills/hall/SKILL.md" ] && [ "$(ls -A "$HOME/.claude/skills")" = hall ] && ok "install gives Claude Hall's guide, in one folder" || no "skill: $(ls -AR "$HOME/.claude" 2>&1)"
mkdir -p "$T/mine/.claude/skills/hall"; echo mine > "$T/mine/.claude/skills/hall/SKILL.md"
HOME="$T/mine" PATH=/usr/bin:/bin:/usr/sbin:/sbin bash "$ROOT/install.sh" > "$T/mine.log" 2>&1
[ "$(cat "$T/mine/.claude/skills/hall/SKILL.md")" = mine ] && grep -q "isn't ours" "$T/mine.log" && ok "a skill named hall that isn't ours stays untouched" || no "overwrote their skill: $(cat "$T/mine.log")"
echo old > "$HOME/.claude/skills/hall/SKILL.md"
PATH=/usr/bin:/bin:/usr/sbin:/sbin bash "$ROOT/install.sh" > /dev/null 2>&1
grep -q "Hall runs on this" "$HOME/.claude/skills/hall/SKILL.md" && ok "a reinstall updates our own guide" || no "reinstall left the old guide"
PATH=/usr/bin:/bin:/usr/sbin:/sbin bash "$ROOT/install.sh" > /dev/null 2>&1 && [ "$(grep -c 'Hall' "$HOME/.zshrc")" = 1 ] \
  && ok "a second install changes nothing and adds PATH once" || no "reinstall: $(cat "$HOME/.zshrc")"
# A Mac still on bash reads ~/.bash_profile, never ~/.zshrc.
mkdir -p "$T/bashhome"
HOME="$T/bashhome" SHELL=/bin/bash PATH=/usr/bin:/bin:/usr/sbin:/sbin bash "$ROOT/install.sh" > /dev/null 2>&1
[ "$(grep -c 'Hall' "$T/bashhome/.bash_profile" 2>/dev/null)" = 1 ] && [ ! -e "$T/bashhome/.zshrc" ] \
  && ok "on a bash Mac, PATH goes in ~/.bash_profile" || no "bash install wrote: $(ls -A "$T/bashhome")"

# 2. A Chrome profile that has used Brightspace, holding the cookie
# the readers need, encrypted the way Chrome does with a fake Keychain secret.
mkdir -p "$T/chrome/Profile 2"
/usr/bin/python3 - "$T/chrome/Profile 2/Cookies" <<'PY'
import hashlib, sqlite3, subprocess, sys, time
key = hashlib.pbkdf2_hmac("sha1", b"fake-safe-storage", b"saltysalt", 1003, 16)
pt = b"\xff" * 32 + b"tommy-session"  # Chrome's 32-byte host hash, not UTF-8
pt += bytes([16 - len(pt) % 16]) * (16 - len(pt) % 16)
blob = b"v10" + subprocess.run(["/usr/bin/openssl", "enc", "-e", "-aes-128-cbc", "-K", key.hex(),
                                "-iv", (b" " * 16).hex(), "-nopad"], input=pt, capture_output=True, check=True).stdout
c = sqlite3.connect(sys.argv[1])
c.execute("create table cookies(host_key text, name text, encrypted_value blob, last_access_utc int)")
c.execute("insert into cookies values (?,?,?,?)", ("brightspace.usc.edu", "d2lSessionVal", blob, int(time.time() * 1e6)))
c.commit()
PY

# The cookie reader on stock python3 with no `cryptography`: openssl decrypts.
CHEWBACCA_CHROME_SAFE_KEY=fake-safe-storage /usr/bin/python3 - "$ROOT/bin/brightspace" <<'PY' \
  && ok "Chrome's Brightspace cookie decrypts on stock python3 with no cryptography package" \
  || no "the cookie reader still needs the cryptography package"
import importlib.machinery, importlib.util, sys
sys.modules["cryptography"] = None  # import fails the way it does on a fresh Mac
loader = importlib.machinery.SourceFileLoader("bs", sys.argv[1])
spec = importlib.util.spec_from_loader("bs", loader); m = importlib.util.module_from_spec(spec); loader.exec_module(m)
assert m.PROFILE == "Profile 2", m.PROFILE
assert m.chrome_cookies() == {"d2lSessionVal": "tommy-session"}, m.chrome_cookies()
PY

# 3. Lock in, against a fixture Brightspace for a student with other courses.
/usr/bin/python3 - "$T/l9.pptx" <<'PY'
import sys, zipfile
with zipfile.ZipFile(sys.argv[1], "w", zipfile.ZIP_DEFLATED) as z:
    z.writestr("ppt/slides/slide1.xml", "<p:sld><a:p><a:r><a:t>Linked lists hold pointers \u2192 next</a:t></a:r></a:p></p:sld>")
    z.writestr("ppt/media/noise.bin", bytes(range(256)) * 64)
PY
/usr/bin/python3 - "$T/fixture.json" "$T/l9.pptx" <<'PY'
import base64, datetime as d, json, sys
now = d.datetime.now(d.timezone.utc)
iso = lambda days: (now + d.timedelta(days=days)).strftime("%Y-%m-%dT%H:%M:%S.000Z")
enr = lambda i, n: {"OrgUnit": {"Id": i, "Name": n}, "Access": {"IsActive": True}}
fx = {
    "/lp/1.63/enrollments/myenrollments/": {"Items": [
        enr(601, "20263_31001 MATH-226: Calculus III"),
        enr(602, "20263_31002 CSCI-104: Data Structures"),
        enr(603, "20263_31003 CSCI-104: Data Structures"),   # the lab, same code
        enr(604, "20263_31004 ITP-115: Python"),
        enr(500, "20253_29999 GESM-110: Last Year"),          # past term, ignored
    ], "PagingInfo": {"HasMoreItems": False}},
    "/le/1.99/601/calendar/events/myEvents/": {"Objects": [
        {"Title": "Midterm 1", "StartDateTime": iso(9)}, {"Title": "HW 4", "StartDateTime": iso(2)}]},
    "/le/1.99/602/calendar/events/myEvents/": {"Objects": [{"Title": "PA 2: Linked Lists", "StartDateTime": iso(1)}]},
    "/le/1.99/603/calendar/events/myEvents/": {"Objects": [{"Title": "Lab 5", "StartDateTime": iso(4)}]},
    "/le/1.99/604/calendar/events/myEvents/": {"Objects": []},
    "/le/1.99/601/content/toc": {"Modules": [{"Title": "Week 6", "Topics": [
        {"TopicId": 7001, "Title": "Lecture 11 Double Integrals", "TypeIdentifier": "File", "Url": "/c/l11.pdf"},
        {"TopicId": 7002, "Title": "Hidden key", "TypeIdentifier": "File", "Url": "/c/key.pdf", "IsHidden": True}]}]},
    "/le/1.99/602/content/toc": {"Modules": [{"Title": "Slides", "Topics": [
        {"TopicId": 7101, "Title": "Lecture 9 Linked Lists", "TypeIdentifier": "File", "Url": "/c/l9.pptx"}]}]},
    "/le/1.99/603/content/toc": {"Modules": []},
    "/le/1.99/604/content/toc": {"Modules": [{"Title": "Notes", "Topics": [
        {"TopicId": 7201, "Title": "Loops", "TypeIdentifier": "File", "Url": "/c/loops.pdf"},
        {"TopicId": 7202, "Title": "Zoom link", "TypeIdentifier": "Link", "Url": "https://usc.zoom.us/j/1"}]}]},
    "/le/1.99/601/content/topics/7001/file": "MATH226 L11 PDF BYTES",
    # A real pptx, served as its exact bytes, so the download and `usc read`
    # are both tested on a file with every byte value in it.
    "/le/1.99/602/content/topics/7101/file": {"base64": base64.b64encode(open(sys.argv[2], "rb").read()).decode()},
    "/le/1.99/604/content/topics/7201/file": "ITP115 LOOPS PDF BYTES",
}
json.dump(fx, open(sys.argv[1], "w"))
PY
export BRIGHTSPACE_FIXTURE="$T/fixture.json"
before=$fail
scan="$(usc lockin 2>&1)"
for want in "Fall 2026: 3 courses" "MATH-226" "CSCI-104" "ITP-115" "Start with: CSCI-104 PA 2: Linked Lists" "would add 3 course file" "3 file(s) to pull"; do
  printf '%s' "$scan" | grep -qF "$want" || no "lockin scan is missing \"$want\": $scan"
done
printf '%s' "$scan" | grep -q GESM && no "last term's course reached lockin"
ls "$HOME/coursework/courses/"*.yml >/dev/null 2>&1 && no "the lockin scan wrote ledger files"
[ -e "$HOME/coursework/slides" ] && no "the lockin scan wrote files"
[ "$fail" = "$before" ] && ok "lockin lists their own courses, what's due first and what it would pull, and writes nothing"

applied="$(usc lockin --apply 2>&1)" || no "lockin --apply exited non-zero: $applied"
[ "$(cat "$HOME/coursework/slides/MATH-226/Week 6/Lecture 11 Double Integrals.pdf" 2>/dev/null)" = "MATH226 L11 PDF BYTES" ] \
  && cmp -s "$HOME/coursework/slides/CSCI-104/Slides/Lecture 9 Linked Lists.pptx" "$T/l9.pptx" \
  && [ -f "$HOME/coursework/slides/ITP-115/Notes/Loops.pdf" ] \
  && ok "every visible lecture file landed in ~/coursework/slides/<CODE>/" || no "files not pulled: $applied"
rd="$(usc read CSCI-104 2>&1)"
printf '%s' "$rd" | grep -q 'Linked lists hold pointers → next' \
  && ok "the pulled pptx arrives byte for byte and usc read finds its slide text" || no "usc read CSCI-104: $rd"
find "$HOME/coursework/slides" -name 'Hidden key*' | grep -q . && no "a hidden file was pulled"
[ -f "$HOME/coursework/courses/csci-104.yml" ] && grep -q 'Lab 5' "$HOME/coursework/courses/csci-104.yml" \
  && grep -q 'source: "Brightspace calendar' "$HOME/coursework/courses/csci-104.yml" \
  && ok "the ledger was built from their enrollment, lecture and lab merged, every item sourced" \
  || no "ledger not seeded: $(ls "$HOME/coursework/courses" 2>&1)"
grep -q 'term: "Fall 2026"' "$HOME/coursework/semester.yml" 2>/dev/null || no "semester.yml not written from the term code"
again="$(usc lockin --apply 2>&1)"
printf '%s' "$again" | grep -q "Pulled 0 file" && printf '%s' "$again" | grep -q "every course already has a file" \
  && ok "a rerun pulls nothing new and overwrites no ledger file" || no "rerun was not idempotent: $again"

# 4. What's due, from the ledger lockin built.
due="$(coursework due --days 14 2>&1)"
first="$(printf '%s\n' "$due" | grep -E 'PA 2|HW 4|Lab 5|Midterm 1' | head -1)"
printf '%s' "$first" | grep -q 'PA 2' && printf '%s' "$due" | grep -q 'Midterm 1' \
  && ok "coursework due reads the new ledger, soonest first" || no "coursework due: $due"
# A fresh Mac has no Node, so the ledger reads can't need it (SPEC M1 item 5).
nonode="$(PATH="$HOME/.local/bin:/usr/bin:/bin:/usr/sbin:/sbin" coursework due --days 14 2>&1)"
[ "$nonode" = "$due" ] && PATH="$HOME/.local/bin:/usr/bin:/bin:/usr/sbin:/sbin" coursework grade >/dev/null 2>&1 \
  && PATH="$HOME/.local/bin:/usr/bin:/bin:/usr/sbin:/sbin" coursework attendance >/dev/null 2>&1 \
  && ok "coursework due, grade and attendance run with no Node on PATH" || no "coursework with no Node: $nonode"
check="$(coursework check 2>&1)"
printf '%s' "$check" | grep -qi 'ai policy' \
  && no "check still mentions an AI policy: AI use is the student's call" || ok "check never mentions an AI policy"
[ -s "$T/opened" ] && no "something opened a page while signed in: $(cat "$T/opened")"

# 5. Signed out: one BLOCKED line, and the one page they need, once. A
# profile with other sites' cookies, its file hours old, is a student who never
# signed in, not a wedged Chrome: "quit Chrome" would hide the sign-in page.
unset BRIGHTSPACE_FIXTURE
rm -rf "$T/chrome/Profile 2"
mkdir -p "$T/chrome/Default"
/usr/bin/python3 -c 'import sqlite3,sys; c=sqlite3.connect(sys.argv[1]); c.execute("create table cookies(host_key text, name text, encrypted_value blob, last_access_utc int)"); c.execute("insert into cookies values (?,?,?,?)", (".google.com","NID",b"",1)); c.commit()' "$T/chrome/Default/Cookies"
touch -t 202601010000 "$T/chrome/Default/Cookies"
# Chrome's Local State says which profile holds the school account. With no
# cookies anywhere, the sign-in page must open THERE, not in Default
# (2026-10-11: Default was a personal Gmail profile and USC sign-on failed).
mkdir -p "$T/chrome/Profile 3"
printf '{"profile":{"info_cache":{"Default":{"user_name":"me@gmail.com"},"Profile 3":{"user_name":"trojan@usc.edu"}}}}' > "$T/chrome/Local State"
export CHEWBACCA_SIGNIN_WAIT=1
out="$(usc lockin 2>&1)"; rc=$?
grep -q -- '-n' "$T/opened" && no "sign-in launched a new browser window: $(cat "$T/opened")" \
  || ok "sign-in never launches a browser window"
[ "$rc" = 3 ] && printf '%s' "$out" | grep -q '^BLOCKED: Brightspace' && ! printf '%s' "$out" | grep -q 'Quit Chrome' \
  && ok "signed out says BLOCKED in one line" || no "signed-out lockin: rc=$rc $out"
usc lockin >/dev/null 2>&1
[ "$(grep -c 'brightspace.usc.edu' "$T/opened")" = 1 ] && ok "only the one sign-in page opened, once, across two runs" \
  || no "open calls: $(cat "$T/opened")"
# Nothing outside the places install and lockin are allowed to write.
find "$HOME/.chewbacca" -type f 2>/dev/null | sed "s|$HOME/||" > "$T/leaked"
extra="$(ls -A "$HOME" | grep -vxE '\.local|\.hall|\.claude|coursework|\.zshrc')"
[ -z "$extra" ] && ok "only ~/.hall, ~/coursework, ~/.local/bin and ~/.zshrc were written" \
  || no "wrote outside its folders: $extra ($(cat "$T/leaked"))"
exit "$fail"
