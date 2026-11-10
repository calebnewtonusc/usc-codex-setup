#!/bin/bash
# SUDO_ASKPASS for installs Claude runs with no Terminal: macOS shows its own password box,
# and the answer goes straight to sudo on stdout. Nothing is written to a file or a log.
# Homebrew's installer uses sudo -A when SUDO_ASKPASS is set (install.sh, read 2026-11-10).
exec "${ASKPASS_OSASCRIPT:-/usr/bin/osascript}" \
  -e 'display dialog "Homebrew is installing the tools Claude uses. Type your Mac password (the one you log in with)." default answer "" with hidden answer with title "Mac password" with icon caution buttons {"Cancel", "OK"} default button "OK"' \
  -e 'text returned of result' 2>/dev/null
