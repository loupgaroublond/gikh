#!/usr/bin/env bash
# name: every reference in Examples/swiftdata's Mode C reaches the declaration that the same line of Mode A reaches (canonical SIL, wrappers inlined), except the lines its reviewed known-differences list names exactly (task 0184)
# docs/w09-test-plan.md §2.2 W09x.11. The shared helper does the work: scripts/examples/check-11.sh.
export NO_COLOR=1  # task 0111, D-0076
exec bash "$(dirname "${BASH_SOURCE[0]}")/../examples/check-11.sh" swiftdata
