#!/bin/bash
. "$(dirname "$0")/_lib.sh"
discovery template roi > w.csv
ok 'template has the columns' "head -1 w.csv | grep -q runs_per_week"
ok 'roi reads its own template' "discovery roi w.csv >/dev/null"
ok 'roi needs a real file' "! discovery roi nofile.csv 2>/dev/null"
exit $fail
