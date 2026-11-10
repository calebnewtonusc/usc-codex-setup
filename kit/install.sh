#!/bin/bash
# Sets up a Mac that has nothing on it, for Claude. No Homebrew and no admin password
# beyond Apple's own install window. It never overwrites a file you already have.
#   bash install.sh            set everything up
#   bash install.sh --codex    also set up Codex
#   bash install.sh --dry-run  show what it would do
#   bash install.sh --update   replace kit files with these newer ones, backing up the old
#   bash install.sh --offline  skip the downloads (the tests use this)
#   bash install.sh --profile DIR   write the person's own page from DIR (about.md, settings, ME.md)
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
DST="${CLAUDE_HOME:-$HOME/.claude}"; BIN="$HOME/.local/bin"
DRY=0; OFFLINE=0; CODEX=0; UPDATE=0; PROFILE=""
want_profile=0
for a in "$@"; do
  if [ "$want_profile" = 1 ]; then PROFILE="$a"; want_profile=0; continue; fi
  case "$a" in --dry-run) DRY=1 ;; --offline) OFFLINE=1 ;; --codex) CODEX=1 ;; --update) UPDATE=1 ;;
    --profile) want_profile=1 ;; --profile=*) PROFILE="${a#--profile=}" ;; esac
done
if [ -n "$PROFILE" ]; then
  [ -f "$PROFILE/about.md" ] || { echo "BLOCKED: $PROFILE has no about.md, so there's nobody to set this up for."; exit 3; }
  PROFILE="$(cd "$PROFILE" && pwd)"
fi
setting() { [ -n "$PROFILE" ] && [ -f "$PROFILE/settings" ] && sed -n "s/^$1=//p" "$PROFILE/settings" | tail -1; }
# Codex comes along when they use it: a profile that says so, or the ChatGPT app on this Mac.
{ [ "$(setting codex)" = on ] || [ -d /Applications/ChatGPT.app ] || [ -d "$HOME/Applications/ChatGPT.app" ]; } && CODEX=1
STAMP="$(date +%Y%m%d-%H%M%S)"
export PATH="$BIN:$PATH"
PY=/usr/bin/python3

# On a Mac that never installed Apple's command line tools, git and python3 are
# stubs that open Apple's install window. Open it, then stop until it's done.
if [ "$DRY" = 0 ] && ! "$PY" -c 'import json' >/dev/null 2>&1; then
  xcode-select --install >/dev/null 2>&1
  echo "BLOCKED: macOS needs Apple's command line tools first. Click Install in the window that opened, wait for it to finish, then run this again."
  exit 3
fi

added=0; skipped=""
# ~/.claude/kit-off.txt lists what the user turned off (`kit off <name>`). Installs and updates respect it.
is_off() { [ -f "$DST/kit-off.txt" ] && grep -qxF "$1" "$DST/kit-off.txt"; }
put() {
  is_off "$(basename "$2")" && return
  if [ -e "$2" ]; then
    # --update replaces kit files with a backup first. Your CLAUDE.md and brain are never replaced.
    if [ "$UPDATE" = 1 ] && [ "$(basename "$2")" != "CLAUDE.md" ] && [ "$(basename "$2")" != "AGENTS.md" ]; then
      diff -rq "$1" "$2" >/dev/null 2>&1 && return
      # The full path keeps bin/hud and skills/hud from overwriting each other's backup.
      rel="${2#"$HOME"/}"; rel="${rel#/}"
      [ "$DRY" = 1 ] || { mkdir -p "$DST/backups/$STAMP/$(dirname "$rel")"; mv "$2" "$DST/backups/$STAMP/$rel"; }
    else skipped="$skipped $(basename "$2")"; return; fi
  fi
  added=$((added+1)); [ "$DRY" = 1 ] && return
  mkdir -p "$(dirname "$2")"; cp -R "$1" "$2"
}
# Pinned versions and checksums, read from the official releases on 2026-11-06. A download
# that doesn't match is thrown away. Change the version and its checksums together.
GH_VER=2.103.3; JQ_VER=jq-1.8.2; YT_VER=2026.10.26
YT_SHA=0f922c15ccc0b83eefa1c8bc9104e434318c4bf16e408e1ee93b7745a6efe0aa
case "$(uname -m)" in
  arm64) ARCH=arm64; GH_SHA=d700207eae9ae98fe2b89535c2c087c07823d4628c56364695a5a07ef311c062; JQ_SHA=2d75340ba57a4b4b4c8708a21c2dc8e958a48aaa8bba13b27f77f6e4c0eca07e ;;
  *) ARCH=amd64; GH_SHA=a2f86418f4350ae6e9ec60d5000bdf7665728436946a97fc27fe50e6ae752682; JQ_SHA=e94b266e3c26690550006abe63152b782280f4e14374accdf04cbde844f00bc0 ;;
