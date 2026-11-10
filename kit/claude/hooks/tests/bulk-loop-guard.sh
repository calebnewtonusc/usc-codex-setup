# Sourced by test-hooks.sh.
expect bulk-loop-guard.sh block "repeat over people"    "$(bash_payload "osascript -e 'tell application \"Contacts\"
repeat with p in people
set n to first name of p
end repeat
end tell'")"
expect bulk-loop-guard.sh block "JXA for of"            "$(bash_payload "osascript -l JavaScript -e 'for (const p of C.people()) { p.firstName() }'")"
printf 'repeat with m in every note\nset b to body of m\nend repeat\n' >"$TMP/slow.applescript"
expect bulk-loop-guard.sh block "a script in a file"    "$(bash_payload "osascript $TMP/slow.applescript")"
expect bulk-loop-guard.sh allow "the bulk read"         "$(bash_payload "osascript -e 'tell application \"Contacts\" to get last name of every person'")"
expect bulk-loop-guard.sh allow "marked per-item"       "$(bash_payload "osascript -e 'repeat with p in people
set n to name of p
end repeat' # per-item: three ids")"
expect bulk-loop-guard.sh allow "a loop over a list"    "$(bash_payload "osascript -e 'repeat with i from 1 to 3
beep
end repeat'")"
expect bulk-loop-guard.sh allow "not osascript"         "$(bash_payload 'echo repeat with p in people')"
