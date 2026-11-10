#!/bin/bash
. "$(dirname "$0")/_lib.sh"
printf '# Call sheet\n\n- **Day one** at `7am`\n' > a.md
ok 'builds a page from markdown' "md-pdf a.md --html | grep -q 'Call sheet'"
ok 'html runs no scripts' "printf '<html><head></head><script>x</script></html>' > b.html && md-pdf b.html --html | grep -q Content-Security-Policy"
ok 'a missing file fails' "! md-pdf nofile.md --html >/dev/null"
exit $fail
