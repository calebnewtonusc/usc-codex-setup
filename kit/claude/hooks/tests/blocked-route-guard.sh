# Sourced by test-hooks.sh.
expect blocked-route-guard.sh block "hands him a click"   "$(stop_payload "BLOCKED: the column has to be hidden, so click the icon in the UI." "$TMP/ac0.jsonl")"
expect blocked-route-guard.sh block "one route tried"     "$(stop_payload "Claude in Chrome isn't connected.
BLOCKED: click Export on your screen." "$TMP/ac0.jsonl")"
expect blocked-route-guard.sh allow "two routes tried"    "$(stop_payload "Claude in Chrome isn't connected and computer use was refused.
BLOCKED: click Export on your screen." "$TMP/ac0.jsonl")"
expect blocked-route-guard.sh allow "a sign-in is really his" "$(stop_payload "BLOCKED: click sign in and enter your password." "$TMP/ac0.jsonl")"
expect blocked-route-guard.sh allow "a real non-UI blocker" "$(stop_payload "BLOCKED: this needs your Vercel token." "$TMP/ac0.jsonl")"
expect blocked-route-guard.sh allow "mention mid-sentence" "$(stop_payload "That rule reads a BLOCKED: line that hands you a click." "$TMP/ac0.jsonl")"
