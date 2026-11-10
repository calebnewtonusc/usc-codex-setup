# Sourced by test-hooks.sh.
printf '# Open loops\n\nAnything I said I would do.\n' >"$HOME/brain/LOOPS.md"
expect_out work-ledger-context.sh quiet "no items" 'Open loops' '{}'
printf '# Open loops\n\n- Email the DP\n- [x] Book the room\n\n## Done\n- Old thing\n' >"$HOME/brain/LOOPS.md"
expect_out work-ledger-context.sh says "open items come through" 'Email the DP' '{}'
expect_out work-ledger-context.sh quiet "done items don't" 'Old thing|Book the room' '{}'
rm "$HOME/brain/LOOPS.md"
expect_out work-ledger-context.sh quiet "no file" 'Open loops' '{}'
