"""Shared helpers for the Python inside the hooks. Standard library only, Python 3.9.

Every hook fails open: bad input means allow. Only a deliberate block() stops a
reply, so a bug in here can never stop the user's Claude from answering.
"""
import json
import os
import re
import sys

WRITE_TOOLS = {"Write", "Edit", "MultiEdit", "NotebookEdit"}
# Lines Claude Code writes into the user's side of the transcript. None are the user talking.
MACHINE = ("Stop hook feedback", "Another Claude session", "[Request interrupted",
           "This session is being continued", "Caveat:", "[Image",
           "Base directory for this skill", "Your response above was")
# 16 MB is far past any real turn, and a long transcript can reach 100 MB. Guessed
# from one long session, not measured on the user's Mac.
MAX_TAIL = 16 << 20


def payload():
    """The hook's JSON from stdin as a dict. Anything else exits quietly."""
    try:
        # Odd bytes become a replacement character here, so no hook trips on them later.
        data = json.loads(sys.stdin.buffer.read().decode("utf-8", "replace") or "{}")
    except (ValueError, OSError):
        sys.exit(0)
    if not isinstance(data, dict):
        sys.exit(0)
    return data


def text_of(content):
    if isinstance(content, str):
        return content
    if isinstance(content, list):
        return "\n".join(str(b.get("text", "")) for b in content
                         if isinstance(b, dict) and b.get("type") == "text")
    return ""


def clean_prompt(text):
    """The person's words, without the notes Claude Code wraps around them."""
    return re.sub(r"<(system-reminder|local-command-[a-z-]+)>.*?</\1>", " ", text, flags=re.S).strip()


def human_text(row):
    """What the person typed if this row starts a turn, else None."""
    if not isinstance(row, dict) or row.get("type") != "user":
        return None
    if row.get("isMeta") or row.get("isSidechain"):
        return None
    content = (row.get("message") or {}).get("content")
    if isinstance(content, list) and content and all(
            isinstance(b, dict) and b.get("type") == "tool_result" for b in content):
        return None
    text = clean_prompt(text_of(content))
    if not text or text.startswith(MACHINE):
        return None
    if text.startswith("<") and not text.startswith("<command-"):
        return None
    return text


def rows(path):
    """Rows of a transcript, reading at most the tail of a very long one."""
    if not isinstance(path, str) or not os.path.isfile(path):
        return []
    out = []
    try:
        with open(path, "rb") as fh:
            fh.seek(0, os.SEEK_END)
            size = fh.tell()
            fh.seek(max(0, size - MAX_TAIL))
            if size > MAX_TAIL:
                fh.readline()
            for raw in fh:
                if b'"user"' not in raw and b'"assistant"' not in raw:
                    continue
                try:
                    row = json.loads(raw)
                except ValueError:
                    continue
                if isinstance(row, dict):
                    out.append(row)
    except OSError:
        return []
    return out


def turn(path):
    """This turn: {"prompt": str, "texts": [str], "tools": [{"name","input","error"}]}."""
    all_rows = rows(path)
    start, prompt = 0, ""
    for i, row in enumerate(all_rows):
        said = human_text(row)
        if said:
            start, prompt = i, said
    texts, tools, by_id = [], [], {}
    for row in all_rows[start + 1:]:
        if row.get("isSidechain"):
            continue
        content = (row.get("message") or {}).get("content")
        if row.get("type") == "user" and isinstance(content, list):
            for b in content:
                if isinstance(b, dict) and b.get("type") == "tool_result" and b.get("is_error"):
                    if b.get("tool_use_id") in by_id:
                        by_id[b["tool_use_id"]]["error"] = True
        if row.get("type") != "assistant" or row.get("isApiErrorMessage") or not isinstance(content, list):
            continue
        for b in content:
            if not isinstance(b, dict):
                continue
            if b.get("type") == "text" and str(b.get("text", "")).strip():
                texts.append(b["text"].strip())
            elif b.get("type") == "tool_use":
                inp = b.get("input") if isinstance(b.get("input"), dict) else {}
                tool = {"name": str(b.get("name", "")), "input": inp, "error": False}
                tools.append(tool)
                if b.get("id"):
                    by_id[b["id"]] = tool
    return {"prompt": prompt, "texts": texts, "tools": tools}


def path_of(tool):
    return str(tool["input"].get("file_path") or tool["input"].get("notebook_path") or "")


def command_of(tool):
    return str(tool["input"].get("command", "")) if tool["name"] == "Bash" else ""


def safe_write(path, text):
    """Write a state file without following a link at that path, so a planted link can't
    aim the write at another file. True when written, False when refused or failed."""
    try:
        if os.path.islink(path):
            return False
        tmp = "%s.%d.tmp" % (path, os.getpid())
        fd = os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_EXCL | getattr(os, "O_NOFOLLOW", 0), 0o600)
        with os.fdopen(fd, "w") as out:
            out.write(text)
        os.replace(tmp, path)
        return True
    except OSError:
        return False


def block(reason):
    """Send the reply back with this reason."""
    print(json.dumps({"decision": "block", "reason": reason}))
    sys.exit(0)


def deny(reason):
    """Refuse a tool call before it runs."""
    print(reason, file=sys.stderr)
    sys.exit(2)


def note(event, text):
    """Add context for Claude without stopping anything."""
    print(json.dumps({"hookSpecificOutput": {"hookEventName": event, "additionalContext": text}}))
    sys.exit(0)
