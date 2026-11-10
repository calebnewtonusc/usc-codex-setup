#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
# PreToolUse on Bash. Refuses opening a pull request on a repository the user doesn't own,
# unless their message this turn asked for one.
#
# Why it exists: a pull request on someone else's project is a public message under their
# name, and `gh pr create` from a fork aims at the original project by default. Opening one
# on their own repo is fine. It reads who they are from gh's own config, and stays out of the way
# when that can't be read.
INPUT="$(cat)"
case "$INPUT" in *gh*pr[[:space:]]*create*) ;; *) exit 0 ;; esac
command -v python3 >/dev/null 2>&1 || exit 0
read -r -d '' CODE <<'PY'
import os, re, subprocess, sys
sys.path.insert(0, os.environ["HOOK_DIR"])
import hooklib, shellwords as sw

data = hooklib.payload()
cmd = sw.command_of(data)
if not cmd:
    sys.exit(0)
login = None
try:
    with open(os.path.expanduser("~/.config/gh/hosts.yml")) as fh:
        m = re.search(r"^\s*user:\s*(\S+)", fh.read(), re.M)
        login = m.group(1) if m else None
except OSError:
    pass
if not login:
    sys.exit(0)


def owner_of(url):
    m = re.search(r"github\.com[:/]([^/]+)/", url or "")
    return m.group(1) if m else None


def remote(where, name):
    try:
        out = subprocess.run(["git", "-C", where, "remote", "get-url", name], capture_output=True, text=True, timeout=2)
    except (OSError, subprocess.TimeoutExpired):
        return None
    return out.stdout.strip() if out.returncode == 0 else None


cwd = data.get("cwd") if isinstance(data.get("cwd"), str) and data.get("cwd") else os.getcwd()
for w, seg, here in sw.walk(cmd, cwd):
    if os.path.basename(w[0]) != "gh" or w[1:3] != ["pr", "create"]:
        continue
    named = [w[i + 1] for i, a in enumerate(w[:-1]) if a in ("-R", "--repo")]
    named += [a.split("=", 1)[1] for a in w if a.startswith("--repo=")]
    if named:
        owners = [n.rstrip("/").split("/")[-2] if "/" in n else None for n in named]
    else:
        where = here or cwd
        owners = [owner_of(remote(where, "upstream") or remote(where, "origin"))]
    others = [o for o in owners if o and o.lower() != login.lower()]
    if others and not sw.asked(data, r"\b(pull request|pr)\b"):
        hooklib.deny("pr-guard: this opens a pull request on " + others[0] + "'s project, which is a public post under the user's name. "
                     "Ask them first. It goes through once they say to open it.")
PY
HOOK_DIR="$(cd "$(dirname "$0")" && pwd)" exec python3 -I -c "$CODE" <<<"$INPUT"
