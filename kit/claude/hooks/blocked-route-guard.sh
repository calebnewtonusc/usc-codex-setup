#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
# Stop hook. A BLOCKED: line that hands the user a click has to show two ways of doing that
# click were tried first.
#
# Why it exists: one route failing (a browser extension not connected) is a reason to try
# the next route, not a reason to hand them the chore. A real blocker stays a blocker: a
# sign-in, a password, a code on their phone, a permission only they can grant, or a choice
# that's their. Those pass with no routes named. Only a BLOCKED: that opens a line counts, so
# a sentence describing this rule isn't refused by it. Once per reply, never on the retry.
command -v python3 >/dev/null 2>&1 || exit 0
read -r -d '' CODE <<'PY'
import os, re, sys
sys.path.insert(0, os.environ["HOOK_DIR"])
import hooklib

data = hooklib.payload()
msg = data.get("last_assistant_message")
if data.get("stop_hook_active") or not isinstance(msg, str) or "BLOCKED:" not in msg:
    sys.exit(0)
UI = re.compile(r"\bclick\b|\bon (?:ur|your) screen\b|\bin (?:its|the) UI\b|\bhas to (?:be done by|happen on) (?:u|you|ur)\b|\b(?:sort|hide|toggle|drag) (?:the|it|them)\b", re.I)
HANDS = re.compile(r"\b(sign(ing)?[- ]?in|log(ging)?[- ]?in|password|2fa|two[- ]factor|verification code|passkey|approve|permission|privacy|captcha|your call|your decision|you decide|plug|pay|purchase)\b", re.I)
blocks = [m.group(0) for m in re.finditer(r"(?m)^[ \t>*-]*BLOCKED:.*(?:\n(?![ \t]*\n).*)*", msg)]
handoff = [b for b in blocks if UI.search(b) and not HANDS.search(b)]
if not handoff:
    sys.exit(0)
ROUTES = (r"claude in chrome|chrome extension", r"browser pane|built-in browser|in-app browser", r"computer[- ]use", r"peekaboo",
          r"playwright", r"devtools", r"\bapi\b", r"\bcli\b|command line", r"applescript|osascript")
tried = [p for p in ROUTES if re.search(p, msg, re.I)]
if len(tried) < 2:
    hooklib.block("This BLOCKED: hands the user a click, and it names %d route tried. One failure is a reason to try the next route: the site's API or command line tool, "
                  "Claude in Chrome, the browser pane, computer use. Try the next one now. If two or more truly fail, name each and how it failed, then hand it over." % len(tried))
PY
HOOK_DIR="$(cd "$(dirname "$0")" && pwd)" exec python3 -I -c "$CODE"
