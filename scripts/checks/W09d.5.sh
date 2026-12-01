#!/usr/bin/env bash
# name: no Latin letter in the code or comments of Examples/swiftdata's .gikh files (strings, numbers, regex literals and a leading MARK:/TODO: excepted), and gikh lexicon --scan agrees
# docs/w09-test-plan.md §2.2 W09x.5. The shared helper does the work: scripts/examples/check-5.sh.
export NO_COLOR=1  # task 0111, D-0076
exec bash "$(dirname "${BASH_SOURCE[0]}")/../examples/check-5.sh" swiftdata
