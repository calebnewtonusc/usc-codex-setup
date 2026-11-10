#!/bin/bash
. "$(dirname "$0")/_lib.sh"
ok 'adds and lists' "work-ledger add --scope '$T' --source-key k1 'lock the picture' >/dev/null && work-ledger list --scope '$T' | grep -q 'lock the picture'"
ok 'the same key adds no second row' "work-ledger add --scope '$T' --source-key k1 'lock the picture' >/dev/null; [ \"\$(work-ledger list --scope '$T' | grep -c 'lock the picture')\" = 1 ]"
exit $fail
