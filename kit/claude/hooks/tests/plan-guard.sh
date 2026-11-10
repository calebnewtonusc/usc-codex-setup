# Sourced by test-hooks.sh. Covers plan-guard, plan-commit-guard, plan-review-receipt and bin/plan-check.
# Named here because these tests run with a scratch home, in the repo and on the installed copy.
export PLAN_CORE_DIR="$(pwd)"
P="$TMP/planrepo"; rm -rf "$P"; mkdir -p "$P/notes" "$P/src"
cat >"$P/PLAN.md" <<'EOF'
# A plan

<!-- PLAN-GATES
phase 1 Measure it
requires notes/measured.md
allows notes/ scripts/
phase 2 Build it
requires src/app.js
allows src/
-->
EOF
pg() { jq -n --arg f "$1" '{tool_name:"Write",tool_input:{file_path:$f,content:"x"}}'; }
expect plan-guard.sh block "build before the measuring phase is done" "$(pg "$P/src/app.js")"
expect plan-guard.sh allow "inside the active phase" "$(pg "$P/notes/measured.md")"
expect plan-guard.sh allow "the plan itself stays writable" "$(pg "$P/PLAN.md")"
expect plan-guard.sh block "a path that climbs out of an allowed folder" "$(pg "$P/notes/../src/app.js")"
expect plan-guard.sh block "a name that only starts like an allowed folder" "$(pg "$P/notes-old/x.md")"
expect plan-guard.sh allow "outside the project" "$(pg "$TMP/elsewhere/x.md")"
: >"$P/notes/measured.md"
expect plan-guard.sh allow "phase 1 done, phase 2 opens" "$(pg "$P/src/app.js")"
expect plan-guard.sh block "phase 2 doesn't open everything" "$(pg "$P/README.md")"
: >"$P/src/app.js"
expect plan-guard.sh allow "every phase done" "$(pg "$P/README.md")"
N="$TMP/noblock"; mkdir -p "$N/src"; echo "# just a plan" >"$N/PLAN.md"
expect plan-guard.sh allow "a PLAN.md with no gate block" "$(pg "$N/src/a.js")"
Q="$TMP/quoted"; mkdir -p "$Q/src"; printf 'Mentions PLAN-GATES <!-- PLAN-GATES inline only\n' >"$Q/PLAN.md"
expect plan-guard.sh allow "the words mid-line aren't a gate" "$(pg "$Q/src/a.js")"
U="$TMP/open"; mkdir -p "$U/src"; printf '<!-- PLAN-GATES\nphase 1 x\nrequires a.md\n' >"$U/PLAN.md"
expect plan-guard.sh allow "a block that never closes fails open" "$(pg "$U/src/a.js")"
expect plan-guard.sh allow "relative path with no cwd" '{"tool_name":"Write","tool_input":{"file_path":"src/a.js"}}'

