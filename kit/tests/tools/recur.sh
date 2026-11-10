#!/bin/bash
. "$(dirname "$0")/_lib.sh"
mkdir -p brain/lessons .claude/projects/p; printf -- '---\ndescription: never export video at the wrong frame rate\n---\nframe rate mismatch\n' > brain/lessons/frame-rate.md
touch -t 202601010000 brain/lessons/frame-rate.md
/usr/bin/python3 -c "import json,datetime;print(json.dumps({'type':'user','timestamp':datetime.datetime.utcnow().strftime('%Y-%m-%dT%H:%M:%SZ'),'message':{'role':'user','content':'wrong frame rate again on the export video'}}))" > .claude/projects/p/s.jsonl
ok 'finds the repeat' "recur --json | grep -q frame-rate"
ok 'evidence for one lesson' "recur frame-rate | grep -qi 'frame rate'"
ok 'no lessons is fine' "KIT_RECUR_DIRS=nofolder recur >/dev/null"
exit $fail
