# Sourced by test-hooks.sh.
EMD="$(printf '\xe2\x80\x94')"
PENDING="$HOME/.claude/state/voice-flags.pending"
flagged() {  # flagged <yes|no> <description> <payload>: Stop hook queues for the next turn, never blocks
  rm -f "$PENDING"
  local out got=no
  out="$(printf '%s' "$3" | bash ./stop-slop-check.sh 2>&1)"
  [ -s "$PENDING" ] && got=yes
  if printf '%s' "$out" | grep -q '"decision"'; then echo "FAIL  stop-slop-check.sh  sent a reply back: $2"; FAILS=$((FAILS + 1)); return; fi
  if [ "$got" = "$1" ]; then echo "PASS  stop-slop-check.sh  flagged=$1  $2"; else echo "FAIL  stop-slop-check.sh  wanted flagged=$1, got $got  $2"; FAILS=$((FAILS + 1)); fi
}
sl() { jq -n --arg m "$1" '{hook_event_name:"Stop",stop_hook_active:false,last_assistant_message:$m}'; }
flagged yes "em dash in reply" "$(sl "Done${EMD}the form saves now.")"
flagged yes "banned words in reply" "$(sl "Let us delve into this seamless, robust tapestry and leverage it.")"
flagged no "clean reply" "$(sl "Fixed. The form was posting to the wrong route.")"
flagged no "dash in a code block" "$(sl "$(printf 'Here:\n```\nx %s y\n```\nThat is it.' "$EMD")")"
flagged no "dash in inline code" "$(sl "Run \`a${EMD}b\` and look.")"
flagged no "quoted line" "$(sl "$(printf 'He wrote:\n> We delve%sinto it.\nI fixed that.' "$EMD")")"
flagged no "double-quoted words" "$(sl "The note says \"delve${EMD}into the seamless tapestry\" and I left it.")"
jq -nc '{type:"user",message:{content:"what does delve mean"}}' >"$TMP/sl.jsonl"
flagged no "a word Sam used himself" "$(jq -n --arg t "$TMP/sl.jsonl" '{last_assistant_message:"To delve means to dig into something, and I would delve into it.",transcript_path:$t}')"
flagged no "retry stays quiet" "$(jq -n --arg m "Still${EMD}here" '{stop_hook_active:true,last_assistant_message:$m}')"
jq -nc '{type:"user",message:{content:"go"}}' >"$TMP/slt2.jsonl"
jq -nc --arg m "We will delve and leverage this seamless thing${EMD}now." '{type:"assistant",message:{content:[{type:"text",text:$m}]}}' >>"$TMP/slt2.jsonl"
flagged yes "older Claude Code: reads the transcript" "$(jq -n --arg t "$TMP/slt2.jsonl" '{transcript_path:$t}')"

[ "$(printf "it doesn't just give me answers, it gives me a problem\n" | /usr/bin/python3 -I "$(command -v slop-check)" --stdin --chat --json | jq '.[0].score')" -gt 0 ] && echo "PASS  slop-check catches the doesn't-just shape" || { echo "FAIL  slop-check missed doesn't-just"; FAILS=$((FAILS + 1)); }
