#!/bin/bash
# A Bible verse every 15 minutes, ESV, quiet from 2am to 8am.
#   bash install-verses.sh        turn them on
#   bash install-verses.sh --off  turn them off
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
PLIST="$HOME/Library/LaunchAgents/com.hallkit.verses.plist"
[ -x "$HOME/.local/bin/hud-verse" ] || { mkdir -p "$HOME/.local/bin"; cp "$HERE/bin/hud-verse" "$HOME/.local/bin/hud-verse"; chmod +x "$HOME/.local/bin/hud-verse"; }
launchctl bootout "gui/$(id -u)" "$PLIST" 2>/dev/null
if [ "${1:-}" = "--off" ]; then rm -f "$PLIST"; echo "Verses are off."; exit 0; fi
mkdir -p "$HOME/Library/LaunchAgents"
cat > "$PLIST" <<P
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>Label</key><string>com.hallkit.verses</string>
<key>ProgramArguments</key><array><string>/usr/bin/python3</string><string>$HOME/.local/bin/hud-verse</string></array>
<key>StartInterval</key><integer>900</integer>
<key>RunAtLoad</key><true/>
<key>EnvironmentVariables</key><dict><key>PATH</key><string>$HOME/.local/bin:/usr/bin:/bin</string></dict>
</dict></plist>
P
launchctl bootstrap "gui/$(id -u)" "$PLIST" && echo "Verses are on, every 15 minutes. Turn them off with: bash install-verses.sh --off"
