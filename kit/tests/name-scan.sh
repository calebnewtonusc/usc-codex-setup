#!/bin/bash
# Looks for people from Caleb's life in the kit. It reads his people file at run time,
# copies nothing from it, and quietly skips on any Mac that doesn't have that file.
# Prints file:line:word. Exit 1 when it finds any.
HERE="${1:-$(cd "$(dirname "$0")/.." && pwd)}"
PEOPLE="${NAME_SCAN_PEOPLE:-$HOME/second-brain/core/people.md}"
[ -f "$PEOPLE" ] || { echo "name scan skipped: no people file here"; exit 0; }
/usr/bin/python3 -I - "$PEOPLE" "$HERE" <<'PY'
import os, re, subprocess, sys
people, root = sys.argv[1:3]
text = open(people, encoding="utf-8").read()
names = set()
# 1. Bolded names, the file's usual way of writing someone.
for bold in re.findall(r"\*\*([^*\n]{2,40})\*\*", text):
    words = bold.split()
    if len(words) <= 3 and all(re.match(r"^[A-Z][\w'-]+,?$", w) for w in words):
        names.update(w.rstrip(",") for w in words)
# 2. Names written in plain text: a capitalized word that isn't an English word. Bold alone
# missed anyone mentioned in passing inside someone else's line.
dictionary = set()
for path in ("/usr/share/dict/words",):
    if os.path.exists(path):
        dictionary |= {w.strip().lower() for w in open(path, encoding="utf-8", errors="ignore") if w[:1].islower()}
if dictionary:
    for word in re.findall(r"\b[A-Z][a-z][\w'-]+\b", text):
        word = re.sub(r"'s$", "", word)
        if word.lower() not in dictionary:
            names.add(word)
# 3. Handles and contact details. Exact strings, so they never false-positive.
literals = set(re.findall(r"[\w.+-]+@[\w-]+\.[\w.-]+", text))
literals |= set(re.findall(r"(?:GitHub|github\.com/|handle)[ :]*`?([\w-]{4,})`?", text))
# Phones compare as bare digits, so +1 310 555 0100, (310) 555-0100 and +13105550100 all match.
# The owner's own number lives in the identity file next to the people file.
identity = os.path.join(os.path.dirname(people), "identity.md")
phone_text = text + (open(identity, encoding="utf-8").read() if os.path.exists(identity) else "")
phones = set()
for found in re.findall(r"(?<![\d.])(?:\+?1[ .-]?)?\(?\d{3}\)?[ .-]?\d{3}[ .-]?\d{4}(?![\d.])", phone_text):
    phones.add(re.sub(r"\D", "", found)[-10:])
# Search for each number on its own, with separators allowed between its digits and no digit
# touching either end. Reading whole digit runs missed a number sitting next to a date or a second
# phone, because the run came out too long to be a phone.
SEP = r"[ .()\-/]{0,6}"
phone_rx = re.compile("|".join(r"(?<!\d)(?:\+?1" + SEP + r")?\(?" + SEP.join(p) + r"(?!\d)" for p in sorted(phones))) if phones else None
def phone_hit(line):
    return bool(phone_rx and phone_rx.search(line))
literals |= set(h for h in re.findall(r"`([a-z0-9][\w-]{4,})`", text) if re.search(r"(?i)github[^.\n]{0,20}`" + re.escape(h), text))
# Words that are fine here: the kit's own people, and everyday words that happen to be in the file.
OK = {"Caleb", "Newton", "Sam", "Lee", "Family", "Professional", "Other", "Silo", "Jesus", "Christ",
      "God", "Mark", "Will", "Grant", "Claude", "Codex", "Lord", "USC", "AI", "YC", "Chewbacca",
      "Build", "Hall", "Founder", "CEO", "CTO", "Mentors", "Builders", "Group", "Team", "Project", "The",
      # Open source apps the HUD borrows from, not people.
      "Realm", "Plynn",
      # Plain words, months, places, products and public companies.
      "Labs", "April", "Applying", "Arizona", "Asks", "Aug", "Bible", "BigQuery", "Bulgaria", "Calls", "Caltech",
      "ChatGPT", "Christian", "Christians", "Clay-craft", "Co-Authored-By", "Co-Founder", "Co-President", "Co-founder",
      "Comms", "Contacts", "Counseling", "Degrees", "Diego", "Disciple_", "Dodgers", "Downloads", "Dre", "Earlier",
      "Expertise", "Filipino", "Follow-up", "Friday", "Gets", "GitHub", "Gonna", "Halloween", "Has", "Haskell", "High-credibility",
      "Holds", "Hollywood", "Indian", "Instagram", "Island_", "Jan", "Judges", "Jun", "Keeps", "Kering",
      "Knows", "LinkedIn", "London", "Malawi", "Mariners", "Marino", "Mateo", "Missions", "Monday",
      "Moody-trained", "Nations", "Neurotech", "Oct", "Oura", "Owns", "Paid", "Pasadena", "Philippine",
      "Postgres", "Repo", "Runs", "SaaS", "Seahawks", "Sep", "September", "Solutions", "Sotheby", "Teams", "Thu",
      "Thursdays", "Travels", "Trojan", "Tuesday", "Ventures", "Vibe", "Virginia", "Wants", "WhatsApp", "Writes",
      "Lilly", "Pulitzer", "Prometheus", "Email", "Apartments", "Parkside",
      # Month and weekday abbreviations, which the people file uses in dates.
      "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Sept", "Oct", "Nov", "Dec",
      "Mon", "Tue", "Tues", "Wed", "Thu", "Thurs", "Fri", "Sat", "Sun"}
