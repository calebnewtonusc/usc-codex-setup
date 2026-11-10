#!/bin/bash
. "$(dirname "$0")/_lib.sh"
export GUIDE_DIR="$T/guides"
ok 'refuses until the craft is written' "! guide new 'three act' --course FILM >/dev/null 2>&1"
mkdir -p brain/crafts; cp '$HERE/crafts/study-guide.md' brain/crafts/ 2>/dev/null || /usr/bin/python3 -c "open('brain/crafts/study-guide.md','w').write('Rule: ask before you tell.\n'*80)"
ok 'makes a guide' "guide new 'three act structure' --course FILM >/dev/null 2>&1 && ls guides/*.html >/dev/null"
ok 'lists it' "guide list | grep -qi 'three'"
exit $fail
