#!/usr/bin/env bash
# name: the gate "P1–P13 done": every example app's Mode C from its original type-checks file by file with 0 errors, gikh bridge --missing-words prints nothing, and gikh scan --format diff of the five apps has no + line
# docs/w09-test-plan.md §2.1 W09.0. Needs the originals: ${GIKH_MODE_A_DIR:-.mode-a}/<app>/Sources, or a converted Examples/<app>.
# The shared helper does the work: scripts/examples/w09-0.sh. Until it passes it prints the work list (errors grouped by cause).
export NO_COLOR=1  # task 0111, D-0076
exec bash "$(dirname "${BASH_SOURCE[0]}")/../examples/w09-0.sh"
