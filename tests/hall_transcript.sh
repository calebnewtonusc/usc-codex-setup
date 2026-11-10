#!/bin/bash
# hall transcript and hall cutout on a stock Mac's PATH, with no network: the
# sound decoding is real, the model download and whisper itself are fakes. The real
# whisper ran by hand on 2026-11-06 on a 9 s spoken clip and got the sentences right
# apart from one misheard word, which is why bin/hall warns about that.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
FIX="$ROOT/tests/fixtures/film"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
export HOME="$TMP/home" PATH="/usr/bin:/bin:/usr/sbin:/sbin"
mkdir -p "$HOME"
unset HALL_HOME HALL_FILM_OUT
fail=0
ok() { echo "  ok   $1"; }
no() { echo "  FAIL $1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | sed 's/^/       /'; fail=1; }
has() { case "$2" in *"$3"*) ok "$1" ;; *) no "$1" "$2" ;; esac; }

has "whisper is built for Apple Silicon and Intel" "$(/usr/bin/lipo -info "$ROOT/bin/lib/whisper.bin")" "x86_64 arm64"
leaks="$(LC_ALL=C grep -aoE '/(Users|private)/[A-Za-z0-9_./-]+' "$ROOT/bin/lib/whisper.bin" | head -3)"
[ -z "$leaks" ] && ok "no local paths in whisper" || no "local paths in whisper" "$leaks"
grep -q "ggml authors" "$ROOT/bin/lib/WHISPER-LICENSE" && ok "whisper's license ships with it" || no "whisper's license is missing"

got="$(/usr/bin/shasum -a 256 "$ROOT/bin/lib/whisper.bin" | cut -d' ' -f1)"
grep -q "binary sha256 $got" "$ROOT/bin/lib/whisper.bin.source" && ok "whisper is the recorded build" || no "whisper changed: run tools/build-whisper"
grep -qF "$(awk '{print $3; exit}' "$ROOT/bin/lib/whisper.bin.source")" "$ROOT/tools/build-whisper" && ok "whisper's record matches the pinned commit" || no "whisper record and build script disagree"

