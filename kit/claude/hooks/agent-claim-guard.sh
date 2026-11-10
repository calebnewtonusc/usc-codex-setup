#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
# Stop hook. Sends a reply back when it says background work is running and nothing this
# turn started any.
#
# Why it exists: a tool saying a message was accepted doesn't mean anything is alive. A reply
# can tell the user "that agent is still working on it" while nothing is, and they wait for
# something that will never arrive. "The dev server is running" is not this claim and passes.
# Once per reply, never on the retry.
command -v python3 >/dev/null 2>&1 || exit 0
read -r -d '' CODE <<'PY'
import os, re, sys
sys.path.insert(0, os.environ["HOOK_DIR"])
import hooklib

data = hooklib.payload()
msg = data.get("last_assistant_message")
if data.get("stop_hook_active") or not isinstance(msg, str) or not msg:
    sys.exit(0)
# Talk about a claim isn't a claim: quoted text and sentences that report one are dropped.
plain = re.sub(r'"[^"]*"|`[^`]*`', "", msg).replace("\n", " ")
sentences = [s for s in re.split(r"(?<=[.!?]) ", plain)
             if not re.search(r"\b(whether|claims?|claimed|says?|said|misread|if)\b", s, re.I)]
CLAIM = re.compile(
    r"(spawn(ed|ing)?|launch(ed|ing)?|resum(ed|ing)|kick(ed)? off|fann?(ed|ing) out|dispatch(ed)?)[^.]{0,60}(agent|subagent|in the background)"
    r"|(agent|subagent)s?[^.]{0,60}((is|are|'s|still) (still )?(running|in flight|working on)|in the background)"
    r"|(agent|subagent|job)s?[^.]{0,40}(hasn't|has not|have not|haven't) (reported|come back|returned|landed)", re.I)
if not any(CLAIM.search(s) for s in sentences):
    sys.exit(0)
for tool in hooklib.turn(data.get("transcript_path"))["tools"]:
    if tool["error"]:
        continue
    if tool["name"] in ("Agent", "Task", "Workflow", "TaskList") or tool["input"].get("run_in_background"):
        sys.exit(0)
hooklib.block("Your reply says background work is running, and nothing in this turn started any or checked on it. "
              "A message being accepted doesn't mean an agent is alive. Start it and check the result, list what's running, "
              "or say plainly that it isn't running. Don't explain this check.")
PY
HOOK_DIR="$(cd "$(dirname "$0")" && pwd)" exec python3 -I -c "$CODE"
