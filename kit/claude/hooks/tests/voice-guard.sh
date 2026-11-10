# Sourced by test-hooks.sh.
VC="/usr/bin/python3 -I $(command -v voice-check)"
vg() { jq -n --arg m "$1" '{stop_hook_active:false,last_assistant_message:$m}'; }
LONGDRAFT="Here's a text you could send:
> Attached is one more page: the shot list, the schedule and the budget, and honestly I think we should go over all of it together."
expect voice-guard.sh allow "no samples yet: stays quiet" "$(vg "$LONGDRAFT")"
mkdir -p "$HOME/brain"
{ echo "# My voice"; echo; echo "## Samples"; for i in 1 2 3 4 5 6 7 8 9 10; do echo; echo "yo I think we should shoot that barn scene at dusk number $i"; done; } >"$HOME/brain/VOICE.md"
expect voice-guard.sh block "stock phrase and colon list in a draft" "$(vg "$LONGDRAFT")"
expect voice-guard.sh allow "a draft that reads like him" "$(vg "$(printf "Here's a text you could send:\n> yo I think we should shoot the barn scene at dusk")")"
expect voice-guard.sh allow "a quote that isn't for sending" "$(vg "$(printf "The reviewer wrote:\n> Attached is one more page: the shot list, the schedule and the budget, and more.")")"
expect voice-guard.sh allow "an email is not a text" "$(vg "$(printf "Here's a draft email to your professor:\n> Attached is one more page: the shot list, the schedule and the budget, and more.")")"
expect voice-guard.sh allow "code in a fence" "$(vg "$(printf "Here's a draft:\n\`\`\`\nconst a = 1;\nlet shots = [1, 2, 3, 4, 5, 6, 7];\n\`\`\`")")"
expect voice-guard.sh block "prose in a plain fence" "$(vg "$(printf "Here's a text to send:\n\`\`\`\nAttached is one more page: the shot list, the schedule and the budget.\n\`\`\`")")"
expect voice-guard.sh allow "retry goes through" "$(jq -n --arg m "$LONGDRAFT" '{stop_hook_active:true,last_assistant_message:$m}')"
$VC --status | grep -q '10 usable' && echo "PASS  voice-check counts his samples" || { echo "FAIL  voice-check --status"; FAILS=$((FAILS + 1)); }
printf 'yo I think we should shoot it at dusk' | $VC - >/dev/null && echo "PASS  voice-check passes his register" || { echo "FAIL  voice-check refused his register"; FAILS=$((FAILS + 1)); }
$VC "Attached is one more page: the shot list and the schedule" >/dev/null && { echo "FAIL  voice-check passed a colon list"; FAILS=$((FAILS + 1)); } || echo "PASS  voice-check refuses a colon list"
rm "$HOME/brain/VOICE.md"

