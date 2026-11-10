#!/bin/bash
. "$(dirname "$0")/_lib.sh"
case-study template > s.json
ok 'template is json' "/usr/bin/python3 -c 'import json;json.load(open(\"s.json\"))'"
printf '{}' > bad.json
ok 'refuses an empty story' "! case-study build bad.json 2>/dev/null"
exit $fail
