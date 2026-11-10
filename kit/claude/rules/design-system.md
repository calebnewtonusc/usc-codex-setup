---
paths:
  - "**/*.{tsx,jsx,css,scss}"
  - "**/*.{html,vue,svelte}"
---

# Design system

Loads when a UI file is open. The look is the user's, and their taste lives in the Taste
lines of ~/brain/ME.md. Nothing here picks a palette, a font or a layout for them. It
catches the broken and the generated, and leaves the frame to them. Bring options, and say what each one gives up.

## Start from the content

Before writing a component, name what the content is, and pick a form that expresses it.

- A film: the frame first, title and credits the way a film carries them
- A set of stills: a contact sheet or a gallery wall, not a card grid
- Numbers: big type that a person can read across a room
- A timeline: an editorial spread, not alternating template cards
- A person's page: their real photos, and ask for them rather than using stand-ins
- Quoted texts: message bubbles, which say what they are

Ask them for one or two references (a film, a frame, a place). Write them in `design.md`.

## The generated look, which is the only look this rule refuses

These are the defaults a model reaches for when nothing told it otherwise. Any of them
can be right if the user chose it. None should appear because nobody chose.

- An indigo or violet accent, a violet-to-pink gradient, gradient headline text
- An eyebrow label over every heading, the same section shape five times in a row
- A three-card grid of icon, heading and one line. Tick lists. Pill announcement badges
- Glass panels with blur, drop shadows on everything, one rounded radius on everything
- Invented stats, invented testimonials, logos of companies that never used it
- Emoji standing in for icons. Text characters standing in for icons

`ux-lint <file>` reads for these and says what to do instead. Only findings that cite a
published standard (WCAG, MDN, W3C) can stop a write. The rest is one reading.

## What has to work, whatever it looks like

- **Phone:** it works at 375px, with no sideways scroll. Check it there.
- **States:** a page that loads data has a loading, an empty and an error state, and
  errors offer a way forward in plain words.
- **Touch and hover:** everything clickable reacts to hover, focus and press, and has
  `cursor: pointer`. Links don't sit in browser blue. Gate hover effects behind
  `@media (hover: hover) and (pointer: fine)`, or touch fires them on every tap.
- **Focus:** never remove the focus outline without a visible replacement. Keyboard users
  have nothing else.
- **Contrast:** body text at 4.5:1, large text at 3:1. On a dark page this is the check
  that fails most, so test low-key gray text on the real background.
- **Images:** real alt text. Sized so the page doesn't jump while they load.
- **Motion:** animate transform and opacity, not `transition: all`. Respect
  `prefers-reduced-motion`. Motion isn't owed: a still frame is a choice.
- **Fonts:** bundle a web font with the project, or use one that's on the Mac. Asking
  macOS for one it doesn't have pops a download window over the person's work.
- **Layout:** no fixed pixel widths for layout. No placeholder text in anything real.

## Looking at it

A claim about a page is checked against the page. `ui-proof capture <url>` takes desktop
and phone screenshots, catches errors and leaves a receipt. Open the images. Reading the
code and saying it looks right is how a visual fix gets called done three times.

For numbers on motion and spacing, run `bash ~/.claude/hooks/design-context.sh --full`.
The research behind them is in `~/.claude/skills/interface/research/`.
