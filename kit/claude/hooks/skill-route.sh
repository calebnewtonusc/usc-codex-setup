#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
# UserPromptSubmit. Matches what the user typed against the descriptions of the skills in
# ~/.claude/skills and names the best fits, so the right one gets loaded at the moment it
# matters. It calls no model, only plain word matching, so it costs a few milliseconds and
# stays quiet when nothing fits well.
#
# A phrase from a skill's "use for" list counts 3 and a single word from it counts 1, and it
# takes 3 to speak. That line is a guess, checked on a handful of made-up messages, not on
# real use. skill-gate.sh gives the reminder if the named skill doesn't get loaded.
command -v python3 >/dev/null 2>&1 || exit 0
read -r -d '' CODE <<'PY'
import glob, os, re, sys
sys.path.insert(0, os.environ["HOOK_DIR"])
import hooklib

data = hooklib.payload()
prompt = data.get("prompt")
if not isinstance(prompt, str):
    sys.exit(0)
prompt = " " + re.sub(r"[^a-z0-9' ]+", " ", hooklib.clean_prompt(prompt).lower()) + " "
if len(prompt.split()) < 3:
    sys.exit(0)
sid = re.sub(r"[^A-Za-z0-9_-]", "", str(data.get("session_id") or ""))
state = os.path.expanduser("~/.claude/kit-state")
STOP = set("""the and for with from that this when what your you use using used about into than then them they
have has any are was were will can not but its their her our out all get got make made need want like just some one
asks ask anything something someone person""".split())
prompt_words = set(prompt.split())


def description(path):
    with open(path, errors="replace") as fh:
        head = fh.read(4000)
    m = re.search(r"^description:\s*[\"']?(.+?)[\"']?\s*$", head, re.M)
    if not m:
        return ""
    text = m.group(1)
    if text in (">", ">-", "|", "|-"):
        rest = head[m.end():].split("\n---")[0]
        text = " ".join(l.strip() for l in rest.splitlines() if l.startswith((" ", "\t")))
    return text


scored = []
for path in glob.glob(os.path.expanduser("~/.claude/skills/*/SKILL.md")):
    name = os.path.basename(os.path.dirname(path))
    try:
        text = description(path).lower()
    except OSError:
        continue
    score = 3 if " " + name.replace("-", " ") + " " in prompt else 0
    # The part after "use for" or "use when" holds the words people actually say.
    m = re.search(r"\buse (?:for|when|to|on|it)\b(.*)", text)
    for phrase in re.split(r"[,.;:]| or ", m.group(1) if m else text):
        phrase = re.sub(r"[^a-z0-9' ]+", " ", phrase).strip()
        words = phrase.split()
        if len(words) >= 2 and " " + phrase + " " in prompt:
            score += 3
        else:
            score += len([w for w in words if len(w) >= 5 and w not in STOP and w in prompt_words])
    if score >= 3:
        scored.append((score, name))
scored.sort(key=lambda s: (-s[0], s[1]))
loaded = set()
if sid:
    try:
        with open(os.path.join(state, "skill-loaded-" + sid)) as fh:
            loaded = {l.strip() for l in fh}
    except OSError:
        pass
names = [n for _, n in scored[:3] if n not in loaded]
marker = os.path.join(state, "skill-needed-" + sid)
try:
    if sid:
        os.remove(marker)
except OSError:
    pass
if not names:
    sys.exit(0)
if sid:
    try:
        os.makedirs(state, exist_ok=True)
        with open(marker, "w") as fh:
            fh.write("\n".join(names) + "\n")
    except OSError:
        pass
hooklib.note("UserPromptSubmit", "Skills that may fit this: " + ", ".join(names) + ". Load the one that fits with the Skill tool before starting. If none does, carry on and don't mention it.")
PY
HOOK_DIR="$(cd "$(dirname "$0")" && pwd)" exec python3 -I -c "$CODE"
