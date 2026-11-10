# Sourced by test-hooks.sh.
# design-gate.sh, with a stand-in browser so this runs the same on any Mac.
FAKE="$TMP/fake-chrome"
cat >"$FAKE" <<'SH'
#!/bin/bash
# Writes the PNG named by $FAKE_PNG to the --screenshot path. Prints $FAKE_LOG to stderr.
for a in "$@"; do case "$a" in --screenshot=*) cp "$FAKE_PNG" "${a#--screenshot=}" ;; esac; done
[ -n "${FAKE_LOG:-}" ] && echo "$FAKE_LOG" >&2
exit 0
SH
chmod +x "$FAKE"
/usr/bin/python3 -I - "$TMP" <<'PY'
import struct, sys, zlib
def png(path, rows):
    def chunk(k, b): return struct.pack(">I", len(b)) + k + b + struct.pack(">I", zlib.crc32(k + b) & 0xffffffff)
    raw = b"".join(b"\0" + r for r in rows)
    w = len(rows[0]) // 3
    open(path, "wb").write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, len(rows), 8, 2, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(raw)) + chunk(b"IEND", b""))
flat = [bytes([11, 10, 9]) * 40] * 30
# Near-black with a small title: a few rows differ.
title = list(flat)
for y in range(12, 16):
    title[y] = bytes([11, 10, 9]) * (15 + y) + bytes([120, 110, 90]) * 3 + bytes([11, 10, 9]) * (22 - y)
png(sys.argv[1] + "/flat.png", flat); png(sys.argv[1] + "/title.png", title)
PY
mkdir -p "$TMP/film"; echo '<h1>x</h1>' >"$TMP/film/index.html"; echo 'h1{}' >"$TMP/film/a.css"
jq -nc '{type:"user",message:{content:"fix the page"}}' >"$TMP/dg.jsonl"
jq -nc --arg f "$TMP/film/index.html" '{type:"assistant",message:{content:[{type:"tool_use",name:"Write",input:{file_path:$f}}]}}' >>"$TMP/dg.jsonl"
jq -nc '{type:"user",message:{content:"what time is it"}}' >"$TMP/dg0.jsonl"
dgp() { jq -n --arg t "$1" '{transcript_path:$t,last_assistant_message:"done"}'; }
export UI_PROOF_BROWSER="$FAKE" FAKE_PNG="$TMP/title.png"
expect design-gate.sh allow "a dark page with one small title" "$(dgp "$TMP/dg.jsonl")"
export FAKE_PNG="$TMP/flat.png"
expect design-gate.sh block "a page that drew nothing" "$(dgp "$TMP/dg.jsonl")"
expect design-gate.sh allow "a turn that edited no page" "$(dgp "$TMP/dg0.jsonl")"
export FAKE_PNG="$TMP/title.png" FAKE_LOG='[1:1:INFO:CONSOLE(1)] "Uncaught Error: boom", source: x (1)'
expect design-gate.sh block "an uncaught error" "$(dgp "$TMP/dg.jsonl")"
unset FAKE_LOG
export UI_PROOF_BROWSER="$TMP/no-such-browser"
expect design-gate.sh allow "no browser: stays quiet" "$(dgp "$TMP/dg.jsonl")"
unset UI_PROOF_BROWSER FAKE_PNG

