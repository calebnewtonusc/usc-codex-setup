# Sourced by test-hooks.sh.
AGENT='{"name":"Agent","input":{"prompt":"look into it"}}'
turn "$TMP/ac1.jsonl" "look into the bug" "$AGENT"
turn "$TMP/ac2.jsonl" "look into the bug" "$BGRUN"
expect agent-claim-guard.sh block "claims an agent, nothing started" "$(stop_payload "I've resumed that agent and it's still running." "$TMP/ac0.jsonl")"
expect agent-claim-guard.sh block "hasn't reported"       "$(stop_payload "The research agent hasn't reported back yet." "$TMP/ac0.jsonl")"
expect agent-claim-guard.sh allow "an agent really started" "$(stop_payload "I spawned an agent to look into it." "$TMP/ac1.jsonl")"
expect agent-claim-guard.sh allow "a background job started" "$(stop_payload "Kicked off the agent in the background." "$TMP/ac2.jsonl")"
expect agent-claim-guard.sh allow "the dev server"        "$(stop_payload "The dev server is running on port 3000." "$TMP/ac0.jsonl")"
expect agent-claim-guard.sh allow "talk about a claim"    "$(stop_payload 'That guard checks whether a reply claims an agent is running.' "$TMP/ac0.jsonl")"
