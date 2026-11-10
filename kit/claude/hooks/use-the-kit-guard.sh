#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
# PreToolUse on Bash. A job the kit already does well, rebuilt by hand, is refused with the
# one command that does it. Add a row whenever a solved job gets rebuilt.
#
# One row today: saving a video with raw yt-dlp. Its default can pick AV1, which Premiere and
# older Macs can't open, and `grab` asks for H.264 and files it under ~/Movies/Hall/grabs.
# Transcripts, audio pulls and format listings use yt-dlp directly and pass. Silent when
# grab isn't installed.
INPUT="$(cat)"
case "$INPUT" in *yt-dlp*) ;; *) exit 0 ;; esac
command -v grab >/dev/null 2>&1 || exit 0
command -v python3 >/dev/null 2>&1 || exit 0
read -r -d '' CODE <<'PY'
import os, sys
sys.path.insert(0, os.environ["HOOK_DIR"])
import hooklib, shellwords as sw

data = hooklib.payload()
cmd = sw.command_of(data)
if not cmd:
    sys.exit(0)
PASS = {"--skip-download", "--write-subs", "--write-auto-subs", "--write-sub", "--write-auto-sub", "-x", "--extract-audio",
        "-F", "--list-formats", "-j", "--dump-json", "--print", "--get-title", "--version", "--help", "-h", "-f", "--format", "-S"}
for w, seg in sw.simple_commands(cmd):
    if os.path.basename(w[0]) == "yt-dlp" and not (PASS & set(w[1:])):
        hooklib.deny("use-the-kit-guard: saving a video by hand can land in a format Premiere can't open. "
                     "Run `grab \"<link>\"` (add --signed-in for one that needs a sign-in). It prints where the file went.")
PY
HOOK_DIR="$(cd "$(dirname "$0")" && pwd)" exec python3 -I -c "$CODE" <<<"$INPUT"
