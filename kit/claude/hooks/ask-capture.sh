#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
# UserPromptSubmit hook. Keeps every request the user makes, so none depends on Claude
# remembering it. A message that got answered but never written down is lost when the
# turn ends, and then the person has to be the memory. `brain asks` reads them back.
#
# It writes one local file, ~/brain/asks.jsonl, readable only by them. It sends nothing
# anywhere, never prints, never blocks. Keys and tokens are blanked before saving. If
# ~/brain sits inside a git repository it writes nothing, because a push would publish
# every message they have typed.
#
# To turn it off, run `kit off ask-capture.sh`, then delete the file if they want it gone.
command -v python3 >/dev/null 2>&1 || exit 0
read -r -d '' CODE <<'PY'
import json, os, re, sys, time
sys.path.insert(0, os.environ["HOOK_DIR"])
import hooklib

# 1,200 characters keeps what a long paste was for. A paste's opening lines usually say.
# Guessed, never measured.
MAX_SAID = 1200
# 20 MB is years of messages at a few hundred bytes each, and past it the file stops
# growing rather than eating the disk. Guessed, never measured.
MAX_FILE = 20 * 1024 * 1024
SECRET = re.compile(r"sk-[A-Za-z0-9_-]{16,}|gh[pousr]_[A-Za-z0-9]{20,}|github_pat_\w{20,}|"
                    r"xox[abprs]-[\w-]{10,}|AKIA[0-9A-Z]{16}|AIza[\w-]{30,}|whsec_\w{16,}|"
                    r"eyJ[\w-]{10,}\.[\w-]{10,}\.[\w-]{10,}|"
                    r"-----BEGIN [A-Z ]*PRIVATE KEY-----[\s\S]*?(?:-----END [A-Z ]*PRIVATE KEY-----|$)")
URL_SECRET = re.compile(r"([?&][^=&\s]*(?:token|key|secret|pass|pwd|auth|sig|cookie|credential)[^=&\s]*=)[^&\s]+", re.I)
# Bearer and Basic headers, user:password@ in a link or connection string, and name=value lines.
HEADER = re.compile(r"\b(Bearer|Basic)\s+[A-Za-z0-9._~+/=-]{8,}", re.I)
USERINFO = re.compile(r"(://)[^/\s@]*:\S*@")
_WORDS = r"[\w-]*(?:token|secret|passw|pwd|credential|api[_-]?key|auth(?!or))[\w-]*"
_VALUE = r"""(?:"(?:[^"\\\n]|\\.)*"|'(?:[^'\\\n]|\\.)*'|\S{4,})"""
# name=value, "name": "value", and --name value. Cookie and Authorization headers go to the end of the line.
WHOLE_LINE = re.compile(r"\b((?:set-)?cookie|(?:proxy-)?authorization)([\"']?\s*[=:]\s*)[^\n]*", re.I)
NAMED = re.compile(r"\b(" + _WORDS + r"[\"']?\s*[=:]\s*)" + _VALUE, re.I)
FLAG = re.compile(r"(--(?:" + _WORDS + r"|pass|key)(?:\s+|=))(?:\"(?:[^\"\\\n]|\\.)*\"|'(?:[^'\\\n]|\\.)*'|\S+)", re.I)


def inside_git(folder):
    probe = os.path.realpath(folder)
    while True:
        if os.path.exists(os.path.join(probe, ".git")):
            return True
        parent = os.path.dirname(probe)
        if parent == probe:
            return False
        probe = parent


data = hooklib.payload()
prompt = data.get("prompt")
if not isinstance(prompt, str):
    sys.exit(0)
prompt = hooklib.clean_prompt(prompt)
if not prompt or prompt.startswith(("/", "<")) or prompt.startswith(hooklib.MACHINE):
    sys.exit(0)
if any(m in prompt for m in ("SYSTEM NOTIFICATION", "task-notification", "<task-id>", "exited with code")):
    sys.exit(0)
brain = os.path.expanduser("~/brain")
store = os.path.join(brain, "asks.jsonl")
try:
    if not os.path.isdir(brain) or inside_git(brain):
        sys.exit(0)
    if os.path.exists(store) and os.path.getsize(store) > MAX_FILE:
        sys.exit(0)
    clean = SECRET.sub("[redacted]", prompt)
    clean = USERINFO.sub(r"\1[redacted]@", HEADER.sub(r"\1 [redacted]", clean))
    clean = WHOLE_LINE.sub(r"\1\2[redacted]", clean)
    clean = FLAG.sub(r"\1[redacted]", NAMED.sub(r"\1[redacted]", URL_SECRET.sub(r"\1[redacted]", clean)))
    said = clean if len(clean) <= MAX_SAID else clean[:MAX_SAID] + " ...[trimmed]"
    row = {"at": time.strftime("%Y-%m-%dT%H:%M:%S%z"), "said": said}
    cwd = data.get("cwd")
    if isinstance(cwd, str):
        row["cwd"] = cwd
    # Links come from the whole message, before the trim, since a long paste of links is
    # exactly what gets lost otherwise. 200 is guessed, never measured.
    found = (u.rstrip(".,;:!?") for u in re.findall(r"https?://[^\s<>()\[\]\"'`]+", clean))
    links = list(dict.fromkeys(found))[:200]
    if links:
        row["links"] = links
    fd = os.open(store, os.O_WRONLY | os.O_APPEND | os.O_CREAT, 0o600)
    try:
        os.write(fd, (json.dumps(row, ensure_ascii=False) + "\n").encode("utf-8", "replace"))
    finally:
        os.close(fd)
except OSError:
    pass
sys.exit(0)
PY
HOOK_DIR="$(cd "$(dirname "$0")" && pwd)" exec python3 -I -c "$CODE"
