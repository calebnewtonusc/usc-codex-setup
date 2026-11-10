#!/bin/bash
# The name scan has to catch a phone number however it's written, and leave other numbers alone.
HERE="$(cd "$(dirname "$0")/../.." && pwd)"; T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
mkdir -p "$T/repo/tests" "$T/brain"
cp "$HERE/tests/name-scan.sh" "$T/repo/tests/"
printf 'Sam, +1 310 555 0142\n' > "$T/brain/people.md"
printf 'phone 323-555-0177\n' > "$T/brain/identity.md"
git -C "$T/repo" init -q
fail=0
scan() { NAME_SCAN_PEOPLE="$T/brain/people.md" bash "$T/repo/tests/name-scan.sh"; }
for form in '+13105550142' '310.555.0142' '(310) 555-0142' '1-310-555-0142' '3235550177' \
  '2026-11-06 310-555-0142' '2026-11-06-3105550142' '323-555-0100, 310-555-0142 and more' '323 555 0100 3105550142' \
  'Text me at 310.555.0142.' '310 - 555 - 0142' '310   555   0142'; do
  printf 'call %s\n' "$form" > "$T/repo/note.md"
  if scan >/dev/null; then echo "  FAIL missed $form"; fail=1; else echo "  ok   caught $form"; fi
done
for other in 'order 3105550143 and page 310' 'id 43105550142' 'id 31055501429'; do
  printf '%s\n' "$other" > "$T/repo/note.md"
  if scan >/dev/null; then echo "  ok   passes: $other"; else echo "  FAIL flagged: $other"; fail=1; fi
done
# An allowance covers names only, and only the names it lists.
rm -f "$T/repo/note.md"
printf '**Zorblax Quimby**, a friend, zq@example.com\n' >> "$T/brain/people.md"
R="$T/repo/claude/skills/interface/research"; mkdir -p "$R"
printf 'Zorblax says so\n' > "$R/05-taste.md"
if scan >/dev/null; then echo "  FAIL missed a new name in an allowed file"; fail=1; else echo "  ok   new name in an allowed file"; fi
# Built in two parts so this test file doesn't trip the real scan.
listed="Gra""ham"; printf '**%s Quimby**, a friend\n' "$listed" >> "$T/brain/people.md"
printf '%s says so\n' "$listed" > "$R/05-taste.md"
if scan >/dev/null; then echo "  ok   a listed scholar passes"; else echo "  FAIL flagged a listed scholar"; fail=1; fi
printf 'call 310-555-0142\n' > "$R/05-taste.md"
if scan >/dev/null; then echo "  FAIL missed a phone in an allowed file"; fail=1; else echo "  ok   phone in an allowed file"; fi
printf 'write zq@example.com\n' > "$T/repo/SOURCES.md"; rm -f "$R/05-taste.md"
if scan >/dev/null; then echo "  FAIL missed an email in a whole-file allowance"; fail=1; else echo "  ok   email in a whole-file allowance"; fi
exit $fail
