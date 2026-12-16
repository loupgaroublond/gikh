#!/usr/bin/env bash
# name: no example's count of English names in Mode C rose in any fallback class since the W11 baseline, and PROGRESS.md records before and after
# docs/w11-plan.md §3.2. No GUI. The self-test of the comparison runs first. Then, for each app, W09x.10's helper
# (scripts/examples/check-10.sh: builds gikh, writes the fallback report and proves nothing is hidden) writes a fresh
# report outside the tree, and w11.py compares it with the pinned baseline (evidence/W11/baseline/counts.tsv), with
# the recorded after reports (evidence/W11/after/<app>/fallbacks.tsv) and with PROGRESS.md's W11-fallbacks table.
export NO_COLOR=1  # task 0111, D-0076
D="$(cd "$(dirname "${BASH_SOURCE[0]}")/../w11" && pwd)"
ROOT="${GIKH_ROOT:-$(cd "$D/../.." && pwd)}"
python3 -I "$D/w11_selftest.py" compare || { echo "W11.2: the self-test of the check's own logic fails (above)"; exit 1; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/gikh-w11.XXXXXX")" || { echo "W11.2: cannot create a temporary directory"; exit 1; }
trap 'rm -rf "${WORK:?}"' EXIT
for app in cli swiftui charts swiftdata viewer; do
    if ! GIKH_ROOT="$ROOT" GIKH_EVIDENCE_OUT="$WORK/fresh" bash "$ROOT/scripts/examples/check-10.sh" "$app" > "$WORK/$app.log" 2>&1; then
        tail -n 5 "$WORK/$app.log"
        echo "W11.2: the fallback report of $app could not be made and checked (W09x.10's helper failed: $(grep -v '^[[:space:]]*$' "$WORK/$app.log" | tail -n 1))"
        exit 1
    fi
done
python3 -I "$D/w11.py" compare "$ROOT" "$WORK/fresh"
