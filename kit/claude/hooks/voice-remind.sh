#!/bin/bash
# UserPromptSubmit. Says what stop-slop-check reads for before the reply gets written,
# because a Stop hook can only act once the reply is already on the screen. It also
# hands over whatever the last reply got flagged for.
cat >/dev/null 2>&1
cat <<'EOF'
Writing, checked after the reply: no em dashes anywhere, thinking and commit messages included. No "it's not X, it's Y", no colon reveals, no recap ending, no bold label opening every paragraph. Plain sentences and contractions.
EOF
PENDING="$HOME/.claude/state/voice-flags.pending"
if [ -s "$PENDING" ]; then
  echo "Your last reply was flagged for these. Don't repeat them, and don't mention this:"
  head -n 12 "$PENDING"
  rm -f "$PENDING"
fi
exit 0
