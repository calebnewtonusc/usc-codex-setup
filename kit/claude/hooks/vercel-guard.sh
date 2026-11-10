#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
# PreToolUse on Bash. Which host to use is the user's call, and the guide deploys to Vercel,
# so this does nothing unless ~/.claude/no-vercel exists. Then it refuses a Vercel deploy,
# link or project setup, and its message is the text of that file (where to deploy instead).
# Taking an existing Vercel project down always stays allowed. A command that touches the
# file itself is refused, so the switch can't be turned off in the same breath.
POLICY="$HOME/.claude/no-vercel"
[ -f "$POLICY" ] || { cat >/dev/null; exit 0; }
command -v jq >/dev/null 2>&1 || exit 0
cmd="$(jq -r 'if type == "object" then (.tool_input | if type == "object" then .command // "" else "" end) else "" end' 2>/dev/null)"
[ -n "$cmd" ] || exit 0
printf '%s' "$cmd" | grep -qE '(^[[:space:]]*|[;&|(][[:space:]]*)(npx[[:space:]]+(-y[[:space:]]+)?)?vercel([[:space:]]|$)' || exit 0
if ! printf '%s' "$cmd" | grep -q 'no-vercel'; then
  printf '%s' "$cmd" | grep -qE 'vercel[[:space:]]+(remove|rm|project[[:space:]]+(rm|remove|ls)|ls|list|whoami|inspect|logout)\b' && exit 0
fi
why="$(head -c 600 "$POLICY" 2>/dev/null | tr '\n' ' ')"
echo "vercel-guard: The user turned Vercel off on this Mac (~/.claude/no-vercel). ${why:-Deploy somewhere else.} Removing an existing Vercel project is still allowed." >&2
exit 2
