#!/bin/bash
. "$(dirname "$0")/_lib.sh"
ok 'says what is missing' "platforms | grep -q GitHub"
ok 'json parses' "platforms --json | /usr/bin/python3 -c 'import json,sys;json.load(sys.stdin)'"
ok 'a token never prints' "/usr/bin/python3 -c 'import importlib.machinery as m,importlib.util as u;l=m.SourceFileLoader(\"p\",\"$B/platforms\");s=u.spec_from_loader(\"p\",l);p=u.module_from_spec(s);l.exec_module(p);assert \"ghp_abc\" not in p.who(\"ghp_abcdefghij\")'"
exit $fail
