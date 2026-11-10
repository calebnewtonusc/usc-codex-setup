# Sourced by test-hooks.sh.
expect attachment-guard.sh block "a file from Downloads" "$(bash_payload "osascript -e 'tell application \"Messages\" to send POSIX file \"/Users/Sam/Downloads/cut.mov\" to buddy \"x\"'")"
expect attachment-guard.sh block "Pictures named nearby isn't enough" "$(bash_payload "echo ~/Pictures/ok; osascript -e 'tell application \"Messages\" to send POSIX file \"/Users/Sam/Desktop/a.mov\" to buddy \"x\"'")"
expect attachment-guard.sh allow "a file from Pictures"  "$(bash_payload "osascript -e 'tell application \"Messages\" to send POSIX file \"/Users/Sam/Pictures/send/a.mov\" to buddy \"x\"'")"
expect attachment-guard.sh allow "a plain text"          "$(bash_payload "osascript -e 'tell application \"Messages\" to send \"hi\" to buddy \"x\"'")"
expect attachment-guard.sh allow "another app's file"    "$(bash_payload "osascript -e 'tell application \"Finder\" to reveal POSIX file \"/tmp/a\"'")"
