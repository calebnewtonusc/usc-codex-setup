#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
# PostToolUse on Bash. A Railway command just handed out a generated address like
# web-production-331de.up.railway.app. That's the address people see, so Claude gets a note
# to rename it before it reaches anyone. Only fires on a railway command whose output has a
# generated name, so mentioning an old address never trips it.
INPUT="$(cat)"
case "$INPUT" in *railway*production*) ;; *) exit 0 ;; esac
command -v jq >/dev/null 2>&1 || exit 0
cmd="$(printf '%s' "$INPUT" | jq -r 'if type == "object" then (.tool_input | if type == "object" then .command // "" else "" end) else "" end' 2>/dev/null)"
printf '%s' "$cmd" | grep -qE '(^|[;&|[:space:]])railway[[:space:]]+(domain|add|up|init|deploy)\b' || exit 0
out="$(printf '%s' "$INPUT" | jq -r '.tool_response | if type == "string" then . elif type == "object" then ((.stdout // "") + "\n" + (.stderr // "")) else "" end' 2>/dev/null)"
domain="$(printf '%s' "$out" | grep -oE '[a-z0-9-]+-production(-[a-z0-9]{4,6})?\.up\.railway\.app' | head -1)"
[ -n "$domain" ] || exit 0
MSG="Railway just generated $domain. That's the address people will see, so give it a clean name before sharing it: in the Railway dashboard, open the service, then Settings, then Networking, and edit the domain to the project's real name. Share that address instead." \
  jq -n '{hookSpecificOutput: {hookEventName: "PostToolUse", additionalContext: env.MSG}}'
exit 0
