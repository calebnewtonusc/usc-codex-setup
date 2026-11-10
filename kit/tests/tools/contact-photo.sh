#!/bin/bash
. "$(dirname "$0")/_lib.sh"
ok 'bad use says how' "! contact-photo 2>&1 | grep -q nothingreal && contact-photo 2>&1 | grep -q usage"
exit $fail
