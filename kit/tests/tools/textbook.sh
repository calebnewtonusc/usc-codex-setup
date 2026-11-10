#!/bin/bash
. "$(dirname "$0")/_lib.sh"
mkdir -p coursework/texts/t
ok 'help runs' "textbook --help >/dev/null"
exit $fail
