#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
# PostToolUse on Agent and Task, and UserPromptSubmit. When a subagent that was handed a
# big plan comes back with findings, this writes what it said next to the plan. plan-check
# won't let a plan commit without it.
#
# Why it exists: a line in a review log is only text, so an agent could write "reviewer
# found the exit vague, tightened it" for a review it never got. This comes from the real
# tool call, so the findings are what really came back.
#
# It needs the plan's full path in the subagent's prompt. A background agent writes only a
# note of which plans it was given when it launches, and the receipt comes when its
# <task-notification> arrives, since the launch's own response isn't a review.
#
# It can't tell whether the prompt leaked the author's reasoning, and a hand-written file
# would still fool it. To turn it off, run `kit off plan-review-receipt.sh`.
command -v python3 >/dev/null 2>&1 || exit 0
read -r -d '' CODE <<'PY'
import html, json, os, re, sys, time
sys.path.insert(0, os.environ["HOOK_DIR"])
import hooklib, plan_core

STATE = os.path.expanduser("~/.claude/kit-state/plan-review")
# A one-liner isn't a review. Guessed, never measured.
MIN_REVIEW = 300


def record(plans, text, label):
    if not isinstance(text, str) or len(text.strip()) < MIN_REVIEW:
        return
    for plan in plans:
        try:
            with open(plan, errors="replace") as fh:
                body = fh.read()
        except OSError:
            continue
        if "## Riskiest assumptions" not in body:
            continue
        where = plan_core.review_path(plan)
        if os.path.islink(where):
            continue
        try:
            with open(where) as fh:
                found = json.load(fh)
            if not isinstance(found, dict) or not isinstance(found.get("reviews"), list):
                found = {"reviews": []}
        except (OSError, ValueError):
            found = {"reviews": []}
        found["reviews"].append({"core": plan_core.core_hash(body), "findings": text.strip()[:4000],
                                 "agent": str(label), "at": time.time()})
        hooklib.safe_write(where, json.dumps(found, indent=1))


def safe(agent):
    return re.sub(r"[^A-Za-z0-9_-]", "", str(agent))[:80]


data = hooklib.payload()
said = data.get("prompt")
if isinstance(said, str):
    # A finished background agent arrives as a prompt.
    if "<task-notification>" not in said:
        sys.exit(0)
    task = re.search(r"<task-id>([^<]+)</task-id>", said)
    done = re.search(r"<status>completed</status>", said)
    result = re.search(r"<result>(.*?)</result>", said, re.S)
    if not (task and done and result and safe(task.group(1))):
        sys.exit(0)
    pending = os.path.join(STATE, safe(task.group(1)) + ".json")
    try:
        with open(pending) as fh:
            waiting = json.load(fh)
        record(waiting.get("plans", []), html.unescape(result.group(1)), waiting.get("agent", ""))
        os.remove(pending)
    except (OSError, ValueError, AttributeError):
        pass
    sys.exit(0)

tool = data.get("tool_input")
if not isinstance(tool, dict) or not isinstance(tool.get("prompt"), str):
    sys.exit(0)
plans = [os.path.expanduser(p) for p in re.findall(r"(?:~|/)[^\s'\"`,)]*?\.md\b", tool["prompt"])]
plans = [p for p in plans if os.path.isfile(p)]
if not plans:
    sys.exit(0)
response = data.get("tool_response")
label = tool.get("description", "")
if isinstance(response, dict) and (response.get("isAsync") or response.get("status") == "async_launched"):
    agent = safe(response.get("agentId") or "")
    if agent:
        try:
            os.makedirs(STATE, exist_ok=True)
            hooklib.safe_write(os.path.join(STATE, agent + ".json"), json.dumps({"plans": plans, "agent": label}))
        except OSError:
            pass
    sys.exit(0)
if isinstance(response, dict):
    content = response.get("content")
    text = "\n".join(str(c.get("text", "")) for c in content if isinstance(c, dict)) if isinstance(content, list) else ""
else:
    text = str(response or "")
if "Async agent launched" in text:
    sys.exit(0)
record(plans, text, label)
sys.exit(0)
PY
HOOK_DIR="$(cd "$(dirname "$0")" && pwd)" exec python3 -I -c "$CODE"
