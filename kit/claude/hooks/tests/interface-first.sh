# Sourced by test-hooks.sh.
dw() { jq -n --arg f "$1" --arg c "$2" --arg s "${3:-sess}" --arg t "${4:-}" '{tool_name:"Write",session_id:$s,transcript_path:$t,tool_input:{file_path:$f,content:$c}}'; }
LONG="$(for i in $(seq 1 160); do echo '<p>line</p>'; done)"
expect interface-first.sh block "a whole page, skill not loaded" "$(dw /p/a.tsx "$LONG" if1)"
expect interface-first.sh allow "asks once" "$(dw /p/a.tsx "$LONG" if1)"
expect interface-first.sh allow "small file" "$(dw /p/a.tsx '<div/>' if2)"
expect interface-first.sh allow "not a page" "$(dw /p/a.py "$LONG" if2)"
jq -nc '{type:"assistant",message:{content:[{type:"tool_use",name:"Skill",input:{skill:"interface"}}]}}' >"$TMP/if.jsonl"
expect interface-first.sh allow "skill loaded" "$(dw /p/a.tsx "$LONG" if3 "$TMP/if.jsonl")"
expect interface-first.sh allow "an edit never meets it" "$(jq -n --arg c "$LONG" '{tool_name:"Edit",session_id:"if4",tool_input:{file_path:"/p/a.tsx",new_string:$c}}')"

