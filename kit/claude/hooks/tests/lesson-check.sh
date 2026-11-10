# Sourced by test-hooks.sh, which sets up expect, turn and stop_payload.
lc() { turn "$TMP/lc.jsonl" "$1"; expect lesson-check.sh "$2" "$3" "$(stop_payload "Fixed the title." "$TMP/lc.jsonl")"; }
# Direct corrections.
for p in "that's wrong, the title goes at the end" "No, that's not what I asked for" "not what I meant" \
  "you keep adding fade ins, I don't want them" "I told you to use 24fps" "I already told you where the footage is" \
  "why do you keep changing the font" "stop guessing the frame rate" "never push to main without asking me" \
  "you forgot the end credits" "I shouldn't have to tell you this" "I didn't ask for a new page" "wtf" \
  "this doesn't sound like me" "you were supposed to read the script first"; do
  lc "$p" block "correction: $p"
done
# Ordinary requests that only contain the words. Each of these would send a reply back for nothing.
for p in "the title is wrong on the poster, can you fix it" "what's wrong with this ffmpeg command" \
  "never mind, let's work on the trailer" "why does it never save my timeline" "I never learned how keyframes work" \
  "is it wrong to shoot day for night" "that's not a problem, keep going" "can you do it for me" \
  "stop recording at five minutes in the script" "what did I say in the last scene" \
  "how many times does the clip loop" "why did you cut that scene" "you didn't say which codec, which one is it" \
  "export is taking so long, is that normal" "I just told my professor about the film" "I never said goodbye to her" \
  "never use a LUT on log footage, is that true?" "fix the wrong color on the second reel" \
  "always a good idea to back up first, right?" "the character says you forgot my birthday" \
  "write a scene where she says you keep lying to me" "you were right about the lens" "/review that's wrong"; do
  lc "$p" allow "ordinary: $p"
done
# Quoted words and pasted text are somebody else's.
lc 'my professor wrote "that'"'"'s wrong" on my paper, what did she mean' allow "quoted words aren't a correction"
lc "$(printf '> you keep doing this\nwhat does this line mean')" allow "a blockquote isn't a correction"
LONG="$(printf 'INT. HOUSE. you keep doing this. %.0s' $(seq 1 60))"
lc "$LONG" allow "a long paste isn't a correction"

