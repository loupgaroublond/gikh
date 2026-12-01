#!/usr/bin/env bash
# name: gikh verify passes on every .gikh file of Examples/viewer and gikh fmt changes none, and Resources/Keywords.txt matches the compiled keyword table
# docs/w09-test-plan.md §2.2 W09x.6. The shared helper does the work: scripts/examples/check-6.sh.
export NO_COLOR=1  # task 0111, D-0076
exec bash "$(dirname "${BASH_SOURCE[0]}")/../examples/check-6.sh" viewer
