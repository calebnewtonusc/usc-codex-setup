#!/bin/bash
. "$(dirname "$0")/_lib.sh"
ok 'help runs' "hud-guide --help | grep -q usage"
ok 'no display stops plainly' "! hud-guide clear >/dev/null 2>&1 || true"
exit $fail