# NAME_SCAN_SELF names the person a kit is exported for, so their own profile can say who they are.
OK |= {w for w in os.environ.get("NAME_SCAN_SELF", "").split(",") if w}
names -= OK
names |= {"Togari", "Zeutara", "Medha", "BMA", "Dough", "Amber"}
literals -= OK
literals = {l for l in literals if l.lower() not in dictionary and "newton" not in l.lower()}
rx = re.compile(r"\b(" + "|".join(sorted(map(re.escape, names), key=len, reverse=True)) + r")\b")
lit = re.compile("|".join(sorted(map(re.escape, literals), key=len, reverse=True))) if literals else None
listing = subprocess.run(["git", "-C", root, "ls-files", "-co", "--exclude-standard"], capture_output=True, text=True)
if listing.returncode != 0:
    # Outside git, every file counts. A failed listing used to mean an empty one, which passed.
    files = [os.path.relpath(os.path.join(d, f), root) for d, _, fs in os.walk(root) if "/.git" not in d for f in fs]
else:
    files = listing.stdout.split("\n")
hits = 0
# Whole files that may name someone: a license or credit the license asks for, and this scan's own input.
ALLOW = {"tests/name-scan.sh", "SOURCES.md", "SOURCES-INVENTORY.md", "claude/skills/deslop/LICENSE", "claude/skills/deslop/SKILL.md",
         "claude/skills/lecture-notes/SKILL.md",
         # A catalog of public GitHub repos, named after their authors.
         "bin/lib/oss-apps.json"}
# Cited research: the design scholars and speakers these files quote, with no tie to Caleb, each
# listed so a new name in one of these files still gets flagged. Scoped to the file, since a word
# like Graham is someone else anywhere else. "Law" and "Amber" are a numbered rule and a color here.
ALLOW_IN = {
    "claude/skills/interface/research/01-award-corpus.md": ("Food for Fish",),
    "claude/skills/interface/research/03-motion-craft.md": ("Nathan de Vries",),
    "claude/skills/interface/research/04-constraints-and-tells.md": ("Amber",),
    "claude/skills/interface/research/05-taste.md": ("George Dickie", "John Maeda", "Duede, Gordon", "Graham", "Reid", "Law"),
    "claude/skills/interface/research/10-design-tokens.md": ("Jon and Jina", "Nathan Curtis"),
}
# Exact phrases that happen to share a word with a name: scripture, placeholder people, and
# public figures with no tie to Caleb. Blanked out before matching, so the word still counts anywhere else.
PHRASES = re.compile(r"\b(?:John|Joshua|Isaiah|Daniel) \d+:\d+|John Doe|John Smith|Peng Wang|Wang et\b|Alan Hawkins|John Berkey|"
                     r"John Muir|Joshua Beveridge|Ryan Trahan|Bret Victor|Phil Lord|Sean Gordon Murphy|Calvin cycle")
# Spider-Verse credits are film people, cited by the skill for what they said on the record.
for f in files:
    p = os.path.join(root, f)
    # Scanned from Hall's root, the kit's files sit under kit/, and their allowances still apply.
    key = f[4:] if f.startswith("kit/") else f
    if not f or not os.path.isfile(p):
        continue
    here = ALLOW_IN.get(key)
    here_rx = re.compile(r"\b(?:" + "|".join(map(re.escape, here)) + r")\b") if here else None
    try:
        lines = open(p, encoding="utf-8").read().splitlines()
    except (UnicodeDecodeError, OSError):
        continue
    for n, line in enumerate(lines, 1):
        # An allowance only ever covers names. Emails, handles and phones count in every file.
        if key not in ALLOW:
            clean = PHRASES.sub(" ", line)
            if here_rx:
                clean = here_rx.sub(" ", clean)
            for m in rx.finditer(clean):
                print(f"{f}:{n}:{m.group(1)}: {line.strip()[:90]}")
                hits += 1
        if lit:
            for m in lit.finditer(line):
                print(f"{f}:{n}:{m.group(0)}: {line.strip()[:90]}")
                hits += 1
        if phone_hit(line):
            print(f"{f}:{n}:phone number")
            hits += 1
print(f"{hits} name hit(s)")
sys.exit(1 if hits else 0)
PY