# A plan that passes plan-check's structure. Far future dates so it never goes stale.
good_plan() {
cat <<EOF
# Thesis site: the plan

## Status

$1

## Outcome

Festival programmers can watch the thesis short from one link by spring.

## Capacity

Hours per week: 5
Deadline: none

## Not doing

- No blog, because nobody asked for one

## Evidence

- The old site took 9 seconds on a phone. Source: \`git log\`
- Vimeo allows private links. Source: https://vimeo.com/features
- Two programmers said they want one link. Source: from memory, unverified

## Reference class

- The last portfolio site took 12 days. Source: \`git log\`

## Riskiest assumptions

- Programmers will click a link instead of asking for a file
  - If false: the site doesn't matter
  - Test: send one link to 3 programmers
  - Status: untested

## Shapes

### Shape 1, chosen: one page with one film

Bets on: one link is what they want

### Shape 2: a full portfolio

Bets on: they browse
Rejected because: nobody browses

### Shape 3: only a Vimeo link

Bets on: no site needed
Rejected because: no context for the film

## Pre-mortem

- Nobody clicks
  - Catch: zero views after a week
- The film isn't locked
  - Catch: picture lock slips
- The page is slow
  - Catch: over 3 seconds on a phone
- The link breaks
  - Catch: a daily check fails
- He runs out of time
  - Catch: under 2 hours a week

## One-way doors

- Sending to the festival, he decides, as late as the deadline

## Phases

### Phase 1: one page

Goal: prove one link works
Owner: Sam
Due: 2099-01-31
Tests: assumption 1
Exit: 3 programmers opened the link
Stop if: none open it in a week
Decides: whether to build more
Work hours: 5, guessed
Calendar wait: 7 days waiting on replies
Confidence: low because nobody has been asked

### Phase 2: polish

Goal: make it fast
Owner: Sam
Due: 2099-02-28
Exit: loads in 2 seconds on a phone
Stop if: phase 1 stopped
Decides: nothing further
Work hours: 5, guessed
Calendar wait: none
Confidence: medium because it's small

## Adapting

Change without asking: small reorders
Ask first: anything past a one-way door
Replan when: a Stop if fires

## Review log

- 2099-01-01, independent reviewer: said the exit was vague, tightened it
EOF
}
D="$TMP/plan"; rm -rf "$D"; mkdir -p "$D"
good_plan DRAFT >"$D/PLAN.md"
pc() { plan-check "$@" 2>&1; }
pc "$D/PLAN.md" >/dev/null; [ "$?" = 0 ] && echo "PASS  plan-check  a complete draft passes" || { echo "FAIL  plan-check  draft: $(pc "$D/PLAN.md")"; FAILS=$((FAILS + 1)); }
pc "$D/PLAN.md" | grep -q "doesn't make it right" && echo "PASS  plan-check  a pass says what it doesn't prove" || { echo "FAIL  plan-check  pass claims too much"; FAILS=$((FAILS + 1)); }
pc "$D/PLAN.md" --now | grep -q "Exit: 3 programmers" && echo "PASS  plan-check  --now shows the active phase" || { echo "FAIL  plan-check  --now"; FAILS=$((FAILS + 1)); }
pc "$TMP/no-such-plan.md" >/dev/null; [ "$?" = 2 ] && echo "PASS  plan-check  a missing file exits 2" || { echo "FAIL  plan-check  missing file"; FAILS=$((FAILS + 1)); }
echo "- junk" >"$D/junk.md"; pc "$D/junk.md" >/dev/null; [ "$?" = 1 ] && echo "PASS  plan-check  junk fails" || { echo "FAIL  plan-check  junk passed"; FAILS=$((FAILS + 1)); }
sed 's/^Exit: 3 programmers opened the link/Exit: it works/' "$D/PLAN.md" >"$D/vague.md"
pc "$D/vague.md" | grep -q "nobody can fail" && echo "PASS  plan-check  refuses an exit nobody can fail" || { echo "FAIL  plan-check  vague exit"; FAILS=$((FAILS + 1)); }

COMMITTED_STATUS="COMMITTED
Active phase: 1
committed by Sam, 2099-01-02"
good_plan "$COMMITTED_STATUS" >"$D/committed.md"
expect_commit() {  # want, description, last message
  rm -f "$D/PLAN.commit.json"
  turn "$TMP/pc.jsonl" "$3"
  expect plan-commit-guard.sh "$1" "$2" "$(jq -n --rawfile c "$D/committed.md" --arg f "$D/PLAN.md" --arg t "$TMP/pc.jsonl" '{tool_name:"Write",tool_input:{file_path:$f,content:$c},transcript_path:$t}')"
}
expect_commit allow "he says it" "I commit to this plan"
[ -f "$D/PLAN.commit.json" ] && echo "PASS  plan-commit-guard.sh  wrote the receipt" || { echo "FAIL  plan-commit-guard.sh  no receipt"; FAILS=$((FAILS + 1)); }
for yes in "Yes, I commit to this plan." "ok we commit to the plan" "I commit" "commit to this"; do expect_commit allow "yes: $yes" "$yes"; done
for no in "looks good" "ship it" "commit this" "commit" "commit the changes" "commit to the repo" "yes, fix it" \
  "should I commit to this plan?" "before I commit to this plan, change phase 2" "I don't commit to this plan" \
  "I'm not committing to this plan" "git commit the plan"; do
  expect_commit block "not a commit: $no" "$no"
done
rm -f "$D/PLAN.commit.json"
expect plan-commit-guard.sh block "no transcript, no commit" "$(jq -n --rawfile c "$D/committed.md" --arg f "$D/PLAN.md" '{tool_name:"Write",tool_input:{file_path:$f,content:$c}}')"
turn "$TMP/pc.jsonl" "I commit to this plan"
expect plan-commit-guard.sh block "a subagent can't commit for him" "$(jq -n --rawfile c "$D/committed.md" --arg f "$D/PLAN.md" --arg t "$TMP/pc.jsonl" '{agent_id:"abc",tool_name:"Write",tool_input:{file_path:$f,content:$c},transcript_path:$t}')"
turn "$TMP/pc.jsonl" "looks good"
expect plan-commit-guard.sh allow "a draft write is fine" "$(jq -n --rawfile c "$D/PLAN.md" --arg f "$D/PLAN.md" --arg t "$TMP/pc.jsonl" '{tool_name:"Write",tool_input:{file_path:$f,content:$c},transcript_path:$t}')"
expect plan-commit-guard.sh allow "a doc that isn't a big plan" "$(jq -n --arg f "$D/notes.md" --arg t "$TMP/pc.jsonl" '{tool_name:"Write",tool_input:{file_path:$f,content:"COMMITTED\nsome notes"},transcript_path:$t}')"
EDIT_COMMIT="$(jq -n --arg f "$D/PLAN.md" --arg t "$TMP/pc.jsonl" --arg n "$COMMITTED_STATUS" '{tool_name:"Edit",tool_input:{file_path:$f,old_string:"DRAFT",new_string:$n},transcript_path:$t}')"
expect plan-commit-guard.sh block "an Edit that commits, on looks good" "$EDIT_COMMIT"
turn "$TMP/pc.jsonl" "I commit to this plan"; rm -f "$D/PLAN.commit.json"
expect plan-commit-guard.sh allow "an Edit that commits, when he said it" "$EDIT_COMMIT"
# plan-check believes the receipt only for what was agreed.
rm -f "$D/committed.commit.json" "$D/committed.review.json"
out="$(pc "$D/committed.md")"; printf '%s' "$out" | grep -q "no receipt" && printf '%s' "$out" | grep -q "no review receipt" \
  && echo "PASS  plan-check  an agent's COMMITTED with no receipts fails" || { echo "FAIL  plan-check  forged commit passed: $out"; FAILS=$((FAILS + 1)); }
expect_commit allow "receipt for the next check" "I commit to this plan"
cp "$D/PLAN.commit.json" "$D/committed.commit.json"
echo '{"reviews":[{"findings":"x"}]}' >"$D/committed.review.json"
pc "$D/committed.md" >/dev/null; [ "$?" = 0 ] && echo "PASS  plan-check  a real commit passes" || { echo "FAIL  plan-check  real commit: $(pc "$D/committed.md")"; FAILS=$((FAILS + 1)); }
sed -i.bak 's/^Festival programmers can watch.*/Sell one t-shirt./' "$D/committed.md"
pc "$D/committed.md" | grep -q "changed since the commit" && echo "PASS  plan-check  a rewritten outcome needs a new commit" || { echo "FAIL  plan-check  rewrite slipped through"; FAILS=$((FAILS + 1)); }

# plan-review-receipt.
LONGR="$(printf 'finding %.0s' $(seq 1 60))"
rr() { jq -n --arg p "$1" --arg r "$2" '{tool_name:"Agent",tool_input:{prompt:$p,description:"break it"},tool_response:$r}' | bash ./plan-review-receipt.sh; }
R="$D/PLAN.review.json"; rm -f "$R"
rr "How does $D/PLAN.md fail?" "too short"
[ ! -e "$R" ] && echo "PASS  plan-review-receipt.sh  a one-liner isn't a review" || { echo "FAIL  plan-review-receipt.sh  took a one-liner"; FAILS=$((FAILS + 1)); }
rr "How does $D/notes-none.md fail?" "$LONGR"; rr "How does this fail?" "$LONGR"
[ ! -e "$R" ] && echo "PASS  plan-review-receipt.sh  no plan path, no receipt" || { echo "FAIL  plan-review-receipt.sh  no-path receipt"; FAILS=$((FAILS + 1)); }
echo "# not a big plan" >"$D/other.md"; rr "Read $D/other.md" "$LONGR"
[ ! -e "$D/other.review.json" ] && echo "PASS  plan-review-receipt.sh  a plain doc gets no receipt" || { echo "FAIL  plan-review-receipt.sh  plain doc"; FAILS=$((FAILS + 1)); }
rr "How does $D/PLAN.md fail?" "$LONGR"
grep -q "finding finding" "$R" && echo "PASS  plan-review-receipt.sh  records what came back" || { echo "FAIL  plan-review-receipt.sh  nothing recorded"; FAILS=$((FAILS + 1)); }
# Background: the launch writes no review, the finished notification does.
rm -f "$R"
jq -n --arg p "How does $D/PLAN.md fail?" '{tool_name:"Agent",tool_input:{prompt:$p,description:"d"},tool_response:{isAsync:true,agentId:"agent-1"}}' | bash ./plan-review-receipt.sh
[ ! -e "$R" ] && echo "PASS  plan-review-receipt.sh  a launch isn't a review" || { echo "FAIL  plan-review-receipt.sh  launch became a review"; FAILS=$((FAILS + 1)); }
jq -n --arg r "$LONGR" '{prompt:("<task-notification><task-id>agent-1</task-id><status>failed</status><result>"+$r+"</result></task-notification>")}' | bash ./plan-review-receipt.sh
[ ! -e "$R" ] && echo "PASS  plan-review-receipt.sh  a failed agent isn't a review" || { echo "FAIL  plan-review-receipt.sh  failed agent"; FAILS=$((FAILS + 1)); }
jq -n --arg r "$LONGR" '{prompt:("<task-notification><task-id>../../agent-1</task-id><status>completed</status><result>"+$r+"</result></task-notification>")}' | bash ./plan-review-receipt.sh
grep -q "finding finding" "$R" 2>/dev/null && echo "PASS  plan-review-receipt.sh  finished agent is recorded, id made safe" || { echo "FAIL  plan-review-receipt.sh  finished agent"; FAILS=$((FAILS + 1)); }
expect_out plan-review-receipt.sh quiet "ordinary prompt" '.' '{"prompt":"fix the page"}'
