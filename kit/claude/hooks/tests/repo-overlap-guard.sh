# Sourced by test-hooks.sh.
ro() { jq -n --arg f "$1" --arg s "$2" '{tool_name:"Edit",tool_input:{file_path:$f},session_id:$s}'; }
RO="$TMP/ro"; ops_repo "$RO"
expect_out repo-overlap-guard.sh quiet "first session alone" 'Another Claude' "$(ro "$RO/a.txt" one)"
expect_out repo-overlap-guard.sh says "a second session is told" 'Another Claude' "$(ro "$RO/b.txt" two)"
expect_out repo-overlap-guard.sh quiet "told once" 'Another Claude' "$(ro "$RO/b.txt" two)"
expect repo-overlap-guard.sh allow "never refuses" "$(ro "$RO/b.txt" three)"
expect_out repo-overlap-guard.sh quiet "outside a repo" 'Another Claude' "$(ro "$HOME/notes.md" four)"
git -C "$RO" worktree add -q "$TMP/ro-wt" -b other 2>/dev/null
expect_out repo-overlap-guard.sh quiet "a worktree is already the fix" 'Another Claude' "$(ro "$TMP/ro-wt/a.txt" five)"
