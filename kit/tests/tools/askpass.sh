#!/bin/bash
# lib/askpass.sh hands sudo exactly what the Mac password box returned, and nothing on a Cancel.
# A fake osascript stands in, so no real dialog opens while testing.
HERE="$(cd "$(dirname "$0")/../.." && pwd)"; T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
printf '#!/bin/sh\necho "s3cret pass"\n' > "$T/ok"; printf '#!/bin/sh\nexit 1\n' > "$T/cancel"; chmod +x "$T/ok" "$T/cancel"
[ "$(ASKPASS_OSASCRIPT="$T/ok" bash "$HERE/lib/askpass.sh")" = "s3cret pass" ] || { echo "askpass didn't pass the answer through"; exit 1; }
ASKPASS_OSASCRIPT="$T/cancel" bash "$HERE/lib/askpass.sh" >/dev/null && { echo "a Cancel still succeeded"; exit 1; }
# setup-full with no brew on PATH plans the dialog install instead of stopping for Terminal.
out="$(env -i HOME="$T" PATH=/usr/bin:/bin KIT_BREW_PATH= bash "$HERE/setup-full.sh" --dry-run 2>&1)"
case "$out" in *"would install Homebrew, asking for the Mac password"*) ;; *) echo "dry run: $out" | head -3; exit 1 ;; esac
exit 0
