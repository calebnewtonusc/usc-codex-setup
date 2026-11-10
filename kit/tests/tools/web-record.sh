#!/bin/bash
. "$(dirname "$0")/_lib.sh"
ok 'status runs with nothing recording' "web-record status >/dev/null"
hostof() { /usr/bin/python3 -c "
import importlib.machinery as m, subprocess, sys
w = m.SourceFileLoader('web_record', '$B/web-record').load_module()
print(subprocess.run(['osascript', '-e', w.HOST_OF + 'return hostOf(\"' + sys.argv[1] + '\")'], capture_output=True, text=True).stdout.strip())" "$1"; }
ok 'the real host matches' '[ "$(hostof https://school.example.edu/d2l/home?x=1)" = school.example.edu ]'
ok 'a port still matches the host' '[ "$(hostof https://school.example.edu:8443/a)" = school.example.edu ]'
ok 'a query naming the host does not match' '[ "$(hostof "https://other.example/?next=school.example.edu")" = other.example ]'
ok 'a longer domain does not match' '[ "$(hostof https://school.example.edu.other.example/)" = school.example.edu.other.example ]'
ok 'userinfo does not fake the host' '[ "$(hostof https://school.example.edu@other.example/)" = other.example ]'
ok 'the poll script compares the host exactly' "grep -q 'my hostOf(URL of t) is' '$B/web-record'"
exit $fail
