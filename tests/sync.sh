#!/bin/bash
# tools/sync against a made-up Chewbacca: a change on one side moves to the
# other, a change on both sides stops and writes nothing, and Chewbacca is
# read from origin/main, never from its working tree.
# No pipefail: `printf | grep -q` fails at random under it when grep quits before printf finishes.
set -u
ROOT="${1:-$(cd "$(dirname "$0")/.." && pwd)}"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
fail=0; ok() { echo "  ok   $1"; }; no() { echo "  FAIL $1"; fail=1; }
g() { git -C "$1" -c user.name=t -c user.email=t@t "${@:2}"; }

# A Chewbacca with an origin, and a Hall copy holding only the sync tool.
git init -q --bare -b main "$T/origin.git"
git init -q -b main "$T/chewbacca"; g "$T/chewbacca" remote add origin "$T/origin.git"
mkdir -p "$T/chewbacca/bin"; echo 'v1' > "$T/chewbacca/bin/tool"
g "$T/chewbacca" add bin/tool; g "$T/chewbacca" commit -qm one; g "$T/chewbacca" push -q origin main
mkdir -p "$T/usc/tools"; cp "$ROOT/tools/sync" "$T/usc/tools/sync"
export CHEWBACCA_DIR="$T/chewbacca"
S() { /usr/bin/python3 "$T/usc/tools/sync" "$@"; }

S add bin/tool > /dev/null && S pull > /dev/null
[ "$(cat "$T/usc/bin/tool")" = v1 ] && ok "add then pull brings a Chewbacca file in" || no "pull: $(ls -R "$T/usc")"
S > /dev/null && ok "status exits 0 when every file is in step" || no "status not clean after pull"

# Another tab's uncommitted edit in Chewbacca must never be pulled.
echo 'half-done' > "$T/chewbacca/bin/tool"
S pull > /dev/null; [ "$(cat "$T/usc/bin/tool")" = v1 ] && ok "an uncommitted Chewbacca edit stays out" || no "pulled the working tree"
g "$T/chewbacca" checkout -q -- bin/tool

echo v2 > "$T/chewbacca/bin/tool"; g "$T/chewbacca" commit -qam two; g "$T/chewbacca" push -q origin main
S > "$T/st"; grep -q "changed in Chewbacca *bin/tool" "$T/st" && ok "status names which side moved" || no "status: $(cat "$T/st")"
S pull > /dev/null; [ "$(cat "$T/usc/bin/tool")" = v2 ] && ok "pull brings a landed Chewbacca change" || no "v2 not pulled"

echo mine > "$T/usc/bin/tool"
S > "$T/st"; grep -q "changed here *bin/tool" "$T/st" && ok "a change here reads as ours to push" || no "status: $(cat "$T/st")"
echo v3 > "$T/chewbacca/bin/tool"; g "$T/chewbacca" commit -qam three; g "$T/chewbacca" push -q origin main
out="$(S pull)"; rc=$?
[ "$rc" = 3 ] && printf '%s' "$out" | grep -q "^BLOCKED: bin/tool changed in both" && [ "$(cat "$T/usc/bin/tool")" = mine ] \
  && ok "a change on both sides stops, says BLOCKED and overwrites nothing" || no "conflict: rc=$rc $out"
out="$(S push --dry-run)"; [ $? = 3 ] && ok "push refuses a conflict too" || no "push over a conflict: $out"
# A Chewbacca file edited here before it was shared: plain add warns and reads
# changed in both; --from-chewbacca takes Chewbacca's copy as the base.
mkdir -p "$T/chewbacca/lib"; echo 'orig' > "$T/chewbacca/lib/port"
g "$T/chewbacca" add lib/port; g "$T/chewbacca" commit -qm port; g "$T/chewbacca" push -q origin main
mkdir -p "$T/usc/lib"; echo 'scrubbed' > "$T/usc/lib/port"
out="$(S add lib/port)"; printf '%s' "$out" | grep -q "add it with --from-chewbacca" && ok "a differing add says how to set the base" || no "no warning: $out"
S > "$T/st"; grep -q "changed in both *lib/port" "$T/st" && ok "with no base it reads changed in both" || no "status: $(cat "$T/st")"
S add --from-chewbacca lib/port > /dev/null
S > "$T/st"; grep -q "changed here *lib/port" "$T/st" && ok "--from-chewbacca makes the edit ours to push" || no "status: $(cat "$T/st")"
[ "$(cat "$T/usc/lib/port")" = scrubbed ] && ok "--from-chewbacca leaves this copy as it is" || no "copy changed"
exit "$fail"
