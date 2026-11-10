# Sourced by test-hooks.sh, which sets up expect, turn and stop_payload.
ll_w() { jq -nc --arg f "$1" '{name:"Write",input:{file_path:$f,content:"x"}}'; }
ll_b() { jq -nc --arg c "$1" '{name:"Bash",input:{command:$c}}'; }
CODE_W="$(ll_w /p/film/src/App.tsx)"; LESSON_B="$(ll_b 'brain lesson "x" --rule "y"')"; PUSH="$(ll_b 'git push origin main')"
turn "$TMP/ll.jsonl" "ship the site" "$CODE_W" "$PUSH"
expect learn-on-land.sh block "code, then a push, no lesson" "$(stop_payload "Pushed." "$TMP/ll.jsonl")"
expect learn-on-land.sh allow "says why there's nothing new" "$(stop_payload "No new lesson: it was only a copy change." "$TMP/ll.jsonl")"
expect learn-on-land.sh block "No new lesson with no reason" "$(stop_payload "No new lesson:" "$TMP/ll.jsonl")"
turn "$TMP/ll.jsonl" "ship the site" "$CODE_W" "$LESSON_B" "$PUSH"
expect learn-on-land.sh allow "lesson saved after the code" "$(stop_payload "Pushed." "$TMP/ll.jsonl")"
turn "$TMP/ll.jsonl" "ship the site" "$LESSON_B" "$CODE_W" "$PUSH"
expect learn-on-land.sh block "code changed after the lesson" "$(stop_payload "Pushed." "$TMP/ll.jsonl")"
turn "$TMP/ll.jsonl" "ship the site" "$CODE_W" "$(ll_w "$HOME/.claude/rules/x.md")" "$PUSH"
expect learn-on-land.sh allow "a rule counts" "$(stop_payload "Pushed." "$TMP/ll.jsonl")"
turn "$TMP/ll.jsonl" "ship the site" "$PUSH"
expect learn-on-land.sh allow "a push with no change this session" "$(stop_payload "Pushed." "$TMP/ll.jsonl")"
turn "$TMP/ll.jsonl" "fix the page" "$CODE_W"
expect learn-on-land.sh allow "code with no push" "$(stop_payload "Fixed." "$TMP/ll.jsonl")"
# Things that only look like a push.
for c in 'git push --dry-run origin main' 'git push -n' 'git push --help' 'echo git push' \
  'git commit -m "before git push"' 'git commit -m "x; git push"' 'grep "git push" notes.md' 'git status'; do
  turn "$TMP/ll.jsonl" "ship it" "$CODE_W" "$(ll_b "$c")"
  expect learn-on-land.sh allow "not a push: $c" "$(stop_payload "Done." "$TMP/ll.jsonl")"
done
for c in 'git add a && git commit -m x && git push' 'git -C ~/film push' 'cd ~/film; git push -u origin main'; do
  turn "$TMP/ll.jsonl" "ship it" "$CODE_W" "$(ll_b "$c")"
  expect learn-on-land.sh block "a real push: $c" "$(stop_payload "Done." "$TMP/ll.jsonl")"
done
# A failed push.
jq -nc '{type:"user",message:{content:"ship it"}}' >"$TMP/ll2.jsonl"
jq -nc --argjson t "$CODE_W" '{type:"assistant",message:{content:[{type:"tool_use",id:"a",name:$t.name,input:$t.input}]}}' >>"$TMP/ll2.jsonl"
jq -nc '{type:"assistant",message:{content:[{type:"tool_use",id:"b",name:"Bash",input:{command:"git push"}}]}}' >>"$TMP/ll2.jsonl"
jq -nc '{type:"user",message:{content:[{type:"tool_result",tool_use_id:"b",is_error:true,content:"rejected"}]}}' >>"$TMP/ll2.jsonl"
expect learn-on-land.sh allow "a push that failed didn't land" "$(stop_payload "It was rejected." "$TMP/ll2.jsonl")"
# A push in an earlier turn is over, and code from an earlier turn still counts toward this one's.
jq -nc '{type:"user",message:{content:"ship it"}}' >"$TMP/ll3.jsonl"
jq -nc '{type:"assistant",message:{content:[{type:"tool_use",id:"p",name:"Bash",input:{command:"git push"}}]}}' >>"$TMP/ll3.jsonl"
jq -nc '{type:"user",message:{content:"thanks, what next"}}' >>"$TMP/ll3.jsonl"
expect learn-on-land.sh allow "last turn's push doesn't fire here" "$(stop_payload "Next up." "$TMP/ll3.jsonl")"
jq -nc --argjson t "$CODE_W" '{type:"assistant",message:{content:[{type:"tool_use",id:"c",name:$t.name,input:$t.input}]}}' >"$TMP/ll4.jsonl"
jq -nc '{type:"user",message:{content:"now push it"}}' >>"$TMP/ll4.jsonl"
jq -nc '{type:"assistant",message:{content:[{type:"tool_use",id:"d",name:"Bash",input:{command:"git push"}}]}}' >>"$TMP/ll4.jsonl"
expect learn-on-land.sh block "code from an earlier turn, pushed now" "$(stop_payload "Pushed." "$TMP/ll4.jsonl")"
expect learn-on-land.sh allow "missing transcript fails open" "$(stop_payload "Pushed." "$TMP/not-there.jsonl")"
