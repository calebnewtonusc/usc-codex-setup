# Sourced by test-hooks.sh. method-guard and archive-learn add a note and never block.
for h in method-guard.sh archive-learn.sh; do
  expect "$h" allow "never blocks" '{"prompt":"we should cut the second act and lead with the trailer"}'
  expect_out "$h" quiet "slash command" 'Sam' '{"prompt":"/review the second act"}'
  expect_out "$h" quiet "machine line" 'Sam' '{"prompt":"Stop hook feedback: something broke"}'
  expect_out "$h" quiet "notification" 'Sam' '{"prompt":"<task-notification>x</task-notification>"}'
  expect_out "$h" quiet "not a string" 'Sam' '{"prompt":12}'
done
expect_out method-guard.sh says "names the take and the falsifier" 'hypothesis.*prove this the wrong approach' '{"prompt":"we should cut the second act and lead with the trailer"}'
expect_out method-guard.sh says "keeps his creative calls his" 'creative calls stay theirs' '{"prompt":"we should cut the second act and lead with the trailer"}'
expect_out method-guard.sh quiet "short reply" 'hypothesis' '{"prompt":"ok go"}'
expect_out method-guard.sh quiet "no scars lookup in the note" 'scars' '{"prompt":"we should cut the second act and lead with the trailer"}'
expect_out archive-learn.sh says "asks to save on the way out" 'brain lesson' '{"prompt":"peace, closing this one"}'

# bin/method hands over what the note tells Claude to read. The folder is named here
# because these tests run with a scratch home, in the repo and on the installed copy.
export METHODS_DIR="$(cd ../skills/methods && pwd)"
for m in debug experiment research creative decision build; do
  method "$m" | grep -q "Falsifier" && echo "PASS  method  $m" || { echo "FAIL  method  $m has no falsifier"; FAILS=$((FAILS + 1)); }
done
method | grep -q "wrong approach" && echo "PASS  method  lists the processes" || { echo "FAIL  method  list"; FAILS=$((FAILS + 1)); }
method nope >/dev/null 2>&1; [ "$?" = 1 ] && echo "PASS  method  unknown name exits 1" || { echo "FAIL  method  unknown name"; FAILS=$((FAILS + 1)); }
method ../../CLAUDE >/dev/null 2>&1; [ "$?" = 1 ] && echo "PASS  method  can't read out of its folder" || { echo "FAIL  method  path escape"; FAILS=$((FAILS + 1)); }
