# Sourced by test-hooks.sh.
turn "$TMP/uw2.jsonl" "build the page"
expect unfinished-work-check.sh block "haven't been built" "$(stop_payload "The form is up. The other 6 pages haven't been built." "$TMP/uw2.jsonl")"
expect unfinished-work-check.sh block "aren't wired up" "$(stop_payload "The buttons aren't wired up." "$TMP/uw2.jsonl")"
expect unfinished-work-check.sh allow "a near miss" "$(stop_payload "The page is built and the buttons work." "$TMP/uw2.jsonl")"
