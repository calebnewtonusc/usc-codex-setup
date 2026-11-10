# Sourced by test-hooks.sh. The ported tools start and fail clearly on the stock Python.
kt() { /usr/bin/python3 -I "$(command -v "$1")" "${@:2}"; }
kt best-pass text --for "the DP" </dev/null >/dev/null 2>&1; [ $? = 2 ] && echo "PASS  best-pass refuses an empty draft" || { echo "FAIL  best-pass empty"; FAILS=$((FAILS + 1)); }
printf 'yo we shoot at dusk, bring the long lens' | kt best-pass text --for "the DP" | grep -q 'texting someone' && echo "PASS  best-pass prints the questions" || { echo "FAIL  best-pass questions"; FAILS=$((FAILS + 1)); }
CRAFT_DIR="$TMP/craft" kt craft-gate logline 2>/dev/null; [ $? = 1 ] && echo "PASS  craft-gate refuses an unstudied craft" || { echo "FAIL  craft-gate"; FAILS=$((FAILS + 1)); }
kt reading-check --read "Read Zzqauthor, Nothing" >/dev/null; [ $? = 1 ] && echo "PASS  reading-check finds a missing reading" || { echo "FAIL  reading-check"; FAILS=$((FAILS + 1)); }
for t in seo-check logo-fetch llms-txt name-check page-render brand-grab ux-lint site-gate ui-proof voice-check; do
  kt "$t" --help >/dev/null 2>"$TMP/h" || head -1 "$TMP/h" | grep -q 'needs Playwright' || { echo "FAIL  $t --help on stock Python: $(tail -1 "$TMP/h")"; FAILS=$((FAILS + 1)); }
done
echo "PASS  every ported tool starts on the stock Python (or FAIL lines above)"
