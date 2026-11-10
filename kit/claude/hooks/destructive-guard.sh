#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
# PreToolUse on Bash. Refuses the git commands that throw away work block-destructive.sh
# doesn't cover, and only when there is something to lose: `git checkout -- file`,
# `git checkout HEAD file`, `git restore file`, `git switch -f`, `git reset --merge` or
# `--keep`, `git worktree remove --force`, on files with unsaved changes, and
# `git stash drop` or `clear` when something is stashed.
#
# Why it exists: agents reach for these to "clean up", and uncommitted edits aren't in git
# history, so nothing brings them back.
#
# It goes through when the user's own message this turn says to throw the change away (undo,
# discard, revert, start over). There is no override word, since an agent could type one.
INPUT="$(cat)"
case "$INPUT" in *checkout*|*restore*|*switch*|*reset*|*stash*|*worktree*) ;; *) exit 0 ;; esac
command -v python3 >/dev/null 2>&1 || exit 0
read -r -d '' CODE <<'PY'
import os, re, subprocess, sys
sys.path.insert(0, os.environ["HOOK_DIR"])
import hooklib, shellwords as sw

data = hooklib.payload()
cmd = sw.command_of(data)
if not cmd:
    sys.exit(0)
cwd = data.get("cwd") if isinstance(data.get("cwd"), str) and data.get("cwd") else os.getcwd()
SAFE = ["git", "-c", "core.fsmonitor=false", "-c", "core.hooksPath=/dev/null"]
ENV = dict(os.environ, GIT_OPTIONAL_LOCKS="0")


def git(where, *args):
    return subprocess.run(SAFE + ["-C", where] + list(args), capture_output=True, text=True, timeout=2, env=ENV)


def changed(where, paths=()):
    """True when these paths have uncommitted changes. If git can't answer, assume they do."""
    where = where or cwd
    try:
        args = ["status", "--porcelain", "--ignore-submodules=all"] + (["--"] + list(paths) if paths else [])
        r = git(where, *args)
    except (OSError, subprocess.TimeoutExpired):
        return True
    if r.returncode != 0:
        return "not a git repository" not in r.stderr
    return any(l and not l.startswith("??") for l in r.stdout.splitlines())


def stashed(where):
    try:
        return bool(git(where or cwd, "stash", "list").stdout.strip())
    except (OSError, subprocess.TimeoutExpired):
        return True


def judge(verb, a, where):
    """What this would lose, or None."""
    plain = [x for x in a if not x.startswith("-")]
    if verb == "checkout":
        if {"-b", "-B", "--orphan"} & set(a):
            return None
        if "--" in a:
            paths = a[a.index("--") + 1:]
            return "uncommitted changes in those files" if changed(where, paths) else None
        if "-f" in a or "--force" in a or "." in a:
            return "every uncommitted change here" if changed(where) else None
        if len(plain) >= 2:
            return "uncommitted changes in those files" if changed(where, plain[1:]) else None
        if len(plain) == 1:
            # `git checkout notes.txt` restores a file. `git checkout main` changes branch.
            try:
                if git(where or cwd, "rev-parse", "--verify", "-q", plain[0]).returncode == 0:
                    return None
            except (OSError, subprocess.TimeoutExpired):
                return None
            return "uncommitted changes in that file" if changed(where, plain) else None
    if verb == "restore":
        if ("--staged" in a or "-S" in a) and not ("--worktree" in a or "-W" in a):
            return None
        return "uncommitted changes in those files" if changed(where, plain) else None
    if verb == "switch" and {"-f", "--force", "--discard-changes"} & set(a):
        return "every uncommitted change here" if changed(where) else None
    if verb == "reset" and {"--merge", "--keep"} & set(a):
        return "every uncommitted change here" if changed(where) else None
    if verb == "stash" and a[:1] and a[0] in ("drop", "clear"):
        return "work you stashed" if stashed(where) else None
    if verb == "worktree" and a[:1] == ["remove"] and ("--force" in a or "-f" in a):
        target = [x for x in a[1:] if not x.startswith("-")]
        if target and os.path.isdir(sw.expand(target[0])):
            return "uncommitted changes in that worktree" if changed(sw.expand(target[0])) else None
    return None


PHRASE = re.compile(r"\b(restore\s+\S|checkout\s+--\s|stash\s+(drop|clear))")
lost, seg = None, ""
for w, seg, here in sw.walk(cmd, cwd):
    call = sw.git_call(w, here)
    if call:
        lost = judge(call[0], call[1], call[2])
    elif (w[0].startswith("$") or sw.SUBST in w[0]) and PHRASE.search(seg):
        # Git hidden behind a variable: `G=git; $G restore .`. Judge the folder it runs in.
        lost = "uncommitted changes here" if changed(here) else None
    if lost:
        break
if not lost:
    sys.exit(0)
if sw.asked(data, r"\b(undo|discard|throw (it |that |this |them )?away|revert|roll(ing)? back|start over|get rid of (the|my|those|these) changes)\b"):
    sys.exit(0)
hooklib.deny("destructive-guard: refusing `" + seg[:80] + "`. It would throw away " + lost + ", and nothing brings that back. "
             "Commit first so there's a saved version to return to, or edit the file back by hand. "
             "If the user wants the change gone, ask them, and it goes through once they say so.")
PY
HOOK_DIR="$(cd "$(dirname "$0")" && pwd)" exec python3 -I -c "$CODE" <<<"$INPUT"
