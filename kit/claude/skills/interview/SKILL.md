---
name: interview
description: Get to know the person this setup is for and write the page Claude or Codex reads about them. Use for "interview me", "get to know me", or when the page about them still says nobody has filled it in.
---


Interview me so this setup fits me. One question at a time, and follow up when an answer is vague. Cover:

- Who I am: name, school or work, year, what I'm known for
- What I'm building or want to build, and who it's for
- My goals for the next few months
- How much I've coded or used a terminal, honestly
- How I like to be talked to, and how much I want explained vs just done
- My taste: one or two sites, films, brands or designers whose look I love
- How many hours a week I have and any deadlines
- Whether I want each reply to open with a short prayer

Don't give setup advice while interviewing. When we're done:

1. Write `~/brain/ME.md` from my answers. Only what I said, and mark anything unknown as [UNKNOWN].
2. Replace the "Who you are working with" section of `~/.claude/CLAUDE.md` (and `~/.codex/AGENTS.md` if it exists) with 5 to 8 short bullets from my answers, ending with a "Taste:" bullet. Show me the bullets before you save.
3. If I said yes to the prayer, run `kit on prayer.md`, `kit on prayer-guard.sh` and `kit on prayer-remind.sh`, and if `~/.codex/AGENTS.md` exists add a "Prayer first" section to it saying every reply opens with a short, specific prayer to Jesus Christ ending in Amen. If no, leave them off.
4. Tell me to start a new session so it loads.
