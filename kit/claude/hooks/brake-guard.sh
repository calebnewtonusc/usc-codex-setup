#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
# PreToolUse on Bash. The commands with no undo, read the way the shell reads them, so
# `echo "rm -rf ~"` passes and `cd ~ && rm -rf *` doesn't. block-destructive.sh is the
# fast text tripwire. This one follows cd, quotes, sudo, bash -c and symlinks.
#
# Refuses:
#   1. A recursive rm of /, your home, a folder that holds your home, or a main folder in
#      it (Desktop, Documents, Downloads, Library, Pictures, Music, brain).
#   2. Any rm that reaches into ~/Movies or /Volumes, recursive or not, and find -delete
#      there. That's where the footage lives, and most of it can't be shot again.
#   3. A forced git push unless every destination it names is a branch other than main or
#      master. Anything it can't pin down counts as main.
#
# There is no override word on purpose: an agent could type it. To delete footage, the user
# moves it to the Trash themself, which is also a step they can take back.
INPUT="$(cat)"
# Not a bare *rm*: it's inside "permission_mode", which is in every payload.
case "$INPUT" in *rm[[:space:]]*|*rm\\n*|*rm\\t*|*push*|*find*) ;; *) exit 0 ;; esac
command -v python3 >/dev/null 2>&1 || exit 0
read -r -d '' CODE <<'PY'
import os, re, subprocess, sys
sys.path.insert(0, os.environ["HOOK_DIR"])
import hooklib, shellwords as sw

data = hooklib.payload()
cmd = sw.command_of(data)
if not cmd:
    sys.exit(0)
start = data.get("cwd") if isinstance(data.get("cwd"), str) and data.get("cwd") else os.getcwd()
home = os.path.normpath(os.path.expanduser("~"))
real_home = os.path.realpath(home)
MAIN = re.compile(r"(^|[:+/])(main|master)$")
FOLDERS = ("Desktop", "Documents", "Downloads", "Library", "Movies", "Music", "Pictures", "brain")


def resolve(a, here):
    """The folder an rm argument removes, "" when it could be home, None when unknowable."""
    a = sw.expand(a)
    if sw.SUBST in a or "$" in a or "`" in a:
        return None
    # A last part made only of wildcards (*, .*, [!.]*) empties the folder above it.
    a = a.rstrip("/") or "/"
    parent, _, last = a.rpartition("/")
    if last and re.fullmatch(r"[*?.\[\]!]+", last) and any(ch in last for ch in "*?["):
        a = (parent or "/") if "/" in a else "."
    if os.path.isabs(a):
        return os.path.normpath(a)
    if here is None:
        n = os.path.normpath(a)
        return "" if n == "." or n == ".." or n.startswith("../") else None
    return os.path.normpath(os.path.join(here, a))


def under(path, root):
    return path == root or path.startswith(root.rstrip("/") + "/")


def footage(path):
    for p in {path, os.path.realpath(path)}:
        for base in (home, real_home):
            if under(p, base + "/Movies"):
                return True
        if under(p, "/Volumes") or under(p, "/private/Volumes"):
            return True
    return False


def deadly(path):
    if path == "":
        return True
    for p in {path, os.path.realpath(path)}:
        for base in (home, real_home):
            if p == "/" or p == base or base.startswith(p.rstrip("/") + "/"):
                return True
            if p in [base + "/" + f for f in FOLDERS]:
                return True
    return False


def footage_msg(seg):
    return ("brake-guard: refusing `" + seg[:80] + "`. That reaches into ~/Movies or an external drive, where the footage lives, "
            "and rm has no undo. Leave it, and tell the user what you'd remove and why. If they want it gone, they move it to the Trash themself.")


def rm_refusal(w, here, seg):
    if os.path.basename(w[0]) != "rm":
        return None
    shorts = [a for a in w[1:] if a.startswith("-") and not a.startswith("--") and a != "-"]
    recursive = any("r" in g.lower() for g in shorts) or "--recursive" in w[1:]
    args, after = [], False
    for a in w[1:]:
        if a == "--":
            after = True
        elif after or not a.startswith("-"):
            args.append(a)
    for a in args:
        p = resolve(a, here)
        if p is None:
            # rm -rf $X, where the text also names the footage: `D=~/Movies; rm -rf $D`.
            if ("$" in a or sw.SUBST in a) and re.search(r"Movies|/Volumes", cmd):
                return footage_msg(seg)
            continue
        if p and footage(p):
            return footage_msg(seg)
        if recursive and deadly(p):
            return ("brake-guard: refusing `" + seg[:80] + "`. It deletes your home folder, a main folder in it, or the whole disk, "
                    "and there is no undo. Delete the one project folder by its full path instead.")
    return None


def branch_at(where):
    if where is None or re.search(r"\b(checkout|switch|worktree)\b", cmd) or re.search(r"\bGIT_(DIR|WORK_TREE|NAMESPACE)=", cmd):
        return None
    try:
        out = subprocess.run(["git", "-C", where, "symbolic-ref", "--short", "-q", "HEAD"],
                             capture_output=True, text=True, timeout=2)
    except (OSError, subprocess.TimeoutExpired):
        return None
    return out.stdout.strip() or None


def force_main(w, here):
    call = sw.git_call(w, here)
    if not call or call[0] != "push":
        return False
    rest, where = call[1], call[2]
    opts = [a for a in rest if a.startswith("-")]
    args = [a for a in rest if not a.startswith("-")]
    forced = any((a.startswith("--force") and a != "--force-if-includes")
                 or (re.match(r"^-[a-zA-Z]+$", a) and "f" in a) for a in opts) \
        or any(a.startswith("+") for a in args[1:])
    if not forced:
        return False
    if any(a in ("--all", "--mirror", "--branches") for a in opts):
        return True

    def checked_out_is_main():
        branch = branch_at(where)
        return branch is None or branch in ("main", "master")

    refs = args[1:]
    if not refs:
        return checked_out_is_main()
    for ref in refs:
        r = ref.lstrip("+")
        if sw.SUBST in r or "$" in r or "`" in r or r == ":" or "*" in r:
            return True
        dst = r.split(":", 1)[1] if ":" in r else r
        if dst in ("", "HEAD", "@"):
            if checked_out_is_main():
                return True
            continue
        if MAIN.search(dst):
            return True
    return False


for w, seg, here in sw.walk(cmd, start):
    reason = rm_refusal(w, here, seg)
    if not reason and os.path.basename(w[0]) == "find" and ("-delete" in w or "rm" in w):
        for a in w[1:]:
            if a.startswith("-"):
                break
            p = resolve(a, here)
            if p and footage(p):
                reason = footage_msg(seg)
    if reason:
        hooklib.deny(reason)
    if force_main(w, here):
        hooklib.deny("brake-guard: refusing `" + seg[:80] + "`. A force push to main overwrites the saved history on GitHub. "
                     "Push a named branch, or push without --force.")
PY
HOOK_DIR="$(cd "$(dirname "$0")" && pwd)" exec python3 -I -c "$CODE" <<<"$INPUT"
