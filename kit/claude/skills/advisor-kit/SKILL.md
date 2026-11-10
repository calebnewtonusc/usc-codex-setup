---
name: advisor-kit
description: "Package what you've built into a private repo an advisor, mentor or collaborator can use for their own work, built from every word of the call. Use when someone says 'add me to your repo' or 'share what you've got'."
triggers: >-
  Use when someone says 'add me to your repo', 'share what you've got', or the user wants to help a mentor, advisor or collaborator any way they can.
---

# Advisor kit

Someone who runs something gets more from a repo they can clone today than from a list of
links. Build it around what they said, not what you happen to have.

## Never

- Never work from a call summary or the first page of a transcript. Meeting tools page long
  transcripts, so keep reading until you've got every word.
- Never guess who a name is. Ask if there's any doubt.
- Never scope it to what they literally asked for. Map every problem they named on the call
  to something you can hand them.
- Never ship private material. No personal notes, other people's names or paths from your
  own machine. Grep the repo for names and `~/` before pushing. Third-party skills keep
  their LICENSE.

## Do

1. Read the full transcript, then write `SPEC.md`: each thing they said (quoted) becomes
   one deliverable.
2. `PLAN.md`: the pieces, the files each one writes, a check for each.
3. Build the docs and skills, then read each doc once as the person receiving it.
4. If a service is part of it, deploy a demo with no secrets on it and read the domain back
   after renaming. A taken name can return success and change nothing.
5. Make the repo private. A collaborator invite on a personal account grants write and shows every
   file, so name in one line what private material the repo holds before you invite.
   `permission=pull` fails with a 422 on a personal repo; use `push`, then confirm the invite
   through the API. For a trial, send a `git archive` zip with the private files left out.
6. Anything the kit posts to a chat tool or renders as HTML escapes outside text like titles,
   file names and URLs. A title can page a whole team.
7. Every action item from the call goes in `work-ledger`.
