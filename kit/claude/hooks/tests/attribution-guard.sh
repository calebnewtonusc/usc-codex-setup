# Sourced by test-hooks.sh.
TRAILER='Co-Authored-By: Claude Opus 4 <noreply@anthropic.com>'
expect attribution-guard.sh block "trailer in a commit"       "$(bash_payload "git commit -m \"fix\" -m \"$TRAILER\"")"
expect attribution-guard.sh block "trailer in a heredoc commit" "$(bash_payload "git commit -m \"\$(cat <<'EOF'
fix the page

$TRAILER
EOF
)\"")"
expect attribution-guard.sh block "generated line in a PR"    "$(bash_payload 'gh pr create --title x --body "Generated with [Claude Code](https://claude.ai)"')"
printf 'fix\n\n%s\n' "$TRAILER" >"$TMP/msg.txt"
expect attribution-guard.sh block "trailer in a message file" "$(bash_payload "git commit -F $TMP/msg.txt")"
expect attribution-guard.sh block "after a cd"                "$(bash_payload "cd x && git commit -m \"a\" -m \"$TRAILER\"")"
expect attribution-guard.sh allow "a person as co-author"     "$(bash_payload 'git commit -m "fix" -m "Co-Authored-By: Sam Lee <sam@example.com>"')"
expect attribution-guard.sh allow "a plain commit"            "$(bash_payload 'git commit -m "fix the page"')"
expect attribution-guard.sh allow "the trailer in a note"     "$(bash_payload "echo \"$TRAILER\" > notes.txt")"
expect attribution-guard.sh allow "git log searching for it"  "$(bash_payload 'git log --grep="Co-Authored-By: Claude Opus <noreply@anthropic.com>"')"
