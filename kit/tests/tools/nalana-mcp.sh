#!/bin/bash
# The Blender add-on's socket runs code for any local client, so the boot script must not leave it on.
HERE="$(cd "$(dirname "$0")/../.." && pwd)"; S="$HERE/claude/skills/nalana/scripts/nalana-mcp"; fail=0
ok() { if eval "$2"; then echo "  ok   $1"; else echo "  FAIL $1"; fail=1; fi; }
ok "shell syntax" "bash -n '$S'"
ok "enable is for this session only" "grep -q 'persistent=False' '$S' && ! grep -q 'persistent=True' '$S'"
ok "enable doesn't set a default" "grep -q 'default_set=False' '$S'"
ok "preferences get saved only to undo an older enable" "[ \"\$(grep -c 'save_userpref' '$S')\" = 1 ] && grep -B1 'save_userpref' '$S' | grep -q 'addon_utils.disable'"
ok "the undo comes before the session enable" "[ \"\$(grep -n 'addon_utils.disable' '$S' | cut -d: -f1)\" -lt \"\$(grep -n 'addon_utils.enable' '$S' | cut -d: -f1)\" ]"
ok "auto-start stays off" "grep -q 'blendermcp_auto_start_server = False' '$S' && ! grep -q 'auto_start_server = True' '$S'"
ok "scenes opened later get cleared too" "grep -q 'load_post.append(_clear_on_load)' '$S' && grep -B1 'def _clear_on_load' '$S' | grep -q '@persistent'"
ok "the skill warns about older saved scenes" "grep -q 'still carry' '$HERE/claude/skills/nalana/SKILL.md'"
ok "the server starts explicitly" "grep -q 'blendermcp.start_server()' '$S'"
ok "the skill says the socket has no password" "grep -q 'no password' '$HERE/claude/skills/nalana/SKILL.md'"
exit $fail
