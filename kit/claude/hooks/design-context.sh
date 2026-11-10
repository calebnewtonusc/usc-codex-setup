#!/bin/bash
# UserPromptSubmit. Puts one line in front of each message offering the design numbers.
# Claude decides whether the turn is about how something looks and pulls the rest with
# --full, since a word list fires on "build" and "guide" and a shell-script session
# shouldn't carry animation rules. These are starting points. Their work and their taste win.
if [ "${1:-}" != "--full" ]; then
  cat >/dev/null 2>&1
  cat <<'EOF'
If this turn is about how something looks or moves (a page, styles, animation, a visual, even a complaint that it looks off), run `bash ~/.claude/hooks/design-context.sh --full` first and use what it prints. Otherwise ignore this.
EOF
  exit 0
fi
cat <<'EOF'
Design work. The user's taste comes first: read the Taste lines in ~/brain/ME.md, and if
there are none, ask for one or two references before picking a look. They keep the
creative calls, so bring them options. A still, symmetrical frame is a choice and
doesn't need motion added to it. Everything below is
a starting point to check against the work, not a look to impose.

REFERENCE NUMBERS
- Stagger: 30-80ms per item, and (n-1)*step stays under 400ms total. Cap the item
  count, not the delay. Most often broken.
- Press: 100-160ms, scale(0.97), ease-out. Never ease-in. Over 200ms at press frequency
  reads as lag.
- Hover: 50-150ms, behind @media (hover: hover) and (pointer: fine), or touch fires a
  false hover on every tap.
- Scroll reveal: travel 16-32px. 400px is a ride, not a reveal.
- Linear phase for constant-speed loops. Easing a loop's phase makes its speed pulse.
- Generative SVG: 3-12% ink coverage. Over 15% is mud. Hairlines 0.12-0.25 stroke on a
  100-unit viewBox.
- Entrance order follows reading order. Decoration arrives last.
- One accent in at most four named places. In a dark UI, a four-step surface ladder and
  1px hairlines usually beat drop shadows.

BEFORE BUILDING
- Name what the page is as itself (a film, a program, a contact sheet) and what it refuses.
- Name a reference they picked: a film, a frame, a place. A page committed to nothing reads
  as derivative.
- Try removing something before adding. People rarely think of it unprompted: uncued they
  subtract 41% of the time, told removal is free 61%.

AFTER BUILDING, run these rather than assuming
  ux-lint <paths>        generated-look tells, with what to do instead
  ui-proof capture <url> screenshots at desktop and 375px, errors, a receipt
  site-gate check <url>  dead links, states, phone overflow, reduced motion (needs Playwright)
Open the actual frames, including narrow and reduced-motion states. A clean lint means
not broken, never good.

RESEARCH, read on demand: ~/.claude/skills/interface/research/
  03 motion, 04 generated tells, 05 taste, 06 forms, 07 accessibility, 12 developing taste,
  13 empirical aesthetics, 14 why generated work looks generated
EOF
