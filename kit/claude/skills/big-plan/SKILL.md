---
name: big-plan
description: "Make a plan worth committing to before something big starts: evidence, rival plans, a pre-mortem, an independent breaker, and phases that can change. Use for roadmaps, phases, a production schedule, what to build next and in what order, or anything that takes weeks or can't be undone. Skip it for a task a few commits finish."
---

# Big plan

A list of steps isn't a plan. A table of scored ideas isn't either, when every score is one
agent's opinion.

Plans fail two ways, and this skill is built for both. They get written from impressions, and
then they don't get followed: a plan opens on a measuring phase, nobody runs it, and the
building starts anyway (`plan-guard.sh` is the answer to that one).

Confidence here means three things are true, and nothing more:

1. The assumption that would kill it has been tested, or phase 1 tests it cheaply.
2. Effort comes from what similar work took, not from how this one feels.
3. Someone who didn't write the plan tried to break it, and what they found got handled.

It never means certainty, so the plan also says what's still unknown.

## How much of this to run

For work a few commits finish, skip this. For anything that takes weeks, costs real money, or
can't be undone, run it. When the bet itself isn't open, rival shapes are padding, so say that
in one line and skip step 5.

Write to `PLAN.md` from [TEMPLATE.md](TEMPLATE.md) as you go, with `Status: DRAFT`.
`plan-check PLAN.md` says what's missing.

## The steps, in order

**1. Pin the outcome.** Write what's true at the end, for whom, and the observable result that proves it. Write what this plan won't do. Quote the user's own calls exactly, and keep them apart from your read of them. A call they're made is a constraint, but it's still a hypothesis: if the evidence cuts against it, say so with the reason and let them decide.

**2. Get evidence before ideas.** Read the code, the repo's history and the notes in `~/brain`. Measure what exists. Read how practitioners do this kind of thing, per `research-the-craft`. Every evidence bullet names its source, and what you couldn't verify goes in as unverified. Facts are your job: look them up before asking anyone.

**3. Find the reference class.** Before any estimate, list comparable things that already finished and what they really took. For code, `git log` holds what past work actually cost, including what got abandoned. It only counts commits, so anything with viewers, buyers or readers needs a source that shows outcomes. Then write Capacity: real hours a week after classes, shoots and every other committed plan, because a plan can fit on paper and not in the week. A fixed deadline plans backward from the date and says what gets cut first. Assume this one lands like those. "We'll be faster this time" needs evidence. If nothing comparable exists, say so and mark every estimate guessed. The method is Flyvbjerg's reference class forecasting, built to counter the planning fallacy.

**4. Name what would kill it.** List the assumptions, the deadliest first, each with what happens if it's false and the cheapest test that could show that. They're often not technical: whether anyone wants it, whether the data exists, whether you're allowed. If a test takes hours, run it now and not in phase 1, because the result can change every later step.

**5. Make whole plans compete.** Write at least 3 really different shapes, and one has to be much smaller. Reordering the same steps doesn't count. Change the bet: a different first audience, a different wedge, buying instead of building, not doing it. Each one says what it bets on. Choose one and say why the others lost.

**6. Build the smallest real thing first.** Phase 1 goes end to end through the riskiest part, even if it's ugly (Cockburn's walking skeleton). It has to be able to prove the plan wrong. A phase that only sets things up teaches nothing. When the top assumption is about demand, phase 1's Exit is an outside person's response, not something built: ten poster designs don't test whether a festival cares. If the real result arrives later than the plan, name the stand-in you're using, what's weak about it, and the date the real answer comes.

**7. Write phases that can change.** Each near phase has a Goal, an Owner, a Due date, an Exit a stranger could check, a Stop if, what it Decides about the next phase, its Work hours with their source, its Calendar wait, and Confidence with the reason. Work and waiting stay apart, because 2 days of work can take 5 weeks when someone else has to answer. Later phases stay rough on purpose (Goal and Exit only), because what comes back from phase 1 will rewrite them. A one-way door is something you can't take back: a public launch, money, a signature. Keep real doors as late as you can, and list them so a person makes them.

