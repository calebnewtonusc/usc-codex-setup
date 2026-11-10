# Sourced by test-hooks.sh.
EMD="$(printf '\xe2\x80\x94')"
PENDING="$HOME/.claude/state/voice-flags.pending"
# prose-file-check.sh: quoting and code don't count, shapes arrive as a note.
pf() { jq -n --arg f "$1" --arg c "$2" '{tool_name:"Write",tool_input:{file_path:$f,content:$c}}'; }
expect prose-file-check.sh allow "quoted line in a doc" "$(pf /p/a.md "$(printf '> We delve%sin\n\nI disagree.' "$EMD")")"
expect prose-file-check.sh allow "code block in a doc" "$(pf /p/a.md "$(printf '```\nleverage%s\n```\n')")"
expect prose-file-check.sh allow "double-quoted word" "$(pf /p/a.md 'The word "delve" is on the list.')"
expect prose-file-check.sh allow "his raw notes" "$(pf /p/raw/a.md "delve${EMD}here")"
expect_out prose-file-check.sh says "shape goes in a note" 'announced-turn' "$(pf /p/a.md "Here's the thing about this cut. I moved the scene.")"
expect prose-file-check.sh allow "a shape alone doesn't block" "$(pf /p/a.md "Here's the thing about this cut. I moved the scene.")"
expect_out prose-file-check.sh quiet "a screenplay's short lines" 'dramatic|kicker' "$(pf /p/script.txt "$(printf 'INT. BARN. NIGHT.\n\nHe waits. She runs. It rains. Nobody comes.')")"

# The tools themselves, on the stock Python.
printf 'It is not a demo, it is a film.\n' | /usr/bin/python3 -I "$(command -v prose-check)" --stdin >/dev/null && { echo "FAIL  prose-check missed not-x-but-y"; FAILS=$((FAILS + 1)); } || echo "PASS  prose-check catches not-x-but-y"
printf '> It is not a demo, it is a film.\n' | /usr/bin/python3 -I "$(command -v prose-check)" --stdin >/dev/null && echo "PASS  prose-check leaves a quoted line" || { echo "FAIL  prose-check fired on a quote"; FAILS=$((FAILS + 1)); }
