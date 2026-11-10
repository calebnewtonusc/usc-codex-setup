"""What a commit on a big plan covers, shared by plan-check and the plan hooks.

A commit keyed to a file path would still pass after someone rewrote the plan's outcome.
The core is the part a person really agreed to: the outcome, the chosen shape, the one-way
doors and each phase's exit.
"""
import hashlib
import json
import os
import re


def section(text, name):
    m = re.search(rf"(?ims)^##\s+{re.escape(name)}\s*$(.*?)(?=^##\s|\Z)", text)
    return m.group(1).strip() if m else ""


def core(text):
    shapes = re.findall(r"(?im)^###\s+(.*\bchosen\b.*)$", section(text, "shapes"))
    exits = re.findall(r"(?im)^\s*Exit:\s*(.*)$", section(text, "phases"))
    return {"outcome": section(text, "outcome"), "chosen": shapes,
            "doors": section(text, "one-way doors"), "exits": exits}


def core_hash(text):
    return hashlib.sha256(json.dumps(core(text), sort_keys=True).encode()).hexdigest()[:24]


def review_path(plan_file):
    return os.path.splitext(plan_file)[0] + ".review.json"


def receipt_path(plan_file):
    """Next to the plan, so it moves and merges with it."""
    return os.path.splitext(plan_file)[0] + ".commit.json"
