#!/bin/bash
. "$(dirname "$0")/_lib.sh"
git init -q repo && cd repo && git config user.email t@example.com && git config user.name t
echo a > tracked && git add tracked && git commit -qm init
state() { /usr/bin/python3 -c "
import importlib.machinery as m
b = m.SourceFileLoader('break_it', '$B/break-it').load_module()
print(b.tree_state('.')[1])"; }
ok 'a clean tree has no dirty fingerprint' '[ -z "$(state)" ]'
mkdir dir && echo one > dir/new.py
first="$(state)"
ok 'an untracked file makes the tree dirty' '[ -n "$first" ]'
echo two > dir/new.py
ok 'editing an untracked file changes the fingerprint' '[ "$(state)" != "$first" ]'
second="$(state)"
ok 'the fingerprint is stable with no change' '[ "$(state)" = "$second" ]'
echo also > dir/other.py
ok 'a second file in an untracked folder changes it' '[ "$(state)" != "$second" ]'
ln -s /nowhere dir/dangling
ok 'a dangling symlink does not crash it' '[ -n "$(state)" ]'
exit $fail
