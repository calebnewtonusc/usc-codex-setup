# Sourced by test-hooks.sh.
dk() { printf '%s' '{"prompt":"hi"}' | KIT_DISK_FREE_KB="$1" KIT_DISK_PRUNE_CMD="touch $TMP/pruned" bash ./disk-guard.sh 2>&1; }
dk_check() { if printf '%s' "$2" | grep -qE "$3"; then echo "PASS  disk-guard.sh  $1"; else echo "FAIL  disk-guard.sh  $1: $2"; FAILS=$((FAILS + 1)); fi; }
dk_check "plenty of room stays quiet" "[$(dk 999999999)]" '^\[\]$'
out="$(dk 15000000)"
dk_check "low: tells him" "$out" 'Disk is low: 14 GB'
dk_check "low: never deletes his files" "$out" "Don't delete anything of theirs"
sleep 1
[ -f "$TMP/pruned" ] && echo "PASS  disk-guard.sh  low: clears regenerable caches" || { echo "FAIL  disk-guard.sh  the cache clear never ran"; FAILS=$((FAILS + 1)); }
dk_check "low again: says it once" "[$(dk 15000000)]" '^\[\]$'
dk_check "critical: says it every time" "$(dk 3000000)" 'Below 5 GB'
# The list it clears is the whole risk, so it's read directly: caches only, nothing of his.
if grep -E '^ *PRUNE=' disk-guard.sh | grep -qE 'Movies|Downloads|Documents|Desktop|Trash|Pictures|brain|Volumes'; then
  echo "FAIL  disk-guard.sh  the clear list names one of Sam's folders"; FAILS=$((FAILS + 1))
else echo "PASS  disk-guard.sh  the clear list names none of Sam's folders"; fi