# What saves it, and what only looks like saving it.
lcs() { turn "$TMP/lc.jsonl" "you keep adding fade ins" "$1"; expect lesson-check.sh "$2" "$3" "$(stop_payload "Done." "$TMP/lc.jsonl" "${4:-$TMP}")"; }
w() { jq -nc --arg f "$1" '{name:"Write",input:{file_path:$f,content:"x"}}'; }
b() { jq -nc --arg c "$1" '{name:"Bash",input:{command:$c}}'; }
lcs "$(w "$HOME/brain/lessons/x.md")" allow "write under ~/brain"
lcs "$(w "$HOME/brain/NOW.md")" allow "write to NOW.md"
lcs "$(w "$HOME/.claude/rules/video.md")" allow "write a rule"
lcs "$(w "$HOME/.claude/skills/edit/SKILL.md")" allow "write a skill"
lcs "$(w "$HOME/.claude/hooks/no-fades.sh")" allow "write a hook"
lcs "$(w "$HOME/.claude/agents/x.md")" allow "write an agent"
lcs "$(w "$HOME/.claude/commands/x.md")" allow "write a command"
lcs "$(w "/p/film/CLAUDE.md")" allow "write CLAUDE.md"
lcs "$(w "/p/film/AGENTS.md")" allow "write AGENTS.md"
lcs "$(w "/p/film/src/render.test.ts")" allow "write a test file"
lcs "$(w "/p/film/tests/render.py")" allow "write in a tests folder"
lcs "$(w "/p/film/test_render.py")" allow "write test_render.py"
lcs "$(b 'brain lesson "added fades unasked" --rule "ask before adding a fade"')" allow "ran brain lesson"
lcs "$(b 'cd ~/film && brain lesson "x" --rule "y"')" allow "brain lesson after a cd"
lcs "$(b 'echo "keep it simple" >> ~/brain/NOW.md')" allow "appended to the brain"
lcs "$(b 'cp notes.md ~/brain/notes.md')" allow "copied into the brain"
# Forged and near misses.
lcs "$(b 'echo brain lesson')" block "echoing the command isn't running it"
lcs "$(b 'echo "x; brain lesson y --rule z"')" block "the command inside a quote isn't running it"
lcs "$(b 'grep "brain lesson" notes.txt')" block "searching for the command isn't running it"
lcs "$(b 'brain lesson --help')" block "asking for help isn't saving"
lcs "$(b 'cat ~/brain/NOW.md')" block "reading the brain isn't saving"
lcs "$(b 'cat ~/brain/NOW.md > /tmp/copy.md')" block "copying out of the brain isn't saving"
lcs "$(b 'cp ~/brain/NOW.md /tmp/copy.md')" block "cp out of the brain isn't saving"
lcs "$(b 'git commit -m "note > ~/brain/x.md"')" block "a redirect inside a message isn't a write"
lcs "$(w "$HOME/brainstorm/ideas.md")" block "~/brainstorm is not ~/brain"
lcs "$(w "$HOME/brain/../film/x.md")" block "a path that climbs out of the brain"
lcs "$(w "/p/film/claude/rules/x.md")" block "a folder named claude/rules isn't ~/.claude/rules"
lcs "$(w "/p/film/src/latest.py")" block "latest.py isn't a test"
lcs "$(w "/p/film/src/contest.py")" block "contest.py isn't a test"
lcs "$(w "/p/film/src/App.tsx")" block "a code edit alone isn't a lesson"
# A failed save doesn't count.
jq -nc --arg p "you keep adding fade ins" '{type:"user",message:{role:"user",content:$p}}' >"$TMP/lc2.jsonl"
jq -nc '{type:"assistant",message:{content:[{type:"tool_use",id:"t1",name:"Bash",input:{command:"brain lesson \"x\" --rule \"y\""}}]}}' >>"$TMP/lc2.jsonl"
jq -nc '{type:"user",message:{content:[{type:"tool_result",tool_use_id:"t1",is_error:true,content:"nope"}]}}' >>"$TMP/lc2.jsonl"
expect lesson-check.sh block "a failed brain lesson doesn't count" "$(stop_payload "Done." "$TMP/lc2.jsonl")"
# Saying why.
turn "$TMP/lc.jsonl" "you keep adding fade ins"
expect lesson-check.sh allow "No new lesson with a reason" "$(stop_payload "No new lesson: this was a one-off typo in a title." "$TMP/lc.jsonl")"
expect lesson-check.sh block "No new lesson with no reason" "$(stop_payload "No new lesson:" "$TMP/lc.jsonl")"
expect lesson-check.sh block "no new lesson, without the colon" "$(stop_payload "There is no new lesson here." "$TMP/lc.jsonl")"
# An earlier turn's correction doesn't follow into this one.
jq -nc '{type:"user",message:{content:"you keep adding fade ins"}}' >"$TMP/lc3.jsonl"
jq -nc '{type:"assistant",message:{content:[{type:"text",text:"Sorry."}]}}' >>"$TMP/lc3.jsonl"
jq -nc '{type:"user",message:{content:"now fix the footer"}}' >>"$TMP/lc3.jsonl"
expect lesson-check.sh allow "only this turn's message counts" "$(stop_payload "Done." "$TMP/lc3.jsonl")"
jq -nc '{type:"user",message:{content:"Stop hook feedback: you keep doing this"}}' >"$TMP/lc4.jsonl"
expect lesson-check.sh allow "hook feedback isn't Sam talking" "$(stop_payload "Done." "$TMP/lc4.jsonl")"
out="$(printf '%s' "$(stop_payload "Done." "$TMP/lc.jsonl")" | CLAUDE_CODE_ENTRYPOINT=sdk-cli bash ./lesson-check.sh)"
[ -z "$out" ] && echo "PASS  lesson-check.sh  allow  claude -p is left alone" || { echo "FAIL  lesson-check.sh  claude -p got refused"; FAILS=$((FAILS + 1)); }
expect lesson-check.sh allow "missing transcript fails open" "$(stop_payload "Done." "$TMP/not-there.jsonl")"
