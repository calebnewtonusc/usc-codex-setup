#!/bin/bash
. "$(dirname "$0")/_lib.sh"
mkdir -p .claude/projects/p; printf '%s\n' '{"type":"user","message":{"role":"user","content":"wtf this is broken"}}' > .claude/projects/p/s.jsonl
ok 'help runs' "corpus --help | grep -q usage"
exit $fail
