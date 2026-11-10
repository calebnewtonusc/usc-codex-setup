BR="$TMP/bi"; git init -q "$BR"; git -C "$BR" config user.email t@t; git -C "$BR" config user.name t
printf 'a\n' >"$BR/a.txt"; git -C "$BR" add a.txt; git -C "$BR" commit -qm init -- a.txt
write_tool() { jq -nc --arg f "$1" --arg c "$2" '{name:"Write",input:{file_path:$f,content:$c}}'; }
bash_tool() { jq -nc --arg c "$1" '{name:"Bash",input:{command:$c}}'; }
printf 'print(1)\n' >"$BR/app.py"
turn "$TMP/bi1.jsonl" "add the shot list page to the site" "$(write_tool "$BR/app.py" 'print(1)')"
expect break-it-guard.sh block "done, nothing ran, not committed" "$(stop_payload "Done, the shot list page is added." "$TMP/bi1.jsonl" "$BR")"
expect break-it-guard.sh allow "no done claim, no refusal" "$(stop_payload "I wrote the first half and I'm still on the rest." "$TMP/bi1.jsonl" "$BR")"
expect break-it-guard.sh allow "negated claim isn't a claim" "$(stop_payload "It isn't done, I wrote the page but it hasn't run." "$TMP/bi1.jsonl" "$BR")"
git -C "$BR" add app.py; git -C "$BR" commit -qm app -- app.py
turn "$TMP/bi2.jsonl" "add the shot list page to the site" "$(write_tool "$BR/app.py" 'print(1)')" "$(bash_tool 'python3 app.py && git commit -m x')"
expect break-it-guard.sh allow "ran and committed" "$(stop_payload "Done, I ran it and the page prints." "$TMP/bi2.jsonl" "$BR")"
turn "$TMP/bi3.jsonl" "add the page" "$(write_tool "$BR/app.py" '# TODO finish this')" "$(bash_tool 'python3 app.py')"
expect break-it-guard.sh block "TODO in what it wrote" "$(stop_payload "Done, I ran it." "$TMP/bi3.jsonl" "$BR")"
turn "$TMP/bi4.jsonl" "write my notes" "$(write_tool "$HOME/brain/NOW.md" 'notes')"
expect break-it-guard.sh allow "notes in the brain aren't a change" "$(stop_payload "Done, notes saved." "$TMP/bi4.jsonl" "$BR")"
turn "$TMP/bi5.jsonl" "add it" "$(write_tool "$TMP/not-a-repo.py" 'x')"
expect break-it-guard.sh allow "file outside any repo" "$(stop_payload "Done." "$TMP/bi5.jsonl" "$BR")"
# The commands themselves, on the real thing.
( cd "$BR" && break-it attack -m "app runs" -- python3 app.py >/dev/null ) && echo "PASS  break-it  attack that holds exits 0" || { echo "FAIL  break-it attack"; FAILS=$((FAILS + 1)); }
( cd "$BR" && ! break-it attack -m "missing file" -- python3 nope.py >/dev/null ) && echo "PASS  break-it  attack that breaks exits 1" || { echo "FAIL  break-it attack should break"; FAILS=$((FAILS + 1)); }
( cd "$BR" && break-it run --no-base --reply /dev/null --ask "add the shot list page" >"$TMP/bi-run.txt"; grep -q 'break-it (full)' "$TMP/bi-run.txt" ) && echo "PASS  break-it  run writes a receipt" || { echo "FAIL  break-it run"; FAILS=$((FAILS + 1)); }
