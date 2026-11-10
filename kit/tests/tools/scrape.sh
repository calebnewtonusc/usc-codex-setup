#!/bin/bash
. "$(dirname "$0")/_lib.sh"
ok 'syntax' "bash -n '$B/scrape'"
ok 'help runs without building' "scrape --help | grep -qi markdown"
exit $fail
