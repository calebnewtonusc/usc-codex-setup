---
name: find-email
description: "Find a real email address for someone the user knows: a friend, mentor, classmate or old teammate. Use when building a cc or bcc list, an update email, or when the user asks what someone's email is."
---

# Find an email

Most friends only ever text from a phone number, so the obvious places come back
empty. The address is usually sitting in one of seven places. Check all of them
before telling the user it can't be found, and never fill the gap with a guess.

## Never

- Never give an address you didn't see. A guess is a bounce, or a stranger.
- Never use an address you only saw once on someone else's email for a list. A cc can be
  a shared or work inbox they wouldn't want used.
- Never send someone who left a school to their school address. High school addresses
  are dead after graduation too.
- Never match on a first name. Ask.

## The seven places, in order

1. Contacts with an email: the AddressBook databases under
   `~/Library/Application Support/AddressBook/Sources/*/AddressBook-v22.abcddb`,
   table `ZABCDEMAILADDRESS` joined to `ZABCDRECORD`.
2. iMessage threads that run on an email address. People who iMessage from an
   Apple ID show up as `handle.id` with an `@`. On 10/31 this found 152 handles,
   most not saved to any contact.
3. Their own texts, if the user says to look: search that thread in Messages for an `@`.
   People paste their email when someone asks.
4. Gmail headers: `search_threads` with the name, then read `to`, `cc` and
   `bcc`. Calendar invites land here too, with every attendee's address.
5. Git commit authors across `~/code`, only in repos the user also committed
   to (otherwise you get every open source author). Sometimes a person's only
   findable email is one commit on a shared project.
6. GitHub: `gh api "search/commits?q=author:<login>"` for anyone who's a
   collaborator. School and personal addresses both turn up here.
7. Group chats: list a chat's members (`chat_handle_join`) to get everyone in a
   friend group at once, then run steps 1 to 6 on each.

Whatever's left after all seven only texts from a phone. Say so in one line and
give the user a "what's ur email" text to send.

## Keep the result

When the list is people the user wants to stay close to, save it to the brain
(`~/brain/`, one row per person: name, email, relationship), so the next update doesn't start
from scratch.
