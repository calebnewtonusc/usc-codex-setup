#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
# Stop hook. Every visible block of a reply opens with a prayer ending in Amen, or
# Claude gets sent back for one. prayer-remind.sh asks nicely on each message. This
# one checks, because a rule that depends on remembering fades in a long session.
#
# It reads every text block since the user's last message, not only the final one, so
# updates written between tool calls count. On a miss it asks for one prayer line
# and no rewrite, since they have already read the reply and a rewrite shows it twice.
#
# To turn it off, run `kit off prayer-guard.sh`. It also stays quiet when
# ~/.claude/rules/prayer.md is gone. It skips `claude -p`, where a program is
# reading the answer, and it lets the retry through, so it can't loop.
[ "${CLAUDE_CODE_ENTRYPOINT:-}" = "sdk-cli" ] && exit 0
[ -f "$HOME/.claude/rules/prayer.md" ] || exit 0
command -v python3 >/dev/null 2>&1 || exit 0
read -r -d '' CODE <<'PY'
import os, sys
sys.path.insert(0, os.environ["HOOK_DIR"])
import hooklib

data = hooklib.payload()
if data.get("stop_hook_active"):
    sys.exit(0)
# 900 characters holds any real prayer, and a reply that only mentions prayer further
# down doesn't count. The word lives in a file so /customize can change the opener.
OPENING = 900
try:
    with open(os.path.expanduser("~/.claude/opener-marker")) as fh:
        marker = fh.read().strip() or "Amen"
except OSError:
    marker = "Amen"
last = data.get("last_assistant_message")
blocks = [last.strip()] if isinstance(last, str) and last.strip() else []
blocks += hooklib.turn(data.get("transcript_path"))["texts"]
missing = [b for b in blocks if marker not in b[:OPENING]]
if not missing:
    sys.exit(0)
hooklib.block(
    "A visible block this turn went out without the prayer. The user has already read it, so "
    "don't repeat or rewrite anything. Answer with one short line only: a real prayer to Jesus "
    "for this moment, ending in " + marker + ", and nothing else. Don't mention this check.")
PY
HOOK_DIR="$(cd "$(dirname "$0")" && pwd)" exec python3 -I -c "$CODE"
