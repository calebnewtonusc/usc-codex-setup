#!/bin/bash
# hall check and hall captions on a stock Mac's PATH. Captions use a fake curl,
# so this never needs the network. The real call was run by hand on 2026-11-06.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
export HOME="$TMP/home" PATH="/usr/bin:/bin:/usr/sbin:/sbin"
mkdir -p "$HOME"
fail=0
HALL=(/usr/bin/python3 "$ROOT/bin/hall")
ok() { echo "  ok   $1"; }
no() { echo "  FAIL $1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | sed 's/^/       /'; fail=1; }
has() { case "$2" in *"$3"*) ok "$1" ;; *) no "$1" "$2" ;; esac; }
hasnt() { case "$2" in *"$3"*) no "$1" "$2" ;; *) ok "$1" ;; esac; }

cat > "$TMP/draft.txt" <<'EOF'
My sister drove me to the shoot and we got lost twice.
This film is a testament to the power of memory.
It's not a story, it's a feeling.
EOF
out="$("${HALL[@]}" check "$TMP/draft.txt" 2>&1)"
has "names the line" "$out" "line 2"
has "quotes the line" "$out" "testament to the power"
has "says why" "$out" "puffery"
has "flags the contrast" "$out" "line 3"
hasnt "leaves the plain line alone" "$out" "line 1:"
has "says patterns, not proof" "$out" "never proof"
hasnt "never claims a pass" "$out" "undetectable"

# Word's file format, through the textutil every Mac has.
/usr/bin/textutil -convert docx "$TMP/draft.txt" -output "$TMP/draft.docx" >/dev/null 2>&1
has "reads a .docx" "$("${HALL[@]}" check "$TMP/draft.docx" 2>&1)" "testament to the power"
has "reads pasted text" "$(printf 'A testament to it.\n' | "${HALL[@]}" check --stdin 2>&1)" "puffery"
printf 'We ate. It rained on the way home.\n' > "$TMP/clean.txt"
has "clean draft says zero" "$("${HALL[@]}" check "$TMP/clean.txt" 2>&1)" "Flagged 0 things"

has "--essay runs" "$("${HALL[@]}" check "$TMP/draft.txt" --essay 2>&1)" "testament to the power"
printf 'Caf\xc3\xa9 \xe2\x80\x9cquotes\xe2\x80\x9d are a testament to it.\n' > "$TMP/uni.txt"
has "accents and curly quotes, no language set" "$(/usr/bin/env -i HOME="$HOME" /usr/bin/python3 "$ROOT/bin/hall" check "$TMP/uni.txt" 2>&1)" "Café"

refuses() { local out rc; out="$("${HALL[@]}" "${@:3}" 2>&1)"; rc=$?
  if [ "$rc" = 0 ] || [[ "$out" == *Traceback* ]] || [[ "$out" != *"$2"* ]]; then no "$1" "$out"; else ok "$1"; fi; }
refuses "missing draft" "Can't find" check "$TMP/nope.txt"
: > "$TMP/empty.txt"; refuses "empty draft" "is empty" check "$TMP/empty.txt"
touch "$TMP/a.pdf"; refuses "pdf says export" "Export it" check "$TMP/a.pdf"
head -c 400 /bin/ls > "$TMP/binary.txt"; refuses "binary says export" "isn't plain text" check "$TMP/binary.txt"
refuses "file and stdin" "Give one file" check "$TMP/draft.txt" --stdin
refuses "neither file nor stdin" "Give one file" check

# Captions, against a fake curl on a copy of the tool so the real path stays real.
mkdir -p "$TMP/co/bin/lib" "$TMP/fake"
cp "$ROOT/bin/hall" "$TMP/co/bin/hall"
sed -i '' "s#\"/usr/bin/curl\"#\"$TMP/fake/curl\"#g" "$TMP/co/bin/hall"
cat > "$TMP/fake/curl" <<'SH'
#!/bin/bash
case "$*" in
  *youtubei*) cat "$FAKE_PLAYER" ;;
  *timedtext*) cat "$FAKE_XML" ;;
esac
SH
chmod +x "$TMP/fake/curl"
export FAKE_PLAYER="$TMP/player.json" FAKE_XML="$TMP/caps.xml"
CAP=(/usr/bin/python3 "$TMP/co/bin/hall" captions)
cat > "$FAKE_PLAYER" <<'EOF'
{"playabilityStatus":{"status":"OK"},"videoDetails":{"title":"An invented talk"},"captions":{"playerCaptionsTracklistRenderer":{"captionTracks":[{"languageCode":"en","kind":"asr","baseUrl":"https://x/timedtext?a=1&fmt=srv3"}]}}}
EOF
cat > "$FAKE_XML" <<'EOF'
<?xml version="1.0" ?><transcript><text start="0" dur="1">Light it from the side,</text><text start="65.5" dur="1">it&amp;#39;s cheaper.</text></transcript>
EOF
out="$("${CAP[@]}" "https://www.youtube.com/watch?t=3&v=abcdefghijk" 2>&1)"
has "joins captions" "$out" "Light it from the side, it's cheaper."
has "warns on auto captions" "$out" "auto-generated"
has "timestamps on ask" "$("${CAP[@]}" https://youtu.be/abcdefghijk --timestamps 2>&1)" "[0:01:05] it's cheaper."
has "short links work" "$("${CAP[@]}" https://www.youtube.com/shorts/abcdefghijk 2>&1)" "An invented talk"
capref() { local out rc; out="$("${CAP[@]}" "${@:3}" 2>&1)"; rc=$?
  if [ "$rc" = 0 ] || [[ "$out" == *Traceback* ]] || [[ "$out" != *"$2"* ]]; then no "$1" "$out"; else ok "$1"; fi; }
capref "not a link" "doesn't look like" "https://vimeo.com/123"
capref "a local file" "hall transcript" "$TMP/draft.txt"
echo '{"playabilityStatus":{"status":"OK"},"videoDetails":{"title":"A short film"}}' > "$FAKE_PLAYER"
capref "no captions says so" "has no captions" https://youtu.be/abcdefghijk
echo '{"playabilityStatus":{"status":"ERROR","reason":"Video unavailable"}}' > "$FAKE_PLAYER"
capref "gone video says so" "Video unavailable" https://youtu.be/abcdefghijk
echo '<html>nope' > "$FAKE_PLAYER"
capref "garbage from YouTube says so" "can't read" https://youtu.be/abcdefghijk
cat > "$FAKE_PLAYER" <<'EOF'
{"captions":{"playerCaptionsTracklistRenderer":{"captionTracks":[{"languageCode":"en","baseUrl":"https://x/timedtext"}]}}}
EOF
echo '<transcript></transcript>' > "$FAKE_XML"
capref "empty captions says so" "sent none back" https://youtu.be/abcdefghijk
exit "$fail"
