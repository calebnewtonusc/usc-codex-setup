"""Every command and file START-HERE.md names has to be real. Prints what isn't, exits 1.

  start-here-check.py <kit folder> <scratch home the kit is installed in>
"""
import os
import re
import subprocess
import sys

kit, home = sys.argv[1:3]
path = os.path.join(kit, "START-HERE.md")
if not os.path.isfile(path):
    print("START-HERE.md is missing")
    sys.exit(1)
text = open(path, encoding="utf-8").read()
bin_dir = os.path.join(home, ".local", "bin")
kit_doc = open(os.path.join(kit, "bin", "kit"), encoding="utf-8").read()
# Mac and git commands every Mac has once Apple's tools are in. gh comes from install.sh's
# download, which the offline scratch install skips, so it's checked against install.sh.
BUILT_IN = {"git", "command"}
bad = []
# The kit lives inside Hall, so paths like kit/ and bin/hall are read from the folder above it.
hall = os.path.dirname(os.path.abspath(kit))


def word_is_real(word):
    return (os.path.exists(os.path.join(bin_dir, word))
            or os.path.isdir(os.path.join(kit, "claude", "skills", word))
            or os.path.exists(os.path.join(kit, word))
            or os.path.exists(os.path.join(home, "brain", word))
            or os.path.exists(os.path.join(home, ".claude", "hooks", word)))


def command_is_real(token):
    parts = token.split()
    if parts[0].startswith("~/.local/bin/"):
        parts[0] = parts[0].rsplit("/", 1)[1]
    head = parts[0]
    if head.startswith("--"):
        # A flag the installer takes, like --profile.
        return head in open(os.path.join(kit, "install.sh"), encoding="utf-8").read()
    if head == "bash":
        return any(os.path.isfile(os.path.join(d, parts[1])) for d in (kit, os.path.dirname(os.path.abspath(kit))))
    if head == "gh":
        return "gh auth" in open(os.path.join(kit, "install.sh"), encoding="utf-8").read()
    if head in BUILT_IN:
        return True
    if head == "kit":
        if parts[1] not in ("status", "off", "on", "test", "update") or f"kit {parts[1]}" not in kit_doc:
            return False
        return len(parts) < 3 or os.path.exists(os.path.join(home, ".claude", "hooks", parts[2]))
    if head in ("hall", "usc"):
        helped = subprocess.run([os.path.join(bin_dir, head), "--help"], capture_output=True, text=True,
                                env={"HOME": home, "PATH": "/usr/bin:/bin"})
        return bool(re.search(rf"\b{re.escape(parts[1])}\b", helped.stdout + helped.stderr))
    return False


for token in re.findall(r"`([^`\n]+)`", text):
    if token == "~/Movies/Hall":
        # Hall makes this folder the first time it makes something, so ask Hall's code.
        real = '"Movies" / "Hall"' in open(os.path.join(hall, "bin", "hall"), encoding="utf-8").read()
    elif token == "~/brain/asks.jsonl":
        # ask-capture writes this after his first request, so ask the hook's code.
        real = "asks.jsonl" in open(os.path.join(kit, "claude", "hooks", "ask-capture.sh"), encoding="utf-8").read()
    elif token.startswith("profile/"):
        # A profile only exists in a person's copy, so check the installer reads it.
        real = "--profile" in open(os.path.join(kit, "install.sh"), encoding="utf-8").read()
    elif token.startswith("kit/") or token == "kit/":
        real = os.path.exists(os.path.join(hall, token))
    elif token.startswith("~/.local/bin/") and " " in token:
        real = command_is_real(token)
    elif token.startswith("~/"):
        real = os.path.exists(os.path.join(home, token[2:]))
    elif token.startswith("/"):
        real = os.path.isfile(os.path.join(kit, "claude", "commands", token[1:] + ".md"))
    elif " " in token:
        real = command_is_real(token)
    else:
        real = word_is_real(token)
    if not real:
        bad.append(f"`{token}`")
for target in re.findall(r"\]\(([^)#]+)\)", text):
    if not target.startswith("http") and not os.path.exists(os.path.join(kit, target)):
        bad.append(f"link {target}")
if bad:
    print("START-HERE.md names things that aren't real: " + ", ".join(bad))
    sys.exit(1)
