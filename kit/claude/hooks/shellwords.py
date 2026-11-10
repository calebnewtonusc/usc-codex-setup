"""Reads a shell command the way the shell does, for the guards. Standard library, Python 3.9.

A guard that greps the raw text refuses `echo "rm -rf ~"` and misses `cd ~ && rm -rf *`.
This splits a command into the simple commands that will really run: a separator inside
quotes separates nothing, heredoc bodies are data unless a shell reads them, comments are
skipped, and $( ), backticks, eval and bash -c bodies are commands of their own.

It is a backstop for accidents, not a sandbox. A determined spelling can still get past
something that reads text.
"""
import os
import re
import shlex

import hooklib

SUBST = "__subst__"
SHELLS = {"bash", "sh", "zsh", "dash", "ksh"}
# Wrappers that run the command after them, and which of their options take a value.
WRAPPERS = {
    "sudo": {"-u", "-g", "-C", "-h", "-p", "-r", "-t", "-U", "-D"},
    "nice": {"-n"},
    "timeout": {"-s", "-k"},
    "gtimeout": {"-s", "-k"},
    "env": {"-u", "-C"},
    "exec": {"-a"},
    "xargs": {"-n", "-I", "-L", "-P", "-d", "-s", "-E", "-a"},
    "parallel": {"-j", "-n", "-I"},
    "caffeinate": set(),
    "command": set(), "builtin": set(), "nohup": set(), "time": set(), "nocorrect": set(), "noglob": set(),
}
RUNS_BODY = re.compile(r"\|\s*(?:\S*/)?(?:sh|bash|zsh|dash|ksh|python3?|node|perl|ruby)\b")
# Up to four words between: "don't run these in parallel" is not asking for parallel. A
# false "no" costs one question, and a false "yes" costs work, so it leans toward no.
NEGATED = re.compile(r"\b(don'?t|do not|never|not|without|no)\W+(\w+\W+){0,4}$")


def command_of(data):
    """The Bash command in a hook payload, or an empty string."""
    tool_input = data.get("tool_input")
    if data.get("tool_name") != "Bash" or not isinstance(tool_input, dict):
        return ""
    return str(tool_input.get("command") or "")


def asked(data, pattern):
    """True when the person's own message this turn says this, and doesn't say "don't".

    This is what guards use in place of an override word. An agent can type DELETE_OK=1 or
    touch a file in one command. It can't change what the person typed.
    """
    prompt = hooklib.turn(data.get("transcript_path"))["prompt"]
    for m in re.finditer(pattern, prompt, re.I):
        if not NEGATED.search(prompt[max(0, m.start() - 48):m.start()].lower()):
            return True
    return False


def strip_heredocs(cmd):
    """Drop heredoc bodies, unless a shell or interpreter is what reads them."""
    lines, kept, i = cmd.split("\n"), [], 0
    while i < len(lines):
        line = lines[i]
        kept.append(line)
        i += 1
        for tag in re.findall(r"(?<!<)<<(?!<)-?\s*['\"]?([A-Za-z_]\w*)['\"]?", line):
            if tag not in [l.strip() for l in lines[i:]]:
                continue
            opener = re.split(r"&&|\|\||;|\|", line.split("<<", 1)[0])[-1].split()
            runs = bool(opener) and os.path.basename(opener[0]) in SHELLS | {"eval", "source", "."}
            runs = runs or bool(RUNS_BODY.search(line))
            while i < len(lines) and lines[i].strip() != tag:
                if runs:
                    kept.append(lines[i])
                i += 1
            i += 1
    return "\n".join(kept)


def _find_close(text, i):
    """Index of the ) closing the ( at i, or the end of the text."""
    depth, j, quote = 0, i, None
    while j < len(text):
        c = text[j]
        if quote:
            if c == "\\" and quote == '"':
                j += 2
                continue
            if c == quote:
                quote = None
        elif c in "\"'":
            quote = c
        elif c == "(":
            depth += 1
        elif c == ")":
            depth -= 1
            if depth == 0:
                return j
        j += 1
    return len(text)


def split_commands(text, depth=0):
    """Simple commands in run order. A $( ) or backtick body runs first, even inside double quotes."""
    out, cur, i, quote = [], [], 0, None

    def flush():
        piece = "".join(cur).strip()
        if piece:
            out.append(piece)
        del cur[:]

    while i < len(text):
        c = text[i]
        if quote == "'":
            cur.append(c)
            quote = None if c == "'" else quote
            i += 1
            continue
        if c == "\\" and i + 1 < len(text):
            cur.append(text[i:i + 2])
            i += 2
            continue
        if text.startswith("$(", i) and not text.startswith("$((", i):
            end = _find_close(text, i + 1)
            if depth < 4:
                out.extend(split_commands(text[i + 2:end], depth + 1))
            cur.append(SUBST)
            i = end + 1
            continue
        if c == "`":
            end = text.find("`", i + 1)
            end = len(text) if end < 0 else end
            if depth < 4:
                out.extend(split_commands(text[i + 1:end], depth + 1))
            cur.append(SUBST)
            i = end + 1
            continue
        if quote == '"':
            cur.append(c)
            quote = None if c == '"' else quote
            i += 1
            continue
        if c in "\"'":
            quote = c
            cur.append(c)
        elif c == "#" and (i == 0 or text[i - 1] in " \t\n;&|("):
            end = text.find("\n", i)
            i = len(text) if end < 0 else end
            continue
        elif c in ";&|\n()":
            flush()
        else:
            cur.append(c)
        i += 1
    flush()
    return out


