#!/bin/bash
. "$(dirname "$0")/_lib.sh"
ok 'imports its helper' "ux-policy --help >/dev/null"
exit $fail
