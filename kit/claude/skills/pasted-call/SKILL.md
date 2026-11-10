---
name: pasted-call
description: "Turn a pasted call or meeting transcript into every commitment, grouped by when, and keep it for later. Use when a Granola, Otter or Zoom transcript is pasted, or for 'add all that' or 'what came out of that call'."
triggers: >-
  A meeting or call transcript pasted into chat (Granola "Them: / Me:" shape, Otter, Zoom), or "add all that to the list", "what do I owe from that call", "what came out of the call with X", or a pasted class lecture or production meeting.
---

# Pasted call

A pasted call means two things at once: remember it, and track what's owed. Both fail
the same way, by reading the transcript alone and stopping there.

## Never

- Never leave a pasted transcript only in the session. In the same turn, save it whole to
  a folder under `~/brain/calls/`, beside a RESUME.md with where things stand and the next
  step, and add a `work-ledger` task that points at it. A session you come back to across
  days dies when the tab is closed. Nobody should have to paste it twice.
- Never skim. Read every line, including the chatter around the plan. Real asks hide
  inside small talk.
- Never list commitments from the transcript alone. The call ended, then messages kept
  going. A time moves, a link gets sent, someone says they can't make it. When the person
  has shared those messages, or says to check them, read what came after.
- Never hand back a flat list. A dozen rows in call order is a pile, not a plan.
- Never repeat a claim from the call in a follow-up unchecked. Check each one against the
  public record, and walk back what doesn't hold.
- Never treat a transcript that stops mid-sentence as the whole call. If the last line is
  mid-thought, or the meeting ran longer than the text covers, say "this looks partial"
  first and write nothing that depends on the ending.
- Never start from zero when the call was already saved. Search `~/brain/calls/` and the
  ledger for that person and date first, then add only what's missing.

## Do

1. Read the whole transcript once for who's who. "Them" is often several people or a TV in
   the background. Drop the noise, keep every line with a person, a promise, a date or an idea.
2. List every item: what the user promised, what someone promised them, what they're
   waiting on, decisions and preferences someone stated (keep their framing), ideas with
   the real story behind them.
3. Group by when, then hand it over in that shape:
   - Today
   - This week
   - Waiting on (who, since when, when to nudge)
   - Agenda for the next call, when the items are ideas to discuss
4. `work-ledger add --scope ~ --source-key <call>-<slug> "<task>"` for each, with a next
   action that says the concrete step and the evidence (a time, a link already sent).
5. Save the call with the argument or story intact, so a reply drafted later has its source.
   Personal detail stays out of anything shared.

## A class lecture is a call too

A pasted lecture has one name on it and a professor talking to a room. The people who
matter are your team, not the speaker.

- Match what the professor assigned against the ledger rows for that course. An in-class
  deliverable due "by end of class" is a Today row even after class ends, until someone
  confirms it went in.
- Feedback on the team's work goes in the project note in full (what got praised, each
  change asked for), because the next version is graded against it.
- Transcription garbles end-of-class chatter. A changed due date heard there is a note on
  the row, never a change to the ledger date.

## Check before handing over

Read each row as the person at 8am: does it say what to do, and is it still true? A row
that would surprise them is wrong.
