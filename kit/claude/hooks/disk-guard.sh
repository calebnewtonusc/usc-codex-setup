#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
# UserPromptSubmit. When the Mac is low on space, says so before a render or an export
# fails halfway. Film work fills a disk fast, and at a few hundred MB free even Claude's
# terminal stops working, because every command writes its output to a file first.
#
# It never deletes anything of the user's. Footage, Movies, Downloads and the Trash are theirs.
# The only thing it clears on its own is the caches below, which rebuild themselves and hold
# none of their work: pip, uv and npm download caches.
#
# 20 GB leaves room to act before tools start failing, and 5 GB is where to stop starting
# big things. Both come from one Mac that grew about 3 GB an hour under heavy use, not from
# The user's. It speaks at most once in 6 hours until it's critical, so a full drive during a
# shoot isn't a nag on every message.
cat >/dev/null 2>&1
LOW_GB="${DISK_LOW_GB:-20}"
CRIT_GB="${DISK_CRIT_GB:-5}"
if [ -n "${KIT_DISK_FREE_KB:-}" ]; then
  FREE_KB="$KIT_DISK_FREE_KB"
else
  VOL=/System/Volumes/Data; [ -d "$VOL" ] || VOL=/
  FREE_KB="$(df -k "$VOL" 2>/dev/null | awk 'NR==2 {print $4}')"
fi
case "$FREE_KB" in ""|*[!0-9]*) exit 0 ;; esac
FREE_GB=$((FREE_KB / 1048576))
[ "$FREE_GB" -lt "$LOW_GB" ] || exit 0
command -v jq >/dev/null 2>&1 || exit 0

STATE="$HOME/.claude/kit-state"
mkdir -p "$STATE" 2>/dev/null || exit 0
NOW="$(date +%s)"
LAST="$(cat "$STATE/disk-guard-said" 2>/dev/null || echo 0)"
case "$LAST" in ""|*[!0-9]*) LAST=0 ;; esac
if [ "$FREE_GB" -ge "$CRIT_GB" ] && [ $((NOW - LAST)) -lt 21600 ]; then
  exit 0
fi
echo "$NOW" >"$STATE/disk-guard-said" 2>/dev/null

CLEARED=""
if mkdir "$STATE/disk-guard-lock" 2>/dev/null; then
  PRUNE="${KIT_DISK_PRUNE_CMD:-rm -rf \"\$HOME/Library/Caches/pip\"; command -v uv >/dev/null && uv cache prune --force; command -v npm >/dev/null && npm cache clean --force; true}"
  ( trap 'rmdir "$STATE/disk-guard-lock" 2>/dev/null' EXIT
    nice -n 19 bash -c "$PRUNE" ) </dev/null >/dev/null 2>&1 &
  disown 2>/dev/null
  CLEARED=" Clearing download caches that rebuild themselves (pip, uv, npm) in the background."
fi
MSG="Disk is low: $FREE_GB GB free on this Mac.$CLEARED Tell the user. Don't delete anything of theirs: Movies, footage, Downloads and the Trash are their call. If they want help, list the biggest folders (du -sh ~/* | sort -h) and let them choose, or suggest moving a finished project to an external drive."
if [ "$FREE_GB" -lt "$CRIT_GB" ]; then
  MSG="$MSG Below $CRIT_GB GB: don't start downloads, renders, exports or large builds until there's room."
fi
MSG="$MSG" jq -n '{hookSpecificOutput: {hookEventName: "UserPromptSubmit", additionalContext: env.MSG}}'
exit 0
