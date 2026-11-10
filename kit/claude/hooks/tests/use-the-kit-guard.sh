# Sourced by test-hooks.sh.
expect use-the-kit-guard.sh block "raw yt-dlp save"      "$(bash_payload 'yt-dlp https://youtu.be/abcdefghijk')"
expect use-the-kit-guard.sh block "after a cd"           "$(bash_payload 'cd ~/Movies && yt-dlp https://youtu.be/abcdefghijk')"
expect use-the-kit-guard.sh allow "just the captions"    "$(bash_payload 'yt-dlp --skip-download --write-auto-subs https://youtu.be/abcdefghijk')"
expect use-the-kit-guard.sh allow "audio only"           "$(bash_payload 'yt-dlp -x https://youtu.be/abcdefghijk')"
expect use-the-kit-guard.sh allow "a chosen format"      "$(bash_payload 'yt-dlp -f 137 https://youtu.be/abcdefghijk')"
expect use-the-kit-guard.sh allow "grab itself"          "$(bash_payload 'grab https://youtu.be/abcdefghijk')"
expect use-the-kit-guard.sh allow "the word in an echo"  "$(bash_payload 'echo yt-dlp is installed')"
