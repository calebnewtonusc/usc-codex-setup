#!/bin/bash
. "$(dirname "$0")/_lib.sh"
ok 'help runs' "ux-learning --help | grep -q validate"
exit $fail
