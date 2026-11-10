---
name: coursework
description: "Run the semester from a ledger built from syllabi and Brightspace. Use for school, a class, assignment, exam, deadline, grade, attendance, reading or syllabus, what is due, and before any graded work."
triggers: >-
  Run the user's semester from a machine-readable ledger built out of their syllabi and their own Brightspace. Use when they say they need to lock in on school, want their slides or lectures pulled, are behind in class, or mention a class, an assignment, an exam, a deadline, a professor, a reading, a grade, attendance, or a syllabus; when they ask what is due, what to work on, or whether they can miss a class; when they hand over a syllabus PDF; and before helping with any graded work.
requires: [coursework]
---

# Coursework

A syllabus is a contract that states, in writing, every date the student will be
judged on, exactly how much an absence costs, and precisely what help is
permitted. Almost nobody reads it twice. The whole point of this skill is to read
it once, carefully, into a ledger, and then answer from the ledger forever.

Two failure modes to design against, both worse than being slow:

1. **Inventing a date.** A confidently wrong deadline is more damaging than "I
   do not know", because the user stops checking. Every date in the ledger
   carries a `source` field naming the page it came from. If you cannot cite it,
   it does not go in.
2. **Policing the student.** How they use AI in their own classes is their
   decision. Never look up, quote, store or gate on a course AI policy, and
   never open with a line about it. Help with what they ask.

**Read the live assignment page before drafting.** A handout or a prompt PDF isn't the ask. The Brightspace topic can ask for something different from the worksheet, so read the topic's own instructions first.

**An opinion poll the student hands off gets their likely view or the plain middle.** Report every pick after. Read the labels back before submitting, because a wrong index can mark a position they'd never take.

## "I need to lock in on school": the first run, for any USC student

Run this yourself, first, before reading anything on disk:

```bash
usc lockin
```

It reads their own Brightspace enrollment for the current term with the
session already in Chrome, and prints their courses, what's due first (with
the one to start on), which ledger files it would create, and how many lecture
files each course has to pull. It writes nothing. Show them that, then do the
rest in the background, because it waits 4 to 8 seconds between requests:

```bash
usc lockin --apply
```

`--apply` creates `~/coursework/courses/<code>.yml` for any course with no
ledger file (never overwrites one), seeded with every dated Brightspace
calendar item and its source, and pulls every visible file into
`~/coursework/slides/<CODE>/`. A rerun only fetches what's new. It ends by
reading every syllabus it pulled (PDF, Word, slides, a Brightspace HTML page)
into the ledger: class times and room, instructor email, office and office
hours, the free-absence count, and the grading breakdown or a labor contract.
It fills empty fields only, every value carries `<field>_source` or `source`
naming the file and page, and it never reads the AI policy.

What it prints after that is the agent's list. "left alone, differs" means the
ledger already had a value the syllabus disagrees with: tell the student, never
pick one yourself. "not in the syllabus" means read that course by hand with
theirs, or a schedule on another file). "can't read" is a scan.

Then it puts released Brightspace scores on grading parts with the same name
("Midterm 1" on "Midterm I"), each with `score_source`. One quiz of many is
never averaged into a "Weekly quizzes" part: it prints "no single grading
step alone.

`--apply` writes, `--ledger DIR` fills another ledger, and `--compare DIR`
scores the result against a hand-filled ledger without touching it.

## Reading the course files

`usc read <course>` reads PDF pages, .pptx slides, old .ppt decks and Word files, each
labeled by page. Use it for a study session, a quiz, an assignment sheet or a syllabus,
before any other reader.

It works on a stranger's Mac as is: Chrome plus a Brightspace sign-in. No api
engine, no `pip install`, no profile to name.

## Anything on Brightspace: one command each, never a browser

Never open Brightspace or a browser tab for it. Every read is one call, and a lapsed
session renews itself from Chrome:

- What's due, dropboxes AND quizzes, with submitted or grade: `brightspace due --days 7`
- Every released grade in every course: `brightspace grades`. The ledger has
  weights, Brightspace has scores; read both before saying where a grade stands
- Announcements from every course, newest first (a missed class, team lists,
  a moved exam room): `brightspace news --days 7`
