"""What counts as a correction, and what counts as saving a lesson. Shared by
lesson-check.sh and learn-on-land.sh. Standard library only, Python 3.9."""
import os
import re
import shlex

import hooklib

# Longer than this is a paste (a script, an article, an error dump), and words in it
# aren't said to Claude. Guessed, never measured.
MAX_CORRECTION_CHARS = 1500

# Said to Claude only when it opens the sentence. "That's wrong" corrects; "she thinks
# that's wrong" doesn't. Openers people put in front of it are allowed.
_LEAD = r"(?:(?:no|nope|nah|ugh|dude|man|wait|hey|seriously|actually|again|please)[,!. ]+)*"
_OPENS = re.compile(
    r"^" + _LEAD + r"(?:"
    r"that'?s (?:wrong|not (?:right|it|correct|true|what|how))"
    r"|wrong again"
    r"|you(?:'re| are) wrong|you got (?:that|it|this) wrong"
    r"|stop (?:doing|asking|saying|making|adding|changing|telling|using|writing|guessing|ignoring)\b"
    r"|never (?:do|ask|say|use|put|touch|delete|change|run|push|assume|tell|add|remove|open)\b"
    r"|always (?:do|ask|use|run|save|check|test|read)\b"
    r"|(?:don'?t|do not) (?:ever|assume|guess)\b"
    r"|do it yourself\b"
    r")", re.I)
# Addressed to Claude wherever it sits in the sentence. Each one names a "you" or an "I"
# plus a past instruction, so "the title is wrong" and "I never learned this" don't match.
_ANYWHERE = re.compile(
    r"\bnot what i (?:asked|said|meant|wanted|told)\b"
    r"|\bi (?:didn'?t|did not) (?:ask (?:you|for)|say (?:that|to)|want (?:that|this|you)|tell you)\b"
    r"|\bi never (?:said (?:that|to|you)|asked (?:you|for)|told you)\b"
    r"|\bi (?:already|just) told you\b|\bi (?:already|just) said (?:that|this|not to)\b"
    r"|\bi told you (?:to|not|already|before|twice|this|that)\b"
    r"|\bi should(?:n'?t| never) have to\b"
    r"|\bwhat did i (?:just say|tell you|say about)\b"
    r"|\bhow many times (?:do|have) i\b"
    r"|\bwhy (?:do|did|are|would) you (?:keep|still|always)\b"
    r"|\byou keep (?:doing|asking|saying|making|adding|forgetting|ignoring|breaking|getting|"
    r"changing|using|writing|repeating)\b"
    r"|\byou (?:forgot|ignored|skipped|broke (?:it|the|my|this)|didn'?t (?:listen|read)|were supposed to)\b"
    r"|\byou(?:'re| are) (?:still (?:doing|asking|saying|making)|repeating)\b"
    r"|\brepeating yourself\b"
    r"|\b(?:doesn'?t|does not|don'?t) sound like me\b"
    r"|\b(?:this|that|it)(?:'s| is) (?:ai )?slop\b", re.I)
# The user writes dialogue. "Write a scene where she says you forgot my birthday" isn't said
# to Claude, and a miss here costs less than a reply sent back for nothing. "Script" isn't
# on this list: "you were supposed to read the script first" is a real correction.
_FICTION = re.compile(r"\b(?:says?|scene|dialogue|character|voiceover|monologue|line where)\b", re.I)
_BARE = re.compile(r"^wtf[!? .]*$", re.I)


def is_correction(prompt):
    """A deliberately narrow read: a miss costs a lesson, a false hit sends a reply back."""
    if not isinstance(prompt, str):
        return False
    text = prompt.strip()
    if not text or len(text) > MAX_CORRECTION_CHARS or text.startswith(("/", "<")):
        return False
    # Quoted words, code and blockquotes are somebody else's words, not this message's.
    text = re.sub(r"```.*?(?:```|$)", " ", text, flags=re.S)
    text = re.sub(r"(?m)^\s*>.*$", " ", text)
    text = re.sub(r'`[^`]*`|"[^"\n]*"|“[^”\n]*”', " ", text).strip()
    text = text.replace("’", "'")
    if _BARE.match(text):
        return True
    for raw in re.findall(r"[^.!?\n]+[.!?]*", text):
        sentence = raw.strip()
        if _FICTION.search(sentence):
            continue
        # A question gets an answer, not a lesson: "never use a LUT on log, right?"
        if _OPENS.match(sentence) and not sentence.endswith("?"):
            return True
        if _ANYWHERE.search(sentence):
            return True
    return False


_STORE_PARTS = re.compile(r"/\.claude/(?:rules|skills|hooks|agents|commands)/")
_TEST_NAME = re.compile(r"^(?:test[_-].+|.+[_.-](?:test|spec)\.[a-z0-9]+)$", re.I)
_TEST_DIR = re.compile(r"/(?:tests?|__tests__|spec)/")


