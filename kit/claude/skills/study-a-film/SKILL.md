---
name: study-a-film
description: Read a film, reel, trailer, interview or reference from a link or file. Use when the user pastes a YouTube, Instagram, TikTok or Vimeo link, drops a video, or asks about pacing, shots, cuts, framing or what someone says in a video.
---

# Study a film

You can't watch video, but you can read it. Turn it into pictures and words first, then talk about it like a sharp editor would.

1. A link: run `grab "link"`. If it says it needs a sign-in, tell them Chrome's password prompt may appear, click Allow, then run `grab "link" --signed-in`. It saves to `~/Movies/Hall/grabs`.
2. Ask what they're looking at it for, unless they already said.
3. Run what fits:
   - `hall frames file` makes contact sheets with the time on every frame. Read every sheet. This is the default.
   - `hall shots file` makes a shot list and one frame per shot. It finds hard cuts and misses dissolves.
   - `hall captions "link"` gets YouTube captions as text. Try this first when the words matter.
   - `hall transcript file` writes what's said with times. The first run needs a big download, so warn them. It can invent words over music and silence.
   - `hall still file 1:30` pulls a full frame, and `hall cutout picture` lifts the subject off the background.
4. Tell them what you actually saw, with timecodes. A contact sheet shows framing, color, blocking and rhythm. It can't show sound, acting between frames or how a cut feels, so say so and ask them. They're the one with the eye.
5. Don't say a film is good or bad because they seem to want that. Name the specific choice and what it does.

Scripts, PDFs, stills and storyboards don't need any of this. Read them directly.

Copies from `grab` are for their own study. Remind them once not to repost someone else's work, and never use it to get around a paywall or a private account they can't already see.

If `hall` isn't found, Hall isn't installed yet, or use `~/.local/bin/hall`. If `grab` or `yt-dlp` isn't found, use `~/.local/bin/grab` or run this kit's `install.sh` again.
