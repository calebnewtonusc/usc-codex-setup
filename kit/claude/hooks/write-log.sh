#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
# PostToolUse on Write, Edit, MultiEdit and NotebookEdit. Notes which session wrote which
# file in ~/.claude/kit-state/write-log.tsv, so unpushed-work-check.sh can tell this
# session's changes from another one's and doesn't nag about work that isn't its own.
# File paths only, never contents, and it stays on this Mac.
#
# Writes made through Bash aren't logged. A file nobody logged just counts as unknown.
# It keeps the last 2000 rows once it passes 5000, which is weeks of edits and a small file.
command -v jq >/dev/null 2>&1 || exit 0
row="$(jq -r 'if type == "object" then [(.session_id // ""), (.tool_input | if type == "object" then (.file_path // .notebook_path // "") else "" end)] | @tsv else empty end' 2>/dev/null)"
sid="${row%%$'\t'*}"; path="${row#*$'\t'}"
[ -n "$sid" ] && [ -n "$path" ] && [ "$sid" != "$row" ] || exit 0
dir="$HOME/.claude/kit-state"
mkdir -p "$dir" 2>/dev/null || exit 0
log="$dir/write-log.tsv"
printf '%s\t%s\t%s\n' "$(date +%s)" "$sid" "$path" >>"$log" 2>/dev/null || exit 0
if [ "$(wc -l <"$log" | tr -d ' ')" -gt 5000 ]; then
  tail -n 2000 "$log" >"$log.$$" 2>/dev/null && mv "$log.$$" "$log" 2>/dev/null
  rm -f "$log.$$" 2>/dev/null
fi
exit 0