**8. Run the pre-mortem.** Write this as if it already happened: "it's a year from now and this failed." Give at least 5 specific reasons, and for each one, the signal that would show it early (`Catch:`). This is Klein's method. Anything with no possible catch becomes a change to the plan or a line in the riskiest assumptions.

**9. Get it broken by someone else.** Hand the plan and the question "how does this fail?" to a fresh reviewer with none of your reasoning, and tell them to attack the evidence and estimates too. Run `reviewing-changes` if code is involved. Put what they found and what you changed in the review log. Your own second read doesn't count. For anything outside code, also get one person who's done this work to attack it, since a model can't know how a festival programmer or a professor reads. Put the plan's full path in the reviewer's prompt: `plan-review-receipt` writes what really came back to `PLAN.review.json`, and `plan-check` won't let a plan commit without it. Commit that file with the plan, and write it only through a real review, since nothing stops a hand-written one.

**10. Say what can change.** Write who can change what: what the agent changes on its own, what needs a person, and what forces a replan (a Stop if fires, an estimate runs past double, a Decides answer flips). A replan edits this file, and the log says why.

**11. A person commits.** Bring the choice in one short message: the chosen shape, what it bets, what it can't promise, and the one-way doors ahead. Only the user changes `Status` to COMMITTED, with their name and the date. `plan-check` refuses it while the top assumption is untested and phase 1 skips it, while a `[NEED: ...]` is left, with no independent review, or with no receipt. `plan-commit-guard` only lets `COMMITTED` be written when their own last message says something like "I commit to this plan", and it writes the receipt then. "Looks good" doesn't count, so tell them the words. A plan two people own says `Commits needed: name, name` in Status, using each person's git user.name, and each adds their own `committed by` line from their own machine. Commit `PLAN.commit.json` with the plan.

**12. Make it hold.** Prose doesn't enforce itself. In a code repo, add the `PLAN-GATES` block so `plan-guard` refuses work that skips the active phase. Send people `plan-check PLAN.md --now`, a phone screen with the active phase, because nobody rereads a long plan. `plan-check PLAN.md --due` says if it's stalled. At each phase's end, compare what happened to the estimate, write it in the review log, and read Decides before starting the next one. A plan that's over says so: Status PAUSED, KILLED or DONE, with why. Changing the outcome, chosen shape, one-way doors or an exit after a commit needs a new commit.

The gate block goes in `PLAN.md`, one set of lines per phase:

```
<!-- PLAN-GATES
phase 1 Measure it
requires notes/measurements.md
allows notes/ scripts/
-->
```

## Things that make a plan fake

- Numbers with no source, or scores that are just your opinion in a table. If a score is judgment, say whose, and don't rank on false precision.
- An Exit nobody can fail, like "works well". Use a command, a count, a person doing a thing.
- Every rival plan being a worse version of the one you already liked.
- Phases sized to look tidy and not by what they'll teach.
- Asking the user to review what a subagent could have attacked first.
- Phase 1 testing an easier product than the one being built.
- A count too small to mean anything. Work out what the sample can show before it's in an Exit: with a true 30% return rate, 5 people hit a "0 or 1 back" stop 53% of the time.
- Applying their word unevenly, like letting it kill one rival plan and overriding it on another. List their calls as constraints, judge every shape by evidence, and show where the two disagree.
- A test nobody owns. Every assumption's test needs someone who'll run it and a time, and rights or ownership questions count as assumptions.
- Calling it committed because they said "looks good" to a summary. Show them the bets.

## What `plan-check` can't see

It reads structure. A plan of pure filler ("thing 1", "Bets on: x") can pass it, which is why the fresh reviewer and the person are the real gates. A pass says it's complete enough to argue with, nothing more.

## Sources

Gary Klein, "Performing a Project Premortem", HBR, 2007. Bent Flyvbjerg and Dan Gardner, _How Big Things Get Done_. Alistair Cockburn's walking skeleton. One-way and two-way doors come from Amazon.

Adapted from Caleb Newton's Chewbacca kit.
