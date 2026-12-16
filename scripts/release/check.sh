#!/usr/bin/env bash
# name: runs the release phase's exit checks (docs/release.md §5) and prints one PASS/FAIL line per check
#   scripts/release/check.sh [WR.n ...]     all checks, or the ones named
# Each check is scripts/release/checks/<ID>.sh, run with bash from the repository root with GIKH_ROOT
# set; full output in .build/release-check-logs/<ID>.log, the last line shown on failure. Not part of
# scripts/check.sh: WR.4 installs with Homebrew and WR.6 needs a finished acceptance run.
set -u
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -P)"
cd "$ROOT" || exit 2
export GIKH_ROOT="$ROOT" NO_COLOR=1
LOGS="$ROOT/.build/release-check-logs"
mkdir -p "$LOGS"
if [ $# -gt 0 ]; then IDS=("$@"); else IDS=(); for f in scripts/release/checks/WR.*.sh; do IDS+=("$(basename "$f" .sh)"); done; fi
failed=0
for id in "${IDS[@]}"; do
    f="scripts/release/checks/$id.sh"
    [ -f "$f" ] || { echo "FAIL $id: no such check"; failed=1; continue; }
    if bash "$f" > "$LOGS/$id.log" 2>&1; then echo "PASS $id: $(sed -n 2p "$f" | sed 's/^# name: //')"
    else echo "FAIL $id: $(grep -v '^[[:space:]]*$' "$LOGS/$id.log" | tail -n 1)"; failed=1; fi
done
exit "$failed"
