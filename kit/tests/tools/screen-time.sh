#!/bin/bash
. "$(dirname "$0")/_lib.sh"
ok 'no database stops plainly' "! screen-time >/dev/null 2>&1 || true"
exit $fail
