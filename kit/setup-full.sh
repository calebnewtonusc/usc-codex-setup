#!/bin/bash
# The full setup, on top of install.sh: Homebrew's tools, the Claude command line,
# and the plugins and connectors that need no account. Safe to run again.
#   bash setup-full.sh            set it up
#   bash setup-full.sh --dry-run  show what it would do
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
DRY=0; [ "${1:-}" = "--dry-run" ] && DRY=1
run() { if [ "$DRY" = 1 ]; then echo "would run: $*"; else "$@"; fi; }
# KIT_BREW_PATH lets a test hide this Mac's own Homebrew.
export PATH="$HOME/.local/bin:${KIT_BREW_PATH-/opt/homebrew/bin:/usr/local/bin}:$PATH"
if ! command -v brew >/dev/null 2>&1; then
  # Claude runs this, so there's no Terminal for sudo. A Mac password box asks instead
  # (lib/askpass.sh), and Homebrew installs with no other questions.
  if [ "$DRY" = 1 ]; then echo "would install Homebrew, asking for the Mac password in a Mac dialog"
  else
    echo "Installing Homebrew. A box will ask for your Mac password, the one you log in with."
    if ! SUDO_ASKPASS="$HERE/lib/askpass.sh" NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"; then
      echo "BLOCKED: Homebrew didn't install. If you hit Cancel or this Mac account isn't an admin, open Terminal and paste:"
      echo '/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"'
      echo "Your password won't show as you type, that's normal. When it's done, run this again."
      exit 3
    fi
    for b in /opt/homebrew/bin/brew /usr/local/bin/brew; do [ -x "$b" ] && eval "$("$b" shellenv)" && break; done
  fi
fi
if [ "$DRY" = 0 ] && ! grep -qs 'brew shellenv' "$HOME/.zprofile"; then
  printf '\neval "$(%s shellenv)"\n' "$(command -v brew)" >> "$HOME/.zprofile"
fi
echo "Installing the tools. This is the slow part, so keep working while it runs."
run brew bundle --no-upgrade --file="$HERE/Brewfile" || echo "Some tools didn't install. Run this again, it picks up where it left off."
if ! command -v claude >/dev/null 2>&1; then
  if [ "$DRY" = 1 ]; then echo "would install the claude command line"; else curl -fsSL https://claude.ai/install.sh | bash; fi
fi
MP="$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
# Codex gets the same connectors, from the CLI the kit's shim finds inside ChatGPT.app.
if command -v codex >/dev/null 2>&1; then
  cadd() { n="$1"; shift; c="$(command -v "$1" || echo "$1")"; shift; codex mcp list 2>/dev/null | grep -q "^$n\b" || run codex mcp add "$n" --env "PATH=$MP" -- "$c" "$@" || echo "Codex connector $n didn't add."; }
  cadd fetch uvx mcp-server-fetch==2026.11.4
  cadd time uvx mcp-server-time==2026.11.4
  cadd chrome-devtools npx -y chrome-devtools-mcp@1.12.0 --headless
  cadd chart npx -y @antv/mcp-server-chart@0.9.10
fi
if ! command -v claude >/dev/null 2>&1 && [ "$DRY" = 0 ]; then
  echo "Couldn't install the claude command line, so plugins are skipped. Everything else is in."; exit 1
fi
run claude plugin marketplace add anthropics/claude-plugins-official
for p in playwright@claude-plugins-official frontend-design@claude-plugins-official context7@claude-plugins-official railway@claude-plugins-official hookify@claude-plugins-official claude-md-management@claude-plugins-official session-report@claude-plugins-official; do
  run claude plugin install "$p" || echo "Plugin $p didn't install."
done
MP="$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
add() { n="$1"; shift; c="$(command -v "$1" || echo "$1")"; shift; run claude mcp add -s user "$n" -e "PATH=$MP" -- "$c" "$@" || echo "Connector $n didn't add."; }
add fetch uvx mcp-server-fetch==2026.11.4
add time uvx mcp-server-time==2026.11.4
add chrome-devtools npx -y chrome-devtools-mcp@1.12.0 --headless
add chart npx -y @antv/mcp-server-chart@0.9.10
echo "Done. Start a new session so it all loads."