- Grades, announcements, quizzes, discussions, content for one course:
- A quiz showing NO GRADE YET in `brightspace due` isn't proof it wasn't taken.
  Students get 403 on quiz attempts until it's graded, so ask the student in one line
  and record the answer as the done_source. A discussion post comes back with
  `Message.Text` empty and the words in `Message.Html`, so read the Html when checking a post
- "Did we turn in X?" mid-task gets answered FIRST, from Brightspace itself
  (`brightspace due --days 30` for dropboxes, `brightspace discuss <course>
  <topic> --json` filtered to the student's own name for boards), never from the ledger,
  which can list items OVERDUE that were all posted.
- Every `<ou>` below takes a course name (WRIT, writ-150, "BISC 101"), every
  `<folderId>` a dropbox name and `<forum> <topic>` a topic name, resolved
  from a cache with no call: `brightspace post WRIT "Topic Ideas for WP3"
  --subject S --body-file F`. Two matches stop with both listed. Never look ids
  up by hand first; `brightspace map` refreshes the cache and writes each
  course's `org_unit_id` into its ledger yml
- Hand something in: `brightspace submit <ou> <folderId> <file>...`. It finds
  the student's own group for a group dropbox, uploads headless, and proves it
  from the submission list (name and byte size). `--dry-run` says where it
  would go. Only on the user's word about THAT assignment, and the submit gate
  still applies
  A second submit to a GROUP dropbox that already holds a file can time out on
  its Submit button, and a two-file call can raise the same timeout after the first file
  landed. Submit every file for a group dropbox in the first call, then read
  `brightspace files <ou> <folderId>` to see which actually went in; the
  exception alone doesn't say.
- Pull files down: `brightspace files <ou> <folderId>` (the brief's attachments
  plus everything submitted), `brightspace content <ou>` (every Content file in
  module folders, links in links.tsv), `brightspace feedback <ou> <folderId>`
  (grade, comments, feedback files)
- Discussions: `brightspace discuss <ou>` lists forums and topics,
  `brightspace discuss <ou> <forum> <topic>` reads the posts, and
  `brightspace post <ou> <forum> <topic> --subject S --body-file F` posts,
  then reads the post back from Brightspace and prints it (`--dry-run` only
  resolves and stops). Never post to a real topic as a test
- Anything else: `brightspace get /le/1.75/<ou>/<path>`
- An assignment brief (the dropbox instructions, with its Google Doc template
  links and attachments): `brightspace get /le/1.99/<ou>/dropbox/folders/<folderId>`,
  then read `CustomInstructions.Html`. The path starts at `/le`, never
  `/d2l/api/le` (that 404s). folderIds come from the `assignments` op.
  `SubmissionType` 3 means observed in person: nothing gets uploaded, the work
  lives where the brief says (often the master spreadsheet). No `Availability`
  end date means a late upload still goes through.
  A converted Google Doc can drop an image and flatten nested lists. Render it
  with pandoc to standalone HTML, then Playwright `page.pdf`, and count images
  with `pdfimages -list` before handing it over.
- A dropbox upload is not the whole submission when the class grades in a
  shared sheet. Some classes keep a peer eval tab per assignment
  in the master spreadsheet, where each student posts a link. Before calling
  an assignment done, read that tab for the student's row and fill it. Build
  the work IN the template the brief links (copy a classmate's posted copy if
  the template link is missing), as a Google Sheet or Doc set to anyone with
  the link can EDIT. A custom PDF next to an empty row in a template the class gave you
  is a miss, even if the upload went through. Copying a template with
  `gws drive files copy` keeps its merged cells: unmerge the body rows before
  writing, or every value under a merge silently disappears.
- Peer evals: Round 1 is columns D to I, Round 2 is J to O. Write only into an
  empty round. If another student's name is already in that round's evaluator
  cell, use the other round. Never overwrite them.
- Uploading, only on the student's word "submit" for that assignment: POST multipart/mixed
  (a JSON part, then the file) with the d2l cookies and an `X-Csrf-Token` from
  `/d2l/lp/auth/xsrf-tokens` (`referrerToken`). Individual folders take
  `/d2l/api/le/1.75/<ou>/dropbox/folders/<id>/submissions/mysubmissions/`. A
  group folder 404s "Assignment not found" there and takes
  `.../submissions/group/<groupId>/`, trailing slash required (without it, a bare
  404). The groupId comes from `brightspace get /lp/1.43/<ou>/groupcategories/<groupTypeId>/groups/`.
  Check with the `submissions` op after. Never drive the web form in the student's
  Chrome: it takes over their screen.

Course nicknames: read `aliases:` in each ledger file before searching. A short nickname
can match another course's slides first ("POD" can mean a course or "points of difference").

Never call a dropbox upload BLOCKED before trying `brightspace submit --dry-run`. It usually
only needs one Brightspace sign-in, then the submit lands.

Never-dos:

- A place you already know should never take long to find: the first call for anything
  Brightspace is `brightspace due`, never grep, `find` or a screenshot.
- No read opens a window, a tab or a headless
  browser with a Dock icon. A sign-out is a BLOCKED line, nothing more.
- Gmail, Brightspace and the ledger only hold what was written down. When they're silent
  on something the student could have heard in lab or in person (a topic, a presenting week,
  a makeup slot), ask in one line first. Never offer to email the instructor to find it out.
- An attachment is yours to fetch, never the student's to open. Never write "send me the
  rubric" or "open that announcement".

**An attachment is readable and `get` cannot read it.** The announcements op
returns body text only, and `brightspace get <...>/attachments/<id>` dies on
binary ("'utf-8' codec can't decode byte 0x93"), which is what made an agent
hand the chore back. The file ids are in
`brightspace get /le/1.75/<ou>/news/<newsId>` under `Attachments`, and the
bytes come down by navigating Chrome to
`/d2l/le/news/widget/<ou>/FileProvider?newsId=<id>&fileId=<fid>`, which saves
straight to `~/Downloads`. Then `pdftotext` it or Read the image. Rubrics and section
schedules often exist only as attachments.
- A today list covers tonight's prep for tomorrow's first classes too. Run
  `coursework week` next to `coursework today`, list tomorrow morning's meetings (lecture,
  lab, room), any pre-lab or PPE they need tonight, and every school item due in the next
  7 days. A lab whose pre-lab isn't in the ledger still gets a line: check the manual tonight.
