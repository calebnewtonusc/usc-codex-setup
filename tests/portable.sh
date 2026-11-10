#!/bin/bash
# Fails if anything tracked in this repo points at one real person: a home
# path, a GitHub or USC account, a name. Hall ships to strangers, and on
# 2026-10-10 Chewbacca's USC tools only worked on the machine they were built on.
set -uo pipefail
ROOT="${1:-$(cd "$(dirname "$0")/.." && pwd)}"
cd "$ROOT" || exit 1
# A comment may say who made a call ("Caleb, 2026-10-11: ..."), since that's
# how a constant keeps its evidence. What may never appear is a home path, an
# account, or the one Chrome profile name a real Mac used.
pattern='/Users/[a-z]|joelnewton|calebnew@|calebnewtonusc@|228436507|"Profile 1"'
hits="$(git ls-files --cached --others --exclude-standard | grep -v '^tests/portable.sh$' | xargs grep -nIE "$pattern" 2>/dev/null)"
if [ -n "$hits" ]; then
  echo "  FAIL personal paths or accounts in the repo:"
  printf '%s\n' "$hits" | sed '/^$/d;s/^/    /'
  exit 1
fi
echo "  ok   nothing in the repo is keyed to one person"
