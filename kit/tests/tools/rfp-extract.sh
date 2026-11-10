#!/bin/bash
. "$(dirname "$0")/_lib.sh"
printf 'The vendor shall deliver by May 1.\nProposals must be 10 pages.\n' > r.txt
ok 'pulls requirements' "rfp-extract r.txt --json | grep -q shall"
exit $fail
