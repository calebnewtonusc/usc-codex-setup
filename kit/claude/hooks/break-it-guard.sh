#!/bin/bash
export PATH="$HOME/.local/bin:$PATH"
# Stop hook. A reply that says the work is done gets attacked before it stands.
#
# It only fires on a done claim (done, shipped, pushed, finished, live, all pass),
# and only when this turn wrote files inside a git repository. Then `break-it stop`
# checks the added lines for TODOs and swallowed errors, whether anything really ran
# after the last change, whether the files are committed, whether a changed hook is
# the copy that actually runs, and matches each claim in the reply to what ran.
#
# It reads and never runs code. A full `break-it run` receipt for this exact tree
# lets the reply stand. Notes in ~/brain, Downloads and Movies don't count as a change.
command -v break-it >/dev/null 2>&1 || exit 0
command -v python3 >/dev/null 2>&1 || exit 0
exec break-it stop
