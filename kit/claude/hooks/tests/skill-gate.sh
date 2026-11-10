# Sourced by test-hooks.sh.
mkdir -p "$HOME/.claude/skills/debugging" "$HOME/.claude/skills/study-a-film"
printf -- '---\nname: debugging\ndescription: "Find the root cause of a bug. Use for something broken, an error or stack trace, why is this failing, debug this."\n---\n' >"$HOME/.claude/skills/debugging/SKILL.md"
printf -- '---\nname: study-a-film\ndescription: Read a film or reel. Use when Sam pastes a YouTube link, or asks about pacing, shots, framing.\n---\n' >"$HOME/.claude/skills/study-a-film/SKILL.md"
sr() { jq -n --arg p "$1" --arg s "${2:-sa}" '{prompt:$p,session_id:$s}'; }
sr 'why is this failing on my page' sg | bash ./skill-route.sh >/dev/null
sg() { jq -n --arg t "$1" --arg k "$2" --arg s "${3:-sg}" '{session_id:$s,tool_name:$t,tool_input:{skill:$k}}'; }
expect_out skill-gate.sh says "first call without the skill" 'hasn.t been loaded' "$(sg Bash '')"
expect_out skill-gate.sh quiet "one reminder a message" 'been loaded' "$(sg Bash '')"
expect skill-gate.sh allow "and it never refuses" "$(sg Bash '')"
sr 'why is this failing on my page' sh | bash ./skill-route.sh >/dev/null
expect_out skill-gate.sh quiet "loading it clears the reminder" 'been loaded' "$(sg Skill debugging sh)"
expect_out skill-gate.sh quiet "then the next call is clean" 'been loaded' "$(sg Bash '' sh)"
expect_out skill-gate.sh quiet "no session, nothing to do" 'been loaded' '{"tool_name":"Bash","tool_input":{}}'
