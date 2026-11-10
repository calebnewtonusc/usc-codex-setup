# Shared by every test in this folder. Runs in a scratch HOME with a stock PATH, so a test can't
# touch real notes and a tool can't lean on something only this Mac has.
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
B="$HERE/bin"
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
export HOME="$T" PATH="$B:/usr/bin:/bin:/usr/sbin:/sbin"
unset PYTHONPATH
cd "$T" || exit 1
fail=0
ok() { if eval "$2"; then echo "  ok   $1"; else echo "  FAIL $1"; fail=1; fi; }
# A uv tool has its deps fetched on first run, so the offline check is its syntax on the Python it asks for.
syntax() { /usr/bin/python3 -c 'import ast,sys;ast.parse(open(sys.argv[1]).read())' "$B/$1"; }
