#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
# PreToolUse. When skill-route.sh named a skill for this message and the first work call
# comes without it being loaded, adds one reminder. The call still runs: the router works
# from word matches and can be wrong, so this nudges once a message and never refuses.
# Plain bash and jq, and it stops right away when there's nothing to remind about.
command -v jq >/dev/null 2>&1 || exit 0
INPUT="$(cat)"
row="$(printf '%s' "$INPUT" | jq -r 'if type == "object" then [(.session_id // "" | tostring), (.tool_name // "" | tostring), (.tool_input | if type == "object" then (.skill // "" | tostring) else "" end)] | @tsv else empty end' 2>/dev/null)"
[ -n "$row" ] || exit 0
IFS=$'\t' read -r SID TOOL ASKED <<<"$row"
SID="$(printf '%s' "$SID" | tr -cd 'A-Za-z0-9_-')"
[ -n "$SID" ] && [ "$SID" != "$TOOL" ] || exit 0
STATE="$HOME/.claude/kit-state"
MARK="$STATE/skill-needed-$SID"
if [ "$TOOL" = "Skill" ]; then
  [ -n "$ASKED" ] || exit 0
  mkdir -p "$STATE" 2>/dev/null || exit 0
  echo "${ASKED##*:}" >>"$STATE/skill-loaded-$SID"
  [ -f "$MARK" ] && grep -qxF "${ASKED##*:}" "$MARK" && rm -f "$MARK"
  exit 0
fi
[ -s "$MARK" ] || exit 0
# mv is atomic: of several calls in one message, exactly one claims the reminder.
CLAIM="$MARK.$$"
mv "$MARK" "$CLAIM" 2>/dev/null || exit 0
NEED="$(tr '\n' ' ' <"$CLAIM")"
rm -f "$CLAIM"
MSG="The router named ${NEED}for this message, and it hasn't been loaded. Load it with the Skill tool now if it fits. If it doesn't, carry on and don't mention it. This call went through." \
  jq -n '{hookSpecificOutput: {hookEventName: "PreToolUse", additionalContext: env.MSG}}'
exit 0
