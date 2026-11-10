#!/bin/bash
. "$(dirname "$0")/_lib.sh"
ok 'unlinked folder stops plainly' "! railway-connect 2>/dev/null"
exit $fail
