"""Claude Code transcript rows that carry the user's own words.

A message the user types while a turn is running is not a `"type": "user"`
row. Claude Code stores it as

    {"type": "attachment",
     "attachment": {"type": "queued_command", "prompt": "...",
                    "commandMode": "prompt", "origin": {"kind": "human"}}}

and shows it to the model inside a system reminder. Every reader that kept
only `type == "user"` rows dropped those. A long session can have a third of its human
messages as queued_command attachments, next to task notifications and relays from another
session, which aren't the person's words and stay out.

`as_user_row` turns a human queued_command into the user row it would have
been, so a reader's existing `type == "user"` logic sees it. Any other row comes
back unchanged.
"""
from __future__ import annotations

# A line prefilter that skips rows without '"user"' must also keep these.
MARKER = "queued_command"


def human_prompt(row: dict):
    """The prompt of a mid-turn human message (a str or a list of content
    blocks), or None when the row is anything else."""
    if not isinstance(row, dict) or row.get("type") != "attachment":
        return None
    a = row.get("attachment")
    if not isinstance(a, dict) or a.get("type") != "queued_command":
        return None
    origin = a.get("origin") if isinstance(a.get("origin"), dict) else {}
    if origin.get("kind", "human") != "human" or a.get("commandMode", "prompt") != "prompt":
        return None
    prompt = a.get("prompt")
    return prompt if isinstance(prompt, (str, list)) and prompt else None


def as_user_row(row: dict) -> dict:
    prompt = human_prompt(row)
    if prompt is None:
        return row
    return {**row, "type": "user", "message": {"role": "user", "content": prompt}, "queued": True}


def maybe_user_line(line: str) -> bool:
    """Cheap prefilter for a raw JSONL line: could it hold a user message?"""
    return '"user"' in line or MARKER in line
