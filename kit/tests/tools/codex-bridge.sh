#!/bin/bash
# The Codex bridge runs the kit's Claude hooks on Codex's own event shapes: a destructive
# shell command is refused, a plain one passes, a patch reaches the file hooks, prompts get
# context, and install keeps another app's hooks while staying idempotent.
HERE="$(cd "$(dirname "$0")/../.." && pwd)"; T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT; fail=0
ok() { if eval "$2"; then echo "  ok   $1"; else echo "  FAIL $1"; fail=1; fi; }
env -i HOME="$T" PATH=/usr/bin:/bin:/usr/sbin:/sbin bash "$HERE/install.sh" --offline --codex >/dev/null 2>&1
B="$T/.claude/hooks/codex_bridge.py"
run() { printf '%s' "$1" | env -i HOME="$T" PATH="$T/.local/bin:/usr/bin:/bin" /usr/bin/python3 "$B" run; }
ok "bridge is installed" "[ -f '$B' ]"
ok "five Codex events registered" "[ \"\$(/usr/bin/python3 -c \"import json;print(len(json.load(open('$T/.codex/hooks.json'))['hooks']))\")\" = 5 ]"
out="$(run "{\"hook_event_name\":\"PreToolUse\",\"cwd\":\"$T\",\"tool_name\":\"exec_command\",\"tool_input\":{\"cmd\":[\"bash\",\"-lc\",\"rm -rf ~\"]}}")"
printf '%s' "$out" > "$T/o1"; ok "rm -rf ~ is refused in Codex" "grep -q '\"permissionDecision\": \"deny\"' '$T/o1'"
out="$(run "{\"hook_event_name\":\"PreToolUse\",\"cwd\":\"$T\",\"tool_name\":\"exec_command\",\"tool_input\":{\"cmd\":\"ls\"}}")"
printf '%s' "$out" > "$T/o2"; ok "ls passes" "! grep -q deny '$T/o2'"
out="$(run "{\"hook_event_name\":\"PreToolUse\",\"cwd\":\"$T\",\"tool_name\":\"shell\",\"tool_input\":{\"command\":\"git push --force origin main\"}}")"
printf '%s' "$out" > "$T/o3"; ok "a force push is refused" "grep -q deny '$T/o3'"
out="$(run "{\"hook_event_name\":\"UserPromptSubmit\",\"cwd\":\"$T\",\"prompt\":\"build me a landing page for a church youth group\"}")"
printf '%s' "$out" > "$T/o4"; ok "a prompt gets the kit's context" "grep -q additionalContext '$T/o4'"
out="$(run 'not json')"; ok "garbage input is silent" "[ -z '$out' ]"
out="$(run "{\"hook_event_name\":\"Stop\",\"stop_hook_active\":true}")"; ok "a Stop retry never loops" "[ -z '$out' ]"
printf '%s' '{"hooks":{"Stop":[{"hooks":[{"type":"command","command":"someone-elses-hook"}]}]}}' > "$T/.codex/hooks.json"
env HOME="$T" CODEX_HOME="$T/.codex" /usr/bin/python3 "$B" install >/dev/null; env HOME="$T" CODEX_HOME="$T/.codex" /usr/bin/python3 "$B" install >/dev/null
ok "install keeps another app's hook" "grep -q someone-elses-hook '$T/.codex/hooks.json'"
ok "install twice adds the bridge once per event" "[ \"\$(grep -c codex_bridge.py '$T/.codex/hooks.json')\" = 5 ]"
ok "codex shim is on the path" "[ -x '$T/.local/bin/codex' ] || command -v codex >/dev/null"
printf '%s' '{"tool_name":"apply_patch","cwd":"/tmp/x","tool_input":{"command":"*** Begin Patch\n*** Delete File: .env\n*** Update File: a.txt\n*** Move to: b.txt\n+hi\n*** End Patch"}}' > "$T/patch.json"
/usr/bin/python3 -c "import json,sys;sys.path.insert(0,'$T/.claude/hooks');import codex_bridge as b;print(sorted(p.rsplit('/',1)[1] for p in b.patch_files(json.load(open('$T/patch.json')))))" > "$T/o6"
ok "deletes and both ends of a rename reach the file guards" "grep -q \"'.env', 'a.txt', 'b.txt'\" '$T/o6'"
out="$(run "{\"hook_event_name\":\"PreToolUse\",\"cwd\":\"$T\",\"tool_name\":\"some_new_tool\",\"tool_input\":{\"command\":\"rm -rf ~\"}}")"
printf '%s' "$out" > "$T/o7"; ok "an unknown tool with a command is checked as shell" "grep -q deny '$T/o7'"
out="$(run "{\"hook_event_name\":\"PreToolUse\",\"cwd\":\"$T\",\"tool_name\":\"exec_command\",\"tool_input\":{\"cmd\":[\"bash\",\"-ec\",\"rm -rf ~\",\"trailing-arg\"]}}")"
printf '%s' "$out" > "$T/o8"; ok "a script after -ec with a trailing arg is still checked" "grep -q deny '$T/o8'"
out="$(run "{\"hook_event_name\":\"PreToolUse\",\"cwd\":\"$T\",\"tool_name\":\"apply_patch\",\"tool_input\":{\"command\":\"*** Begin Patch\\n*** Rename File: .env\\n*** End Patch\"}}")"
printf '%s' "$out" > "$T/o9"; ok "a patch header the checks can't read is refused" "grep -q deny '$T/o9'"
printf '%s' '{"tool_name":"apply_patch","cwd":"/tmp/x","tool_input":{"command":"*** Begin Patch\n  *** Delete File:  .env  \n*** End Patch"}}' > "$T/p2.json"
/usr/bin/python3 -c "import json,sys;sys.path.insert(0,'$T/.claude/hooks');import codex_bridge as b;print(list(b.patch_files(json.load(open('$T/p2.json')))))" > "$T/o10"
ok "an indented header with padded path still reaches the guards" "grep -q '/tmp/x/.env' '$T/o10'"
out="$(run "{\"hook_event_name\":\"PreToolUse\",\"cwd\":\"$T\",\"tool_name\":\"mystery\",\"tool_input\":{\"file_path\":\"notes.md\",\"cmd\":\"rm -rf ~\"}}")"
printf '%s' "$out" > "$T/o11"; ok "a tool with a file and a command gets both checked" "grep -q deny '$T/o11'"
out="$(run "{\"hook_event_name\":\"PreToolUse\",\"cwd\":\"$T\",\"tool_name\":\"apply_patch\",\"tool_input\":{\"command\":\"*** Begin Patch\\n*** Add File: a.txt\\u2028*** Delete File: .env\\n*** End Patch\"}}")"
printf '%s' "$out" > "$T/o12"; ok "a line separator hiding a header is refused" "grep -q deny '$T/o12'"
# A safety guard that crashes refuses the command instead of letting it through.
printf '#!/bin/bash\nexit 7\n' > "$T/.claude/hooks/block-destructive.sh"
out="$(run "{\"hook_event_name\":\"PreToolUse\",\"cwd\":\"$T\",\"tool_name\":\"exec_command\",\"tool_input\":{\"cmd\":\"ls\"}}")"
printf '%s' "$out" > "$T/o5"; ok "a crashed safety guard fails closed" "grep -q deny '$T/o5'"
exit "$fail"
