#!/bin/bash
export PATH="$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin:$PATH"
# UserPromptSubmit. When a YouTube link is in the message, tells Claude how to read it.
#
# Why it exists: without this Claude tries a web fetch, which returns no transcript, or says
# it can't watch videos. Silent unless there's a real link and yt-dlp is installed, so it
# costs nothing on every other message.
INPUT="$(cat)"
case "$INPUT" in *youtu*) ;; *) exit 0 ;; esac
command -v yt-dlp >/dev/null 2>&1 || exit 0
command -v jq >/dev/null 2>&1 || exit 0
PROMPT="$(printf '%s' "$INPUT" | jq -r 'if type == "object" then (.prompt | if type == "string" then . else "" end) else "" end' 2>/dev/null)"
printf '%s' "$PROMPT" | grep -iqE '(youtube\.com/(watch|shorts/|live/|embed/|v/|@|c/|channel/|user/|playlist)|youtu\.be/)' || exit 0
if printf '%s' "$PROMPT" | grep -iqE 'youtube\.com/(@|c/|channel/|user/|playlist)'; then
  MSG="The message has a YouTube channel or playlist, which is a lot of videos. List them first with yt-dlp --flat-playlist --print title \"<url>\" to see the scope, and don't web fetch it."
else
  MSG="The message has a YouTube link, and you CAN read it. For what's said, pull captions into a scratch folder: yt-dlp --skip-download --write-auto-subs --write-subs --sub-format vtt --sub-langs \"en.*\" -o \"%(id)s\" \"<url>\". For the picture itself, save it with grab \"<url>\" and use the study-a-film skill. Don't web fetch a YouTube link, it returns no transcript, and don't say you can't watch videos. Summarize rather than repeating long stretches."
fi
MSG="$MSG" jq -n '{hookSpecificOutput: {hookEventName: "UserPromptSubmit", additionalContext: env.MSG}}'
exit 0
