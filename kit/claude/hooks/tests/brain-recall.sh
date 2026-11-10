# Sourced by test-hooks.sh. Covers bin/brain and the brain-recall hook.
FIX="$(pwd)/tests/fixtures"
rm -rf "$HOME/brain"; mkdir -p "$HOME/brain"; cp -R "$FIX/brain/." "$HOME/brain/"
prompt_payload() { jq -n --arg p "$1" '{prompt: $p}'; }

# The bar in bin/brain was measured on this set, so a change that breaks it should show.
scored="$(BRAIN_FIX="$FIX" python3 -I - "$(command -v brain)" <<'PY'
import importlib.machinery, importlib.util, json, os, sys
sys.dont_write_bytecode = True  # a __pycache__ next to bin/brain would get installed onto his PATH
loader =importlib.machinery.SourceFileLoader("brain_tool", sys.argv[1])
spec = importlib.util.spec_from_loader("brain_tool", loader)
b = importlib.util.module_from_spec(spec); loader.exec_module(b)
fix = os.environ["BRAIN_FIX"]
q = json.load(open(fix + "/brain-questions.json"))
found = sum(1 for t, want in q["answerable"] if any(want in h["path"] for h in b.search(t, root=fix + "/brain")))
wrong = sum(1 for t in q["no_answer"] if b.search(t, root=fix + "/brain"))
print(found, wrong)
PY
)"
case "$scored" in
  "17 0") echo "PASS  brain  finds 17 of 20, wrong on 0 of 18, as measured" ;;
  *) echo "FAIL  brain  fixture scored '$scored', wanted '17 0': re-measure MIN_SCORE"; FAILS=$((FAILS + 1)) ;;
esac

expect_out brain-recall.sh says "real match comes back" 'lut-log' "$(prompt_payload 'the log footage looks orange when I apply the LUT in resolve')"
expect_out brain-recall.sh says "shows the rule, not only the path" 'Rule: Apply the LUT' "$(prompt_payload 'the log footage looks orange when I apply the LUT in resolve')"
expect_out brain-recall.sh quiet "nothing matches" 'brain' "$(prompt_payload 'write me a logline for a heist comedy set in a bakery')"
expect_out brain-recall.sh quiet "near miss shares two topic words" 'brain' "$(prompt_payload 'what film should I watch on my phone tonight')"
expect_out brain-recall.sh quiet "short prompt" 'brain' "$(prompt_payload 'lut orange')"
expect_out brain-recall.sh quiet "slash command" 'brain' "$(prompt_payload '/review the log footage looks orange when I apply the LUT in resolve')"
expect_out brain-recall.sh quiet "machine notification" 'brain' "$(prompt_payload '<task-notification> the log footage looks orange when I apply the LUT')"
expect_out brain-recall.sh quiet "dash-led prompt can't become a flag" 'error|usage' "$(prompt_payload '--k 99 the log footage looks orange when I apply the LUT')"
# An unfilled template isn't a note: "Deadlines and dates" has nothing under it.
expect_out brain-recall.sh quiet "empty template heading" 'NOW.md' "$(prompt_payload 'deadlines and dates')"
start="$(perl -MTime::HiRes=time -e 'print time')"
prompt_payload 'the log footage looks orange when I apply the LUT in resolve' | bash ./brain-recall.sh >/dev/null
took="$(perl -MTime::HiRes=time -e "print time - $start")"
perl -e "exit($took < 2 ? 0 : 1)" && echo "PASS  brain-recall.sh  finishes under 2s" || { echo "FAIL  brain-recall.sh  took ${took}s"; FAILS=$((FAILS + 1)); }

