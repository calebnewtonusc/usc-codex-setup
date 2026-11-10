#!/bin/bash
. "$(dirname "$0")/_lib.sh"
mkdir -p s/good s/bad; printf -- '---\nname: good\ndescription: fine\n---\n' > s/good/SKILL.md; printf 'no frontmatter\n' > s/bad/SKILL.md
ok 'catches a bad skill' "! skill-frontmatter s >/dev/null 2>&1"
rm -r s/bad
ok 'passes a good one' "skill-frontmatter s >/dev/null"
exit $fail
