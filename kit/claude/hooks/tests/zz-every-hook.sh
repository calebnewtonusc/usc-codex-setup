# Runs last. A broken hook can stop every reply on Sam's Mac, so every hook gets
# junk and has to answer quietly, in time.
run_capped() { perl -e 'alarm 20; exec @ARGV' bash "$@"; }
for h in *.sh; do
  [ "$h" = test-hooks.sh ] && continue
  for junk in '' 'not json {[' '[]' 'null' '{"prompt":123,"tool_input":"x","transcript_path":5,"last_assistant_message":[1]}'; do
    out="$(printf '%s' "$junk" | run_capped "./$h" 2>"$TMP/junk-err")"; code=$?
    if [ "$code" = 0 ] && ! printf '%s' "$out" | grep -q '"decision": *"block"'; then :; else
      echo "FAIL  $h  junk input ($junk) exit $code: $(head -1 "$TMP/junk-err")"; FAILS=$((FAILS + 1))
    fi
  done
done
echo "PASS  every hook survives junk input (or FAIL lines above)"

# While a batch is being built its wiring can sit in wiring/*.json until it's merged.
shopt -s nullglob; WIRE=(settings.example.json wiring/*.json); shopt -u nullglob
# Wiring: everything in settings exists, and every hook is wired or says why it isn't.
for h in $(jq -r '[.. | .command? // empty] | .[]' "${WIRE[@]}" | sed 's|.*/||; s/ .*//' | sort -u); do
  [ -f "$h" ] || { echo "FAIL  settings names a missing hook: $h"; FAILS=$((FAILS + 1)); }
done
for h in *.sh; do
  [ "$h" = test-hooks.sh ] && continue
  grep -q "/$h" "${WIRE[@]}" || grep -q '^# not wired:' "$h" || { echo "FAIL  $h is not in settings.example.json"; FAILS=$((FAILS + 1)); }
done
echo "PASS  settings and hooks match (or FAIL lines above)"

# Every Stop hook lets the retry through, or two hooks could loop on a reply forever.
turn "$TMP/zz.jsonl" "fix every page" "$EDIT"
ACTIVE="$(jq -n --arg t "$TMP/zz.jsonl" --arg c "$TMP" '{stop_hook_active:true,last_assistant_message:"All done, it works now, fixed it. I read everything. Next you should run it.",transcript_path:$t,cwd:$c}')"
for h in $(jq -r '.hooks.Stop[]?.hooks[].command' "${WIRE[@]}" | sed 's|.*/||'); do
  expect "$h" allow "retry goes through" "$ACTIVE"
done
