#!/bin/bash
# hall doctor on a bare Mac: it says where setup stands, gives one next step, and ends
# with the line to text back. On 2026-11-06 the first outside student's setup ran over texts, their Mac's
# state was a guess, gh auth login hung with no terminal, and three check-ins after
# Caleb left went unanswered. No network: xcode-select and gh are fakes.
set -u
ROOT="${1:-$(cd "$(dirname "$0")/.." && pwd)}"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
fail=0; ok() { echo "  ok   $1"; }; no() { echo "  FAIL $1"; fail=1; }
export HOME="$T/home"; mkdir -p "$HOME" "$T/fake"
doctor() { PATH="$T/fake:/usr/bin:/bin:/usr/sbin:/sbin" /usr/bin/python3 "$ROOT/bin/hall" doctor 2>&1; }

# A bare Mac: no command line tools, no gh.
printf '#!/bin/sh\nexit 2\n' > "$T/fake/xcode-select"; chmod +x "$T/fake/xcode-select"
out="$(doctor)"; rc=$?
[ "$rc" = 1 ] && ok "a bare Mac fails" || no "bare Mac exit $rc"
printf '%s' "$out" | grep -q '^Next: Run `xcode-select --install`' && ok "the first step on a bare Mac is Apple's tools" || no "next step: $(printf '%s' "$out" | grep '^Next')"
printf '%s' "$out" | grep -q 'Text this to whoever set you up: "Hall doctor: [0-9]* of [0-9]* pass, failing: ' && ok "it ends with a line to text back" || no "no text-back line: $(printf '%s' "$out" | tail -2)"
[ "$(printf '%s' "$out" | grep -c '^Next:')" = 1 ] && ok "one next step, not a list" || no "next steps: $(printf '%s' "$out" | grep -c '^Next:')"

# Tools in, gh here but signed out: the next step names Terminal, since gh hangs without one.
printf '#!/bin/sh\necho /Library/Developer/CommandLineTools\n' > "$T/fake/xcode-select"
printf '#!/bin/sh\n[ "$1 $2" = "auth status" ] && exit 1\nexit 0\n' > "$T/fake/gh"; chmod +x "$T/fake/gh"
out="$(doctor)"
printf '%s' "$out" | grep -q "^Next: Open the Terminal app and paste .*auth login --web" && ok "signed out of GitHub sends them to Terminal" || no "next step: $(printf '%s' "$out" | grep '^Next')"

# A gh that hangs can't hang the doctor.
printf '#!/bin/sh\nsleep 60\n' > "$T/fake/gh"
start=$(date +%s); out="$(doctor)"; took=$(( $(date +%s) - start ))
[ "$took" -lt 40 ] && printf '%s' "$out" | grep -q "isn't signed in to GitHub" && ok "a hung gh times out and reads as signed out (${took}s)" || no "hung gh took ${took}s"

# Signed in, git knows who they are: setup passes.
printf '#!/bin/sh\nexit 0\n' > "$T/fake/gh"
printf '[user]\n\tname = student\n\temail = student@users.noreply.github.com\n' > "$HOME/.gitconfig"
out="$(doctor)"
[ "$(printf '%s' "$out" | sed -n '/^Setup/,/^$/p' | grep -c '^FAIL')" = 0 ] && ok "a set-up Mac passes every setup check" || no "setup: $(printf '%s' "$out" | sed -n '/^Setup/,/^$/p')"
printf '%s' "$out" | grep -q "git knows who you are (student)" && ok "it reads git's name" || no "git name not read"

exit "$fail"
