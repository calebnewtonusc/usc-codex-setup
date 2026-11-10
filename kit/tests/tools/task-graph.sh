#!/bin/bash
. "$(dirname "$0")/_lib.sh"
printf '{"version":1,"nodes":[{"id":"a","deps":[]}]}' > p.json
ok 'bad plan fails plainly' "! task-graph --state s.json --plan nofile init 2>/dev/null"
exit $fail
