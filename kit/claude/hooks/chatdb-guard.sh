#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
# PreToolUse on Bash. Refuses searching the Messages database on its `text` column alone.
#
# Why it exists: on recent macOS nearly every message has an empty `text` column, and the
# words live in the attributedBody blob. A `text LIKE` search reads almost nothing and
# reports the rest as silence, which looks exactly like "you never texted about it". One
# real search that way returned 1 hit where decoding found 2,213. Any command that mentions
# attributedBody passes, since it's reading the right place.
INPUT="$(cat)"
case "$INPUT" in *chat.db*) ;; *) exit 0 ;; esac
command -v jq >/dev/null 2>&1 || exit 0
cmd="$(printf '%s' "$INPUT" | jq -r 'if type == "object" and .tool_name == "Bash" then (.tool_input | if type == "object" then .command // "" else "" end) else "" end' 2>/dev/null)"
[ -n "$cmd" ] || exit 0
printf '%s' "$cmd" | grep -q 'sqlite3' || exit 0
printf '%s' "$cmd" | grep -q 'chat\.db' || exit 0
printf '%s' "$cmd" | grep -qi 'attributedBody' && exit 0
printf '%s' "$cmd" | grep -qiE '(^|[^A-Za-z_])([A-Za-z_]+\.)?text[[:space:]]+(not[[:space:]]+)?(like|glob|match|=)' || exit 0
echo "chatdb-guard: refusing. This searches chat.db on the text column only, and nearly every recent message keeps its words in attributedBody instead, so an empty result here means nothing. Decode attributedBody in the query. Any command that mentions it passes." >&2
exit 2
