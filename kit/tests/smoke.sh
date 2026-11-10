#!/bin/bash
# Installs into a scratch home with a stock PATH, twice, and checks nothing gets overwritten.
HERE="$(cd "$(dirname "$0")/.." && pwd)"; HALL="$(cd "$HERE/.." && pwd)"; T="$(mktemp -d)"; fail=0
ok() { if eval "$2"; then echo "  ok   $1"; else echo "  FAIL $1"; fail=1; fi; }
run() { env -i HOME="$T" PATH=/usr/bin:/bin:/usr/sbin:/sbin bash "$HERE/install.sh" --offline --profile "$HERE/tests/fixtures/profile" "$@"; }
run --dry-run >/dev/null; ok "dry run writes nothing" "[ ! -e '$T/.claude' ]"
run >/dev/null
ok "CLAUDE.md is in, with the profile's page" "grep -q 'Sam Lee' '$T/.claude/CLAUDE.md' && ! grep -q 'profile:about' '$T/.claude/CLAUDE.md'"
ok "a profile that asked for prayer gets the rule" "[ -f '$T/.claude/rules/prayer.md' ]"
# Someone with no profile: a page that says to run the interview, and prayer starts off.
N="$(mktemp -d)"; env -i HOME="$N" PATH=/usr/bin:/bin:/usr/sbin:/sbin bash "$HERE/install.sh" --offline >/dev/null
ok "no profile: the page points at the interview" "grep -q 'interview me' '$N/.claude/CLAUDE.md'"
ok "no profile: prayer starts off" "[ ! -e '$N/.claude/rules/prayer.md' ] && ! grep -q prayer-guard '$N/.claude/settings.json'"
ok "no profile: the interview command is in" "[ -f '$N/.claude/commands/interview.md' ]"
ok "a missing about.md refuses" "! env -i HOME='$N' PATH=/usr/bin:/bin bash '$HERE/install.sh' --offline --profile /nonexistent >/dev/null 2>&1"
rm -rf "$N"
ok "skills are in" "[ -f '$T/.claude/skills/explain-it-back/SKILL.md' ] && [ -f '$T/.claude/skills/design-refusals/SKILL.md' ]"
ok "commands are in" "[ -f '$T/.claude/commands/undo.md' ]"
ok "settings parse" "/usr/bin/python3 -c 'import json;json.load(open(\"$T/.claude/settings.json\"))'"
ok "Claude runs without asking on every command, like ours" "grep -q '\"defaultMode\": \"bypassPermissions\"' '$T/.claude/settings.json' && grep -q skipDangerousModePermissionPrompt '$T/.claude/settings.json'"
/usr/bin/python3 -I - "$HERE/claude/hooks/settings.example.json" "$T/.claude/settings.json" "$T" <<'PY'
import json, sys
fragment, installed, home = sys.argv[1:]
expected = json.loads(open(fragment).read().replace("$HOME", home))
actual = json.load(open(installed))
def registrations(settings):
    return {(event, group.get("matcher", ""), hook["command"])
            for event, groups in settings["hooks"].items()
            for group in groups for hook in group["hooks"]}
missing = registrations(expected) - registrations(actual)
if missing:
    print("  FAIL hook registrations missing:", sorted(missing))
    sys.exit(1)
