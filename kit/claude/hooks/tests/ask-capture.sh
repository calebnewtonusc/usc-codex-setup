# Sourced by test-hooks.sh.
ac() { jq -n --arg p "$1" --arg c "$TMP" '{prompt: $p, cwd: $c}' | bash ./ask-capture.sh; }
rm -rf "$HOME/brain"; mkdir -p "$HOME/brain"; A="$HOME/brain/asks.jsonl"
out="$(ac "cut the trailer to thirty seconds")"
[ -z "$out" ] && echo "PASS  ask-capture.sh  prints nothing" || { echo "FAIL  ask-capture.sh  printed: $out"; FAILS=$((FAILS + 1)); }
grep -q "cut the trailer" "$A" && echo "PASS  ask-capture.sh  saved the request" || { echo "FAIL  ask-capture.sh  nothing saved"; FAILS=$((FAILS + 1)); }
[ "$(stat -f %Lp "$A" 2>/dev/null || stat -c %a "$A")" = 600 ] && echo "PASS  ask-capture.sh  only he can read it" || { echo "FAIL  ask-capture.sh  file isn't private"; FAILS=$((FAILS + 1)); }
FAKE_KEY="sk-$(printf 'a%.0s' $(seq 1 24))"
ac "use my key $FAKE_KEY and see https://x.example/a?token=hunter2&b=1"
if grep -q "$FAKE_KEY\|hunter2" "$A"; then echo "FAIL  ask-capture.sh  saved a secret"; FAILS=$((FAILS + 1)); else echo "PASS  ask-capture.sh  blanks keys and url tokens"; fi
before="$(wc -l <"$A")"
ac "/review"; ac "<task-notification>done</task-notification>"; ac "Stop hook feedback: x"; ac ""
[ "$(wc -l <"$A")" = "$before" ] && echo "PASS  ask-capture.sh  skips commands and machine lines" || { echo "FAIL  ask-capture.sh  saved machine traffic"; FAILS=$((FAILS + 1)); }
LONGP="$(printf 'word %.0s' $(seq 1 600)) https://x.example/at-the-end"
ac "$LONGP"
tail -1 "$A" | grep -q "trimmed" && tail -1 "$A" | grep -q "at-the-end" && echo "PASS  ask-capture.sh  trims a paste, keeps its links" || { echo "FAIL  ask-capture.sh  long paste"; FAILS=$((FAILS + 1)); }
brain asks --n 1 | grep -q "word word" && echo "PASS  brain asks  reads them back" || { echo "FAIL  brain asks"; FAILS=$((FAILS + 1)); }
# Not searched: a request must never come back as a note.
brain ask "cut trailer thirty seconds" >/dev/null 2>&1; [ "$?" = 1 ] && echo "PASS  brain ask  doesn't search the requests" || { echo "FAIL  brain ask  read asks.jsonl"; FAILS=$((FAILS + 1)); }
# Inside a git repo a push would publish it, so it stays out.
rm -f "$A"; mkdir "$HOME/brain/.git"; ac "cut the trailer"
[ ! -e "$A" ] && echo "PASS  ask-capture.sh  writes nothing inside a git repo" || { echo "FAIL  ask-capture.sh  wrote into a git repo"; FAILS=$((FAILS + 1)); }
rm -rf "$HOME/brain"; ac "cut the trailer"
[ ! -e "$HOME/brain" ] && echo "PASS  ask-capture.sh  doesn't create the brain" || { echo "FAIL  ask-capture.sh  made a brain"; FAILS=$((FAILS + 1)); }
