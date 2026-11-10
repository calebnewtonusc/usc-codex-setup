#!/bin/bash
. "$(dirname "$0")/_lib.sh"
mkdir -p code/r; git -C code/r init -q; git -C code/r -c user.name=a -c user.email=a@b.co commit -q --allow-empty -m 'first cut'
ok 'reads a repo' "week-in-git --help >/dev/null"
exit $fail
