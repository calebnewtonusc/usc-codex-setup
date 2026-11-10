#!/bin/bash
. "$(dirname "$0")/_lib.sh"
ok 'registers and lists' "tabs register --session s1 --runtime claude 'cutting the reel' >/dev/null && tabs list | grep -q 'cutting the reel'"
ok 'ends' "tabs end --session s1 >/dev/null"
exit $fail
