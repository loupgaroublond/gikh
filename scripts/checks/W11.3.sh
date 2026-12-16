#!/usr/bin/env bash
# name: every check of W00 to W10 passes; GUI checks that cannot run on a locked screen are listed as queued, never counted as passed
# docs/w11-plan.md §3.3. Runs every scripts/checks/W00…W10 check as its own process (as check.sh does) and sorts
# the results into PASS, FAIL and NOT RUN (lib.sh's house line for a GUI check without GIKH_GUI_LOCK or with the
# screen locked). It passes only when all pass. A locked screen gives FAIL with the GUI checks named as queued, so the
# rest is still judged. GIKH_W11_3_LOG=<a check.sh --log file> reads the results of a full run at HEAD, clean tree,
# instead of running everything a second time (for example one made with the screen unlocked and GIKH_GUI_LOCK set).
export NO_COLOR=1  # task 0111, D-0076
D="$(cd "$(dirname "${BASH_SOURCE[0]}")/../w11" && pwd)"
ROOT="${GIKH_ROOT:-$(cd "$D/../.." && pwd)}"
exec python3 -I "$D/w11.py" earlier "$ROOT"
