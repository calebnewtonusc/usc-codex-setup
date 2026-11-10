# Sourced by test-hooks.sh.
# lecture-gate.sh: nothing without a deck map, and a real refusal with one.
SLIDES="$TMP/slides"; mkdir -p "$SLIDES/CTPR-101"
SPECW() { jq -n --arg f "$1" --arg c "$2" '{tool_name:"Write",tool_input:{file_path:$f,content:$c}}'; }
expect lecture-gate.sh allow "no map at all" "$(SPECW /p/A20-SPEC.md 'A20 from the brief')"
export LECTURE_GATE_SLIDES="$SLIDES"
printf '{"A20":[{"deck":"W10 Story.pdf","cite":["W10S20","Story"]}]}' >"$SLIDES/CTPR-101/deck-index.json"
expect lecture-gate.sh block "SPEC that never cites the deck" "$(SPECW /p/A20-SPEC.md 'A20 built from the brief alone')"
expect lecture-gate.sh allow "SPEC that cites the deck" "$(SPECW /p/A20-SPEC.md 'A20, per W10S20: storyboard frames')"
expect lecture-gate.sh allow "a file that isn't a SPEC" "$(SPECW /p/A20.md 'A20 notes')"
expect lecture-gate.sh allow "Bash that isn't a submit" "$(jq -n '{tool_name:"Bash",tool_input:{command:"ls"}}')"
unset LECTURE_GATE_SLIDES
