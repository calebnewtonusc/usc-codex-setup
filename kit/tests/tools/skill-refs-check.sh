#!/bin/bash
. "$(dirname "$0")/_lib.sh"
mkdir -p s/a; printf -- '---\nname: a\ndescription: x\n---\nsee `references/x.md`\n' > s/a/SKILL.md
ok 'catches a dangling path' "skill-refs-check s | grep -q 'path:'"
mkdir s/a/references; echo x > s/a/references/x.md
ok 'passes once it exists' "skill-refs-check s >/dev/null"
ok 'the kit skills are clean' "skill-refs-check '$HERE/claude/skills' >/dev/null"
exit $fail