- A missed-deadline reopen request goes to the lecture instructor, from the school inbox.
  Draft it, send on the student's yes, then put the Gmail id and the time in that item's
  ledger notes. Write the true reason, never invent a better excuse.
- When an instructor's reply sets a time, the ledger entry says SLOT SET, UNCONFIRMED and
  it goes at the top of every `coursework` read until the student confirms. An instructor
  waiting alone in an office is what happens otherwise.
- A write goes through `brightspace submit`, never the student's Chrome. `open -g` to a
  Brightspace page can still come to the front. When a job has no command yet, build one
  that runs headless before doing the job, never "just this once" in a tab.
- Before listing a ledger item as due, read its `notes`: an unconfirmed slot is said
  as "offered, not confirmed", never as an appointment. Check every quiz, dropbox and
  "overdue" against `brightspace due` and the quizzes op first.

- slop-check scoring 0 doesn't answer "is it slop". Before handing over a graded deck or
  script, read each slide's last line and the closer yourself. Presenter filler gets
  rewritten to end on a concrete moment. After any deck edit, look at the rendered slides again.

A deliverable named "Live" or "v2" usually already exists. Before building anything for
it, read that row's `notes` in the ledger and curl any URL you find. Change a deployed team
site only once the student says so. When they ask for an upgrade, screenshot two or three
of the pages they name as the bar and the current page first, and keep every fact and rubric section.

A quiz's questions 403 until the student opens an attempt, so no tool can
read them first. Ask them to paste the questions; never start an attempt.
When a quiz should exist and `coursework due` doesn't show it, run `coursework check`: a
ledger file with bad YAML can drop out of the list silently.

## When a course shows no files

A zero file count means the pull looked in one place. Some courses keep every deck behind
a Google master sheet linked from Brightspace. Put the sheet id in the ledger as
`master_sheet:` and the pull follows
it: `brightspace-sync files` then also runs

```bash
brightspace-sync decks <CODE> --out ~/coursework/slides --apply
```

which saves every session deck the sheet links as `<WnSn> <title>.pdf` plus a
`.txt` you can read, and a fresh `master.xlsx`. For a course with no master sheet, read the
announcements (`/le/1.67/<ou>/news/`) and homepage links before saying
anything is missing.

