mkdir -p "$HOME/.claude/rules"; echo pray >"$HOME/.claude/rules/prayer.md"
expect_out prayer-remind.sh says "reminds Claude while the rule exists" 'prayer to Jesus' '{"prompt":"hi"}'
rm "$HOME/.claude/rules/prayer.md"
expect_out prayer-remind.sh quiet "quiet once the rule is deleted" 'prayer' '{"prompt":"hi"}'
