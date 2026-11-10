# Sourced by test-hooks.sh.
mkdir -p "$HOME/.config/gh"; printf 'github.com:\n    user: sam-films\n' >"$HOME/.config/gh/hosts.yml"
PG="$TMP/pg-mine"; ops_repo "$PG"; git -C "$PG" remote add origin https://github.com/sam-films/site.git
PF="$TMP/pg-fork"; ops_repo "$PF"; git -C "$PF" remote add origin https://github.com/sam-films/tool.git; git -C "$PF" remote add upstream git@github.com:someone/tool.git
expect pr-guard.sh block "someone else's repo"          "$(ops_payload 'gh pr create --repo someone/tool --title x' "$PG")"
expect pr-guard.sh block "a fork aims at the original"  "$(ops_payload 'gh pr create --title x' "$PF")"
expect pr-guard.sh block "own repo then someone else's" "$(ops_payload 'gh pr create -R sam-films/site -R someone/tool' "$PG")"
expect pr-guard.sh block "forged override word"         "$(ops_payload 'PR_OK=1 gh pr create --repo someone/tool' "$PG")"
expect pr-guard.sh block "he said not to open a PR"     "$(ops_payload 'gh pr create --repo someone/tool' "$PG" "don't open a pr yet")"
expect pr-guard.sh allow "he asked for one"             "$(ops_payload 'gh pr create --repo someone/tool' "$PG" 'open a pull request on that project')"
expect pr-guard.sh allow "his own repo"                 "$(ops_payload 'gh pr create --title x' "$PG")"
expect pr-guard.sh allow "his own, named"               "$(ops_payload 'gh pr create --repo Sam-Films/site' "$PG")"
expect pr-guard.sh allow "reading PRs"                  "$(ops_payload 'gh pr list --repo someone/tool' "$PG")"
expect pr-guard.sh allow "the words in an echo"         "$(ops_payload 'echo gh pr create --repo someone/tool' "$PG")"
rm "$HOME/.config/gh/hosts.yml"
expect pr-guard.sh allow "not signed in: stays out of it" "$(ops_payload 'gh pr create --repo someone/tool' "$PG")"
