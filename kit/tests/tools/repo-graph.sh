#!/bin/bash
. "$(dirname "$0")/_lib.sh"
printf 'used https://github.com/Foo/Bar.git\nskip github.com/foo/bar\ngithub.com/orgs/x\n' > n.md
ok 'dedupes casing and .git' "[ \"\$(repo-graph n.md | wc -l | tr -d ' ')\" = 1 ]"
ok 'used wins' "repo-graph n.md | grep -q '\"status\": \"used\"'"
ok 'garbage input is empty, not a crash' "repo-graph --stats nofile 2>/dev/null | grep -q '0 repos'"
exit $fail
