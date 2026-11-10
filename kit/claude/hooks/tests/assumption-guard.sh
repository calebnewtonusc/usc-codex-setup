# Sourced by test-hooks.sh.
# assumption-guard.sh: only ever a note.
ag() { jq -n --arg f "$1" '{tool_name:"Write",tool_input:{file_path:$f}}'; }
printf 'el.style.opacity = i %% 4 === 1 ? 0 : 1;\n' >"$TMP/mod.js"
printf 'el.style.background = i %% 2 === 0 ? "a" : "b";\n' >"$TMP/even.js"
printf 'const delay = i * 80; el.style.top = 0;\n' >"$TMP/stag.js"
printf 'const wrap = i %% 4 === 1;\n' >"$TMP/nodraw.js"
expect_out assumption-guard.sh says "a modulus on a visual" 'modulus' "$(ag "$TMP/mod.js")"
expect assumption-guard.sh allow "never blocks" "$(ag "$TMP/mod.js")"
expect_out assumption-guard.sh quiet "alternating rows are a choice" 'modulus' "$(ag "$TMP/even.js")"
expect_out assumption-guard.sh says "an index stagger" 'stagger' "$(ag "$TMP/stag.js")"
expect_out assumption-guard.sh quiet "code that doesn't draw" 'modulus' "$(ag "$TMP/nodraw.js")"

