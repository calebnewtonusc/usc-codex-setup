# Sourced by test-hooks.sh. MB_LOAD fakes how busy the Mac is.
mb() { printf '%s' "$2" | MB_LOAD="$1" bash ./machine-budget.sh 2>&1; echo "exit=$?"; }
AGENT='{"hook_event_name":"PreToolUse","tool_name":"Agent","tool_input":{}}'
FLOW='{"hook_event_name":"PreToolUse","tool_name":"Workflow","tool_input":{}}'
PROMPT='{"hook_event_name":"UserPromptSubmit","prompt":"hi"}'
mb_check() {  # mb_check <desc> <load> <payload> <pattern>
  local got; got="$(mb "$2" "$3")"
  if printf '%s\n' "$got" | grep -E "$4" >/dev/null; then echo "PASS  machine-budget.sh  $1"; else echo "FAIL  machine-budget.sh  $1: $got"; FAILS=$((FAILS + 1)); fi
}
mb_check "calm: an agent starts"      0    "$AGENT"  '^exit=0$'
mb_check "calm: a message gets no note" 0  "$PROMPT" '^exit=0$'
mb_check "warm: a workflow is refused" 9999 "$FLOW"  'exit=2'
mb_check "hot: an agent is refused"   9999 "$AGENT"  'exit=2'
mb_check "busy: the message is told"  9999 "$PROMPT" 'busy'
CORES="$(/usr/bin/python3 -c 'import os; print(os.cpu_count() or 8)')"
mb_check "warm: an agent still starts" "$CORES" "$AGENT" '^exit=0$'
mb_check "warm: a workflow is refused at the line" "$CORES" "$FLOW" 'exit=2'
MBT="$(ops_payload x "$TMP" 'run it anyway, I know it is slow' | jq -r .transcript_path)"
mb_check "he said it's worth it" 9999 "$(jq -n --arg t "$MBT" '{hook_event_name:"PreToolUse",tool_name:"Agent",tool_input:{},transcript_path:$t}')" '^exit=0$'
