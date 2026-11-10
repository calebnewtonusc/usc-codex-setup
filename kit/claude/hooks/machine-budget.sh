#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
# Keeps agents from taking the Mac away from the user. load-guard covers named heavy tools.
# This covers the rest: each subagent is a whole Claude process, and an export or a render
# can already be eating the Mac when a new job starts.
#
#   calm  nothing happens.
#   warm  (load at or past one per core) the next message is told the Mac is busy, and big
#         workflow fan-outs are refused.
#   hot   (load at or past two per core) new subagents are refused too.
#
# Those two lines come from one 14 core Mac that felt slow at load 19 and up, and have never
# been measured on the user's. It goes through when their message this turn says it's worth it.
command -v python3 >/dev/null 2>&1 || exit 0
read -r -d '' CODE <<'PY'
import os, sys
sys.path.insert(0, os.environ["HOOK_DIR"])
import hooklib, shellwords as sw

data = hooklib.payload()
try:
    load = float(os.environ["MB_LOAD"])
except (KeyError, ValueError):
    load = os.getloadavg()[0]
cores = os.cpu_count() or 8
level = "hot" if load >= 2 * cores else "warm" if load >= cores else "calm"
if level == "calm":
    sys.exit(0)
state = "load %.0f on %d cores" % (load, cores)
event, tool = data.get("hook_event_name"), data.get("tool_name")
if event == "UserPromptSubmit":
    hooklib.note("UserPromptSubmit",
                 "The Mac is busy (%s). Do this turn here: no workflow fan-outs%s, and run builds and tests one at a time. "
                 "If the user says it's slow, tell them what's using it (an export or render of their own may be the cause) before digging." % (
                     state, ", no subagents" if level == "hot" else ""))
if event != "PreToolUse":
    sys.exit(0)
if tool == "Workflow" or (tool in ("Agent", "Task") and level == "hot"):
    if not sw.asked(data, r"\b(worth it|full speed|i don'?t care|anyway|in parallel)\b"):
        hooklib.deny("machine-budget: the Mac is busy (%s), so starting more would make it worse. Do this work here, one piece at a time, or ask the user if it's worth it." % state)
PY
HOOK_DIR="$(cd "$(dirname "$0")" && pwd)" exec python3 -I -c "$CODE"
