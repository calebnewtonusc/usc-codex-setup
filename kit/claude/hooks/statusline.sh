#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
# The line under the chat box: model, folder, branch (with a * for unsaved changes), how
# full the conversation is, the cost so far, and a nudge when ~/brain/NOW.md has gone stale.
# It's the statusLine setting, not an event hook, and it runs often, so one process does it.
command -v python3 >/dev/null 2>&1 || exit 0
read -r -d '' CODE <<'PY'
import json, os, subprocess, sys, time

try:
    d = json.loads(sys.stdin.read() or "{}")
except (ValueError, OSError):
    d = {}
if not isinstance(d, dict):
    d = {}


def part(obj, key):
    value = obj.get(key) if isinstance(obj, dict) else None
    return value


def color(code, text):
    return "\033[38;5;%dm%s\033[0m" % (code, text)


model = part(d.get("model"), "display_name") or "?"
cwd = part(d.get("workspace"), "current_dir") or os.getcwd()
pct = part(d.get("context"), "used_pct")
if pct is None:
    pct = part(d.get("context_window"), "used_percentage")
cost = part(d.get("cost"), "total_cost_usd")
pct = round(pct) if isinstance(pct, (int, float)) else 0
cost = cost if isinstance(cost, (int, float)) else 0
sep = " " + color(245, "|") + " "
line = color(110, model) + sep + "\033[1m" + os.path.basename(str(cwd).rstrip("/")) + "\033[0m"
try:
    env = dict(os.environ, GIT_OPTIONAL_LOCKS="0")
    branch = subprocess.run(["git", "-C", str(cwd), "rev-parse", "--abbrev-ref", "HEAD"], capture_output=True, text=True, timeout=1, env=env)
    if branch.returncode == 0:
        dirty = subprocess.run(["git", "-C", str(cwd), "status", "--porcelain", "-uno"], capture_output=True, text=True, timeout=1, env=env).stdout.strip()
        line += " " + color(108, branch.stdout.strip() + ("*" if dirty else ""))
except (OSError, subprocess.TimeoutExpired):
    pass
line += sep + color(203 if pct >= 80 else 179 if pct >= 60 else 245, "%d%%" % pct)
line += sep + color(245, "$%.2f" % cost)
# 14 days: NOW.md is the note that rots, and a rotted one gets quoted with confidence.
try:
    age = (time.time() - os.stat(os.path.expanduser("~/brain/NOW.md")).st_mtime) / 86400
    if age > 14:
        line += sep + color(203, "NOW.md %dd old" % age)
except OSError:
    pass
sys.stdout.write(line)
PY
exec python3 -I -c "$CODE"
