# Sourced by test-hooks.sh.
sl="$(printf '%s' '{"model":{"display_name":"Opus"},"workspace":{"current_dir":"/tmp/my-film"},"context":{"used_pct":85},"cost":{"total_cost_usd":1.5}}' | bash ./statusline.sh)"
if printf '%s' "$sl" | grep -q 'Opus' && printf '%s' "$sl" | grep -q 'my-film' && printf '%s' "$sl" | grep -q '85%' && printf '%s' "$sl" | grep -q '1.50'; then echo "PASS  statusline.sh  shows model, folder, context and cost"; else echo "FAIL  statusline.sh  $sl"; FAILS=$((FAILS + 1)); fi
echo "x" >"$HOME/brain/NOW.md"
expect_out statusline.sh quiet "a fresh note isn't flagged" 'NOW.md' '{}'
touch -t 202001010000 "$HOME/brain/NOW.md"
expect_out statusline.sh says "a stale note is flagged" 'NOW.md' '{}'