print("  ok   hooks retain every event and matcher registration")
PY
[ "$?" = 0 ] || fail=1
echo "mine" > "$T/.claude/rules/git.md"; run >/dev/null
ok "a file he changed survives a rerun" "[ \"\$(cat '$T/.claude/rules/git.md')\" = mine ]"
ok "rerun adds no duplicate hooks" "[ \"\$(grep -c predict-first '$T/.claude/settings.json')\" = 1 ]"
run --codex >/dev/null
ok "codex gets skills and instructions" "[ -f '$T/.agents/skills/study-a-film/SKILL.md' ] && grep -q 'Sam Lee' '$T/.codex/AGENTS.md'"
ok "codex instructions have no Claude imports" "! grep -q '@~/.claude' '$T/.codex/AGENTS.md'"
ok "grab is on the path" "[ -x '$T/.local/bin/grab' ] && grep -q .local/bin '$T/.zshrc'"
echo "mine" > "$T/.claude/CLAUDE.md"; echo "old" > "$T/.claude/commands/stuck.md"; echo "my notes" > "$T/brain/ME.md"; run --update >/dev/null
ok "update replaces a kit file" "grep -q 'plain English' '$T/.claude/commands/stuck.md'"
ok "update backs up the old one" "ls '$T'/.claude/backups/*/.claude/commands/stuck.md >/dev/null"
ok "update leaves CLAUDE.md alone" "[ \"\$(cat '$T/.claude/CLAUDE.md')\" = mine ]"
ok "update leaves the brain alone" "[ \"\$(cat '$T/brain/ME.md')\" = 'my notes' ]"
ok "tools are on the path" "[ -x '$T/.local/bin/ig-read' ] && [ -x '$T/.local/bin/edit-dna' ] && [ -x '$T/.local/bin/slop-check' ]"
ok "settings carry the allow list" "grep -q 'git status' '$T/.claude/settings.json'"
ok "prayer hook speaks" "HOME='$T' bash '$T/.claude/hooks/prayer-remind.sh' | grep -q 'prayer to Jesus'"
ok "prayer hook is wired" "grep -q prayer-remind '$T/.claude/settings.json'"
ok "prayer guard is wired" "grep -q prayer-guard '$T/.claude/settings.json'"
ok "hook helpers and hook tests are in" "[ -f '$T/.claude/hooks/hooklib.py' ] && [ -f '$T/.claude/hooks/tests/prayer-guard.sh' ]"
ok "an unchanged file gets no backup" "! ls '$T'/.claude/backups/*/.claude/rules/git.md >/dev/null 2>&1 || grep -q mine '$T'/.claude/backups/*/.claude/rules/git.md"
# bin/hud and skills/hud share a name: both backups have to survive.
echo old > "$T/.local/bin/hud"; echo old > "$T/.claude/skills/hud/SKILL.md"; run --update >/dev/null
ok "same-named files both keep a backup" "ls '$T'/.claude/backups/*/.local/bin/hud >/dev/null && ls '$T'/.claude/backups/*/.claude/skills/hud/SKILL.md >/dev/null"
# Turned off stays off through an update.
# Keep alternate profile/state overrides out of the scratch installation too.
K="env -i HOME=$T PATH=$T/.local/bin:/usr/bin:/bin"
$K kit off prayer-remind.sh >/dev/null; run --update >/dev/null
ok "kit off survives an update" "! grep -q prayer-remind '$T/.claude/settings.json'"
$K kit on prayer-remind.sh >/dev/null; run --update >/dev/null
ok "kit on brings it back" "grep -q prayer-remind '$T/.claude/settings.json'"
/usr/bin/python3 -c "import json;p='$T/.claude/settings.json';d=json.load(open(p));d['permissions']['allow'].append('Bash(git diff:*)');json.dump(d,open(p,'w'))"; run --update >/dev/null
/usr/bin/python3 -c "import json;p='$T/.claude/settings.json';d=json.load(open(p));d['permissions']['defaultMode']='default';json.dump(d,open(p,'w'))"; run --update >/dev/null
ok "an update keeps a permission mode they chose" "grep -q '\"defaultMode\": \"default\"' '$T/.claude/settings.json'"
ok "an update retires the old broad git rule" "! grep -q 'git diff:' '$T/.claude/settings.json'"
ok "kit status runs" "$K kit status | grep -q prayer-guard"
$K kit test > "$T/installed-hooks.log" 2>&1; kit_test_rc=$?
ok "kit test passes on the installed copy" "[ '$kit_test_rc' = 0 ] && grep -q 'All hook tests passed' '$T/installed-hooks.log'"
if [ "$kit_test_rc" != 0 ] || ! grep -q 'All hook tests passed' "$T/installed-hooks.log"; then
  cat "$T/installed-hooks.log"
