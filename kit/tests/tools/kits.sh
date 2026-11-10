#!/bin/bash
. "$(dirname "$0")/_lib.sh"
mkdir -p code/appeal-kit; printf 'name: appeal-kit\ndomain: appeals\nuse-when: a grade appeal\nstatus: ready\n' > code/appeal-kit/.kit
ok 'runs' "kits >/dev/null"
exit $fail
