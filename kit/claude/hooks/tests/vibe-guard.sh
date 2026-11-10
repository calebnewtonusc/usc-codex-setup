# Sourced by test-hooks.sh.
W_EDIT='{"name":"Edit","input":{"file_path":"/p/a.tsx"}}'
W_TEST='{"name":"Bash","input":{"command":"npm test"}}'
W_READ='{"name":"Bash","input":{"command":"cat /p/a.tsx"}}'
W_ECHO='{"name":"Bash","input":{"command":"echo all tests pass"}}'
turn "$TMP/v1.jsonl" "fix it" "$W_EDIT"
turn "$TMP/v2.jsonl" "fix it" "$W_EDIT" "$W_TEST"
turn "$TMP/v3.jsonl" "fix it" "$W_EDIT" "$W_READ"
turn "$TMP/v4.jsonl" "fix it" "$W_EDIT" "$W_ECHO"
turn "$TMP/v5.jsonl" "did the tests pass?"
jq -nc '{type:"user",message:{content:"fix it"}}' >"$TMP/v6.jsonl"
jq -nc '{type:"assistant",message:{content:[{type:"tool_use",id:"e1",name:"Edit",input:{file_path:"/p/a"}},{type:"tool_use",id:"t1",name:"Bash",input:{command:"npm test"}}]}}' >>"$TMP/v6.jsonl"
jq -nc '{type:"user",message:{content:[{type:"tool_result",tool_use_id:"t1",is_error:true,content:"2 failed"}]}}' >>"$TMP/v6.jsonl"
expect vibe-guard.sh block "verified, nothing ran"        "$(stop_payload "I verified it, it works now." "$TMP/v1.jsonl")"
expect vibe-guard.sh block "a failing test isn't proof"   "$(stop_payload "All tests pass." "$TMP/v6.jsonl")"
expect vibe-guard.sh block "reading it back isn't proof"  "$(stop_payload "It works now." "$TMP/v3.jsonl")"
expect vibe-guard.sh block "forged: echoing the words"    "$(stop_payload "All tests pass." "$TMP/v4.jsonl")"
expect vibe-guard.sh allow "the test passed after the edit" "$(stop_payload "All tests pass." "$TMP/v2.jsonl")"
expect vibe-guard.sh allow "honest: not verified"         "$(stop_payload "It should work now, but it's not verified: I couldn't run it." "$TMP/v1.jsonl")"
expect vibe-guard.sh allow "no edit this turn"            "$(stop_payload "Yes, all tests pass from the last run." "$TMP/v5.jsonl")"
expect vibe-guard.sh allow "an ordinary report"           "$(stop_payload "I changed the title color." "$TMP/v1.jsonl")"
VB="$TMP/vb"; ops_repo "$VB"
turn "$TMP/v7.jsonl" "can I close this"
expect vibe-guard.sh allow "safe to close, git agrees"    "$(stop_payload "Safe to close." "$TMP/v7.jsonl" "$VB")"
printf 'edit\n' >>"$VB/a.txt"
expect vibe-guard.sh block "safe to close, unsaved work"  "$(stop_payload "We're good to close this." "$TMP/v7.jsonl" "$VB")"
expect vibe-guard.sh allow "honest: not safe to close"    "$(stop_payload "It's not safe to close, a.txt isn't committed." "$TMP/v7.jsonl" "$VB")"
expect vibe-guard.sh allow "not in a repo"                "$(stop_payload "Safe to close." "$TMP/v7.jsonl" "$HOME")"
