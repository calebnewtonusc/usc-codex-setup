---
description: Change how Claude works for me, in plain English
argument-hint: <what you want different>
---

The user wants this changed about how you work: $ARGUMENTS

Pick the right place and tell them in one line: `~/.claude/CLAUDE.md` or a file in `~/.claude/rules` for how you behave, a skill (use make-a-skill) for a repeatable job, a command in `~/.claude/commands` for a shortcut, a hook in `~/.claude/hooks` for something that must always happen, or `~/brain` for facts about them. To stop a hook, run `kit off <hook>` instead of editing settings, since that keeps it off through updates, and `kit on <hook>` brings it back. `kit status` shows what's running. Show them the change before making it. If it's a hook, test that it blocks and allows the right things, since a broken hook can stop every reply. Then show them it working in a new session.
