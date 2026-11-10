# Sourced by test-hooks.sh.
dw() { jq -n --arg f "$1" --arg c "$2" --arg s "${3:-sess}" --arg t "${4:-}" '{tool_name:"Write",session_id:$s,transcript_path:$t,tool_input:{file_path:$f,content:$c}}'; }
# ux-guard.sh: a published standard can stop a write. A dark, symmetrical page can't.
expect ux-guard.sh block "focus outline removed" "$(dw /p/a.css 'button { outline: none; }')"
expect ux-guard.sh block "image with no alt" "$(dw /p/a.html '<img src="still.jpg">')"
DARK='<body style="background:#0b0a09;color:#d8d0c0"><h1 style="text-align:center">Moonrise</h1><img src="still.jpg" alt="A barn at dusk"></body>'
expect ux-guard.sh allow "a dark, centered page" "$(dw /p/a.html "$DARK")"
expect ux-guard.sh allow "ux-ok lets a choice through" "$(dw /p/a.css '/* ux-ok: the title card */ button { outline: none; }')"
expect ux-guard.sh allow "not a UI file" "$(dw /p/a.py 'outline: none')"
expect_out ux-guard.sh says "house opinion is a note" 'never binding' "$(dw /p/a.html '<div class="bg-indigo-600">x</div>')"
expect ux-guard.sh allow "house opinion never blocks" "$(dw /p/a.html '<div class="bg-indigo-600">x</div>')"

