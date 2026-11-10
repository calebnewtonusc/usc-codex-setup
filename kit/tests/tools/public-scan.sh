#!/bin/bash
. "$(dirname "$0")/_lib.sh"
mkdir r; git -C r init -q; echo 'mail me at someone@example.com' > r/a.md; git -C r add a.md; git -C r -c user.name=a -c user.email=a@b.co commit -q -m first
ok 'runs on a repo that was never pushed' "public-scan --repo r --out out --people-db nofile >/dev/null 2>&1"
exit $fail
