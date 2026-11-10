#!/usr/bin/env python3
"""Merge this setup's settings into ~/.claude/settings.json without replacing anything.

Rules:
- A top-level key that already exists is left alone (statusLine, includeCoAuthoredBy, ...).
- permissions.deny gets new entries appended; existing entries are untouched.
- A hook is appended only when that event and matcher already lack its command.
- The file is backed up before any write, and nothing is written when nothing changes.

Usage: merge_settings.py <settings.json> <fragment.json> <backup_dir> [--dry-run]
"""
import json
import os
import shutil
import sys


def turned_off(settings_path):
    """Hook names the user turned off with `kit off`. An update never wires them back in."""
    try:
        with open(os.path.join(os.path.dirname(settings_path), "kit-off.txt")) as f:
            return {line.strip() for line in f if line.strip()}
    except OSError:
        return set()


def hook_commands(hooks):
    seen = set()
    for event, groups in hooks.items():
        for group in groups:
            for h in group.get("hooks", []):
                seen.add((event, group.get("matcher", ""), h.get("command", "")))
    return seen


def main():
    if len(sys.argv) < 4:
        print(__doc__)
        return 2
    settings_path, fragment_path, backup_dir = sys.argv[1:4]
    dry = "--dry-run" in sys.argv
    home = os.path.expanduser("~")

    raw = open(fragment_path).read().replace("$HOME", home)
    fragment = json.loads(raw)

    if os.path.exists(settings_path):
        try:
            settings = json.load(open(settings_path))
        except json.JSONDecodeError as e:
            print(f"  ! {settings_path} is not valid JSON ({e}); left it alone")
            return 1
    else:
        settings = {}

    changes = []

    for key, value in fragment.items():
        if key in ("permissions", "hooks"):
            continue
        if key in settings:
            changes.append(f"kept your {key}")
            continue
        settings[key] = value
        changes.append(f"+ {key}")

    # Broad rules an earlier version added. `git diff --no-index` reads any file and
    # `--output` writes one, so these prefixes allowed more than looking at a repo.
    RETIRED_ALLOW = {"Bash(git diff:*)", "Bash(git log:*)"}
    old_allow = settings.get("permissions", {}).get("allow", [])
    if RETIRED_ALLOW & set(old_allow):
        settings["permissions"]["allow"] = [r for r in old_allow if r not in RETIRED_ALLOW]
        changes.append("+ retired broad git allow rules")
    allow_new = fragment.get("permissions", {}).get("allow", [])
    if allow_new:
        perms = settings.setdefault("permissions", {})
        allow = perms.setdefault("allow", [])
        for rule in allow_new:
            if rule not in allow:
                allow.append(rule)
                changes.append(f"+ allow {rule}")
    # The permission mode is theirs once set: only a settings file with none gets the kit's.
    mode = fragment.get("permissions", {}).get("defaultMode")
    if mode and "defaultMode" not in settings.get("permissions", {}):
        settings.setdefault("permissions", {})["defaultMode"] = mode
        changes.append(f"+ permission mode {mode}")
    deny_new = fragment.get("permissions", {}).get("deny", [])
    if deny_new:
        perms = settings.setdefault("permissions", {})
        deny = perms.setdefault("deny", [])
        added = [d for d in deny_new if d not in deny]
        deny.extend(added)
        if added:
            changes.append(f"+ {len(added)} deny rules")

    existing = hook_commands(settings.get("hooks", {}))
    off = turned_off(settings_path)
    for event, groups in fragment.get("hooks", {}).items():
        for group in groups:
            new_hooks = [h for h in group["hooks"]
                         if (event, group.get("matcher", ""), h["command"]) not in existing
                         and os.path.basename(h["command"]) not in off]
            if not new_hooks:
                continue
            target = settings.setdefault("hooks", {}).setdefault(event, [])
            target.append({**group, "hooks": new_hooks})
            existing.update((event, group.get("matcher", ""), h["command"]) for h in new_hooks)
            changes.append(f"+ {event} hook ({group.get('matcher') or 'all'})")

    real = [c for c in changes if c.startswith("+")]
    for c in changes:
        print(f"  {c}")
    if not real:
        print("  settings.json already has everything, no write")
        return 0
    if dry:
        print("  (dry run, settings.json not written)")
        return 0

    if os.path.exists(settings_path):
        os.makedirs(backup_dir, exist_ok=True)
        shutil.copy2(settings_path, os.path.join(backup_dir, "settings.json"))
    tmp = settings_path + ".kit.tmp"
    with open(tmp, "w") as f:
        json.dump(settings, f, indent=2)
        f.write("\n")
    os.replace(tmp, settings_path)
    return 0


if __name__ == "__main__":
    sys.exit(main())
