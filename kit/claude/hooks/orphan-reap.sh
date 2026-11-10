#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
# SessionStart. Notices heavy jobs a closed session left running with no owner: a transcode
# or transcription whose parent is gone, running for over 30 minutes.
#
# It only tells the user and never stops anything. A process with no parent can't be told
# apart from a render they started on purpose and walked away from, and killing that one
# costs them hours. Blender isn't listed, since opening it from the Dock looks exactly like
# this. 30 minutes is a guess, never measured.
command -v python3 >/dev/null 2>&1 || exit 0
read -r -d '' CODE <<'PY'
import os, re, subprocess, sys
sys.path.insert(0, os.environ["HOOK_DIR"])
import hooklib

hooklib.payload()
HEAVY = {"ffmpeg", "whisper", "mlx_whisper", "mlx-whisper", "yt-dlp", "handbrakecli", "upscayl"}
listing = os.environ.get("KIT_PS_OUTPUT")
if listing is None:
    try:
        listing = subprocess.run(["ps", "-axo", "pid=,ppid=,etime=,comm="], capture_output=True, text=True, timeout=3).stdout
    except (OSError, subprocess.TimeoutExpired):
        sys.exit(0)


def minutes(etime):
    days = 0
    if "-" in etime:
        d, etime = etime.split("-", 1)
        days = int(d)
    parts = [int(p) for p in etime.split(":")]
    return days * 1440 + (parts[0] * 60 + parts[1] if len(parts) == 3 else parts[0])


found = []
for line in listing.splitlines():
    m = re.match(r"\s*(\d+)\s+(\d+)\s+([\d:-]+)\s+(.+)$", line)
    if not m or m.group(2) != "1":
        continue
    name = os.path.basename(m.group(4).strip()).lower()
    try:
        if name in HEAVY and minutes(m.group(3)) >= 30:
            found.append("%s (pid %s, %s)" % (name, m.group(1), m.group(3)))
    except ValueError:
        continue
if found:
    hooklib.note("SessionStart", "Still running with no session attached: " + ", ".join(found[:5]) + ". These may be slowing the Mac, or may be a render the user started on purpose. "
                 "Tell them in one line and ask. Don't stop them unless they say to.")
PY
HOOK_DIR="$(cd "$(dirname "$0")" && pwd)" exec python3 -I -c "$CODE"
