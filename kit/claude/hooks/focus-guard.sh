#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
# PreToolUse on Bash. Refuses a command that would pull an app or a browser tab to the
# front of the user's screen while they're working: `open` with no -g, `open -n` on a browser
# (a new browser window fronts even with -g), or AppleScript activating a browser.
#
# Why it exists: mid-edit, a window that jumps forward takes their keystrokes with it.
# Allowed: `open -g`, `open -R`, a System Settings pane they have to click, and any command
# with `foreground:` in a comment, for when they asked to see the thing right now. A wrong
# `foreground:` costs a window, not work, so that word is fine as the override.
INPUT="$(cat)"
case "$INPUT" in *open*|*osascript*) ;; *) exit 0 ;; esac
command -v python3 >/dev/null 2>&1 || exit 0
read -r -d '' CODE <<'PY'
import os, re, sys
sys.path.insert(0, os.environ["HOOK_DIR"])
import hooklib, shellwords as sw

data = hooklib.payload()
cmd = sw.command_of(data)
if not cmd or "foreground:" in cmd:
    sys.exit(0)
BROWSER = r"chrome|safari|arc|brave|firefox|edge"
why = None
# The same open from inside a script: subprocess.run(["open", "-na", ...]).
Q = "[\"']"
for m in re.finditer(r"[\[(,]\s*" + Q + r"open" + Q + r"\s*,([^\])]*)", cmd):
    rest = m.group(1)
    if not re.search(Q + r"-[A-Za-z]*g[A-Za-z]*" + Q, rest) or (
            re.search(Q + r"-[A-Za-z]*n[A-Za-z]*" + Q, rest) and re.search(BROWSER, rest, re.I)):
        why = "open from a script without -g"
for w, seg in sw.simple_commands(cmd):
    head, args = os.path.basename(w[0]), w[1:]
    if head == "open":
        flags = "".join(a[1:] for a in args if a.startswith("-") and not a.startswith("--"))
        if "n" in flags and re.search(BROWSER, seg, re.I):
            why = "open -n starts a browser window, which always comes to the front"
        elif "g" in flags or "R" in flags:
            continue
        else:
            targets = [a for a in args if not a.startswith("-")]
            if any(t.startswith("x-apple.systempreferences:") for t in targets):
                continue
            if targets or "a" in flags:
                why = "open without -g"
    elif head == "osascript" and re.search(r"(" + BROWSER + r")[^\"]*\"?\s*(to\s+)?activate|activate[^\n]{0,40}(" + BROWSER + r")", seg, re.I):
        why = "AppleScript brings a browser forward"
    if why:
        break
if why:
    hooklib.deny("focus-guard: this would pull a window to the front of the user's screen (" + why + "). Open things in the background: "
                 "`open -g URL` or `open -g -a App`. If they asked to see it right now, put `# foreground:` on the command and run it again.")
PY
HOOK_DIR="$(cd "$(dirname "$0")" && pwd)" exec python3 -I -c "$CODE" <<<"$INPUT"
