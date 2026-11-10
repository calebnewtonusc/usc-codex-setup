#!/bin/bash
# `usc read` opens .pptx and .docx from the student's own courses. A lazy
# regex once rescanned the whole slide from every unclosed paragraph tag, so a
# hostile 4 MB file could hang it (security review, 2026-10-28). This builds
# that file and a normal deck, and checks the hostile one finishes in seconds
# and the normal one still reads, entities and slide order intact.
# No pipefail: `printf | grep -q` fails at random under it when grep quits before printf finishes.
set -u
ROOT="${1:-$(cd "$(dirname "$0")/.." && pwd)}"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
fail=0; ok() { echo "  ok   $1"; }; no() { echo "  FAIL $1"; fail=1; }
PY=/usr/bin/python3

$PY - "$T" <<'PY'
import sys, zipfile
T = sys.argv[1]
def deck(name, slides):
    with zipfile.ZipFile(f"{T}/{name}", "w", zipfile.ZIP_DEFLATED) as z:
        for i, xml in enumerate(slides, 1):
            z.writestr(f"ppt/slides/slide{i}.xml", xml)
para = lambda *runs: "<a:p>" + "".join(f'<a:r><a:rPr lang="en-US"/><a:t xml:space="preserve">{r}</a:t></a:r>' for r in runs) + "</a:p>"
deck("normal.pptx", [
    "<p:sld><p:txBody>" + para("Shot ", "types") + para("Wide &amp; close") + "<a:p><a:pPr/></a:p></p:txBody></p:sld>",
    "<p:sld>" + para("Coverage") + "</p:sld>",
] + ["<p:sld>" + para(f"Slide {n}") + "</p:sld>" for n in range(3, 11)])
deck("unclosed.pptx", ["<a:p " * 900_000])
deck("runs.pptx", ["<a:p>" + "<a:t " * 900_000 + "</a:p>"])
deck("huge.pptx", ["<a:p><a:t>" + "x" * 6_000_000 + "</a:t></a:p>"])
PY

read_deck() {  # file -> slide label|text lines, via the code `usc read` runs
  $PY - "$ROOT/bin/chewbacca-usc" "$1" <<'PY'
import sys
from importlib.machinery import SourceFileLoader
usc = SourceFileLoader("usc", sys.argv[1]).load_module()
for i, paras in enumerate(usc.ooxml_parts(sys.argv[2], "ppt/slides/slide", "a:t"), 1):
    print(f"slide {i}|" + " / ".join(paras))
PY
}

out="$(read_deck "$T/normal.pptx" 2>&1)"
[ "$(printf '%s\n' "$out" | head -2)" = "$(printf 'slide 1|Shot types / Wide & close\nslide 2|Coverage')" ] \
  && printf '%s\n' "$out" | tail -1 | grep -qx 'slide 10|Slide 10' \
  && ok "a normal deck reads in slide order, runs joined, entities decoded" || no "normal deck: $out"

for f in unclosed runs; do
  s=$(date +%s)
  out="$(read_deck "$T/$f.pptx" 2>&1)"; rc=$?
  took=$(( $(date +%s) - s ))
  # Seconds, not a tight bound: the old regex ran for minutes on these.
  [ "$rc" = 0 ] && [ "$took" -le 10 ] && ok "$f tags: done in ${took}s with nothing to show" \
    || no "$f tags: rc=$rc after ${took}s: $(printf '%s' "$out" | tail -2)"
done

out="$(read_deck "$T/huge.pptx" 2>&1)"
printf '%s' "$out" | grep -q 'over 5 MB uncompressed' && ok "a slide part over 5 MB is refused, not read" || no "huge part: $(printf '%s' "$out" | tail -2)"
exit "$fail"
