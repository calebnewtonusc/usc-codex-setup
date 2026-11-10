# Sourced by test-hooks.sh.
printf '# Now\n\n## Classes\n\n## Working on\n' >"$HOME/brain/NOW.md"
expect_out session-context.sh quiet "an empty template isn't a fact" 'NOW.md' '{}'
printf '# Now\n\n## Working on\n- Cutting the thesis short\n' >"$HOME/brain/NOW.md"
expect_out session-context.sh says "his notes come through" 'Cutting the thesis' '{}'
expect_out session-context.sh quiet "fresh notes aren't called stale" 'days' '{}'
touch -t 202001010000 "$HOME/brain/NOW.md"
expect_out session-context.sh says "stale notes say so" 'days' '{}'
rm "$HOME/brain/NOW.md"
expect_out session-context.sh quiet "no file" 'NOW.md' '{}'
