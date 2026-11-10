# Sourced by test-hooks.sh.
CD="$TMP/cd-repo"; ops_repo "$CD"
expect commit-deletes-guard.sh allow "nothing staged for removal" "$(ops_payload 'git commit -m change' "$CD")"
git -C "$CD" rm -q --cached b.txt
expect commit-deletes-guard.sh block "a staged removal nobody named" "$(ops_payload 'git commit -m "update the page"' "$CD")"
expect commit-deletes-guard.sh block "forged override word"      "$(ops_payload "COMMIT_DELETES_OK=x git commit -m update" "$CD")"
expect commit-deletes-guard.sh block "after a cd"                "$(ops_payload "cd $CD && git commit -m update" "$TMP")"
expect commit-deletes-guard.sh block "he said not to remove"     "$(ops_payload 'git commit -m update' "$CD" "don't remove anything")"
expect commit-deletes-guard.sh allow "he asked to delete it"     "$(ops_payload 'git commit -m "remove b"' "$CD" 'delete the b file')"
expect commit-deletes-guard.sh allow "named paths only"          "$(ops_payload 'git commit -m update -- a.txt' "$CD")"
expect commit-deletes-guard.sh allow "the word commit in an echo" "$(ops_payload 'echo git commit -m update' "$CD")"
git -C "$CD" reset -q
rm "$CD/b.txt"
expect commit-deletes-guard.sh block "commit -am sweeps a deleted file" "$(ops_payload 'git commit -am update' "$CD")"
expect commit-deletes-guard.sh allow "plain commit leaves it alone" "$(ops_payload 'git commit -m update' "$CD")"
