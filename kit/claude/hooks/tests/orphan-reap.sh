# Sourced by test-hooks.sh.
orp() { printf '{}' | KIT_PS_OUTPUT="$1" bash ./orphan-reap.sh 2>&1; }
o_check() { if printf '%s' "$2" | grep -qE "$3"; then echo "PASS  orphan-reap.sh  $1"; else echo "FAIL  orphan-reap.sh  $1: $2"; FAILS=$((FAILS + 1)); fi; }
o_check "an old ffmpeg with no parent" "$(orp '  501     1    02:10:00 /opt/homebrew/bin/ffmpeg')" 'ffmpeg \(pid 501'
o_check "says not to stop it" "$(orp '  501     1  1-02:10:00 ffmpeg')" "Don't stop them"
o_check "a young one is quiet" "[$(orp '  501     1       05:00 ffmpeg')]" '^\[\]$'
o_check "one with a parent is quiet" "[$(orp '  501   900    02:10:00 ffmpeg')]" '^\[\]$'
o_check "Blender from the Dock is quiet" "[$(orp '  501     1    02:10:00 blender')]" '^\[\]$'
o_check "this hook kills nothing" "$(grep -cE '\b(kill|pkill|killall)\b' orphan-reap.sh)" '^0$'
