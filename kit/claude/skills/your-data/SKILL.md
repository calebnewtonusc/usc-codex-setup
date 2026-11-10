---
name: your-data
description: "Decide what Claude may read on this Mac, then get it in. Use after install, for what can you see, which permissions and why, or for files, notes, calendar, mail, LinkedIn or a Takeout export."
triggers: >-
  Decide what Claude is allowed to read, then get it in. Use when somebody has just installed this and doesn't know where to start, asks what it can see or read, asks which permissions it needs or why macOS is prompting, wants to bring in files, notes, calendar, mail or a LinkedIn export, or asks what to do with a Google Drive or Takeout export. Also use when a question couldn't be answered because the data was never brought in.
---

# Getting your stuff into this

You may have never opened a terminal. You've got a laptop with years of stuff on it and no
idea what's safe to hand over.

**Ask what they want to share before you take anything.** Consent first isn't politeness
here. Somebody who feels surprised by what got read will turn it off, and they'd be right to.

## 1. Offer the menu, in their words

Say what each one gives them, not what it is technically. Let them pick any subset, in any
order, and let them say no to anything. Offer only what's relevant to their goal: a folder
of files, calendar, notes, mail, a LinkedIn export. They can use the kit with none of these.

A local file doesn't mean local-only processing: anything placed in a hosted agent's context
goes to that provider. Say where it actually goes before reading a new source. Agreeing to
one source isn't agreeing to others.

## 2. Guide the permission, don't hand them a list

Every one of these needs macOS to grant access, and the prompts are confusing. Say what will
appear before it appears.

- **Messages, Mail and other protected folders** need **Full Disk Access** for the app actually
  running the read (the editor or terminal). Open the pane yourself:
  `open "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_AllFiles"`.
  Add the app, then quit and reopen it. **The reopen is the part everybody misses**, and
  without it the grant silently does nothing.
- **Calendar, Reminders, Notes** each throw their own prompt the first time.
- **Screen reading and clicking** need Accessibility and Screen Recording. `peekaboo permissions`
  shows both, and the `mac-permissions` skill has the details.
- If something worked yesterday and not today, it's almost always the terminal being replaced
  by an update and losing its grant.

## 3. Files: zip the folders, skip the big stuff

For Google Drive, iCloud, Dropbox or a Takeout export, the goal is **a place to look things
up**, not an index of everything.

What helps: leases, insurance, tax documents, contracts, school records, scripts, treatments,
call sheets, anything you'd otherwise dig for.

What to leave out: video, raw footage, raw photos, project files, anything over about 25MB.
Those cost hours of download and answer nothing.

1. In Drive, select the folders worth keeping and download them. Drive zips a folder
   automatically.
2. Make `~/life-reference/` and unzip into it, one folder per area: `school`, `film`, `money`,
   `housing`, `legal`.
3. Tell them where it is and stop. **There's nothing to import.** Claude can open and search
   that folder directly when a question needs it, which is why the structure matters more
   than any import step. `ingest` turns a messy pile into readable text if that's needed.

Name files like a person would search for them. `2026-lease-signed.pdf` beats
`Scan_20260114.pdf`, and renaming twenty files is worth more than importing two thousand.

## 4. The LinkedIn export

They have to request it: LinkedIn, Settings, Data Privacy, Get a copy of your data. Pick **the
larger archive**, not just connections. It arrives by email in minutes to a day. Keep old
exports: two exports three months apart show who changed jobs.

## 5. What to say when they ask "what now"

The value shows up on the second visit, not the first. So after bringing something in, show
them one thing that was already true and they'd lost: a file they couldn't find, a deadline
in a PDF. One concrete result beats a tour of the features.

**Never build a habit that depends on them logging activity.** Every system like that dies.

## The things to refuse

- **Don't read something they didn't agree to**, even when the permission already happens to
  be granted.
- **Don't read a folder of somebody else's material** because it was in the same export.
- If they ask for something that isn't supported, say so plainly.
