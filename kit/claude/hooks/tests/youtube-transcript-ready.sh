# Sourced by test-hooks.sh.
printf '#!/bin/bash\nexit 0\n' >"$CX/yt-dlp"; chmod +x "$CX/yt-dlp"
CX_OLD="$PATH"; PATH="$CX:$PATH"
yt() { jq -n --arg p "$1" '{prompt:$p}'; }
expect_out youtube-transcript-ready.sh says "a watch link" 'CAN read' "$(yt 'what does this say https://www.youtube.com/watch?v=dQw4w9WgXcQ')"
expect_out youtube-transcript-ready.sh says "a short link" 'CAN read' "$(yt 'https://youtu.be/dQw4w9WgXcQ')"
expect_out youtube-transcript-ready.sh says "a channel is a bulk job" 'flat-playlist' "$(yt 'https://youtube.com/@somechannel')"
expect_out youtube-transcript-ready.sh quiet "the word youtube" 'CAN read|flat-playlist' "$(yt 'should I post on youtube or vimeo')"
PATH="$CX_OLD"
