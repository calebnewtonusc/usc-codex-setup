#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
# PreToolUse on Bash. A commit never removes files nobody asked it to.
#
# Why it exists: a commit built from a stale index can write a version missing files the
# last one had, and it prints nothing. By the time anyone looks, the files are gone from the
# folder too. So this works out what the commit would remove and refuses if those paths
# weren't named. Deleting on purpose stays easy: `git commit -- <paths>` commits only what
# it names, or the user's message this turn says delete or remove.
INPUT="$(cat)"
case "$INPUT" in *commit*) ;; *) exit 0 ;; esac
command -v python3 >/dev/null 2>&1 || exit 0
read -r -d '' CODE <<'PY'
import os, subprocess, sys
sys.path.insert(0, os.environ["HOOK_DIR"])
import hooklib, shellwords as sw

data = hooklib.payload()
cmd = sw.command_of(data)
if not cmd:
    sys.exit(0)
cwd = data.get("cwd") if isinstance(data.get("cwd"), str) and data.get("cwd") else os.getcwd()
for w, seg, here in sw.walk(cmd, cwd):
    call = sw.git_call(w, here)
    if not call or call[0] != "commit" or call[2] is None:
        continue
    args, where = call[1], call[2]
    # An amend reshapes on purpose, and `commit -- a b` takes only a and b.
    if "--amend" in args or "--" in args:
        continue
    every = any(a == "--all" or (a.startswith("-") and not a.startswith("--") and "a" in a) for a in args)
    diff = ["diff", "--name-only", "--diff-filter=D", "HEAD"] if every else ["diff", "--cached", "--name-only", "--diff-filter=D"]
    try:
        out = subprocess.run(["git", "-c", "core.fsmonitor=false", "-C", where] + diff,
                             capture_output=True, text=True, timeout=2)
    except (OSError, subprocess.TimeoutExpired):
        continue
    gone = out.stdout.splitlines() if out.returncode == 0 else []
    if gone and not sw.asked(data, r"\b(delete|deleting|remove|removing|get rid of|clean up)\b"):
        listed = "\n".join("  " + f for f in gone[:12]) + ("\n  ... and %d more" % (len(gone) - 12) if len(gone) > 12 else "")
        hooklib.deny("commit-deletes-guard: refusing. This commit would remove %d file(s) nobody named:\n%s\n"
                     "If that's on purpose, name them after `--` in the commit. If it isn't, unstage the removal "
                     "with `git restore --staged <file>` and look at why it was staged." % (len(gone), listed))
PY
HOOK_DIR="$(cd "$(dirname "$0")" && pwd)" exec python3 -I -c "$CODE" <<<"$INPUT"
