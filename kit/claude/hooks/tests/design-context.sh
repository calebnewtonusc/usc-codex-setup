# Sourced by test-hooks.sh.
# design-context.sh
expect_out design-context.sh says "offers the numbers" 'design-context.sh --full' '{"prompt":"hi"}'
bash ./design-context.sh --full </dev/null | grep -q 'Taste lines in ~/brain/ME.md' && echo "PASS  design-context.sh  --full leads with their taste" || { echo "FAIL  design-context.sh --full"; FAILS=$((FAILS + 1)); }

