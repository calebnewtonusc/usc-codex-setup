---
name: site-spec
description: "Build a site for a real person or small business from what they already published, in their own brand, as a private draft for the owner. Use to build, redo or pitch a named business's or person's site, or fix its facts."
triggers: >-
  Build a website for a real small business, filmmaker, artist or person out of what they've already published, in their own brand, as a private draft the owner sees before anything goes live. Use when the user asks to build, redo or pitch a site for someone named, to make a spec or portfolio site, or to "blow the owner away". Also use when a site got its facts, hours or brand wrong.
---

# A site for a real person, from their own words

The job isn't "make a nice restaurant site". It's to take everything this owner has already
said, in their own colors and their own voice, and hand it back better than they could have. A
draft that could belong to any food truck has failed, however good it looks.

## Step zero: the research pass, before any design or code

Before any styling, write the person's taste answers word for word into
`research/VIBE-SPEC.md` (the films, songs, brands and adjectives they named) and map each to a
concrete design move. An answer with no move is a bug. Every section needs something a PDF
can't do, and a hover target and what it changes sit on screen together with zero layout shift.

The audit of their site, research on reference sites in the genre, and research outside the
genre don't depend on each other, so the two research tracks go to background agents in the
first message while the audit runs here. The questions or the draft wait for all three.

1. **Every page.** Find the site's own data (see the `web-apis` skill) and write every page to
   `research/corpus/`, with one line per page in `research/INDEX.md`.
2. **`brand-grab`** for fonts, colors, palettes off their own images and phone and desktop captures
   of the current site.
3. **Their other words.** Talks, interviews, posts.
4. **`crafts/website.md` and `crafts/web-ux.md`**, read before layout.
5. **`research/STEAL.md`** (From | What | Why it is ours, plus what was not stolen on purpose) and
   **`docs/COPY.md`**, one document, each line traced to a source.
6. **`research/SOURCES.md`** names each tool above and what it produced.

Then `site-gate research .` must print `ok`. Finished means `site-gate check`, `story` and `idle`
also pass on every route.

## Order

1. **Find the owner before the brand.** Search the business name and the handles you were given.
   An account handed over "for aesthetic" can turn out to be the owner's personal one, which
   changes the whole brief.
2. **Read everything they published, once, with `brand-grab`.**
   ```bash
   brand-grab ~/scratch/<biz> --site <their site> --instagram <biz> --instagram <owner> --press <url> --press <url>
   ```
   Then read `BRIEF.md` and look at `sheet.png` and the screenshots.
3. **A refused press page is not a dead end, and is never bypassed.** The same station's segment on
   YouTube has the owner's own words: `yt-transcript <url>`. Syndicated copies carry the rest.
4. **Write the facts down with their source before any design.** One data file holds the menu,
   prices, hours, address, quotes and links, each with where it was read. The page reads from it,
   so a price change is one edit.
5. **Put every conflict in front of the owner.** When the site and a newer post disagree, pick the
   newest dated source, comment it in the data file, and list it in the README under "confirm
   before launch". Never settle it silently.
6. Learn the genre before designing anything. For anywhere people eat, the rules below come first,
   and for any other trade, look its rules up the same way.
7. **Design from their assets, pushed further.** Colors are sampled from their own graphics, type
   matches their wordmark, and the texture comes from their real surroundings. Amplify the
   identity they have. Never replace it with a template.
8. **Screenshot every section at 1440 and 390 before calling it done**, after scrolling, so reveal
   animations have fired. Read each shot.
9. **Ship it as a private draft.** A private repo, `robots: noindex` until the owner says to swap,
   a host that auto-deploys from main, then a clean domain. `railway-connect`, `railway-domain`
   and `railway-attach` do this on Railway. Look at the LIVE url before saying it's done, because a
   service made with `railway up` ignores pushes.
10. **A deployed draft isn't delivered until the person has the link.** Send it the same turn it
    goes live, or tell the user it's ready to send.
