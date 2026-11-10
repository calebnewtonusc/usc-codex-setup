#!/bin/bash
. "$(dirname "$0")/_lib.sh"
ok 'finds an app' "oss-apps search video --limit 3 | grep -qi video"
ok 'the data travels with it' "oss-apps stats | grep -q ."
ok 'build explains a missing builder instead of crashing' "oss-apps build 2>&1 | grep -q 'without its builder'; ! oss-apps build 2>&1 | grep -q NameError"
exit $fail
