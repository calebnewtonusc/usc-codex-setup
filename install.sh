#!/bin/bash
# Install Hall from this checkout: six commands on PATH, state in ~/.hall, a
# student's files in ~/coursework, and Hall's guide in ~/.claude/skills/hall.
# hall writes what it makes to ~/Movies/Hall. Nothing else is touched.
#
#   bash install.sh            install for this Mac's user
#   HALL_BIN=dir bash install.sh   put the commands somewhere else
set -uo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
BIN="${HALL_BIN:-$HOME/.local/bin}"
STATE="${HALL_HOME:-$HOME/.hall}"

# On a Mac that never installed Apple's command line tools, /usr/bin/python3
# is a stub that opens Apple's install dialog and exits. Open it, then stop:
# the student clicks Install, waits, and runs this again.
if ! /usr/bin/python3 -c 'import sqlite3' >/dev/null 2>&1; then
  xcode-select --install >/dev/null 2>&1
  echo "BLOCKED: macOS needs Apple's command line tools first. Click Install in the window that opened, wait for it, then run this again."
  exit 3
fi

mkdir -p "$BIN" "$STATE"
# Each command is a small launcher, so the shared tools in bin/ stay
# byte-identical to Chewbacca's and only their state paths change here.
launch() {  # name, file in bin/, interpreter
  local f="$BIN/$1"
  # A person's copy can leave a command out (tools/export-person), so only launch what's here.
  [ -f "$ROOT/bin/$2" ] || return 0
  [ -e "$f" ] && ! grep -q 'hall launcher' "$f" 2>/dev/null && { echo "BLOCKED: $f already exists and isn't ours; move it and run this again"; exit 3; }
  cat > "$f" <<SH
#!/bin/bash
# hall launcher for $2
export BRIGHTSPACE_STATE="\${BRIGHTSPACE_STATE:-$STATE/brightspace}"
export CHEWBACCA_USC_CONFIG="\${CHEWBACCA_USC_CONFIG:-$STATE/usc.json}"
export CHEWBACCA_USC_SIGNIN_STAMP="\${CHEWBACCA_USC_SIGNIN_STAMP:-$STATE/usc-signin-opened}"
export CHEWBACCA_ROOT="$ROOT"
export CHEWBACCA_USC_PROG="\${CHEWBACCA_USC_PROG:-usc}"
export HALL_HOME="\${HALL_HOME:-$STATE}"
exec $3 "$ROOT/bin/$2" "\$@"
SH
  chmod +x "$f"
}
launch usc usc /usr/bin/python3
launch brightspace brightspace /usr/bin/python3
# coursework-python, not the Node bin/coursework: a fresh Mac has no Node.
# tests/coursework_parity.sh keeps the two saying the same thing.
launch coursework coursework-python /usr/bin/python3
launch hall hall /usr/bin/python3
# The call happening now, on this Mac only. Recording asks for Microphone and
# Screen & System Audio itself, and meeting-live only reads what it wrote.
launch meeting-live meeting-live /usr/bin/python3
launch room-capture room-capture /usr/bin/python3

# So Claude knows what Hall can do without being told. One folder of its own,
# marked as ours: anything else named hall is someone's, and stays untouched.
SKILL="$HOME/.claude/skills/hall"
if [ -e "$SKILL" ] && [ ! -e "$SKILL/.from-hall" ]; then
  echo "Left $SKILL alone: it isn't ours. Claude can still read Hall's guide with: hall guide"
else
  mkdir -p "$SKILL" && cp "$ROOT/library/skills/hall/SKILL.md" "$SKILL/SKILL.md" && : > "$SKILL/.from-hall"
fi

case ":$PATH:" in *":$BIN:"*) ;; *)
  # zsh has been the Mac default since Catalina, but a Mac set up before it
  # keeps bash, which never reads ~/.zshrc: there `usc` would stay "command
  # not found" in every new window.
  case "${SHELL:-}" in */bash) rc="$HOME/.bash_profile" ;; *) rc="$HOME/.zshrc" ;; esac
  grep -qF "$BIN" "$rc" 2>/dev/null || printf '\n# Hall\nexport PATH="%s:$PATH"\n' "$BIN" >> "$rc"
  echo "Added $BIN to PATH in $rc. Open a new terminal window for it to take." ;;
esac
echo "Installed. Next: usc lockin"
