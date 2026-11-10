#!/bin/bash
. "$(dirname "$0")/_lib.sh"
printf '[a](b.md)\n' > a.md
ok 'catches a broken link' "! linkcheck . >/dev/null"
echo hi > b.md
ok 'passes once it exists' "linkcheck . >/dev/null"
exit $fail
