#!/bin/bash
# hall frames, shots, still and doctor on a stock Mac's PATH, with no network.
#
# How the cut finder got its numbers (bin/hall CUT_THRESHOLD, and gridShare and
# gridRatio in bin/lib/hall_film.swift): a real 56 s film reel, 2026-11-06. Color
# alone at 0.25 found 25 cuts and looked right on the sheet, and exact frames
# showed it missed 2 real ones between shots graded alike. Lowering it to 0.05
# found those plus false ones on a moving flower at 4.1 and 4.2 s, so a brightness
# grid went in instead. Real cuts scored 0.138 to 0.28 on the grid against 0.004 to
# 0.011 for motion nearby. That's one reel: no ground truth from any other edit.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
FIX="$ROOT/tests/fixtures/film"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
export HOME="$TMP/home" PATH="/usr/bin:/bin:/usr/sbin:/sbin"
mkdir -p "$HOME"
unset HALL_HOME HALL_FILM_OUT
fail=0
HALL=(/usr/bin/python3 "$ROOT/bin/hall")
ok() { echo "  ok   $1"; }
no() { echo "  FAIL $1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | sed 's/^/       /'; fail=1; }
has() { case "$2" in *"$3"*) ok "$1" ;; *) no "$1" "$2" ;; esac; }
# A clean refusal: nonzero, a sentence, no Python traceback.
refuses() {  # name, expected words, args...
  local name="$1" want="$2"; shift 2
  local out rc
  out="$("${HALL[@]}" "$@" 2>&1)"; rc=$?
  if [ "$rc" = 0 ]; then no "$name: should refuse" "$out"
  elif [[ "$out" == *Traceback* ]]; then no "$name: crashed" "$out"
  elif [[ "$out" != *"$want"* ]]; then no "$name: wrong words" "$out"
  else ok "$name"; fi
}

# The built helper is the source's build, on both kinds of Mac, and no path from
# the Mac that built it is inside.
want="$(cat "$ROOT/bin/lib/hall_film.bin.source")"
got="$(/usr/bin/shasum -a 256 "$ROOT/bin/lib/hall_film.swift" | cut -d' ' -f1)"
[ "$want" = "$got" ] && ok "built helper matches its source" || no "bin/lib/hall_film.swift changed: run tools/build-film"
has "built for Apple Silicon and Intel" "$(/usr/bin/lipo -info "$ROOT/bin/lib/hall_film.bin")" "x86_64 arm64"
leaks="$(LC_ALL=C grep -aoE '/(Users|private|tmp)/[A-Za-z0-9_./-]+' "$ROOT/bin/lib/hall_film.bin" | grep -v '^/private/var/empty$' | head -3)"
[ -z "$leaks" ] && ok "no local paths in the built helper" || no "local paths in the built helper" "$leaks"

# Frames, default place, with a space and an accent in the name.
cp "$FIX/three_shots.mp4" "$TMP/Scène one.mp4"
out="$("${HALL[@]}" frames "$TMP/Scène one.mp4" --count 8 2>&1)"
sheet="$HOME/Movies/Hall/Scène one/frames.jpg"
has "frames says what it read" "$out" "320x180, 24 fps, avc1"
has "frames says how many" "$out" "8 frames on 1 sheet"
[ -s "$sheet" ] && ok "sheet lands in Movies/Hall" || no "no sheet at $sheet" "$out"
width="$(/usr/bin/sips -g pixelWidth "$sheet" 2>/dev/null | awk '/pixelWidth/{print $2}')"
[ "$width" = 1568 ] && ok "sheet is $width wide" || no "sheet width $width"

# A shell with no language set still handles the accent.
out="$(/usr/bin/env -i HOME="$HOME" /usr/bin/python3 "$ROOT/bin/hall" frames "$TMP/Scène one.mp4" --count 2 2>&1)"
has "works with no language set" "$out" "Scène one"

# More frames than fit one sheet become more sheets.
out="$("${HALL[@]}" frames "$FIX/three_shots.mp4" --every 0.1 --out "$TMP/many" 2>&1)"
has "60 frames make 2 sheets" "$out" "60 frames on 2 sheets"
[ -s "$TMP/many/frames-2.jpg" ] && ok "second sheet exists" || no "no second sheet" "$out"