def is_store(path, cwd=""):
    """Is this a place the next session reads, or a test that fails loudly?"""
    if not isinstance(path, str) or not path.strip():
        return False
    path = path.strip().replace("$HOME", "~")
    full = os.path.expanduser(path)
    if not os.path.isabs(full):
        full = os.path.join(cwd if isinstance(cwd, str) else "", full)
    full = os.path.normpath(full)
    if full.endswith(os.sep + "asks.jsonl"):
        return False  # a hook writes that one, and it teaches nothing
    brain = os.path.join(os.path.expanduser("~"), "brain") + os.sep
    if full.startswith(brain):
        return True
    name = os.path.basename(full)
    if name in ("CLAUDE.md", "AGENTS.md"):
        return True
    return bool(_STORE_PARTS.search(full) or _TEST_NAME.match(name) or _TEST_DIR.search(full))


def segments(command):
    """A shell line split at ; & | and newlines outside quotes, so echoing a command
    isn't running it."""
    out, cur, quote, i = [], [], "", 0
    while i < len(command):
        ch = command[i]
        if quote:
            if ch == "\\" and quote == '"' and i + 1 < len(command):
                cur.append(command[i:i + 2])
                i += 2
                continue
            if ch == quote:
                quote = ""
            cur.append(ch)
        elif ch in "'\"":
            quote = ch
            cur.append(ch)
        elif ch == "\\" and i + 1 < len(command):
            cur.append(command[i:i + 2])
            i += 2
            continue
        elif ch in ";&|\n":
            out.append("".join(cur).strip())
            cur = []
        else:
            cur.append(ch)
        i += 1
    out.append("".join(cur).strip())
    return [s for s in out if s]


def _tokens(segment):
    try:
        tokens = shlex.split(segment)
    except ValueError:
        tokens = segment.split()
    while tokens and re.match(r"^[A-Za-z_][A-Za-z0-9_]*=", tokens[0]):
        tokens = tokens[1:]
    return tokens


def _unquoted(segment):
    """The segment with quoted text blanked, so a > inside a message isn't a redirect."""
    return re.sub(r"'[^']*'|\"(?:[^\"\\]|\\.)*\"", lambda m: "_" * len(m.group()), segment)


def runs_brain_lesson(command):
    for seg in segments(command):
        tokens = _tokens(seg)
        if len(tokens) >= 2 and os.path.basename(tokens[0]) == "brain" and tokens[1] == "lesson" \
                and "--rule" in " ".join(tokens) and "--help" not in tokens and "-h" not in tokens:
            return True
    return False


def runs_git_push(command):
    for seg in segments(command):
        tokens = _tokens(seg)
        if not tokens or os.path.basename(tokens[0]) != "git":
            continue
        rest = tokens[1:]
        while len(rest) >= 2 and rest[0] in ("-C", "-c"):
            rest = rest[2:]
        if rest and rest[0] == "push" and not {"--dry-run", "-n", "--help", "-h"} & set(rest):
            return True
    return False


def shell_writes_store(command, cwd=""):
    """A redirect, tee, cp or mv whose target is a lesson store. Reading one doesn't count."""
    for seg in segments(command):
        plain = _unquoted(seg)
        for m in re.finditer(r"(?<![0-9&])>>?\s*(\S+)", plain):
            start = m.start(1)
            target = seg[start:m.end(1)].strip("'\"")
            if is_store(target, cwd):
                return True
        tokens = _tokens(seg)
        if not tokens:
            continue
        verb = os.path.basename(tokens[0])
        args = [t for t in tokens[1:] if not t.startswith("-")]
        if verb == "tee" and any(is_store(a, cwd) for a in args):
            return True
        if verb in ("cp", "mv") and len(args) >= 2 and is_store(args[-1], cwd):
            return True
    return False


def saves_lesson(tool, cwd=""):
    """Did this one tool call really save something? A failed call didn't."""
    if not isinstance(tool, dict) or tool.get("error"):
        return False
    if tool.get("name") in hooklib.WRITE_TOOLS:
        return is_store(hooklib.path_of(tool), cwd)
    command = hooklib.command_of(tool)
    return bool(command) and (runs_brain_lesson(command) or shell_writes_store(command, cwd))


# The reason has to say something. "No new lesson:" alone is the box ticked. 8 characters
# is the shortest honest reason I could write ("one typo"). Guessed, never measured.
_NO_LESSON = re.compile(r"\bno new lesson:\s*\S.{6,}", re.I)


def said_no_lesson(texts):
    return any(isinstance(t, str) and _NO_LESSON.search(t) for t in texts)


def session_turns(path):
    """Every tool call in the transcript, as a list of turns, oldest first."""
    turns, by_id = [[]], {}
    for row in hooklib.rows(path):
        if row.get("isSidechain"):
            continue
        if hooklib.human_text(row):
            turns.append([])
            continue
        content = (row.get("message") or {}).get("content")
        if not isinstance(content, list):
            continue
        if row.get("type") == "user":
            for b in content:
                if isinstance(b, dict) and b.get("type") == "tool_result" and b.get("is_error"):
                    if b.get("tool_use_id") in by_id:
                        by_id[b["tool_use_id"]]["error"] = True
        elif row.get("type") == "assistant":
            for b in content:
                if isinstance(b, dict) and b.get("type") == "tool_use":
                    inp = b.get("input") if isinstance(b.get("input"), dict) else {}
                    tool = {"name": str(b.get("name", "")), "input": inp, "error": False}
                    turns[-1].append(tool)
                    if b.get("id"):
                        by_id[b["id"]] = tool
    return turns
