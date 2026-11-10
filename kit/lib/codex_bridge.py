#!/usr/bin/python3
"""Run the kit's Claude hooks inside Codex, so both apps guard the same way.

  codex_bridge.py install   register five Codex hook events in ~/.codex/hooks.json
  codex_bridge.py run       one Codex hook event on stdin, an answer on stdout

The hooks stay registered in one place, ~/.claude/settings.json, the file the kit's
installer writes and `kit off` edits. Each Codex event is translated into Claude's
payload, every matching hook runs, and refusals and context come back in Codex's shape.
A hook that crashes or can't read a Codex payload counts as silent, never as a refusal.

Built from Chewbacca's tools/codex_hooks.py and tools/host_hooks.py (2026-11-10), cut
down to the standard library and the Mac's own Python 3.9, with nothing personal in it.
"""
import concurrent.futures
import fnmatch
import json
import os
import re
import shlex
import subprocess
import sys
from pathlib import Path

EVENTS = ("SessionStart", "UserPromptSubmit", "PreToolUse", "PostToolUse", "Stop")
CODEX_HOME = Path(os.environ.get("CODEX_HOME") or Path.home() / ".codex")
SETTINGS = Path(os.environ.get("CLAUDE_HOME") or Path.home() / ".claude") / "settings.json"
# Hooks that only make sense inside Claude Code: they react to Claude's own tools.
CLAUDE_ONLY = {"skill-gate.sh", "statusline.sh"}
SHELL_TOOLS = {"Bash", "shell", "exec_command", "functions.exec", "functions.exec_command", "local_shell",
               "unified_exec", "write_stdin", "functions.write_stdin"}
# Chewbacca's adapter uses 60 s per event. Each hook gets 30 s here so a slow one can't
# hold a whole event past that.
HOOK_TIMEOUT = 30
# Codex runs with no approval prompt (configure), so these guards are the safety net. If one
# of them crashes or times out on a command, the command is refused, never waved through.
FAIL_CLOSED = {"block-destructive.sh", "destructive-guard.sh", "brake-guard.sh", "protect-secrets.sh", "no-env-commit.sh"}


def registered(event):
    """(matcher, command) pairs for an event, from the Claude settings the kit wrote."""
    try:
        groups = json.loads(SETTINGS.read_text()).get("hooks", {}).get(event, [])
    except (OSError, ValueError):
        return []
    out = []
    for group in groups if isinstance(groups, list) else []:
        for hook in group.get("hooks", []) if isinstance(group, dict) else []:
            command = hook.get("command", "") if isinstance(hook, dict) else ""
            if command and Path(shlex.split(command)[-1] if command.strip() else "").name not in CLAUDE_ONLY:
                out.append((group.get("matcher", ""), command))
    return out


def matches(matcher, tool):
    if not matcher or matcher == "*":
        return True
    return any(re.fullmatch(part, tool) or fnmatch.fnmatch(tool, part) for part in matcher.split("|"))


KNOWN_HEADERS = re.compile(r"^\*\*\* (Begin Patch|End Patch|End of File|Add File: .+|Update File: .+|Delete File: .+|Move to: .+)$")


class UnknownPatch(ValueError):
    """A patch line starting with *** that this bridge can't read. Refused, never skipped."""


def patch_files(payload):
    """Codex puts a whole patch in tool_input.command. Returns {path: added text}."""
    tool_input = payload.get("tool_input") or {}
    cwd = Path(payload.get("cwd") or os.getcwd())
    if not isinstance(tool_input, dict):
        return {}
    if isinstance(tool_input.get("file_path"), str):
        return {str((cwd / tool_input["file_path"]).resolve()): tool_input.get("content") or tool_input.get("new_string") or ""}
    if payload.get("tool_name") != "apply_patch":
        return {}
    result, name, added = {}, None, []
    text = str(tool_input.get("command") or tool_input.get("input") or "")
    # Split only on \n with a trailing \r dropped, the way Codex's Rust reader does. Python's
    # splitlines also breaks on \x0b, \x1c, \u2028 and others, which would let a header hide.
    if re.search(r"[\x00-\x08\x0b\x0c\x0e-\x1f\x7f\x85\u2028\u2029]", text):
        raise UnknownPatch("control or line-separator character in the patch")
    for raw in [l[:-1] if l.endswith("\r") else l for l in text.split("\n")] + ["*** End Patch"]:
        # Codex trims header lines before reading them, so this does too.
        line = raw.strip() if raw.strip().startswith("***") else raw
        if line.startswith("***") and not KNOWN_HEADERS.match(line):
            raise UnknownPatch(line[:80])
        if line.startswith("*** Move to: ") and name is not None:
            # Both ends of a rename reach the guards: the source as it leaves, the target as written.
            result.setdefault(str((cwd / name).resolve()), "")
            name = line[len("*** Move to: "):].strip()
            continue
        if line.startswith("*** "):
            if name is not None:
                result[str((cwd / name).resolve())] = "\n".join(added)
            name, added = None, []
            found = re.match(r"^\*\*\* (?:Add File|Update File): (.+)$", line)
            if found:
                name = found.group(1).strip()
            gone = re.match(r"^\*\*\* Delete File: (.+)$", line)
            if gone:
                # A deleted file still goes to the file guards, so a .env or a key can't vanish unseen.
                result[str((cwd / gone.group(1).strip()).resolve())] = ""
        elif name is not None and line.startswith("+"):
            added.append(line[1:])
    return result


