---
name: learn-from-corrections
description: "Turn a correction or a repeated mistake into something that prevents it next time: a rule, a test, or a default. Use when the user says that's wrong, I told you before, why does it keep doing this, remember this, or after any bug that took a while to find."
---

# Learn from corrections

A correction that lives only in the chat is forgotten when the session ends.
This skill puts it somewhere the next session will read.

## Steps

1. **State the lesson in one sentence**, specific enough to check. "Use the
   `members` table, not `users`, for anyone who is not staff" beats "be careful
   with tables."
2. **Pick where it goes:**
   - **A lesson** (most of them) goes in `~/brain/lessons/` with one command:
     `brain lesson "<what happened>" --rule "<what to do next time>"`. The
     brain-recall hook brings it back when a later message shares its words, so
     write the rule in the words you'd use when the problem comes up again.
   - **A judgment that applies to every session** (how to name things, what
     tone to use, which approach to prefer) goes in the project's `CLAUDE.md`,
     or in `~/.claude/CLAUDE.md` if it applies to every project, since recall
     only fires on a match and these have to load every time.
   - **A mechanical mistake** (this input breaks, this value is wrong) becomes
     a test next to the code, because a failing test is loud and a note gets
     skimmed.
   - **A step people keep forgetting** becomes a default: a script, a
     template, a hook, a package.json command.
3. **Anchor it to what happened.** One line of evidence under the rule: "The
   sign-up page sent two welcome emails when the button was double-clicked."
   A rule with its reason survives. A bare rule gets deleted by the next
   person who finds it inconvenient. `brain lesson` makes you write both.
4. **Check it landed.** Read the file back, or run the new test and watch it
   fail on the old behavior. To check recall, run `brain ask` with how you'd
   describe the problem next time, and see that the lesson comes up.
5. **Check for the same mistake elsewhere** and fix those too.

## When a note isn't enough

`brain lesson` tells you when an older lesson already says much the same. That
means the rule was written down and it happened anyway, so a second note is the
least useful thing you could add. Make it a test or a hook, or change the old
rule's wording so it comes back when it's needed.

## When not to

A one-off typo is not a lesson. Fix it and move on, and say "No new lesson:" and
why. The lesson-check hook asks for that or a saved lesson after a correction,
and learn-on-land asks after a `git push`.

## For someone learning

`brain list` is your record in plain words: what went wrong, what you learned.
Rereading it monthly shows how far you've come, and the patterns in it show what
to study next.

Adapted from Caleb Newton's Chewbacca kit.
