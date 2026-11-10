#!/bin/bash
. "$(dirname "$0")/_lib.sh"
ok 'syntax' "! command -v node >/dev/null || node --check '$B/peel'"
exit $fail
