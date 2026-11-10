#!/bin/bash
. "$(dirname "$0")/_lib.sh"
ok 'help runs' "context-budget --help | grep -q usage"
ok 'runs with no transcripts' "context-budget usage --json >/dev/null"
exit $fail
