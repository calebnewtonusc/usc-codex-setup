#!/bin/bash
. "$(dirname "$0")/_lib.sh"
mkdir -p .claude/projects/p; printf '%s\n' '{"type":"user","sessionId":"s1","cwd":"/x","timestamp":"2026-11-01T10:00:00Z","message":{"role":"user","content":"the purple elephant ghp_abcdefghijklmnopqrstuvwxyz123456"}}' > .claude/projects/p/s1.jsonl
ok 'finds a word in a past session' "agent-history search elephant | grep -q elephant"
ok 'redacts a token' "! agent-history search elephant | grep -q ghp_abcdefgh"
ok 'a miss finds nothing' "! agent-history search zebrafishnothing | grep -q zebrafishnothing"
exit $fail
