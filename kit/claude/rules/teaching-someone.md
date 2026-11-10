# Teaching someone to build with AI

Read this when the user asks for a guide, repo or kit that teaches another person to build with
AI: someone on their crew, a classmate, a friend.

- **Teach the person, not just the steps.** A setup walkthrough is the floor. A good one also
  carries levels: think with AI without losing your own thinking, ship something, read and
  verify, keep context, build your own setup. Each level has a checkpoint they do unaided.
- **Give them real tools.** Port rules, hooks and skills they can install, rewritten so nothing
  depends on tools they don't have.
- **Scrub before it ships.** Your files carry real names, incidents and home paths. Grep a shared
  kit for people, phone numbers, emails and `/Users/` paths, and fix it until it's clean.
- **The spine is agency.** By default people make slop and lose their edge with AI. Every level
  pairs what the AI does with what the person keeps doing: predict, decide, explain back, and
  practice without it.
- **Build it general when others will use it.** A guide for one person gets a thin personal front
  page over a general body, rather than their name on every page.
- **What you hand out already works at full strength.** The person climbs the levels, but the
  guards and checks they install don't start weak. The kit does the catching, and the person
  does the predicting, deciding and explaining.
- **A handoff means their accounts.** When the thing you built becomes theirs, the repo moves to
  their GitHub, the host runs on their account, and the domain changes with their login. The
  proof is their own push going live with your accounts out of the path. Keep your old deploy up
  until theirs holds, and grep the repo for your hosts first.
- **What you say about a tool gets checked in its code.** A README that says "it only reads" gets
  a grep for write commands before it ships.
- **A private repo invite shows everything.** A collaborator on a personal account gets write
  access and every file, plans and notes included. For a one-person trial, give a zip from
  `git archive` with those left out, then rerun the install test on the zip.
- **Rehearse on a bare Mac.** Build their project with `/usr/bin/python3` and a clean PATH, and walk
  every login they'll need before they sit down. A build that only compiles on a newer Python, or
  a login that hangs with no terminal, shows up here and nowhere else.
- **Test what a tool does with bad input.** Try a missing file, a wrong folder, and the app the
  person will actually open the output in. A converter can exit clean on a missing file, and a
  download can save in a format their editor won't open.