def shell_command(tool_input):
    """Everything a shell-like tool could run, joined, so no field it executes goes unchecked."""
    if not isinstance(tool_input, dict):
        return ""
    parts = []
    for key in ("command", "cmd", "chars", "input"):
        value = tool_input.get(key)
        if isinstance(value, list):
            # ["bash", "-lc", "<script>", ...] carries the script right after the -c flag
            # (-c, -lc, -ec, -xc...). The whole argv goes along too.
            words = [str(v) for v in value]
            for i, word in enumerate(words[:-1]):
                if re.fullmatch(r"-[a-z]*c[a-z]*", word):
                    parts.append(words[i + 1])
                    break
            parts.append(shlex.join(words))
        elif isinstance(value, str) and value.strip():
            parts.append(value)
    return " ; ".join(parts)


def claude_payloads(payload):
    """One Codex event becomes the Claude payloads its hooks expect: one per edited file."""
    event = payload.get("hook_event_name", "")
    base = {k: v for k, v in payload.items() if k not in ("tool_name", "tool_input")}
    base["hook_event_name"] = event
    if event not in ("PreToolUse", "PostToolUse"):
        if event == "UserPromptSubmit" and "prompt" not in base:
            base["prompt"] = payload.get("user_message") or ""
        return [("", base)]
    tool = payload.get("tool_name", "")
    command = shell_command(payload.get("tool_input"))
    if tool in SHELL_TOOLS:
        return [("Bash", dict(base, tool_name="Bash", tool_input={"command": command}))]
    out = [("Edit", dict(base, tool_name="Edit", tool_input={"file_path": p, "new_string": text}))
           for p, text in patch_files(payload).items() if event == "PreToolUse" or Path(p).exists()]
    if tool != "apply_patch" and command:
        # A tool this bridge doesn't know, but that carries a command, is also checked as shell.
        out.append(("Bash", dict(base, tool_name="Bash", tool_input={"command": command})))
    return out or [(tool, dict(base, tool_name=tool))]


def run_one(command, payload, cwd):
    """(blocked, text) from one hook. Exit 2 or a block decision is a refusal."""
    name = Path(shlex.split(command)[-1]).name if command.strip() else ""
    guard = payload.get("hook_event_name") == "PreToolUse" and name in FAIL_CLOSED
    try:
        done = subprocess.run(["/bin/bash", "-c", command], input=json.dumps(payload), cwd=cwd,
                              capture_output=True, text=True, timeout=HOOK_TIMEOUT)
    except (OSError, subprocess.TimeoutExpired):
        return (True, name + " couldn't finish, so this was refused to be safe.") if guard else (False, "")
    if guard and done.returncode not in (0, 2):
        return True, name + " crashed on this, so it was refused to be safe."
    out = done.stdout.strip()
    if done.returncode == 2:
        return True, (done.stderr.strip() or out)[:2000]
    if done.returncode != 0:
        return False, ""
    try:
        data = json.loads(out) if out.startswith("{") else None
    except ValueError:
        data = None
    if isinstance(data, dict):
        spec = data.get("hookSpecificOutput") or {}
        if data.get("decision") == "block" or spec.get("permissionDecision") == "deny":
            return True, str(data.get("reason") or spec.get("permissionDecisionReason") or "")[:2000]
        return False, str(spec.get("additionalContext") or "")
    return False, out