def words(seg):
    """The words of one simple command with env assignments and wrappers peeled off."""
    try:
        w = shlex.split(seg, posix=True)
    except ValueError:
        w = seg.split()
    while w:
        head = os.path.basename(w[0])
        if re.match(r"^[A-Za-z_]\w*=", w[0]) or w[0] in ("{", "}", "!", "then", "do", "else", "if", "while", "until"):
            w = w[1:]
            continue
        if head == "command" and w[1:2] and w[1] in ("-v", "-V"):
            return w  # a lookup: `command -v ffmpeg` runs nothing
        if head not in WRAPPERS:
            break
        takes = WRAPPERS[head]
        w = w[1:]
        while w and (w[0].startswith("-") or re.match(r"^[A-Za-z_]\w*=", w[0])):
            opt = w[0]
            if head == "env" and opt in ("-S", "--split-string") and len(w) > 1:
                try:
                    w = shlex.split(w[1], posix=True) + w[2:]
                except ValueError:
                    w = w[1].split() + w[2:]
                break
            w = w[2:] if opt in takes else w[1:]
        if head in ("timeout", "gtimeout") and w:
            w = w[1:]
        if head == "nice" and w and w[0].isdigit():
            w = w[1:]
    while w and w[-1] == "}":
        w = w[:-1]
    return w


def simple_commands(text, depth=0):
    """Every (words, source text) the shell would run, looking inside eval and bash -c."""
    if depth == 0:
        text = strip_heredocs(text)
    for seg in split_commands(text):
        w = words(seg)
        if not w:
            continue
        head = os.path.basename(w[0])
        if depth < 4 and head == "eval":
            for item in simple_commands(" ".join(w[1:]), depth + 1):
                yield item
            continue
        if depth < 4 and head in SHELLS:
            flag = next((k for k, a in enumerate(w[1:], 1) if re.match(r"^-[a-zA-Z]*c[a-zA-Z]*$", a)), None)
            if flag is not None and flag + 1 < len(w):
                for item in simple_commands(w[flag + 1], depth + 1):
                    yield item
                continue
        yield w, seg


def walk(text, start_dir):
    """Like simple_commands, with the folder each one runs in. None means it can't be known.

    A cd inside ( ), a pipeline or a substitution runs in a subshell and moves nothing after
    it. Once flattened that can't be told apart, so any cd in a command shaped like that
    leaves the folder unknown, and the guards treat unknown as the risky case.
    """
    home = os.path.normpath(os.path.expanduser("~"))
    unsure = bool(re.search(r"[()|`]|\$\(", text))
    here = start_dir
    for w, seg in simple_commands(text):
        head = os.path.basename(w[0])
        if head in ("cd", "pushd", "popd"):
            targets = w[1:]
            while targets and targets[0] in ("-P", "-L", "-e", "-@", "--"):
                targets = targets[1:]
            if unsure or head == "popd" or (targets and targets[0].startswith("-")):
                here = None
            elif not targets:
                here = home
            else:
                t = expand(targets[0])
                known = SUBST not in t and "$" not in t and (here is not None or os.path.isabs(t))
                here = os.path.normpath(os.path.join(here or "/", t)) if known else None
            continue
        yield w, seg, here


def expand(word):
    home = os.path.normpath(os.path.expanduser("~"))
    word = re.sub(r"^(\$\{HOME\}|\$HOME)(?=/|$)", lambda m: home, word)
    return os.path.expanduser(word)


def git_call(w, here):
    """For a git command: (verb, the arguments after it, the folder it acts on). Else None."""
    if not w or os.path.basename(w[0]) != "git":
        return None
    i, where = 1, here
    while i < len(w) and w[i].startswith("-"):
        if w[i] == "-C" and i + 1 < len(w):
            where = None if where is None and not os.path.isabs(expand(w[i + 1])) else os.path.join(where or "/", expand(w[i + 1]))
        if w[i].startswith(("--git-dir", "--work-tree", "--namespace")):
            where = None
        i += 2 if w[i] in ("-C", "-c") else 1
    if i >= len(w):
        return None
    return w[i], w[i + 1:], where
