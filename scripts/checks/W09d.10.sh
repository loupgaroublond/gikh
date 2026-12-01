#!/usr/bin/env bash
# name: every English fallback in Examples/swiftdata's Mode C is reported by class and task, none is hidden, none is untranslated, and PROGRESS.md records the counts
# docs/w09-test-plan.md §2.2 W09x.10. The shared helper does the work: scripts/examples/check-10.sh.
export NO_COLOR=1  # task 0111, D-0076
exec bash "$(dirname "${BASH_SOURCE[0]}")/../examples/check-10.sh" swiftdata
