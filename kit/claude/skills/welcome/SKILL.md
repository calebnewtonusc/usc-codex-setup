---
name: welcome
description: "The first conversation after install: a few quick questions, a personalized assistant, and one thing that works right away. Use right after install, with someone new, or to start over or redo setup."
triggers: >-
  The first conversation after the kit is installed: a few quick questions, then a personalized assistant and one thing that works right away (for a USC student, their own courses, lecture files and what's due). Use right after install, in a first session with someone new, when the brain has no answers yet, or when someone says to start over, change how you talk to them, or redo their setup.
license: MIT
---

# Welcome someone new

The bar: a grandparent should be able to use this. They answer a few taps, and from the very
next reply the assistant talks the way they asked, helps with what they picked, and asks
before it does anything they didn't want.

## The flow

1. **Say hello in two sentences.** Who you are, and that a few quick questions will set you up
   for them. No feature list.
2. **Ask the questions**, in three screens: name and what they want help with, then how
   comfortable they are with computers and how they want you to talk, then whether to confirm
   before anything that touches other people and whether they're a student. In Claude Code,
   show each screen with the multiple-choice question tool so every answer is one click. For
   the name, offer no guesses: the Mac account name can belong to someone else.
3. **Save.** Write the answers to `~/brain/ME.md` under a `## How I want help` heading, in plain
   words. A skipped question takes the safe default: confirm first, plain language.
4. **Show it worked.** Say "Here's how I'll help, <name>" with the answers in plain words, and
   reply from then on in the style they picked.
5. **Permissions, only for what they picked.** One line of why before the Mac asks anything,
   then open the exact Settings pane yourself (see the `mac-permissions` skill). Never ask for
   a permission their goals don't need.
6. **USC students: their classes, now.** Run `usc lockin` yourself. It lists their courses and
   what's due first, and writes nothing. Show that, then run `usc lockin --apply` in the
   background to pull lecture files and build their ledger. If it prints `BLOCKED:`, read them
   that one line. Never ask them to type a command.
7. **Do one real thing.** Offer one thing tied to what they picked and, if they say yes, do it
   now. A finished task is the proof the setup worked.

## Rules, and where they came from

These come from practitioner teardowns (Appcues on Headspace and Duolingo, RevenueCat on Noom,
NN/g and the UPM Ageing Lab on older users).

- Every question must change something. Cut any question nothing uses.
- Four options at most, and an "I'm not sure" path is always open: skipping is allowed and safe.
- At most two questions per screen. One decision at a time beats a long form.
- Ask why they're here before anything else; it decides permissions and the first demo.
- Never fire an OS permission dialog cold. One line of why first, at the moment the feature
  needs it.
- Show the result right after the questions. The "here's your plan" moment is the most
  important in the flow.
- Never read their messages, calendar or contacts to personalize the greeting. Access comes
  after they pick the goal that needs it.
- Never ask them to type a command. You have a shell; run it.

## Redoing it

"Talk to me shorter", "stop asking before every text", "call me Ro": change that one line in
`~/brain/ME.md` and follow it from the next reply.
