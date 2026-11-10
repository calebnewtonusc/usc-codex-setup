#!/bin/bash
. "$(dirname "$0")/_lib.sh"
printf 'name,email\nAcme Corp,a@x.co\nCorp Acme,a@x.co\nZeta Inc,z@y.co\n' > r.csv
ok 'joins reordered names' "graph-fuse r.csv --on name --support email --json | grep -q Acme"
ok 'no such file fails' "! graph-fuse nofile.csv --on name 2>/dev/null"
exit $fail