11. **Never ship a section that could have been a slideshow.** Crossfading one image and caption
    after another on scroll is a slideshow, whatever it's styled as. Each section is an object from
    the subject's own world that does something only it can do: for a filmmaker, a marquee, a camera
    monitor whose settings move, an edit timeline with live transitions, a call sheet. The seams
    between sections are deliberate too (a splice, an intertitle), never a hairline or a
    fade-to-ground gradient.

## Food and drink sites: what the practitioners agree on

- **Where and when come first.** Address, today's hours and an open-or-closed badge computed in the
  business's own timezone sit above the fold.
- **On a phone, directions and tap-to-call stay within one thumb**: a sticky bottom bar once the hero
  has scrolled away.
- **The menu is text, not a PDF or a photo of a board.** Prices come exactly as the owner lists them.
- **Their real food and their real face.** No stock images.
- **Press is proof, quoted verbatim, and links to the piece.**

## Lessons this was built from

- **The name goes in front.** A cutout photo over the wordmark hides the business name. At 390 px a
  huge display face can clip its last letter, so check.
- **Quotes go in word for word**, verbal tics included.
- **Nothing gets invented to fill a gap.** Every line is the owner's, a press quote, or neutral.
- **Instagram photos are small.** Logged-out frames are 360 px reel covers. Use them small, and ask
  the owner for originals.
- **Brand icons are gone from Lucide.** Draw Instagram and TikTok as inline SVG.
- **An upgrade can lose to the original.** Before calling an upgrade done, screenshot theirs and ours
  at 1440 with the same viewport and put them side by side. Each section has to beat its counterpart.
  Their strongest element is kept or pushed further, never weakened, and a pinned scroll track is a
  slideshow unless the object itself changes.
- **A formatter reflows files between edits.** Patch by line number or re-read, and check that the
  count of changed lines matches.
- **A site has to DO something.** Build at least one tool from their own content that a visitor uses
  and leaves with something. No one-idea-per-screen sections with a giant heading.
- **Keep their color scheme, sampled from their own site**, and use every band of it.
- **No text steps scrolling past a pinned panel.** Put the whole object on screen at once and let the
  scroll move only its progress.
- **A scroll-driven animation holds the screen while it plays.** Pin the whole object (a tall run with
  a sticky child), scale it to fit the held screen, and let go when it reaches 100%.
- **Check a small laptop window too**, about 1000x560. A 16px gutter there reads as no margin. Use a
  wrap like `min(1080px, 100% - clamp(40px, 12vw, 160px))`.
- **One motion per idea, and each one has a reason.** Before shipping, write next to each moving thing
  what it means. Anything without a line gets cut.
- **A reference site gives you its mechanics, the client keeps their brand.** Capture the reference first
  and list its moves. Rebuild each in the client's palette and the fonts their site already loads.
- **A tab picker is a slideshow.** Show every option at once as rows. Ask of every interactive block:
  does clicking reveal content that was hidden? If yes, unhide it.

## Personal sites

- **Every nav button opens a real page in the new design.** Build one page per section from a shared
  shell, and only link out to files that can't move.
- **No stack of full-width numbered bands.** "01 Work, 02 Games" reads as slides. Try one board of tiles
  in different sizes that you browse.
- **Tone comes from the owner's own social, not their old site.** Look at their current photos before
  picking the palette and type.
- **A Cloudflare-fronted site blocks curl but not a real browser.** Crawl with same-origin `fetch` in the
  page, and write each page to `research/corpus/` as you go.

## When someone has to brain-dump the vision

When the facts live in a person's head, send a Google Doc they fill in, not a text list or a form.

- **Upload HTML to Drive as a Doc.** Questions are bold black. Under each goes a blue (`#1a73e8`) "Type
  here..." span, so what they type over it stays blue.
- **About 45 questions, mostly scenes and stories.** "Walk me through one day like I'm in the corner",
  catchphrases, the funniest moment, "if they read the site and teared up, what would it have said?",
  their world as a song or a movie scene, what it should NOT feel like. Logistics go last. The top says
  long answers are good and a voice memo per section is fine.
