#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
# Stop hook. When a reply hands the user a text to send, it has to read like them. Each
# draft goes through voice-check, which measures it against their own writing in
# ~/brain/VOICE.md. With too few samples there, voice-check passes and this stays quiet.
#
# A draft is a ">" quoted block, or a plain ``` block holding prose, right after words
# that say it's for sending. A quote of something someone else said, code, a prompt for
# another agent and an email (a professor's email isn't a text to a friend) don't count.
# Refuses once per reply, and asks for the corrected text alone rather than a rewrite.
command -v python3 >/dev/null 2>&1 || exit 0
command -v voice-check >/dev/null 2>&1 || exit 0
read -r -d '' CODE <<'PY'
import json, os, re, shutil, subprocess, sys
sys.path.insert(0, os.environ["HOOK_DIR"])
import hooklib

data = hooklib.payload()
if data.get("stop_hook_active"):
    sys.exit(0)
msg = data.get("last_assistant_message")
if not isinstance(msg, str) or not msg.strip():
    sys.exit(0)
SENDING = re.compile(r"\b(draft|here'?s (a|the|your) (text|message|note|reply|dm)|you could (send|say|text)|"
                     r"send (this|them|her|them)|text (them|her|them|back)|to send|to paste|paste this|reply to|"
                     r"caption|message to|dm)\b", re.I)
EMAIL = re.compile(r"\bemail\b|^\s*subject:", re.I | re.M)
CODEY = re.compile(r"^\s*(\$ |cd |git |npm |python|bash |#!|[A-Za-z_]+=|import |def |function |const |let |\{|\[|<)|[;{}]\s*$", re.M)
blocks = []
for m in re.finditer(r"((?:^[ \t]*> ?.*\n?)+)", msg, re.M):
    body = " ".join(l.strip()[1:].strip() for l in m.group(1).splitlines()).strip()
    blocks.append((body, msg[max(0, m.start() - 160):m.start()]))
for m in re.finditer(r"^```[ \t]*([A-Za-z]*)[ \t]*\n(.*?)^```", msg, re.M | re.S):
    if m.group(1).lower() in ("", "text", "txt", "plain") and not CODEY.search(m.group(2)):
        body = " ".join(l.strip() for l in m.group(2).splitlines() if l.strip())
        blocks.append((body, msg[max(0, m.start() - 160):m.start()].rsplit("```", 1)[-1]))
prompt = " ".join(hooklib.turn(data.get("transcript_path"))["prompt"].split())
tool = shutil.which("voice-check")
bad = []
for body, lead in blocks[:4]:
    if len(body.split()) < 6 or not SENDING.search(lead) or EMAIL.search(lead) or EMAIL.search(body):
        continue
    if body in prompt:
        continue
    try:
        out = subprocess.run([tool, "--json", body], capture_output=True, text=True, timeout=5)
        if out.returncode == 1:
            bad.append('"%s...": %s' % (body[:70], "; ".join(json.loads(out.stdout).get("reasons", []))))
    except (OSError, ValueError, AttributeError, subprocess.SubprocessError):
        continue
if bad:
    hooklib.block("A text in this reply doesn't read like the user, measured against their own writing: " + " | ".join(bad)
                  + " They have already read the reply, so don't repeat it. Send only the corrected text under one short "
                  "line saying it replaces the one above: shorter pieces, no colon lists, words they have actually written. "
                  "Don't mention this check.")
PY
HOOK_DIR="$(cd "$(dirname "$0")" && pwd)" exec python3 -I -c "$CODE"
