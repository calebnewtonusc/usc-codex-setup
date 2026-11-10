#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
# PreToolUse on Bash. Refuses fanning out CPU-heavy local work (transcodes, transcription,
# local models) onto the Mac the user is using: three or more at once, or one more when the
# Mac is already past its limit.
#
# Why it exists: downloads and tool calls can fan out freely since they mostly wait on the
# network, but six ffmpeg or Whisper jobs is six cores, which on a laptop is the whole
# machine. The work is fine. Six wide while they're cutting isn't.
#
# Ways through: run it at low priority (`nice -n 10` or higher lets their apps win the CPU),
# or their message this turn says to run it in parallel or at full speed. There is no file
# or override word, since an agent could make one. Lookups (`which ffmpeg`, a commit message
# that mentions it) were never the problem and pass.
#
# The limit is one busy process per core. It comes from one 14 core Mac that felt slow at
# load 19 and up, and it has never been measured on the user's.
INPUT="$(cat)"
case "$INPUT" in *ffmpeg*|*whisper*|*ollama*|*llama*|*blender*|*upscayl*|*andbrake*|*comfyui*|*torch*|*stable-diffusion*) ;; *) exit 0 ;; esac
command -v python3 >/dev/null 2>&1 || exit 0
read -r -d '' CODE <<'PY'
import os, re, sys
sys.path.insert(0, os.environ["HOOK_DIR"])
import hooklib, shellwords as sw

data = hooklib.payload()
cmd = sw.command_of(data)
if not cmd:
    sys.exit(0)
HEAVY = {"whisper", "mlx_whisper", "mlx-whisper", "ffmpeg", "llama-cli", "llama-server", "stable-diffusion",
         "comfyui", "upscayl", "handbrakecli"}
QUIET = {"-version", "--version", "-h", "--help", "-help"}
heavy = False
for w, seg in sw.simple_commands(cmd):
    head, args = os.path.basename(w[0]).lower(), w[1:]
    if set(args) and set(args) <= QUIET:
        continue
    if head == "ollama" and args[:1] != ["run"]:
        continue
    if head == "blender" and not ({"-b", "--background"} & set(args)):
        continue
    if head in HEAVY or head in ("ollama", "blender") or (
            head.startswith("python") and re.search(r"(import|-m)\s*(mlx_whisper|whisper|torch)", seg, re.I)):
        heavy = True
if not heavy:
    sys.exit(0)
text = sw.strip_heredocs(cmd)
if re.search(r"nice\s+-n\s*(1[0-9]|20)\b", text):
    sys.exit(0)
width = 1
for m in re.finditer(r"(?:xargs[^|]*-P\s*|parallel[^|]*-j\s*)(\d+)", text):
    width = max(width, int(m.group(1)))
if re.search(r"(for |while )[\s\S]*&\s*(;|\n)?\s*done", text):
    width = 99
try:
    load = float(os.environ["LOAD_GUARD_LOAD"])
except (KeyError, ValueError):
    load = os.getloadavg()[0]
limit = os.cpu_count() or 8
if width < 3 and load < limit:
    sys.exit(0)
if sw.asked(data, r"\b(in parallel|parallel|all at once|at the same time|full speed|as fast as)\b"):
    sys.exit(0)
what = ("%d of these at once" % width if width < 99 else "a loop starting these with nothing capping how many") if width >= 3 else \
    "one more of these while the Mac is already at load %.0f on %d cores" % (load, limit)
hooklib.deny("load-guard: refusing " + what + ". The user is using this Mac, and heavy local work takes it away from them. "
             "Run them one at a time at low priority: `for x in ...; do nice -n 19 <command> \"$x\"; done`. "
             "It's slower on the clock, they won't feel it, and it still finishes. If they want it fast anyway, ask them.")
PY
HOOK_DIR="$(cd "$(dirname "$0")" && pwd)" exec python3 -I -c "$CODE" <<<"$INPUT"
