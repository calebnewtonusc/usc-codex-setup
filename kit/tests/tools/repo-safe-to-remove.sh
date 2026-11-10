#!/bin/bash
. "$(dirname "$0")/_lib.sh"
mkdir r; git -C r init -q
ok 'a repo with no remote is kept' "! repo-safe-to-remove r >/dev/null 2>&1"
exit $fail
