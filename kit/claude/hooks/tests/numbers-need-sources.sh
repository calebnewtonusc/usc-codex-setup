# Sourced by test-hooks.sh.
# numbers-need-sources.sh: a Sources line has to name every number.
ns() { jq -n --arg m "$1" '{stop_hook_active:false,last_assistant_message:$m}'; }
expect numbers-need-sources.sh block "Sources line leaves one out" "$(ns "$(printf "Draft:\n> We sold 120 seats and raised 4500 dollars.\nSources: 120 from the box office sheet")")"
expect numbers-need-sources.sh allow "Sources line names them all" "$(ns "$(printf "Draft:\n> We sold 120 seats and raised \$4,500.\nSources: 120 and 4500 from the box office sheet")")"
expect numbers-need-sources.sh allow "dates and years aren't claims" "$(ns "$(printf "Draft:\n> See you October 22 at the 2026 screening.")")"
jq -nc '{type:"user",message:{content:"she said we have 300 seats"}}' >"$TMP/ns.jsonl"
expect numbers-need-sources.sh allow "his own line quoted back" "$(jq -n --arg t "$TMP/ns.jsonl" '{last_assistant_message:"You said:\n> she said we have 300 seats\nGot it.",transcript_path:$t}')"

