# Sourced by test-hooks.sh.
turn "$TMP/s1.jsonl" "run the render" "$BGRUN"
cp "$TMP/s1.jsonl" "$TMP/s2.jsonl"; jq -nc '{type:"user",message:{content:"<task-notification>done</task-notification>"}}' >>"$TMP/s2.jsonl"
expect stale-read-guard.sh block "calls it silent, job still out" "$(stop_payload "The build died silently, it printed nothing." "$TMP/s1.jsonl")"
expect stale-read-guard.sh allow "the job has reported"   "$(stop_payload "The build printed nothing." "$TMP/s2.jsonl")"
expect stale-read-guard.sh allow "says it hasn't finished" "$(stop_payload "Zero bytes so far, it's still running." "$TMP/s1.jsonl")"
expect stale-read-guard.sh allow "ordinary bad news"      "$(stop_payload "The tests failed with 2 errors." "$TMP/s1.jsonl")"
expect stale-read-guard.sh allow "no background jobs"     "$(stop_payload "It printed nothing." "$TMP/ac0.jsonl")"
