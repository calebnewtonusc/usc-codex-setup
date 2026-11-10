#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
# Stop hook. When Claude finishes a reply, it checks the project folder for
# work that is not saved to GitHub yet: uncommitted changes, or commits that
# were never pushed. If it finds some, it shows you a one-line reminder.
#
# Why it exists: a laptop dies, a folder gets deleted, an experiment
# overwrites the version that worked. Work that only lives on your machine is
# one mistake from gone. When to commit is your call, so this reminds you and
# never blocks. It is silent when everything is saved.
#
# A reminder repeated on every reply gets ignored, so three things keep it honest:
#   - It says it once per state. A new edit, a commit or a push re-arms it.
#   - Past 25 untracked files they stop counting. A folder full of footage or exports
#     isn't work you forgot to commit, and acting on that number would stage all of it.
#   - When every changed file was last written by a different session (see write-log.sh),
#     it stays quiet, since that session's own check will speak up.

INPUT="$(cat)"
command -v jq >/dev/null 2>&1 || exit 0
command -v git >/dev/null 2>&1 || exit 0
[ "$(printf '%s' "$INPUT" | jq -r 'if type == "object" then (.stop_hook_active // false) else false end' 2>/dev/null)" = "true" ] && exit 0
DIR="$(printf '%s' "$INPUT" | jq -r 'if type == "object" then (.cwd | if type == "string" then . else "" end) else "" end' 2>/dev/null)"
DIR="${DIR:-$PWD}"
git -C "$DIR" rev-parse --is-inside-work-tree >/dev/null 2>&1 || exit 0
TOP="$(git -C "$DIR" rev-parse --show-toplevel 2>/dev/null)"
# A git repo at your home folder is a dotfiles repo, where everything looks changed.
[ "$TOP" = "$HOME" ] && exit 0

STATUS="$(git -C "$DIR" status --porcelain 2>/dev/null)"
TRACKED="$(printf '%s\n' "$STATUS" | grep -v '^??' | grep -c .)"
UNTRACKED="$(printf '%s\n' "$STATUS" | grep -c '^??')"
if [ "$UNTRACKED" -gt 25 ]; then
  CHANGED="$TRACKED"
  STATUS="$(printf '%s\n' "$STATUS" | grep -v '^??')"
else
  CHANGED=$((TRACKED + UNTRACKED))
fi
if git -C "$DIR" rev-parse --abbrev-ref '@{u}' >/dev/null 2>&1; then
  AHEAD="$(git -C "$DIR" rev-list --count '@{u}..HEAD' 2>/dev/null || echo 0)"
elif git -C "$DIR" rev-parse --verify -q HEAD >/dev/null 2>&1; then
  # Never pushed: count commits that no remote branch has.
  AHEAD="$(git -C "$DIR" rev-list --count HEAD --not --remotes 2>/dev/null || echo 0)"
else
  AHEAD=0
fi
SID="$(printf '%s' "$INPUT" | jq -r 'if type == "object" then (.session_id // "" | tostring) else "" end' 2>/dev/null | tr -cd 'A-Za-z0-9_-')"
STATE_DIR="$HOME/.claude/kit-state/unpushed"
KEY="$(printf '%s|%s' "$TOP" "$SID" | shasum 2>/dev/null | cut -d' ' -f1)"
STATE_FILE="$STATE_DIR/$KEY"
if [ "$CHANGED" = 0 ] && [ "$AHEAD" = 0 ]; then
  rm -f "$STATE_FILE" 2>/dev/null
  exit 0
fi

# Whose work is it? The last row in the log for each changed file says. A file nobody
# logged counts as this session's, so a reminder is never lost on a missing log.
LOG="$HOME/.claude/kit-state/write-log.tsv"
if [ -n "$SID" ] && [ -s "$LOG" ] && [ "$AHEAD" = 0 ]; then
  OURS="$(printf '%s\n' "$STATUS" | sed 's/^...//; s/.* -> //' | awk -F'\t' -v root="$TOP/" -v sid="$SID" '
    FNR == NR { if ($0 != "") want[root $0] = 1; next }
    ($3 in want) { who[$3] = $2 }
    END { n = 0; for (p in want) if (!(p in who) || who[p] == sid) n++; print n }' - "$LOG" 2>/dev/null)"
  [ "$OURS" = 0 ] && exit 0
fi

# Paths and status letters, never contents, so re-saving the same file doesn't re-arm it.
PRINT="$(printf '%s|%s' "$STATUS" "$AHEAD" | shasum 2>/dev/null | cut -d' ' -f1)"
if [ -n "$KEY" ] && mkdir -p "$STATE_DIR" 2>/dev/null; then
  [ "$(cat "$STATE_FILE" 2>/dev/null)" = "$PRINT" ] && exit 0
  printf '%s' "$PRINT" >"$STATE_FILE" 2>/dev/null
fi

PARTS=""
[ "$CHANGED" != 0 ] && PARTS="$CHANGED uncommitted change(s)"
if [ "$AHEAD" != 0 ]; then
  [ -n "$PARTS" ] && PARTS="$PARTS and "
  PARTS="${PARTS}$AHEAD commit(s) not pushed"
fi
MSG="Not saved to GitHub yet in $(basename "$TOP"): $PARTS. Commit and push when this is a version you would want back." \
  jq -n '{systemMessage: env.MSG}'
exit 0
