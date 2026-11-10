#!/bin/bash
. "$(dirname "$0")/_lib.sh"
ok 'help runs' "app-revive --help | grep -qi revive"
ok 'state stays out of the old kit folder' "! grep -q '.chewbacca' '$B/app-revive'"
exit $fail
