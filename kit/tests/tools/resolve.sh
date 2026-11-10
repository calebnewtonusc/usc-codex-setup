#!/bin/bash
. "$(dirname "$0")/_lib.sh"
mkdir brain; echo 'Sam Reed lives at 100 Main St, Austin, TX 78701' > brain/PEOPLE.md
ok 'finds a note about them' "resolve 'address' --about 'Sam Reed' --json | grep -q '100 Main St'"
ok 'nothing found says ask' "resolve 'phone' --about 'Nobody Here' | grep -q 'Ask'"
exit $fail