# A copy of Hall with a fake whisper and a fake curl, so the real paths stay real.
CO="$TMP/co"; mkdir -p "$CO/bin/lib" "$TMP/fake"
cp "$ROOT/bin/hall" "$CO/bin/hall"
cp "$ROOT/bin/lib/hall_film.bin" "$ROOT/bin/lib/hall_film.swift" "$CO/bin/lib/"
cat > "$CO/bin/lib/whisper.bin" <<'SH'
#!/bin/bash
# Fake whisper: records its args, writes a transcript or fails on request.
echo "$*" >> "$FAKE_LOG"
while [ $# -gt 0 ]; do [ "$1" = -of ] && of="$2"; [ "$1" = -f ] && wav="$2"; [ "$1" = -ng ] && cpu=1; shift; done
[ -n "${FAKE_FAIL_GPU:-}" ] && [ -z "${cpu:-}" ] && exit 3
[ -n "${FAKE_FAIL_ALL:-}" ] && exit 3
cp "$wav" "$FAKE_WAV"
[ -n "${FAKE_SILENT:-}" ] && { : > "$of.srt"; exit 0; }
printf '1\n00:00:01,000 --> 00:00:03,000\n Light it from the side,\n\n2\n00:01:05,500 --> 00:01:07,000\n  cut to the\n  empty hallway.\n\n' > "$of.srt"
SH
chmod +x "$CO/bin/lib/whisper.bin"
cat > "$TMP/fake/curl" <<'SH'
#!/bin/bash
echo run >> "$FAKE_CURLS"
[ -n "${FAKE_NET_DOWN:-}" ] && exit 7
while [ $# -gt 0 ]; do [ "$1" = -o ] && o="$2"; shift; done
printf '%s' "${FAKE_MODEL:-a pretend model}" > "$o"
SH
chmod +x "$TMP/fake/curl"
export FAKE_LOG="$TMP/log" FAKE_WAV="$TMP/seen.wav" FAKE_CURLS="$TMP/curls"
sed -i '' "s#^CURL = .*#CURL = \"$TMP/fake/curl\"#" "$CO/bin/hall"
good="$(printf 'a pretend model' | /usr/bin/shasum -a 256 | cut -d' ' -f1)"
sed -i '' "s#^MODEL_SHA256 = .*#MODEL_SHA256 = \"$good\"#" "$CO/bin/hall"
H=(/usr/bin/python3 "$CO/bin/hall")
refuses() { local out rc; out="$("${H[@]}" "${@:3}" 2>&1)"; rc=$?
  if [ "$rc" = 0 ] || [[ "$out" == *Traceback* ]] || [[ "$out" != *"$2"* ]]; then no "$1" "$out"; else ok "$1"; fi; }

# A file with no sound never spends the download.
"$(dirname "$0")/../bin/lib/hall_film.bin" probe "$FIX/one_shot.mp4" | grep -q '"audio_tracks":0' || no "fixture one_shot should have no sound"
refuses "no sound says so" "no sound" transcript "$FIX/one_shot.mp4"
[ ! -e "$TMP/curls" ] && ok "no download for a file with no sound" || no "downloaded for a file with no sound"
refuses "missing file" "Can't find" transcript "$TMP/nope.mov"

# A bad download is thrown away and never used.
out="$(FAKE_MODEL="someone else's file" "${H[@]}" transcript "$FIX/three_shots.mp4" --out "$TMP/bad" 2>&1)"
has "a wrong model is refused" "$out" "isn't the right file"
[ -z "$(ls "$HOME/.hall/models" 2>/dev/null)" ] && ok "a wrong model isn't kept" || no "kept a wrong model" "$(ls "$HOME/.hall/models")"
out="$(FAKE_NET_DOWN=1 "${H[@]}" transcript "$FIX/three_shots.mp4" --out "$TMP/bad" 2>&1)"
has "no internet says so" "$out" "Check the internet"

# The real path.
: > "$TMP/curls"
out="$("${H[@]}" transcript "$FIX/three_shots.mp4" --out "$TMP/t" 2>&1)" || no "transcript failed" "$out"
has "warns before the download" "$out" "148 MB"
has "warns on misheard words" "$out" "words nobody said"
txt="$(cat "$TMP/t/transcript.txt" 2>/dev/null)"
want="[0:00:01] Light it from the side,
[0:01:05] cut to the empty hallway."
[ "$txt" = "$want" ] && ok "text has a time on each line" || no "transcript text" "$txt"
[ -s "$TMP/t/transcript.srt" ] && ok "srt kept for Premiere" || no "no srt"
# 6 s at 16 kHz, mono, 16 bit is 192,000 bytes of sound plus a 44 byte header.
head4="$(head -c 4 "$TMP/seen.wav")"
size="$(wc -c < "$TMP/seen.wav" | tr -d ' ')"
[ "$head4" = RIFF ] && [ "$size" -ge 190000 ] && [ "$size" -le 194000 ] && ok "whisper got real 16 kHz sound, $size bytes" || no "sound handed over: $head4 $size"
[ "$(wc -l < "$TMP/curls" | tr -d ' ')" = 1 ] && ok "downloads once" || no "curl runs: $(cat "$TMP/curls")"
"${H[@]}" transcript "$FIX/three_shots.mp4" --out "$TMP/t2" >/dev/null 2>&1
[ "$(wc -l < "$TMP/curls" | tr -d ' ')" = 1 ] && ok "second run doesn't download again" || no "downloaded twice"
[ -z "$(ls "$FIX" | grep -v -E '^(three_shots|three_shots_rotated|one_shot)\.' )" ] && ok "nothing written next to the video" || no "wrote next to the video"

# The graphics chip refusing falls back, and a real failure says so.
out="$(FAKE_FAIL_GPU=1 "${H[@]}" transcript "$FIX/three_shots.mp4" --out "$TMP/g" 2>&1)" && [ -s "$TMP/g/transcript.txt" ] && ok "falls back when the graphics chip refuses" || no "no fallback" "$out"
FAKE_FAIL_ALL=1 refuses "whisper failing says so" "hall doctor" transcript "$FIX/three_shots.mp4" --out "$TMP/f"
out="$(FAKE_SILENT=1 "${H[@]}" transcript "$FIX/three_shots.mp4" --out "$TMP/q" 2>&1)"
has "no words says so" "$out" "couldn't hear any words"

# Cutout refusals. A real cutout needs macOS 14 and a real photo, so it ran by hand.
refuses "cutout missing file" "Can't find" cutout "$TMP/nope.jpg"
refuses "cutout a folder" "is a folder" cutout "$TMP"
echo hi > "$TMP/fake.jpg"; refuses "cutout not a picture" "can't read this as a picture" cutout "$TMP/fake.jpg"
refuses "cutout out must be png" "has to end in .png" cutout "$TMP/fake.jpg" --out "$TMP/x.jpg"
exit "$fail"