- End with a send-me list: original video files (not screen recordings), photos, logo, kind reviews.

## A scaffold draft for the person filling in the vision

A draft that shows where things go is still a site, and it still gets judged as one.

- Headings are plain labels or the person's own words. Never write a slogan into a scaffold.
- Open slots are empty dashed frames with the question in them, never stand-in people or stock shapes.
- Use their real footage wherever it exists and mark everything still open as their call, with a toggle
  that hides the notes.

## More hard-won rules

- **A batch of sites starts with the full list, read from the source.** Before the first build, read the
  event's own record, list every site, and show that list.
- **Pause means stop.** Reply with where things stand and run nothing until they answer.
- **A firm that sells trust gets the register its buyers trust.** Take the stance from the reader. Push a
  client's identity further, but drop the parts of it that are the generated-median look.
- **A text swap on scroll is a slideshow, and a page of sections is a book.** Each page gets one working
  object and almost no words. Count visible words before shipping.
- **Measure the client's site before quoting it.** An animated counter reads different values over nine
  seconds, and "0+" can be one that hasn't run yet. Read the JS bundle or wait and re-read.
- **site-gate quirks:** its contrast check misreads `oklch()` (use rgb tokens), and
  `scroll-behavior: smooth` on `html` makes the heading-paint check flaky.
- **Dimensional beats flat.** A tappable 3D object, a terrain a scroll-driven camera visits. Frame every
  camera beat at 1440 and 390.

## When they ask for an intro animation

- Drive every frame from one clock, `t` in milliseconds, with keyframe tracks and no chained timeouts.
  Then `?intro=<ms>` freezes any frame, and a screenshot pass can read a dozen frames like a storyboard.
- Stage it for the phone held upright. Pick choreography so the whole action fits the narrowest frame.
- Decide before the first paint whether it plays. Skip it on a second visit and under reduced motion, hide
  it without JavaScript, clear it with a CSS failsafe, and go straight to the site on a slow load. Skip
  sits in the letterbox and Escape works.
- Hold the hero's entrance until the curtain opens, or it plays unseen under the overlay.
- Keep it in the site's palette with no comic lettering. One iris-out does more than any "BANG" would.

## Every section does something a PDF can't, from the owner's own words

Stacked text sections are a printout. Fixes come out of their own copy, not decoration: a list becomes
checkboxes that reveal their line, an FAQ becomes a message thread you tap through, a claim gets struck
through on scroll. Before showing a draft, name the interaction in every section. A section with none is
a PDF.

For any site where someone may be in danger, Quick Exit is on screen at all times and Esc exits
unconditionally, even inside a form field.

## A product scene is one story, never tabs over lists

Walk one example person through one window that never gets swapped out, beat by beat.

- No tab bar over a pinned scene. Tabs mean you're picking slides, while beats show what happens next to
  the same person.
- No list in a box, and a grid of different charts doesn't count either. Each beat changes the object
  that's already on screen.
- Give it a person and a clock: who it's for, what's at stake, how much time is left. An invented example is
  labeled "Example".
- Before showing it, screenshot every beat at 1440, a 1000x560 laptop and 390. If two beats in a row look
  like different screens, it's a slideshow.

## Hard line

**Never publish it as the business, or let it be indexed, before the owner says yes.** The draft is
`noindex`, the repo is private, and the owner's live site stays live. Photos of other people, including the
owner's own personal account, are inspiration and never go on the page unless the owner picks them.

## Related

- `launch-funnel` skill: for a launch, waitlist or preorder page, the persona and section formulas come first.
- `llms-txt build|check`: makes a static site readable by AI agents.
- `case-study build|check`: builds a case study where every number carries its source and the math is computed.
- `discovery assess|roi|report`: readiness, a measured baseline, an ROI range and a build order before pitching AI work.
- `rfp-extract <rfp>`: turns an RFP into a matrix of every requirement, deadline and scoring rule.
