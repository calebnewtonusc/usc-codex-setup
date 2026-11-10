#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
# PreToolUse on Write, Edit, MultiEdit and NotebookEdit. Tells a session, once, when another
# Claude session has edited the same project in the last 15 minutes.
#
# Why it exists: two sessions in one folder collide. A file changes under a running script,
# and a commit can take the other session's work with it. It warns and never refuses, since
# two sessions in one project is sometimes the plan. 15 minutes is a guess from one
# afternoon of collisions and was never tuned.
command -v jq >/dev/null 2>&1 || exit 0
payload="$(cat)"
file="$(printf '%s' "$payload" | jq -r 'if type == "object" then (.tool_input | if type == "object" then (.file_path // .notebook_path // "") else "" end) else "" end' 2>/dev/null)"
[ -n "$file" ] || exit 0
session="$(printf '%s' "$payload" | jq -r 'if type == "object" then (.session_id // "") else "" end' 2>/dev/null | tr -cd 'A-Za-z0-9_-')"
[ -n "$session" ] || exit 0

dir="$(dirname "$file")"
while [ ! -d "$dir" ] && [ "$dir" != "/" ] && [ "$dir" != "." ]; do dir="$(dirname "$dir")"; done
repo="$(git -C "$dir" rev-parse --show-toplevel 2>/dev/null)" || exit 0
[ -n "$repo" ] || exit 0
# A worktree (a second copy of the project on its own branch) is already the fix.
[ "$(git -C "$repo" rev-parse --git-dir 2>/dev/null)" = "$(git -C "$repo" rev-parse --git-common-dir 2>/dev/null)" ] || exit 0

state="$HOME/.claude/kit-state/repo-activity/$(printf '%s' "$repo" | shasum -a 256 | cut -c1-24)"
mkdir -p "$state" 2>/dev/null || exit 0
touch "$state/$session" 2>/dev/null || exit 0
warned="$state/.warned-$session"
[ -f "$warned" ] && exit 0
others="$(find "$state" -maxdepth 1 -type f ! -name '.warned-*' ! -name "$session" -mmin -15 2>/dev/null | wc -l | tr -d ' ')"
[ "$others" -gt 0 ] 2>/dev/null || exit 0
touch "$warned"
MSG="Another Claude session edited $(basename "$repo") in the last 15 minutes. Two sessions in one folder collide: a file can change under a running script, and a commit can take the other one's work. Commit only files you changed, by name, and tell the user so they can finish one before starting the other." \
  jq -n '{hookSpecificOutput: {hookEventName: "PreToolUse", additionalContext: env.MSG}}'
exit 0
