# Sourced by test-hooks.sh.
UP="$TMP/up"; ops_repo "$UP"; printf 'edit\n' >>"$UP/a.txt"
up() { jq -n --arg c "$UP" --arg s "${1:-mine}" '{cwd:$c,session_id:$s}'; }
expect_out unpushed-work-check.sh says "first time: reminds" 'uncommitted' "$(up)"
expect_out unpushed-work-check.sh quiet "same state: says it once" 'uncommitted' "$(up)"
printf 'more\n' >"$UP/new.txt"
expect_out unpushed-work-check.sh says "a new file re-arms it" 'uncommitted' "$(up)"
UQ="$TMP/uq"; ops_repo "$UQ"; for i in $(seq 1 30); do : >"$UQ/clip$i.mov"; done
uq() { jq -n --arg c "$UQ" '{cwd:$c,session_id:"film"}'; }
expect_out unpushed-work-check.sh says "commits still count" 'not pushed' "$(uq)"
OTHERS="$TMP/uo"; ops_repo "$OTHERS"; git init -q --bare "$TMP/uo.git"; git -C "$OTHERS" remote add origin "$TMP/uo.git"; git -C "$OTHERS" push -qu origin HEAD 2>/dev/null
printf 'edit\n' >>"$OTHERS/a.txt"
wl "$(cd "$OTHERS" && pwd -P)/a.txt" someone-else; wl "$OTHERS/a.txt" someone-else
uo() { jq -n --arg c "$OTHERS" --arg s "$1" '{cwd:$c,session_id:$s}'; }
expect_out unpushed-work-check.sh quiet "another session's file" 'uncommitted' "$(uo me)"
expect_out unpushed-work-check.sh says "that session's own check speaks" 'uncommitted' "$(uo someone-else)"
for i in $(seq 1 30); do : >"$OTHERS/clip$i.mov"; done
git -C "$OTHERS" -c user.name=t -c user.email=t@t commit -qam save
git -C "$OTHERS" push -q 2>/dev/null
expect_out unpushed-work-check.sh quiet "a folder of footage isn't forgotten work" 'uncommitted' "$(uo third)"
rm -f "$LOG"
