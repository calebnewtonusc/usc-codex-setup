# Sourced by test-hooks.sh.
EMD="$(printf '\xe2\x80\x94')"
PENDING="$HOME/.claude/state/voice-flags.pending"
# voice-remind.sh passes the flags on once, then they're gone.
printf 'em-dash: x\n' >"$PENDING"
expect_out voice-remind.sh says "hands over the last reply's flags" 'em-dash: x' '{"prompt":"hi"}'
expect_out voice-remind.sh quiet "only once" 'em-dash: x' '{"prompt":"hi"}'
expect_out voice-remind.sh says "always states the rule" 'no em dashes' '{"prompt":"hi"}'