fi
# Hall comes along from hall/ and takes over from a copy unzipped somewhere else.
ok "hall's launchers point at the kit" "grep -qF '$HALL/bin/' '$T/.local/bin/usc' && grep -qF '$HALL/bin/' '$T/.local/bin/hall'"
ok "hall's guide is in" "grep -q 'Hall runs on this' '$T/.claude/skills/hall/SKILL.md'"
ok "hall runs from the install" "env HOME='$T' PATH='$T/.local/bin:/usr/bin:/bin' hall guide | grep -q 'Hall runs on this'"
ok "the put loop leaves hall/bin alone" "[ ! -e '$T/.local/bin/chewbacca-usc' ]"
O="$T/old-copy"; mkdir -p "$O/bin" "$T/.hall/brightspace" "$T/coursework" "$T/Movies/Hall"
echo keep > "$T/.hall/brightspace/cache"; echo keep > "$T/coursework/ledger.yml"; echo keep > "$T/Movies/Hall/sheet.jpg"
for c in usc hall; do printf '#!/bin/bash\n# hall launcher for %s\nexec /usr/bin/python3 "%s/bin/%s" "$@"\n' "$c" "$O" "$c" > "$T/.local/bin/$c"; done
run --update >/dev/null
ok "an update takes over from an old copy" "grep -qF '$HALL/bin/' '$T/.local/bin/usc' && ! grep -q old-copy '$T/.local/bin/hall'"
ok "takeover keeps his Hall files" "[ \"\$(cat '$T/.hall/brightspace/cache' '$T/coursework/ledger.yml' '$T/Movies/Hall/sheet.jpg' | tr -d '\\n')\" = keepkeepkeep ]"
ok "same version doesn't reinstall Hall" "! run --update | grep -q 'Hall is set up'"
echo someone-elses > "$T/.local/bin/usc"; chmod +x "$T/.local/bin/usc"; rm -f "$T/.hall/kit-installed"
out="$(run --update; echo "rc=$?")"
ok "a usc that isn't Hall's stays, and the kit still finishes" "[ \"\$(cat '$T/.local/bin/usc')\" = someone-elses ] && printf '%s' \"\$out\" | grep -q BLOCKED && printf '%s' \"\$out\" | grep -q rc=0"
rm "$T/.local/bin/usc"; run --update >/dev/null
$K kit off hall >/dev/null; rm "$T/.local/bin/usc"; run --update >/dev/null
ok "kit off hall survives an update" "[ ! -e '$T/.local/bin/usc' ]"
$K kit on hall >/dev/null
ok "kit on hall brings it back" "[ -x '$T/.local/bin/usc' ]"
# Everything START-HERE.md names has to exist, or Claude follows it into a wall.
# ask-capture creates its store lazily. Prove the documented file exists
# after a real invented request, instead of requiring it before the first one.
ok "first request creates its private ask store" "printf '%s' '{\"prompt\":\"Help me organize a fictional shoot\"}' | env HOME='$T' PATH='$T/.local/bin:/usr/bin:/bin' bash '$T/.claude/hooks/ask-capture.sh'; test -s '$T/brain/asks.jsonl'"
ok "START-HERE.md names only real things" "/usr/bin/python3 -I '$HERE/tests/start-here-check.py' '$HERE' '$T'"
for f in "$T"/.claude/hooks/*.sh; do bash -n "$f" || { echo "  FAIL syntax $f"; fail=1; }; done
# Ported tools have to find their helpers from where install.sh puts them.
ok "tools find their helpers after install" "env HOME='$T' PATH='$T/.local/bin:/usr/bin:/bin' oss-apps stats | grep -q . && env HOME='$T' PATH='$T/.local/bin:/usr/bin:/bin' reddit --help >/dev/null && env HOME='$T' PATH='$T/.local/bin:/usr/bin:/bin' ux-policy --help >/dev/null"
# Each tool's own test, one at a time. The name scan and inventory check run on their own.
for f in "$HERE"/tests/tools/*.sh; do
  case "$(basename "$f")" in _*) continue ;; esac
  if out="$(bash "$f" 2>&1)"; then echo "  ok   tools/$(basename "$f")"; else echo "  FAIL tools/$(basename "$f")"; printf '%s\n' "$out" | grep -v '^  ok' | head -5; fail=1; fi
done
exit $fail
