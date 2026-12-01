#!/usr/bin/env bash
# name: W09x.1: the checklist covers every area, at real locations
# W09x.1 (docs/w09-test-plan.md §2.2), no GUI: the checklist covers every area, at real locations.
# - Examples/<app>/CHECKLIST.md has a table row for every area the design lists for the app (the
#   names are fixed in checklist.py), and every row cites at least one location.
# - Every location is `<Stem>.gikh:N` (`:N-M`, `:N,M`), the file exists under Examples/<app>/Sources
#   (or Harness/ for the viewer) with at least that many lines; `.swift` and `Sources/` are refused.
# - Every backticked English API name of a row is a token on one of the row's cited lines of the
#   Mode A regenerated from the committed .gikh (to-english, as scripts/examples/mode-a.sh does).
# Evidence: checklist.log. Usage: check-1.sh <app>
export NO_COLOR=1  # task 0111, D-0076 (lib.sh sets it too)
W09_CHECK_NUMBER=1
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
w09_init "${1:-}"
require_converted
[ -f "$EX/CHECKLIST.md" ] || fail "Examples/$APP/CHECKLIST.md does not exist (§1.2: moved from .mode-a/$APP and updated)"
build_gikh
mkdir -p "$WORK/a"
regen_mode_a "$WORK/a/Sources" || { cat "$WORK/a/Sources.err"; fail "gikh to-english of Examples/$APP/Sources failed (W09$LETTER.3 says more)"; }
rm -f "$WORK/a/Sources.log" "$WORK/a/Sources.err"
if [ "$APP" = "viewer" ] && [ -d "$EX/Harness" ]; then
    project_copy "$WORK/proj-harness"
    "$GIKH" to-english "$EX/Harness" -o "$WORK/a/Harness" --project "$WORK/proj-harness" --module "$MODULE" \
        > "$WORK/harness.log" 2>&1 || { cat "$WORK/harness.log"; fail "gikh to-english of Examples/viewer/Harness failed"; }
fi
LOG="$EVID/checklist.log"
python3 -I "$W09_EXAMPLES_DIR/checklist.py" "$APP" "$EX" "$WORK/a" > "$LOG" 2>&1
status=$?
cat "$LOG"
[ "$status" -eq 0 ] || exit 1   # the last line printed (checklist.py's) says why
echo "evidence: $LOG"
echo "W09$LETTER.1: Examples/$APP/CHECKLIST.md covers every area, and every location holds the names it cites"
