#!/bin/bash
. "$(dirname "$0")/_lib.sh"
ok 'help runs' "sim-reap --help >/dev/null"
printf '%s\n' '{"devices":{"test":[{"name":"Test Phone","state":"Booted"}]}}' > devices.json
export SIM_REAP_LIST_CMD="cat $T/devices.json"
export SIM_REAP_PS_CMD="cat $T/processes"
export SIM_REAP_SHUTDOWN_CMD="touch $T/shutdown"
printf '%s\n' '/Applications/Xcode.app/Contents/Developer/usr/bin/xcodebuild test -project /tmp/App.xcodeproj' > processes
ok 'xcodebuild with path arguments keeps simulators booted' "sim-reap | grep -q 'in use by xcodebuild' && [ ! -e '$T/shutdown' ]"
printf '%s\n' '/Applications/Xcode.app/Contents/Developer/usr/bin/simctl launch booted /tmp/Test.app' > processes
ok 'simctl with path arguments keeps simulators booted' "sim-reap | grep -q 'in use by simctl launch' && [ ! -e '$T/shutdown' ]"
printf '%s\n' '/Applications/Xcode.app/Contents/Developer/usr/bin/xcodebuild test -project /tmp/sim-reap/App.xcodeproj' > processes
ok 'an argument naming this tool does not hide xcodebuild' "sim-reap | grep -q 'in use by xcodebuild' && [ ! -e '$T/shutdown' ]"
: > processes
ok 'an unused simulator reaches only the fake shutdown' "sim-reap | grep -q 'shut down Test Phone' && [ -e '$T/shutdown' ]"
rm shutdown
printf 'exit 7\n' > failed-processes.sh
export SIM_REAP_PS_CMD="sh $T/failed-processes.sh"
ok 'failed process enumeration cannot trigger shutdown' "! sim-reap > '$T/error' 2>&1 && [ ! -e '$T/shutdown' ] && grep -q \"couldn't complete\" '$T/error'"
/usr/bin/python3 -I - "$B/sim-reap" <<'PY' || fail=1
import importlib.machinery, importlib.util, json, subprocess, sys
loader = importlib.machinery.SourceFileLoader("reap", sys.argv[1])
spec = importlib.util.spec_from_loader("reap", loader)
m = importlib.util.module_from_spec(spec); loader.exec_module(m)
sys.argv = ["sim-reap"]
calls = []
def run(args, **kwargs):
    calls.append(args)
    if len(calls) == 1:
        return subprocess.CompletedProcess(args, 0, json.dumps({"devices": {"test": [{"name": "Test", "state": "Booted"}]}}))
    if len(calls) == 2:
        raise subprocess.TimeoutExpired(args, kwargs["timeout"])
    raise AssertionError("shutdown attempted after a process-list timeout")
m.subprocess.run = run
try:
    m.main()
except subprocess.TimeoutExpired:
    pass
else:
    raise AssertionError("process-list timeout was swallowed")
assert len(calls) == 2
print("  ok   process-list timeout cannot trigger shutdown")
PY
exit $fail
