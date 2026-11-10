#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
# PreToolUse on Bash. Railway deploys go through GitHub: push to main and Railway builds it.
# Refuses `railway up`, `railway redeploy`, and the same thing through Railway's API.
#
# Why it exists: a deploy made by upload has no history and no way back, and a service fed
# that way ignores your pushes, so a fix can sit undeployed while everyone thinks it's live.
# It goes through when the user's message this turn names `railway up` themself. There is no
# override word, since an agent could type one.
INPUT="$(cat)"
case "$INPUT" in *railway*) ;; *) exit 0 ;; esac
command -v python3 >/dev/null 2>&1 || exit 0
read -r -d '' CODE <<'PY'
import os, re, subprocess, sys
sys.path.insert(0, os.environ["HOOK_DIR"])
import hooklib, shellwords as sw

data = hooklib.payload()
cmd = sw.command_of(data)
if not cmd:
    sys.exit(0)
hit = None
cwd = data.get("cwd") if isinstance(data.get("cwd"), str) and data.get("cwd") else os.getcwd()
where = cwd
for w, seg, here in sw.walk(cmd, cwd):
    if os.path.basename(w[0]) == "railway" and w[1:2] and w[1] in ("up", "redeploy"):
        hit, where = w[1], here or cwd
        break
API = re.search(r"backboard\.railway\.(com|app)|railway\.(com|app)/graphql", cmd, re.I) and re.search(
    r"serviceInstanceDeploy|serviceInstanceRedeploy|deploymentRedeploy|deploymentInstanceExecutionCreate|environmentTriggersDeploy", cmd)
if not hit and not API:
    sys.exit(0)
if sw.asked(data, r"\brailway (up|redeploy)\b"):
    sys.exit(0)
try:
    origin = subprocess.run(["git", "-C", where, "remote", "get-url", "origin"], capture_output=True, text=True, timeout=2).stdout
except (OSError, subprocess.TimeoutExpired):
    origin = ""
if "github.com" in origin:
    hooklib.deny("railway-up-guard: this project is on GitHub, so deploy through GitHub. In the Railway dashboard, connect the service to the repo once "
                 "(service, Settings, Source). After that `git push` is the deploy. If Railway's queue is stuck, check status.railway.com and push an empty commit once it recovers.")
hooklib.deny("railway-up-guard: this folder isn't on GitHub, so this upload would be the only record the deploy ever happened, with no way back. "
             "Make the repo first (`gh repo create <name> --private --source . --push`), connect the service to it in the Railway dashboard, and then `git push` is the deploy.")
PY
HOOK_DIR="$(cd "$(dirname "$0")" && pwd)" exec python3 -I -c "$CODE" <<<"$INPUT"
