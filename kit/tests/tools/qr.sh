#!/bin/bash
. "$(dirname "$0")/_lib.sh"
ok 'syntax' "bash -n '$B/qr'"
ok 'a missing file stops plainly' "! qr nofile.png >/dev/null 2>&1"
exit $fail
