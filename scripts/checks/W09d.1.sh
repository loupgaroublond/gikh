#!/usr/bin/env bash
# name: Examples/swiftdata/CHECKLIST.md has a row for every area the design lists, and every cited <Stem>.gikh:N location exists and holds the API names the row names
# docs/w09-test-plan.md §2.2 W09x.1. The shared helper does the work: scripts/examples/check-1.sh.
export NO_COLOR=1  # task 0111, D-0076
exec bash "$(dirname "${BASH_SOURCE[0]}")/../examples/check-1.sh" swiftdata