esac
download() {  # url, file, sha256
  curl -fsSL --retry 2 -o "$2" "$1" || return 1
  [ "$(shasum -a 256 "$2" | cut -d' ' -f1)" = "$3" ] && return 0
  rm -f "$2"; echo "That download didn't match its checksum, so it was thrown away: $1"; return 1
}
fetch() {  # name, url, sha256
  [ "$OFFLINE" = 1 ] && return 0
  if [ -z "${KIT_FORCE_TOOLS:-}" ] && command -v "$1" >/dev/null 2>&1; then return 0; fi
  [ "$DRY" = 1 ] && { echo "would download $1"; return 0; }
  mkdir -p "$BIN"
  echo "Downloading $1..."
  if download "$2" "$BIN/$1.tmp" "$3"; then mv "$BIN/$1.tmp" "$BIN/$1"; chmod +x "$BIN/$1"
  else rm -f "$BIN/$1.tmp"; echo "Couldn't install $1. Check the wifi and run this again."; fi
}
if [ "$OFFLINE" = 0 ] && { [ -n "${KIT_FORCE_TOOLS:-}" ] || ! command -v gh >/dev/null 2>&1; }; then
  if [ "$DRY" = 1 ]; then echo "would download gh"; else
    mkdir -p "$BIN"; T="$(mktemp -d)"; echo "Downloading gh..."
    if download "https://github.com/cli/cli/releases/download/v$GH_VER/gh_${GH_VER}_macOS_$ARCH.zip" "$T/gh.zip" "$GH_SHA" && (cd "$T" && unzip -q gh.zip); then
      cp "$T"/gh_*/bin/gh "$BIN/gh"; chmod +x "$BIN/gh"
    else echo "Couldn't install gh. Check the wifi and run this again."; fi
  fi
fi
fetch jq "https://github.com/jqlang/jq/releases/download/$JQ_VER/jq-macos-$ARCH" "$JQ_SHA"
fetch yt-dlp "https://github.com/yt-dlp/yt-dlp/releases/download/$YT_VER/yt-dlp_macos" "$YT_SHA"
for f in "$HERE"/bin/*; do put "$f" "$BIN/$(basename "$f")"; done

if [ "$DRY" = 0 ]; then
  rc="$HOME/.zshrc"
  grep -qs '.local/bin' "$rc" || printf '\n# Hall kit\nexport PATH="$HOME/.local/bin:$PATH"\n' >> "$rc"
fi

# Prayer is opt in. The first install of someone who didn't ask for it starts with the
# prayer rule and both prayer hooks off. After that kit-off.txt is theirs, so `kit on` sticks.
if [ "$(setting prayer)" != on ] && [ ! -f "$DST/kit-off.txt" ] && [ "$DRY" = 0 ]; then
  mkdir -p "$DST"; printf 'prayer.md\nprayer-guard.sh\nprayer-remind.sh\n' > "$DST/kit-off.txt"
fi
# The page about them: the template with their about.md dropped into its marked block.
build_page() {  # template, output
  "$PY" -I - "$1" "$2" "${PROFILE:-}" "$(setting prayer)" <<'PYEOF'
import re, sys
src, out, profile, prayer = sys.argv[1:5]
t = open(src, encoding="utf-8").read()
if profile:
    about = open(profile + "/about.md", encoding="utf-8").read().strip()
    t = re.sub(r"<!-- profile:about -->.*?<!-- /profile:about -->", lambda m: about, t, flags=re.S)
pray = ("## Prayer first\n\nThe first words of every reply are a short prayer to Jesus Christ, ending in Amen, "
        "specific to what they're doing right now. Vary it every time. They asked for this.\n\n") if prayer == "on" else ""
t = t.replace("<!-- profile:prayer -->\n", pray)
open(out, "w", encoding="utf-8").write(t)
PYEOF
}
PAGES="$(mktemp -d)"; mkdir -p "$PAGES/claude" "$PAGES/codex"
build_page "$HERE/claude/CLAUDE.md" "$PAGES/claude/CLAUDE.md"
build_page "$HERE/codex/AGENTS.md" "$PAGES/codex/AGENTS.md"
if [ -n "$PROFILE" ] && [ -f "$PROFILE/ME.md" ] && [ ! -e "$HOME/brain/ME.md" ]; then
  added=$((added+1)); [ "$DRY" = 1 ] || { mkdir -p "$HOME/brain"; cp "$PROFILE/ME.md" "$HOME/brain/ME.md"; }
fi
for kind in rules agents commands; do
  for f in "$HERE/claude/$kind"/*; do put "$f" "$DST/$kind/$(basename "$f")"; done
done
for d in "$HERE"/claude/skills/*/; do put "${d%/}" "$DST/skills/$(basename "$d")"; done
put "$PAGES/claude/CLAUDE.md" "$DST/CLAUDE.md"
# ~/brain is yours: only missing files get added, even with --update.
for f in "$HERE"/brain/*; do [ -e "$HOME/brain/$(basename "$f")" ] || { added=$((added+1)); [ "$DRY" = 1 ] || { mkdir -p "$HOME/brain"; cp "$f" "$HOME/brain/"; }; }; done
hooks="Safety hooks are off: jq is missing. Check the wifi and run this again."
if command -v jq >/dev/null 2>&1; then
  for f in "$HERE"/claude/hooks/*.sh "$HERE"/claude/hooks/*.py; do put "$f" "$DST/hooks/$(basename "$f")"; done
  put "$HERE/claude/hooks/tests" "$DST/hooks/tests"
  put "$HERE/claude/hooks/settings.example.json" "$DST/hooks/settings.example.json"
  if [ "$DRY" = 0 ]; then
    chmod +x "$DST"/hooks/*.sh 2>/dev/null
    echo "$HERE" > "$DST/kit-repo"
    mkdir -p "$DST/backups"
    [ -f "$DST/settings.json" ] || echo '{}' > "$DST/settings.json"
    "$PY" "$HERE/lib/merge_settings.py" "$DST/settings.json" "$HERE/claude/hooks/settings.example.json" "$DST/backups/settings-$STAMP" >/dev/null || echo "Couldn't merge the safety settings. Everything else is in."
  fi
  hooks="Safety hooks are on."
fi

if [ "$CODEX" = 1 ]; then
  CX="${CODEX_HOME:-$HOME/.codex}"
  for d in "$HERE"/claude/skills/*/; do put "${d%/}" "$HOME/.agents/skills/$(basename "$d")"; done
  put "$PAGES/codex/AGENTS.md" "$CX/AGENTS.md"
  # The same hooks Claude runs, run by Codex through one bridge (lib/codex_bridge.py).
  put "$HERE/lib/codex_bridge.py" "$DST/hooks/codex_bridge.py"
  if [ "$DRY" = 0 ] && [ -f "$DST/hooks/codex_bridge.py" ] && ! is_off codex_bridge.py; then
    CODEX_HOME="$CX" CLAUDE_HOME="$DST" "$PY" "$DST/hooks/codex_bridge.py" install >/dev/null || codex_note=" Codex hooks didn't register."
  fi
  # ChatGPT.app ships the Codex command line inside it. A shim finds it on every run, so app
  # updates never leave a stale copy, and `codex` works in any terminal Claude or Codex opens.
  if [ "$DRY" = 0 ] && ! command -v codex >/dev/null 2>&1; then
    mkdir -p "$BIN"
    cat > "$BIN/codex" <<'SH'
