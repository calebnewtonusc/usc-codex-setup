#!/bin/bash
. "$(dirname "$0")/_lib.sh"
ok 'no railway stops plainly' "! railway-domain demo 2>/dev/null"
/usr/bin/python3 -I - "$B/railway-domain" <<'PY' || fail=1
import contextlib, importlib.machinery, importlib.util, io, json, os, sys
from pathlib import Path
loader = importlib.machinery.SourceFileLoader("domain", sys.argv[1])
spec = importlib.util.spec_from_loader("domain", loader)
m = importlib.util.module_from_spec(spec); loader.exec_module(m)
root = Path.home() / "project"; root.mkdir()
os.chdir(root)
config = Path.home() / ".railway/config.json"; config.parent.mkdir()
m.linked = lambda: {"id": "project", "name": "example", "environments": {"edges": [{"node": {"id": "prod-env", "name": "production"}}]}}
calls = []
def gql(query, variables):
    calls.append(variables)
    assert "mutation" not in query
    return {"service": {"serviceInstances": {"edges": [
        {"node": {"environmentId": "prod-env", "domains": {"serviceDomains": [{"id": "prod-domain", "domain": "production.up.railway.app"}]}}},
        {"node": {"environmentId": "stage-env", "domains": {"serviceDomains": [{"id": "stage-domain", "domain": "staging.up.railway.app"}]}}}
    ]}}}
m.gql = gql
link = {"project": "project", "service": "staging", "environment": "stage-env"}
config.write_text(json.dumps({"projects": {str(root): link}}))
sys.argv = ["railway-domain", "--check"]
out = io.StringIO()
with contextlib.redirect_stdout(out):
    assert m.main() == 0
assert out.getvalue().strip() == "https://staging.up.railway.app", out.getvalue()
assert calls == [{"s": "staging"}]
print("  ok   domain checks use the linked service and environment")
link.pop("environment")
config.write_text(json.dumps({"projects": {str(root): link}})); calls.clear()
try:
    m.main()
except SystemExit as error:
    assert error.code
else:
    raise AssertionError("missing environment fell back to production")
assert not calls
print("  ok   a missing environment cannot fall back to production")
PY
exit $fail
