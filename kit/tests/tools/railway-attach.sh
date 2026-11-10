#!/bin/bash
. "$(dirname "$0")/_lib.sh"
ok 'help runs' "railway-attach --help >/dev/null"
mkdir -p installed/lib
cp "$B/railway-attach" installed/; cp "$B/lib/railway_link.py" installed/lib/
ok 'installed layout finds its link helper' "installed/railway-attach --help >/dev/null"
/usr/bin/python3 -I - "$B/railway-attach" <<'PY' || fail=1
import contextlib, importlib.machinery, importlib.util, io, json, os
from pathlib import Path
import sys

loader = importlib.machinery.SourceFileLoader("attach", sys.argv[1])
spec = importlib.util.spec_from_loader("attach", loader)
m = importlib.util.module_from_spec(spec); loader.exec_module(m)
home = Path.home()
root = home / "project"; child = root / "staging"; child.mkdir(parents=True)
config = home / ".railway/config.json"; config.parent.mkdir()
status = {"id": "project", "services": {"edges": [{"node": {"id": "production"}}, {"node": {"id": "staging"}}]},
          "environments": {"edges": [{"node": {"id": "prod-env"}}, {"node": {"id": "stage-env"}}]}}
m.subprocess.run = lambda *a, **kw: type("Result", (), {"returncode": 0, "stdout": json.dumps(status)})()
calls = []
m.gql = lambda query, variables: calls.append(variables) or {}
os.chdir(child)
parent = {"project": "project", "service": "production", "environment": "prod-env"}
linked = {"project": "project", "service": "staging", "environment": "stage-env"}
config.write_text(json.dumps({"projects": {str(root): parent, str(child): linked}}))
with contextlib.redirect_stdout(io.StringIO()):
    assert m.main(["--repo", "example/repo"]) == 0
assert calls == [{"s": "staging", "r": "example/repo", "b": "main"}], calls
print("  ok   attachment uses the nearest linked service instead of the first service")
assert m.linked()[2] == "stage-env"
print("  ok   attachment uses the linked environment instead of the first environment")
for field in ("service", "environment"):
    incomplete = dict(linked); incomplete.pop(field)
    config.write_text(json.dumps({"projects": {str(root): parent, str(child): incomplete}}))
    calls.clear()
    try:
        m.main(["--repo", "example/repo"])
    except SystemExit as error:
        assert error.code
    else:
        raise AssertionError("incomplete child link fell back to production")
    assert not calls
print("  ok   incomplete child links cannot mutate the parent service")
config.write_text(json.dumps({"projects": {str(root): parent, str(child): None}})); calls.clear()
try:
    m.main(["--repo", "example/repo"])
except SystemExit as error:
    assert error.code
else:
    raise AssertionError("malformed child link fell back to production")
assert not calls
print("  ok   malformed child links cannot mutate the parent service")
wrong = dict(linked, project="another-project")
config.write_text(json.dumps({"projects": {str(child): wrong}})); calls.clear()
try:
    m.main(["--repo", "example/repo"])
except SystemExit as error:
    assert error.code
else:
    raise AssertionError("project mismatch was accepted")
assert not calls
print("  ok   a mismatched project is refused before mutation")
alias = home / "alias"; alias.symlink_to(child, target_is_directory=True)
try:
    m.linked_service({"projects": {str(child): linked, str(alias): parent}}, str(child))
except ValueError:
    pass
else:
    raise AssertionError("conflicting directory aliases were accepted")
print("  ok   conflicting aliases cannot pick an arbitrary service")
PY
exit $fail