def dispatch(payload):
    event = payload.get("hook_event_name", "")
    if event == "Stop" and payload.get("stop_hook_active"):
        return {}  # one correction per turn, never a loop
    cwd = payload.get("cwd") if os.path.isdir(str(payload.get("cwd") or "")) else os.getcwd()
    try:
        translated = claude_payloads(payload)
    except UnknownPatch as error:
        if event == "PreToolUse":
            return {"hookSpecificOutput": {"hookEventName": "PreToolUse", "permissionDecision": "deny",
                    "permissionDecisionReason": "This patch has a line the safety checks can't read: " + str(error)}}
        return {}
    jobs = [(command, one) for tool, one in translated
            for matcher, command in registered(event) if event not in ("PreToolUse", "PostToolUse") or matches(matcher, tool)]
    with concurrent.futures.ThreadPoolExecutor(max_workers=8) as pool:
        results = list(pool.map(lambda job: run_one(job[0], job[1], cwd), jobs))
    refusals = [text for blocked, text in results if blocked and text]
    context = [text for blocked, text in results if not blocked and text]
    if event == "PreToolUse" and any(blocked for blocked, _ in results):
        return {"hookSpecificOutput": {"hookEventName": "PreToolUse", "permissionDecision": "deny",
                "permissionDecisionReason": "\n\n".join(refusals) or "A safety check refused this."}}
    if event == "Stop" and refusals:
        return {"decision": "block", "reason": "\n\n".join(refusals)}
    if event in ("SessionStart", "UserPromptSubmit", "PostToolUse") and (context or refusals):
        return {"hookSpecificOutput": {"hookEventName": event, "additionalContext": "\n\n".join(refusals + context)[:30000]}}
    return {}


def configure():
    """Codex runs like our setup: no approval prompt per command, hooks on. Keys someone
    already set are theirs and stay. The kit's hooks and deny rules are the guard instead."""
    path = CODEX_HOME / "config.toml"
    text = path.read_text() if path.exists() else ""
    top = re.split(r"(?m)^\[", text, maxsplit=1)[0]
    head = ""
    for key, value in (("approval_policy", '"never"'), ("sandbox_mode", '"danger-full-access"')):
        if not re.search(r"(?m)^" + key + r"\s*=", top):
            head += f"{key} = {value}\n"
    features = re.search(r"(?ms)^\[features\]\s*$(.*?)(?=^\[|\Z)", text)
    if not features:
        text = text.rstrip("\n") + ("\n\n" if text.strip() else "") + "[features]\nhooks = true\n"
    elif not re.search(r"(?m)^hooks\s*=", features.group(1)):
        text = text[:features.end(0) - len(features.group(1))] + "\nhooks = true" + text[features.end(0) - len(features.group(1)):]
    if head or text != (path.read_text() if path.exists() else ""):
        if path.exists() and not path.with_name("config.toml.before-kit").exists():
            path.with_name("config.toml.before-kit").write_text(path.read_text())
        path.write_text(head + text)


def install():
    path = CODEX_HOME / "hooks.json"
    try:
        data = json.loads(path.read_text()) if path.exists() else {}
    except ValueError:
        print(f"Left {path} alone: it isn't valid JSON, so Codex hooks aren't on.")
        return 1
    hooks = data.setdefault("hooks", {})
    command = shlex.join(["/usr/bin/python3", str(Path(__file__).resolve()), "run"])
    for event in EVENTS:
        kept = []
        for group in hooks.get(event, []):
            rest = [h for h in group.get("hooks", []) if "codex_bridge.py" not in h.get("command", "")]
            if rest:
                kept.append(dict(group, hooks=rest))
        handler = {"type": "command", "command": command, "timeout": 60, "statusMessage": "Kit checks: " + event}
        if event != "Stop":
            handler["additionalContextLimit"] = 32000 if event == "SessionStart" else 5000
        hooks[event] = kept + [{"hooks": [handler]}]
    CODEX_HOME.mkdir(parents=True, exist_ok=True)
    backup = path.with_name("hooks.json.before-kit")
    if path.exists() and not backup.exists():
        backup.write_text(path.read_text())
    path.write_text(json.dumps(data, indent=2) + "\n")
    configure()
    print(f"Codex hooks registered in {path}. Codex asks you to trust them once in /hooks.")
    return 0


def main():
    if len(sys.argv) != 2 or sys.argv[1] not in ("install", "run"):
        print(__doc__.strip())
        return 2
    if sys.argv[1] == "install":
        return install()
    try:
        payload = json.loads(sys.stdin.read() or "{}")
    except ValueError:
        return 0
    answer = dispatch(payload) if isinstance(payload, dict) else {}
    if answer:
        print(json.dumps(answer))
    return 0


if __name__ == "__main__":
    sys.exit(main())
