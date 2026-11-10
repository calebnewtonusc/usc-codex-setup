#!/bin/bash
. "$(dirname "$0")/_lib.sh"
mkdir notes; echo 'call sheet for day one' > notes/a.txt
ok 'prepares a folder' "ingest notes --out out >/dev/null && grep -rq 'call sheet' out"
ok 'no such source fails' "! ingest nofolder 2>/dev/null"
exit $fail
