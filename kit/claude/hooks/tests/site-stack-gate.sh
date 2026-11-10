# Sourced by test-hooks.sh.
dw() { jq -n --arg f "$1" --arg c "$2" --arg s "${3:-sess}" --arg t "${4:-}" '{tool_name:"Write",session_id:$s,transcript_path:$t,tool_input:{file_path:$f,content:$c}}'; }
LONG="$(for i in $(seq 1 160); do echo '<p>line</p>'; done)"
SITE="<nav></nav><section></section><section></section><section></section>$LONG<footer></footer>"
mkdir -p "$TMP/site1" "$TMP/site2"
expect site-stack-gate.sh block "front page on the CDN" "$(dw "$TMP/site1/index.html" "<script src=\"https://cdn.tailwindcss.com\"></script>$LONG")"
expect site-stack-gate.sh allow "asks once, so nothing gets stuck" "$(dw "$TMP/site1/index.html" "<script src=\"https://cdn.tailwindcss.com\"></script>$LONG")"
expect site-stack-gate.sh block "marketing shape under any name" "$(dw "$TMP/site1/about.html" "$SITE")"
echo "symmetry, dusk" >"$TMP/site2/design.md"
expect site-stack-gate.sh allow "a written direction" "$(dw "$TMP/site2/index.html" "$SITE")"
expect site-stack-gate.sh allow "a small page" "$(dw "$TMP/site1/404.html" '<nav></nav><footer></footer>')"
expect site-stack-gate.sh allow "a long page that isn't a site" "$(dw "$TMP/site1/vote.html" "$LONG")"
