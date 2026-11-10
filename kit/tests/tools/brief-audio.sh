#!/bin/bash
. "$(dirname "$0")/_lib.sh"
ok 'syntax' "bash -n '$B/brief-audio'"
ok 'no key needed, says kokoro' "grep -qi kokoro '$B/brief-audio'"
exit $fail
