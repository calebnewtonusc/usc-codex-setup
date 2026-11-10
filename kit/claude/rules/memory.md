# Memory

`~/brain` is what you know about the user. Read `ME.md` and `NOW.md` there at the start of real work.

Write to it in the same turn something changes, without being asked: what they're working on and what's broken in `NOW.md`, collaborators in `PEOPLE.md`, recurring chores in `LOOPS.md`, who they are in `ME.md`. Only write that something's done after you've seen it happen. When they say something that disagrees with a file, they're right, so fix the file.

When they correct you, save it in the same turn with `brain lesson "<what happened>" --rule "<what to do next time>"`, or a test if a test can catch it. That writes `~/brain/lessons/YYYY-MM-DD-slug.md`. The learn-from-corrections skill has the rest. A correction that only lives in a chat is lost, and the lesson-check hook sends the reply back when one does. A one-off with nothing to carry forward gets "No new lesson:" and why.

It comes back on its own: brain-recall reads each message and adds the matching notes when the match is real. To look on purpose, run `brain ask "<question>"`. `brain list` shows the lessons. It matches words, not meaning, so write a rule in the words you'd use when the problem comes up again.

ask-capture keeps what they ask in `~/brain/asks.jsonl`, on this Mac only, with keys blanked, so a request that got answered and dropped can still be found with `brain asks`. `kit off ask-capture.sh` stops it.