#!/bin/bash
# kit shim: the Codex CLI bundled in ChatGPT.app
for c in /Applications/ChatGPT.app/Contents/Resources/codex-cli/bin/codex "$HOME/Applications/ChatGPT.app/Contents/Resources/codex-cli/bin/codex"; do
  [ -x "$c" ] && exec "$c" "$@"
done
echo "codex: the ChatGPT app isn't installed. Get it at chatgpt.com/download" >&2; exit 127
SH
    chmod +x "$BIN/codex"
  fi
  codex_note="${codex_note:- Codex has the skills, instructions and safety hooks, once you trust them in /hooks.}"
fi

# The kit lives inside Hall, so Hall is the folder above it. Its launchers hard-code the folder they were installed from, so
# rerun its install when the version changed or a launcher points anywhere else, like a copy
# unzipped earlier. It rewrites only its launchers and guide, never ~/.hall, ~/coursework or ~/Movies/Hall.
hall_note=""
HALL_DIR="$(cd "$HERE/.." && pwd)"
if [ -f "$HALL_DIR/install.sh" ] && [ -f "$HALL_DIR/bin/hall" ] && ! is_off hall; then
  hall_state="${HALL_HOME:-$HOME/.hall}/kit-installed"
  hall_want="$(cat "$HALL_DIR/SOURCE" 2>/dev/null || git -C "$HALL_DIR" rev-parse HEAD 2>/dev/null) $HALL_DIR"
  hall_current=1
  [ "$(cat "$hall_state" 2>/dev/null)" = "$hall_want" ] || hall_current=0
  for c in usc brightspace coursework hall; do grep -qF "$HALL_DIR/bin/" "$BIN/$c" 2>/dev/null || hall_current=0; done
  if [ "$hall_current" = 0 ]; then
    if [ "$DRY" = 1 ]; then echo "would install Hall"
    elif hall_out="$(HALL_BIN="$BIN" bash "$HALL_DIR/install.sh" 2>&1)"; then
      echo "$hall_want" > "$hall_state"; hall_note=" Hall is set up."
    else hall_note=" Hall isn't set up, everything else is. $hall_out"; fi
  fi
fi

echo "Added $added things. $hooks${codex_note:-}${hall_note}"
[ -n "$skipped" ] && echo "Already there, left alone:$skipped"
if [ "$OFFLINE" = 0 ] && ! gh auth status >/dev/null 2>&1; then
  echo "GitHub isn't signed in yet. Claude: run ~/.local/bin/gh auth login --web -h github.com -p https in the background, give them the code it prints and open the link, then run ~/.local/bin/gh auth setup-git once it finishes."
fi
echo "Then start a new session so all this loads."
