#!/bin/bash
. "$(dirname "$0")/_lib.sh"
ok 'help says what it does' "higgsfield-shot --help | grep -qi priced"
ok 'stops plainly with no higgsfield' "! higgsfield-shot n m --dry >/dev/null 2>&1"
exit $fail