## Read the lecture that assigned it before building

Before drafting any graded deliverable, find the session that assigned it
(the master sheet's "Assignment(s) Given" column, or the course calendar),
make sure that deck is on disk, and read it whole. The dropbox brief is a
summary. The lecture is the spec. A deck built from the dropbox brief alone can miss the
real ask, like a storyboard the lecture required. Name the deck and its slide in the build's
SPEC file, or the draft hasn't started. `brightspace-sync refresh` pulls each course's new
files, finds a master sheet from the announcements, pulls its decks, and writes
`deck-index.json`: every deck that names each ledger assignment, the one that assigned it first.

Never do these:
- Build a graded deliverable from the dropbox brief alone.
- Say a lecture "isn't on disk" and stop there. Pull it (`brightspace-sync decks`) in the same turn.

## A practice app covers the whole semester so far

A student asking for exam practice usually doesn't know the earlier material
either. Build every lecture deck posted so far into drills,
chapter by chapter, with the nearest deadline first on the setlist, and pull
the text from the decks themselves (pptx XML, binary .ppt text atoms, lab
manual PDFs) so every item cites its slide. Before calling it done, open
EVERY screen at 1440 and 390 in Chromium and WebKit and check for errors,
blank screens and sideways scroll: the one bug left after per-drill tests
(a rating row 58px too wide) only showed up that way.

## Lecture slides for one course

"Pull the slides for <class>" means:

```bash
brightspace-sync files "<course code>" --out ~/coursework/slides --apply
```

It walks the course's whole Brightspace content tree, downloads every visible
file into `~/coursework/slides/<CODE>/`, and keeps a manifest so a rerun only
fetches what is new. Never hunt the disk first: the full set is one command away.

On a 403 or `BLOCKED:`, run `brightspace whoami` first. If it says Chrome
stopped saving cookies, the student is signed in and only needs to quit and
reopen Chrome. A real sign-out opens nothing: say `BLOCKED: Brightspace needs
a sign-in in Chrome` and they do it when they choose. Never open a tab to
"renew" anything.

## Did it get submitted: the receipt email answers when the API can't

When `brightspace` 403s and the session won't renew, search the student's USC
Gmail for `from:brightspace@usc.edu "Submission receipt"`. Every dropbox upload
sends one naming the folder, the file and the time. No receipt for a folder
means it wasn't submitted through Brightspace, so say that plainly and name the
deadline.

## A lab or study sheet for someone who knows nothing

Open with the big picture in plain words (what the lab is for, the 2 or 3 ideas
every step uses), then give each part one line on what they're doing and why
before its steps. Write it in full English, never chat shorthand. Match the worksheet's
layout: every question word for word with its points, the answer under it.

## A homework list for a performance class carries the material

A list of what to practice or record (guitar videos, a recital set) is used
with the instrument in hand, so each item gets the thing to play under its
title, not just a page number. The class slides usually already hold the book
excerpt: find the slide by its "p.53, Ex. 9-5" label with `pdftotext` per
page, render it with `pdftoppm -r 200`, and crop to the white music area.
Order assignments oldest first, the way they're worked through. Say which items the slides
only show in part.

## The ledger

Lives in `$COURSEWORK_DIR` (default `~/coursework`), plain YAML in git:

```
semester.yml        term dates, drop deadlines, breaks
courses/*.yml       one file per course
syllabi/            the source PDFs, kept so any claim can be re-checked
```

It is read with the `coursework` CLI, which ships with this kit:

```bash
coursework due --days 14      # what is due, soonest first
coursework today              # today's classes and today's deadlines
coursework week               # the days ahead, one block each
coursework attendance         # absences used against the budget
coursework grade BISC --target 90
coursework policy WRIT late   # the late-work rule
coursework ics --out ~/Desktop/semester.ics
coursework check              # validate, loudly
```

**Run the CLI instead of reading the YAML by hand.** It is deterministic, costs
no tokens to think through, and it will not misread a date the way a skim will.
Add `--json` when you need the values rather than the display.

**The CLI never writes.** You and the user edit the ledger; the tool only reads
it. That split is deliberate: deadlines are facts copied from a document, and a
program that rewrites them can quietly disagree with the source.

## Graded writing: the MCQ comparison-draft method

Some users write their own draft first, by hand, and have the agent write a
comparison draft from their decisions. They tell their instructors about it.
When the user says that's what is happening:

- Ask multiple-choice questions for every decision: thesis, angle, order,
  what to cut, the personal line. Batch them, letters only, so the user
  answers in one line ("1D 2A 3C").
- Never write the draft in one shot. Follow "Never one-shot creative work" in
  `.claude/rules/research-the-craft.md`: spec file first, then map verified
  facts onto the model's paragraph jobs, then draft and gate one paragraph at
  a time ("never 1 shot anything creative EVER").
- Write the draft from their picks and the sources. Save it to ~/Downloads and
  log every prompt in the project's PROMPTS-LOG.md.
- When they say put it in the shared doc, put it in the doc, edit in place,
  and read the doc back to confirm.
- Before it goes in a shared doc, read the teammates' sections and run
  `slop-check --essay` on yours. "Rewrite" means it doesn't go in. A draft can score clean
  on the default check and still read as slop to a teammate; `--essay` is the stricter one.
- Asked "is it as good as my teammate's?" or "is it ready?" near a deadline: name the
  weak spots AND fix them in the same turn, then recheck the word cap and
  `slop-check --essay`. Never end on "want me to fix those?".
- Before calling a graded deliverable final, read the assignment's own
  guidelines file and check the draft against every format rule in it,
  references most of all. Guidelines can demand a citation format that "et al." breaks.
  Pull full author lists from PubMed esummary by PMID, since a title search can return
  the wrong paper.
- "Lock in" or "what else do we have" means do the next item, never ask which
  one. Pick by points and due date, say the pick in one line, start it.

Before drafting any argument essay, read the assignment prompt PDF and the
instructor's sample essays in full, and write down the prompt's actual job
(for a "how does this practice discourage engagement" prompt: name ONE
practice, prove OTHER students have the engagement problem, say why it
matters). The thesis has to be something a reader could argue with. The
user's personal story is evidence for that claim and can't stand in for it.
A draft built from outline notes with no prompt or samples read comes back safe, off-prompt
and full of the writer's own growth. Read the prompt and samples first, model the blunt-thesis
sample, and put a sharper claim on trial.

Never-dos:

- Never ask to see their handwritten draft ("Don't be intrusive and ask for
  what I wrote on paper ever").
- Never bring up a course AI policy at all. That's the student's decision.
- Never write an AI disclosure line into a doc or a submission ("Never put an
  ai disclosure line"). The prompt log is the record; disclosing is their call.
- Never ask the MCQs for a group paper before reading the group chat and every teammate's
  messages to the student from the last three days. A pick built from the doc and old notes
  can recommend exactly what the team ruled out in the chat.
- Never hand a team assignment kit over as a file in ~/Downloads only. Plans, scripts and
  call agendas go in a Google Doc, trackers in a Google Sheet, and the reply leads with the
  link. Upload as text/markdown with no emojis: Drive's import turns them into mojibake.

When the writing has to be the user's own words (after a teammate called a
draft slop), skip the comparison draft. Ask a series of MCQs, then an idea to say in their
own words, plus one paragraph that tells them everything they need to know. So:

- Open with one plain paragraph covering the deadline, what's in the doc, what's theirs,
  the bar (the teammate's `slop-check --essay` score) and the core idea.
- Each MCQ gets a one-line "in ur words" prompt after it. The user writes
  the prose; the agent scores each paragraph against the teammate's before it
  goes in.
- Read the doc and the group chat for who owns what before writing MCQs. Ownership moves
  in side messages, so read full message text before building the questions.
- When the student points to an old paper as the model, score it first with `--essay`.
  Take its structure (the reframed thesis, the one-word close read, a job for each source)
  and leave a formal register behind if it scores badly.

## Reading a syllabus into the ledger

**If the school runs Blackboard Ultra, do not start from a PDF.** `course-ingest`
reads every enrolled course, its gradebook with exact due timestamps, its
document bodies and its syllabus file, in one pass, and writes the deadlines to
Apple Calendar. See `references/lms-ingest.md`.

Full procedure, including what to do about the fields syllabi routinely omit:
`references/syllabus-intake.md`. Read it before ingesting a syllabus, not after.

The short version: read the whole PDF, never a skim of the first page. Extract
meetings, instructor, every dated deliverable, the grading breakdown, the
attendance arithmetic, and the late-work schedule. Skip any AI policy text. Write
one `courses/<code>.yml`. Run `coursework check`. Report what the syllabus did
not say, because that list is the set of questions to ask in class.

A lab or section schedule is a syllabus too. Every row in its week-by-week
table (each pre-lab, post-lab, quiz) gets its own ledger row, then count both
sides and they must match. When the student asks what's due tomorrow, read the schedule
table for that week too, not just `coursework due`.

## The textbook

A course textbook is half a million words and does not belong in a session.
`textbook` searches an ingested one and returns passages, not chapters:

```bash
textbook books                              # what is ingested
textbook toc                                # chapters, page spans, lengths
textbook search "participant observation"   # ranked passages, each with a page
textbook search "kula" --chapter 6          # one chapter
textbook glossary reciprocity               # defined terms only
```

Every hit carries the page printed in the book. **Quote the page, not the PDF
page**, for the same reason every deadline carries a `source`: a claim the user
cannot look up is one they have to take on faith, and they will stop checking.

Reading the source PDF instead is the failure to avoid. It burns the session on
one chapter and returns a worse answer than a search that cost four hundred
words.

`textbook ingest` shows its chapter plan and writes nothing. Read the plan before `apply`
files 500 pages under the wrong headings.

## Planning a lock-in when they name only some courses

When the student says "lock in on X and Y tonight", the plan still has to account for
every course, because the ones not named are the ones that blindside them.

- Run `coursework due --days 7` for ALL courses before building any block plan,
  and put every item due in the next 72 hours into the plan or say why it waits.
- A course with `deliverables: []` or `meets: []` is a hole, not a quiet class.
  Pull its schedule (`brightspace-sync files "<course>" --out ~/coursework/slides --apply`)
  and read the course schedule PDF before saying the week is clear.

A course with no deliverables in the ledger can hide a midterm two days out, so check it.

Before any hour-by-hour block plan, read the day's calendar first and build the blocks around
what is already booked. Then put the plan on the practice app's home screen when one exists,
so they can close the tab.

## "Do my post": check whether it's already done, first call

When the student asks to do a discussion post or anything else that might be finished,
the first call answers whether it already exists: the ledger row, then
`brightspace discuss <course> <topic>` for their own post. Name the likely assignment from
what's due, then look for their name in that topic. Say the blocker the moment it appears,
in the same turn, and don't keep digging quietly.

## Before handing an assignment to another session, check what already exists

A ledger row that says `todo` is not proof the work hasn't started. Before a brief
says "build", "deploy" or "draft", look for the artifact: grep `~/code` and
`~/Downloads` for the assignment and course name, check Railway and Vercel for a
live URL, and read the row's notes. If something exists, the brief says "find
it, check it against the rubric, upgrade it in place", never "build".

## Answering questions about the semester

- **"What's due?"** `coursework due`. Do not editorialize the list into a plan
  unless asked; the list is usually the answer.
  The ledger only knows what got copied into it, so "any more hw this week" also
  gets `brightspace due` and `brightspace news --days 30`, including every
  attachment, and the newest class slides. A date can live only in an image on an
  announcement. Never say "clear" off the ledger alone.
- **"Get this assignment ready."** Read `brightspace instructions <course> <folder>`
  and open every `linked:` line first, before judging the work against notes.
  A22's bar sat in a linked Google Doc that refused a single email field.
  A team text dropbox has no API route (`submissions/group` answers 404): type
  into the "Text Submission" editor on `folder_submit_files.d2l` headless, press
  Submit, then read the submission back.
- **"What should I work on?"** Rank by deadline distance times weight, then say
  the one thing to start now. Not a schedule for the whole week: the next block.
- **"Can I skip Wednesday?"** `coursework attendance <course>` and quote the
  real cost. In a labor-contract course the third absence can be a full grade
  step, and a doctor's note may not excuse it. This is arithmetic, so do the
  arithmetic instead of offering encouragement.
- **"How am I doing?"** `coursework grade`. For a contract-graded course the CLI
  refuses to produce a number and points at the policy, which is correct: read
  `references/grading-models.md` and count infractions against the step table
  instead of averaging scores that do not exist.
- **"I'm behind."** Triage, do not motivate. What is unrecoverable (a missed exam
  with no makeup), what is cheap to save (a late ancillary assignment worth one
  step), what is already sunk. Then one action.

## Keeping it true

The ledger goes stale in exactly three ways, and all three are silent:

- **A date moves in class** and the PDF still says the old one. When the user
  mentions a change, update the ledger in the same turn and set `source` to
  "announced in class YYYY-MM-DD".
- **Work gets done** and stays marked `todo`, so `due` keeps shouting about it.
  (A semester can opt in to `assume_done_after_days: N` in semester.yml, which
  reports anything N days past due as `assumed-done`. It is off by default.)
  Flip `status: done` as things land. **Before calling anything overdue, check
  the LMS rather than asking.** Most systems will say, per student, whether a
  thing was submitted and exactly when; `references/lms-ingest.md` has the D2L
  endpoint. Asking surfaces what they happen to remember, which is the big
  assignment, not the small one sitting on the same line of the syllabus.
- **A date moves in an announcement or a class slide** and the ledger still
  carries the syllabus or prompt-PDF date. Before calling anything due on a
  day, read the last two weeks of announcements (`/le/1.67/<ou>/news/`, full
  Body) and the newest class deck's agenda slide.
- **A sign-up sheet is not the whole record.** Before calling a conference,
  meeting or extension missed, search the student's school inbox for the instructor's
  address from the last 14 days. A reschedule can be sitting in an unread reply.
- **An absence happens** and `absences.used` never moves. Increment it when the
  user says they missed a class. This is the field that decides a grade step and
  nobody remembers it in November.

Run `coursework check` at the start of any session that touches school. It
reports deadlines with no source, past-due items still open,
and grading weights that do not sum to 100.

## References

| File                            | Read when                                                                                                              |
| ------------------------------- | ---------------------------------------------------------------------------------------------------------------------- |
| `references/syllabus-intake.md` | Ingesting a syllabus into the ledger                                                                                   |
| `references/grading-models.md`  | Weighted, points-based, or labor-contract grading math                                                                 |
| `references/lms-ingest.md`      | Reading the term straight out of the LMS (Blackboard Ultra, D2L Brightspace), and checking what was actually submitted |

## Registration and advisor questions (USC)


- A USC registration appointment is when the window OPENS. It stays open through the add deadline (Jan 29 for Spring 2027). Lead with that line, then the exact time.
- Registering, or a checkout that failed: read `references/webreg-registration.md` first (no partial checkout, D clearance, GE codes, RMP picks).
- Any question about which GEs or major requirements are left: read STARS first, never infer from notes or an advisor email. ExperienceUSC > My Academics > View STARS Report opens stars.usc.edu in a new tab, readable as text once signed in.
- Before repeating anything an advisor said (a promise, a contact, a waiver), search the inbox for their recap email and quote it.
- GE core literacies A to F must be taken in residence at USC, which makes a GE-B or GE-C waiver unlikely. Register the GE anyway, since dropping is refundable until the add deadline.
- WebReg holds only show at /Restrictions and /Checkout. A "mandatory advisement requirement" there blocks Register even when the appointment is open. Check Checkout before saying the student can register, and ask the advisor to lift it in the same turn.
- WebReg course lists (/Courses?Program=XXX) are collapsed accordions. Clicking an Add button inside a collapsed row does nothing and reports no error. Expand the course header first, click Add, confirm the button reads "Added to Course Bin", then read /CourseBin.
- Read each section's PRE-REQUISITES line before picking it.

### Rearranging a schedule

- Pull the whole term from classes.usc.edu (`/api/Programs/TermCode`, then `/api/Courses/CoursesByTermSchoolProgram` per program; `geCode` 31 = B, 32 = C) and check every candidate's sections for discussions. A lecture that fits TTh can still add a Friday discussion.
- A course counts as B+G only if its geCode is 31 AND it's listed with a "gw" suffix on Dornsife's double-count page. A "gw" with code 30 or 32 is A+G or C+G.
- Give the options as numbered day timelines, at most 3: the times, when they're done, what it costs (extra day, prof RMP), then one pick. Never a wall of section ids and discussion numbers on the first pass.
- Swapping a registered class: add the new section first, then drop the old one, so a failed add never loses the seat.
