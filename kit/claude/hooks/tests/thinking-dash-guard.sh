# Sourced by test-hooks.sh.
EMD="$(printf '\xe2\x80\x94')"
PENDING="$HOME/.claude/state/voice-flags.pending"
# thinking-dash-guard.sh
jq -nc '{type:"user",message:{content:"go"},uuid:"u1"}' >"$TMP/td.jsonl"
jq -nc --arg t "a${EMD}b" '{type:"assistant",uuid:"a1",message:{content:[{type:"thinking",thinking:$t}]}}' >>"$TMP/td.jsonl"
tdp() { jq -n --arg t "$TMP/td.jsonl" --arg e "$1" --arg s "$2" '{hook_event_name:$e,session_id:$s,transcript_path:$t}'; }
rm -f "$PENDING"
expect thinking-dash-guard.sh allow "Stop never refuses" "$(tdp Stop s1)"
[ -s "$PENDING" ] && echo "PASS  thinking-dash-guard.sh  Stop queues it" || { echo "FAIL  thinking-dash-guard.sh  Stop queued nothing"; FAILS=$((FAILS + 1)); }
rm -f "$PENDING"
expect_out thinking-dash-guard.sh says "PostToolUse says so now" 'em dash' "$(tdp PostToolUse s2)"
expect_out thinking-dash-guard.sh quiet "throttled right after" 'em dash' "$(tdp PostToolUse s2)"
jq -nc '{type:"user",message:{content:"go"}}' >"$TMP/td.jsonl"
jq -nc '{type:"assistant",message:{content:[{type:"thinking",thinking:"commas, and periods."}]}}' >>"$TMP/td.jsonl"
rm -f "$PENDING"
expect_out thinking-dash-guard.sh quiet "clean thinking" 'em dash' "$(tdp PostToolUse s3)"
expect thinking-dash-guard.sh allow "dash in the reply is not its business" "$(tdp Stop s4)"
[ -s "$PENDING" ] && { echo "FAIL  thinking-dash-guard.sh  queued clean thinking"; FAILS=$((FAILS + 1)); }

