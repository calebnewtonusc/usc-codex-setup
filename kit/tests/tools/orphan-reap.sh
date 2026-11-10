#!/bin/bash
. "$(dirname "$0")/_lib.sh"
ok 'lists without killing' "orphan-reap >/dev/null"
exit $fail
