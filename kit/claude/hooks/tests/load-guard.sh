# Sourced by test-hooks.sh. LOAD_GUARD_LOAD fakes how busy the Mac is.
expect load-guard.sh block "six ffmpeg at once"          "$(bash_payload 'ls *.mov | xargs -P 6 -I{} ffmpeg -i {} {}.mp4')"
expect load-guard.sh block "parallel -j 4"               "$(bash_payload 'parallel -j 4 ffmpeg -i {} {}.mp4 ::: *.mov')"
expect load-guard.sh block "a loop with no cap"          "$(bash_payload 'for f in *.mov; do ffmpeg -i "$f" "$f.mp4" & done')"
expect load-guard.sh block "through sh -c"               "$(bash_payload "ls | xargs -P 5 -I{} sh -c 'ffmpeg -i {} out.mp4'")"
expect load-guard.sh block "python whisper, six wide"    "$(bash_payload "ls | xargs -P 6 python3 -c 'import whisper'")"
expect load-guard.sh block "forged: a token file means nothing" "$(bash_payload 'touch ~/.claude/load-authorized; ls | xargs -P 6 ffmpeg -i x')"
expect load-guard.sh allow "one ffmpeg, calm Mac"        "$(bash_payload 'ffmpeg -i a.mov a.mp4')"
expect load-guard.sh allow "two wide"                    "$(bash_payload 'ls | xargs -P 2 ffmpeg -i x')"
expect load-guard.sh allow "low priority"                "$(bash_payload 'ls | xargs -P 6 nice -n 19 ffmpeg -i x')"
expect load-guard.sh allow "a lookup"                    "$(bash_payload 'which ffmpeg')"
expect load-guard.sh allow "command -v"                  "$(bash_payload 'command -v ffmpeg')"
expect load-guard.sh allow "version check"               "$(bash_payload 'ffmpeg -version')"
expect load-guard.sh allow "the word in a commit message" "$(bash_payload 'git commit -m "xargs -P 6 ffmpeg was too much"')"
expect load-guard.sh allow "the word in a heredoc"       "$(bash_payload "cat > n.md <<'EOF'
ls | xargs -P 6 ffmpeg -i x
EOF")"
expect load-guard.sh allow "ollama list"                 "$(bash_payload 'ollama list')"
expect load-guard.sh allow "opening blender"             "$(bash_payload 'blender scene.blend')"
expect load-guard.sh allow "he asked for parallel"       "$(ops_payload 'ls | xargs -P 6 ffmpeg -i x' "$TMP" 'run these in parallel')"
expect load-guard.sh block "he said not in parallel"     "$(ops_payload 'ls | xargs -P 6 ffmpeg -i x' "$TMP" "don't run these in parallel")"
out="$(bash_payload 'ffmpeg -i a.mov a.mp4' | LOAD_GUARD_LOAD=999 bash ./load-guard.sh 2>/dev/null)"; code=$?
[ "$code" = 2 ] && echo "PASS  load-guard.sh  block  one more on a busy Mac" || { echo "FAIL  load-guard.sh  one more on a busy Mac: exit $code"; FAILS=$((FAILS + 1)); }
out="$(bash_payload 'nice -n 19 ffmpeg -i a.mov a.mp4' | LOAD_GUARD_LOAD=999 bash ./load-guard.sh 2>/dev/null)"; code=$?
[ "$code" = 0 ] && echo "PASS  load-guard.sh  allow  low priority on a busy Mac" || { echo "FAIL  load-guard.sh  low priority on a busy Mac: exit $code"; FAILS=$((FAILS + 1)); }
