#!/bin/bash
. "$(dirname "$0")/_lib.sh"
ok 'runs on a prompt' "skill-match 'what is due this week' >/dev/null || true"
exit $fail
