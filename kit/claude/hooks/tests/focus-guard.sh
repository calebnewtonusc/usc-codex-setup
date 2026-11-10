# Sourced by test-hooks.sh.
expect focus-guard.sh block "open a URL"                 "$(bash_payload 'open http://localhost:3000')"
expect focus-guard.sh block "open after a cd"            "$(bash_payload 'cd site && open index.html')"
expect focus-guard.sh block "open -a an app"             "$(bash_payload 'open -a "Google Chrome" http://x.com')"
expect focus-guard.sh block "new browser window with -g" "$(bash_payload 'open -g -na "Google Chrome" --args --new-window')"
expect focus-guard.sh block "open from a python script"  "$(bash_payload "python3 -c 'import subprocess; subprocess.run([\"open\", \"http://x.com\"])'")"
expect focus-guard.sh block "AppleScript activates Safari" "$(bash_payload "osascript -e 'tell application \"Safari\" to activate'")"
expect focus-guard.sh allow "open -g"                    "$(bash_payload 'open -g http://localhost:3000')"
expect focus-guard.sh allow "reveal in Finder"           "$(bash_payload 'open -R ~/Movies/Hall/a.mov')"
expect focus-guard.sh allow "a settings pane he clicks"  "$(bash_payload 'open "x-apple.systempreferences:com.apple.settings.PrivacySecurity"')"
expect focus-guard.sh allow "he asked to see it"         "$(bash_payload 'open http://localhost:3000 # foreground: he asked')"
expect focus-guard.sh allow "the word open in an echo"   "$(bash_payload 'echo "open http://x.com"')"
expect focus-guard.sh allow "a file named open"          "$(bash_payload 'cat ./open-notes.txt')"
expect focus-guard.sh allow "open in a heredoc"          "$(bash_payload "cat > a.md <<'EOF'
open http://x.com
EOF")"
