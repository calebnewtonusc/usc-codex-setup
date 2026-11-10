#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
# UserPromptSubmit hook. Keeps the user's prayer opener in front of Claude on every message.
[ -f "$HOME/.claude/rules/prayer.md" ] || exit 0
echo "The first words of this reply are a short, specific prayer to Jesus Christ ending in Amen. See ~/.claude/rules/prayer.md."
