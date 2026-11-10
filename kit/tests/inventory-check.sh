#!/bin/bash
# tests/inventory-check.sh <source dir>: every skill, bin and tool in the source kit has a line in
# SOURCES-INVENTORY.md, every line says where it went or why not, and every "ported to" path exists.
# Upstream hooks must also have a disposition in SOURCES.md.
HERE="$(cd "$(dirname "$0")/.." && pwd)"
SRC="${1:?usage: tests/inventory-check.sh <extracted source dir>}"
[ -d "$SRC/skills" ] && [ -d "$SRC/bin" ] && [ -d "$SRC/tools" ] || { echo "not a source dir: $SRC"; exit 2; }
/usr/bin/python3 -I - "$SRC" "$HERE" <<'PY'
import os, re, sys
src, here = sys.argv[1:3]
sections, current = {}, None
for line in open(os.path.join(here, "SOURCES-INVENTORY.md"), encoding="utf-8"):
    head = re.match(r"## (\w+)", line)
    if head:
        current = sections.setdefault(head.group(1), {})
    elif current is not None and ": " in line:
        name, reason = line.rstrip("\n").split(": ", 1)
        current[name] = reason
bad = 0
for title, folder in (("Skills", "skills"), ("Bins", "bin"), ("Tools", "tools")):
    table = sections.get(title, {})
    for name in sorted(os.listdir(os.path.join(src, folder))):
        if folder == "skills" and not os.path.isdir(os.path.join(src, folder, name)):
            continue
        reason = table.get(name)
        if reason is None:
            print(f"missing: {title} {name}")
            bad += 1
        elif not reason.startswith(("ported to ", "not ported, ", "partly ported to ", "handled in ")) or len(reason) < 15:
            print(f"no real reason: {title} {name}: {reason}")
            bad += 1
        else:
            m = re.match(r"(?:partly )?ported to (\S+?),?(?: |$)", reason) or re.search(r"see (claude/\S+)", reason)
            if m and not os.path.exists(os.path.join(here, m.group(1))):
                print(f"gone: {title} {name} -> {m.group(1)}")
                bad += 1
hook_dir = os.path.join(src, ".claude", "hooks")
hook_count = 0
if os.path.isdir(hook_dir):
    with open(os.path.join(here, "SOURCES.md"), encoding="utf-8") as f:
        hooks = dict(re.findall(r"^- ([\w-]+): (.+)$", f.read(), re.M))
    for file in sorted(os.listdir(hook_dir)):
        if not os.path.isfile(os.path.join(hook_dir, file)) or file.startswith("."):
            continue
        hook_count += 1
        name = os.path.splitext(file)[0]
        reason = hooks.get(name, "")
        if not reason.startswith(("working, ", "not ported, ", "merged into ", "covered by ")):
            print(f"missing hook disposition: {name}")
            bad += 1
print(f"{sum(len(t) for t in sections.values())} inventory lines, {hook_count} hooks, {bad} problem(s)")
sys.exit(1 if bad else 0)
PY
