#!/bin/bash
. "$(dirname "$0")/_lib.sh"
ok 'help runs' "reddit --help >/dev/null"
ok 'library resolves from the install' "/usr/bin/python3 '$B/reddit' --help | grep -qi reddit"
exit $fail
