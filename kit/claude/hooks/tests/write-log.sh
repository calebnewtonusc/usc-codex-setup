# Sourced by test-hooks.sh.
wl "/p/one file.txt" abc
if grep -q "abc	/p/one file.txt" "$LOG" 2>/dev/null; then echo "PASS  write-log.sh  logs session and path"; else echo "FAIL  write-log.sh  logs session and path"; FAILS=$((FAILS + 1)); fi
rm -f "$LOG"
seq 1 5001 | sed 's/^/1	x	/' >"$LOG"; wl /p/b.txt abc
[ "$(wc -l <"$LOG" | tr -d ' ')" = 2000 ] && echo "PASS  write-log.sh  trims a long log" || { echo "FAIL  write-log.sh  trims a long log"; FAILS=$((FAILS + 1)); }
rm -f "$LOG"