# Shots: the fixture has cuts at 2.0 and 3.5, a fixture with no cuts has none.
out="$("${HALL[@]}" shots "$FIX/three_shots.mp4" --out "$TMP/s" 2>&1)"
has "finds 3 shots" "$out" "3 shots in 0:00:06"
has "says it misses dissolves" "$out" "dissolve"
csv="$(cat "$TMP/s/shots.csv" 2>/dev/null)"
want_csv="shot,in,out,seconds
1,0:00:00:00,0:00:02:00,2.00
2,0:00:02:00,0:00:03:12,1.50
3,0:00:03:12,0:00:06:00,2.50"
[ "$csv" = "$want_csv" ] && ok "shot list has the right in and out points" || no "shot list wrong" "$csv"
[ -s "$TMP/s/shots.jpg" ] && ok "per-shot sheet exists" || no "no per-shot sheet"
out="$("${HALL[@]}" shots "$FIX/one_shot.mp4" --out "$TMP/o" 2>&1)"
has "a moving object in one shot isn't a cut" "$out" "1 shots in"

# A vertical phone clip stays vertical.
out="$("${HALL[@]}" still "$FIX/three_shots_rotated.mov" 1 --out "$TMP/v.jpg" 2>&1)"
has "rotated video comes out rotated" "$out" "180x320"

# Still: full size, at the time asked, in each format, and every way to say a time.
out="$("${HALL[@]}" still "$FIX/three_shots.mp4" 0:03 --out "$TMP/p.png" 2>&1)"
has "still is full size" "$out" "320x180"
[ "$(/usr/bin/sips -g format "$TMP/p.png" | awk '/format/{print $2}')" = png ] && ok "png asked, png written" || no "not a png"
for t in 3 0:03 0:00:03 2.5; do
  out="$("${HALL[@]}" still "$FIX/three_shots.mp4" "$t" --out "$TMP/t.jpg" 2>&1)" && ok "time $t" || no "time $t" "$out"
done

# Everything a person gets wrong gets a sentence.
refuses "missing file" "Can't find" frames "$TMP/nope.mov"
refuses "a folder" "is a folder" shots "$TMP"
: > "$TMP/empty.mp4"; refuses "empty file" "is empty" frames "$TMP/empty.mp4"
echo "not a video" > "$TMP/fake.mp4"; refuses "text renamed .mp4" "macOS can't" frames "$TMP/fake.mp4"
refuses "time past the end" "outside the video" still "$FIX/three_shots.mp4" 99
refuses "time that isn't one" "isn't a time" still "$FIX/three_shots.mp4" soon
refuses "timecode with frames" "has frames" still "$FIX/three_shots.mp4" 0:00:03:12
refuses "bad still format" "has to end in" still "$FIX/three_shots.mp4" 1 --out "$TMP/x.gif"
refuses "every zero" "above 0" frames "$FIX/three_shots.mp4" --every 0
refuses "count zero" "above 0" frames "$FIX/three_shots.mp4" --count 0
refuses "too many frames" "more than anyone" frames "$FIX/three_shots.mp4" --every 0.001
refuses "both every and count" "Pick one" frames "$FIX/three_shots.mp4" --every 1 --count 2
refuses "out on a file" "Can't write" frames "$FIX/three_shots.mp4" --out "$FIX/three_shots.mp4/x"

# The helper is copied out, so a moved Hall folder and an unwritable checkout are fine.
[ -x "$(ls "$HOME"/.hall/cache/hall-film-* | head -1)" ] && ok "helper copied into ~/.hall" || no "helper not in ~/.hall"

# Scanning a video writes nothing beside it.
before="$(ls -a "$FIX" | wc -l)"
"${HALL[@]}" frames "$FIX/three_shots.mp4" --out "$TMP/z" >/dev/null 2>&1
[ "$before" = "$(ls -a "$FIX" | wc -l)" ] && ok "nothing written next to the video" || no "wrote next to the video"

# The plain menu and the guide work with no setup at all.
has "menu lists the tools" "$("${HALL[@]}")" "hall frames"
has "guide prints" "$("${HALL[@]}" guide)" "Hall runs on this student's Mac"
[[ "$("${HALL[@]}" guide)" != name:* ]] && ok "guide drops its header" || no "guide shows its header"
exit "$fail"