# brain lesson writes where recall reads, and it comes back.
out="$(brain lesson "The vimeo upload failed because the file name had a slash" --rule "Rename exports with plain letters before uploading to vimeo")"; code=$?
[ "$code" = 0 ] && ls "$HOME"/brain/lessons/*-vimeo-upload-failed*.md >/dev/null 2>&1 \
  && echo "PASS  brain lesson  writes lessons/YYYY-MM-DD-slug.md" || { echo "FAIL  brain lesson  no file ($out)"; FAILS=$((FAILS + 1)); }
grep -qh "Rule: Rename exports" "$HOME"/brain/lessons/*vimeo* && echo "PASS  brain lesson  the rule landed in the file" || { echo "FAIL  brain lesson  rule missing"; FAILS=$((FAILS + 1)); }
expect_out brain-recall.sh says "a new lesson comes back on a later prompt" 'vimeo' "$(prompt_payload 'my vimeo upload failed again, is it the file name?')"
out="$(brain lesson "The vimeo upload failed because the file name had a slash" --rule "Rename exports with plain letters before uploading to vimeo")"
printf '%s' "$out" | grep -q "older lesson" && echo "PASS  brain lesson  says when an older lesson covers it" || { echo "FAIL  brain lesson  missed its twin"; FAILS=$((FAILS + 1)); }
[ "$(ls "$HOME"/brain/lessons/*vimeo* | wc -l | tr -d ' ')" = 2 ] && echo "PASS  brain lesson  same day, same words: a second file, nothing overwritten" || { echo "FAIL  brain lesson  overwrote a lesson"; FAILS=$((FAILS + 1)); }
brain lesson "only what" >/dev/null 2>&1; [ "$?" = 2 ] && echo "PASS  brain lesson  refuses without --rule" || { echo "FAIL  brain lesson  took no rule"; FAILS=$((FAILS + 1)); }
brain lesson "  " --rule " " >/dev/null 2>&1; [ "$?" = 2 ] && echo "PASS  brain lesson  refuses blanks" || { echo "FAIL  brain lesson  took blanks"; FAILS=$((FAILS + 1)); }
brain ask "" >/dev/null 2>&1; [ "$?" = 2 ] && echo "PASS  brain ask  refuses an empty question" || { echo "FAIL  brain ask  took empty"; FAILS=$((FAILS + 1)); }
brain ask "zzzz qqqq" >/dev/null 2>&1; [ "$?" = 1 ] && echo "PASS  brain ask  exit 1 on no match" || { echo "FAIL  brain ask  no-match exit"; FAILS=$((FAILS + 1)); }
brain list | head -1 | grep -q "Rename exports" && echo "PASS  brain list  newest first" || { echo "FAIL  brain list"; FAILS=$((FAILS + 1)); }
BRAIN_DIR="$TMP/no-such-brain" brain ask "the log footage looks orange" >/dev/null 2>&1; [ "$?" = 1 ] && echo "PASS  brain ask  no brain folder is not a crash" || { echo "FAIL  brain ask  crashed on no folder"; FAILS=$((FAILS + 1)); }
BRAIN_DIR="$TMP/no-such-brain" brain list | grep -q "No lessons" && echo "PASS  brain list  no brain folder is not a crash" || { echo "FAIL  brain list  crashed on no folder"; FAILS=$((FAILS + 1)); }
# A note that links outside the brain, and bad bytes, don't get read or break a search.
ln -s /etc/passwd "$HOME/brain/passwd.md"; printf '\xff\xfe log footage orange \xff' >"$HOME/brain/bytes.md"
out="$(brain ask "root wheel daemon nobody account")"; [ "$?" = 1 ] && echo "PASS  brain ask  doesn't follow a symlink out" || { echo "FAIL  brain ask  read through a symlink: $out"; FAILS=$((FAILS + 1)); }
brain ask "log footage orange" >/dev/null && echo "PASS  brain ask  survives bad bytes in a note" || { echo "FAIL  brain ask  bad bytes"; FAILS=$((FAILS + 1)); }
# bin/brain and the hook run on the Python 3.9 macOS ships.
if [ -x /usr/bin/python3 ]; then
  /usr/bin/python3 -I "$(command -v brain)" ask "log footage orange" >/dev/null && echo "PASS  brain  runs on /usr/bin/python3" || { echo "FAIL  brain  on /usr/bin/python3"; FAILS=$((FAILS + 1)); }
fi
rm -rf "$HOME/brain"
expect_out brain-recall.sh quiet "no brain yet" 'brain' "$(prompt_payload 'the log footage looks orange when I apply the LUT in resolve')"
out="$(prompt_payload 'the log footage looks orange when I apply the LUT' | PATH="/usr/bin:/bin" HOME="$TMP/empty-home" bash ./brain-recall.sh 2>&1)"; [ -z "$out" ] && echo "PASS  brain-recall.sh  quiet when brain isn't installed" || { echo "FAIL  brain-recall.sh  noise with no brain tool: $out"; FAILS=$((FAILS + 1)); }
# On a slow machine recall gives up quietly and the prompt goes through.
out="$(prompt_payload 'the log footage looks orange when I apply the LUT' | BRAIN_RECALL_TIMEOUT=0.001 bash ./brain-recall.sh 2>&1)"; [ -z "$out" ] && echo "PASS  brain-recall.sh  quiet when recall runs past its cap" || { echo "FAIL  brain-recall.sh  noise past the cap: $out"; FAILS=$((FAILS + 1)); }
