# Where this came from

I went through all 248 of my repos to pull this together. I read the name and description of every one, and read closely through the ones I made to help people.

- `claude/` rules, agents, hooks and most skills, plus `guide/`, `everyday/` and `track/`: my public [ai-playbook](https://github.com/calebnewtonusc/ai-playbook)
- `claude/skills/design-refusals`, `interface-presets`, `motion-budget`: my [claude-design-kit](https://github.com/calebnewtonusc/claude-design-kit), under its own license in `claude/skills/DESIGN-LICENSE`
- `GLOSSARY.md`, `/undo` and `/stuck`: a setup I made for a class team
- `crafts/short-form-video.md`: from a video kit I made for a friend
- `lib/merge_settings.py`: from a Claude setup I made for a friend
- Everything else in `claude/skills`, `bin/`, `brain/` and `claude/rules/context-discipline.md`: my own setups and kit, with lines about other people and private projects cut out, so a few may read a little abrupt
- `PROMPTS.md`, `claude/CLAUDE.md`'s part about you, `/ship` and `/status`: written for you

I left out anything tied to my companies, my clients or other people's private stuff, and anything you can't run on a Mac without extra setup.

`more/` is everything else from my setup that passed a scan for private info. It came over untested and unwired.

## Every hook from my setup

The ones that work here have a test in `claude/hooks/tests/`. Skills and tools are listed in [SOURCES-INVENTORY.md](SOURCES-INVENTORY.md). None of this has run on your Mac yet, only in a scratch home on mine.

- agent-claim-guard: working, test in `claude/hooks/tests/`
- api-grow: not ported, needs my site library
- archive-learn: working, test in `claude/hooks/tests/`
- artifact-guard: not ported, a personal rule against Artifacts, not carried over
- ask-capture: working, test in `claude/hooks/tests/`
- ask-lookup-guard: not ported, needs my lookup tool and people store
- assumption-guard: working, test in `claude/hooks/tests/`
- attachment-guard: working, test in `claude/hooks/tests/`
- attribution-guard: working, test in `claude/hooks/tests/`
- auto-push: not ported, pushing without asking would surprise someone new to git; unpushed-work-check.sh reminds instead
- blocked-route-guard: working, test in `claude/hooks/tests/`
- brain-recall: working, test in `claude/hooks/tests/`
- brain-sync: not ported, commits my private notes repo, and ~/brain has no remote
- brake-guard: working, test in `claude/hooks/tests/`
- break-it-guard: working, test in `claude/hooks/tests/`
- browser-ux-guard: not ported, needs my browser tool
- bulk-loop-guard: working, test in `claude/hooks/tests/`
- call-prep-guard: not ported, guards one call doc format that is mine
- chat-approval: not ported, gates Clay work
- chatdb-guard: working, test in `claude/hooks/tests/`
- clay-native-guard: not ported, needs Clay, which is client work
- clay-reply-guard: not ported, needs Clay, which is client work
- client-ask-guard: not ported, client Slack work
- client-post-guard: not ported, client Slack work
- client-rulings: not ported, client work
- contact-name-guard: not ported, needs my mac tool, and the naming rule is mine
- coursework-context: working, test in `claude/hooks/tests/`
- design-context: working, test in `claude/hooks/tests/`
- design-gate: working, test in `claude/hooks/tests/`
- destructive-guard: working, test in `claude/hooks/tests/`
- disk-guard: working, test in `claude/hooks/tests/`
- dough-brief-gate: not ported, outbound sales tooling
- draft-source-guard: merged into numbers-need-sources.sh
- durable-guard: merged into lesson-check.sh
- env-guard: covered by protect-secrets.sh
- essay-gate: working, test in `claude/hooks/tests/`
- focus-guard: working, test in `claude/hooks/tests/`
- font-guard: working, test in `claude/hooks/tests/`
- format-and-sync: covered by format-on-write.sh
- fusion-guard: not ported, needs my people store
- gtm-reuse-gate: not ported, outbound sales tooling
- handoff-guard: covered by no-homework.sh
- hookd-fallback: not ported, exists only for the hookd binary
- interface-first: working, test in `claude/hooks/tests/`
- kit-autopull: not ported, syncs my private kit; `kit update` does this when asked
- kit-autopush: not ported, syncs my private kit
- kit-debt: merged into lesson-check.sh
- kit-route: not ported, routes to my private kits
- launch-guard: not ported, guards my launcher and Clay steps
- learn-on-land: working, test in `claude/hooks/tests/`
- lecture-gate: working, test in `claude/hooks/tests/`
- lesson-guard: not ported, about my own test suite and repos
- lib: not ported, hookd runtime; hooklib.py replaces it
- link-guard: covered by link-check.sh
- list-guard: not ported, outbound sales lists
- load-guard: working, test in `claude/hooks/tests/`
- machine-budget: working, test in `claude/hooks/tests/`
- mail-app-guard: not ported, points at a Gmail tool this kit lacks, and the person may use Mail
- meeting-live: not ported, needs the meeting-live and room-capture tools, which record other people and are excluded below
- method-guard: working, test in `claude/hooks/tests/`
- model-route: not ported, needs a model this kit lacks
- open-work-guard: merged into unfinished-work-check.sh
- orphan-reap: working, test in `claude/hooks/tests/`
- pasted-call-gate: not ported, needs my texts and ledger tools, and its speaker check fires on any screenplay
- plan-commit-guard: working, test in `claude/hooks/tests/`
- plan-guard: working, test in `claude/hooks/tests/`
- plan-review-receipt: working, test in `claude/hooks/tests/`
- pr-guard: working, test in `claude/hooks/tests/`
- prayer-guard: working, test in `claude/hooks/tests/`
- prayer-remind: working, test in `claude/hooks/tests/`
- prose-guard: merged into prose-file-check.sh
- railway-domain-guard: working, test in `claude/hooks/tests/`
- railway-up-guard: working, test in `claude/hooks/tests/`
- ready-guard: not ported, needs the outbound launch checks
- reply-lessons: not ported, every rule is my own texting habit
- repo-overlap-guard: working, test in `claude/hooks/tests/`
- scope-guard: covered by scope-cut-check.sh
- session-context: working, test in `claude/hooks/tests/`
- site-stack-gate: working, test in `claude/hooks/tests/`
- skill-gate: working, test in `claude/hooks/tests/`
- skill-route: working, test in `claude/hooks/tests/`
- skill-route-shadow: not ported, logs a comparison with a model this kit lacks
- skim-guard: covered by skim-check.sh
- slop-guard: merged into stop-slop-check.sh
- stale-read-guard: working, test in `claude/hooks/tests/`
- statusline: working, test in `claude/hooks/tests/`
- stop-check: merged into unpushed-work-check.sh
- submit-guard: working, test in `claude/hooks/tests/`
- tab-rescue: not ported, recovers my multi-tab setup
- tabs: not ported, needs my shared tab board
- terminal-loop: not ported, needs my terminal tool
- thinking-dash-guard: working, test in `claude/hooks/tests/`
- time-context: working, test in `claude/hooks/tests/`
- untrusted-screen: covered by untrusted-content-check.sh
- use-the-kit-guard: working, test in `claude/hooks/tests/`
- ux-guard: working, test in `claude/hooks/tests/`
- vercel-guard: working, test in `claude/hooks/tests/`
- vibe-guard: working, test in `claude/hooks/tests/`
- voice-guard: working, test in `claude/hooks/tests/`
- voice-remind: working, test in `claude/hooks/tests/`
- wait-loop-guard: covered by no-endless-wait.sh
- work-ledger-context: working, test in `claude/hooks/tests/`
- write-log: working, test in `claude/hooks/tests/`
- youtube-transcript-ready: working, test in `claude/hooks/tests/`
- zsh-guard: covered by zsh-traps.sh

## New in Hall, not copied yet

These landed in Hall today, and `tools/sync-hall` won't copy a file until someone has read it: the presenting skill and `chewbacca-present`, the study-walk template, and `recipe`. They still name my classes and use my kit's commands, so they need a scrub first.
