#!/bin/bash
. "$(dirname "$0")/_lib.sh"
ok 'syntax' "bash -n '$B/chrome-js'"
exit $fail
