# Sourced by test-hooks.sh.
# essay-gate.sh
PAD300="$(for i in $(seq 1 70); do printf 'The barn scene opens on a wide frame and holds there for a long time. '; done)"
PAD200="$(for i in $(seq 1 15); do printf 'The barn scene opens on a wide frame and holds there for a long time. '; done)"
SLOPPY="$(for i in $(seq 1 20); do printf 'Both of them delve into a seamless and robust tapestry, and both of them leverage it%s and it is a testament to it. ' "$(printf '\xe2\x80\x94')"; done)"
eg() { jq -n --arg f "$1" --arg c "$2" --arg d "$TMP/empty" '{tool_name:"Write",cwd:$d,tool_input:{file_path:$f,content:$c}}'; }
mkdir -p "$TMP/empty"
expect essay-gate.sh block "slop in a paper" "$(eg "$TMP/empty/essay.md" "$SLOPPY")"
expect essay-gate.sh block "300+ words and no spec" "$(eg "$TMP/empty/paper.md" "$PAD300")"
expect essay-gate.sh allow "a clean short paper" "$(eg "$TMP/empty/essay.md" "$PAD200")"
expect essay-gate.sh allow "a note isn't a paper" "$(eg "$TMP/empty/shotlist.md" "$SLOPPY")"
expect essay-gate.sh allow "a spec can be long" "$(eg "$TMP/empty/essay-spec.md" "$PAD300")"
touch "$TMP/empty/WP-SPEC.md"
expect essay-gate.sh allow "300+ words with a fresh spec" "$(eg "$TMP/empty/paper.md" "$PAD300")"
rm "$TMP/empty/WP-SPEC.md"
GWS="gws docs documents batchUpdate --json '$(jq -nc --arg t "$SLOPPY" '{requests:[{insertText:{text:$t}}]}')'"
expect essay-gate.sh block "slop into a Google Doc" "$(jq -n --arg c "$GWS" '{tool_name:"Bash",tool_input:{command:$c}}')"
expect essay-gate.sh allow "other gws command" "$(jq -n '{tool_name:"Bash",tool_input:{command:"gws drive files list"}}')"
expect essay-gate.sh allow "plain ls" "$(jq -n '{tool_name:"Bash",tool_input:{command:"ls"}}')"

