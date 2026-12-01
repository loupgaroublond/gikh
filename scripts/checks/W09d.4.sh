#!/usr/bin/env bash
# name: the source directories of Examples/swiftdata hold only .gikh files, git tracks no .swift there, and nothing but .build/ holds Swift or a project
# docs/w09-test-plan.md §2.2 W09x.4. The shared helper does the work: scripts/examples/check-4.sh.
export NO_COLOR=1  # task 0111, D-0076
exec bash "$(dirname "${BASH_SOURCE[0]}")/../examples/check-4.sh" swiftdata
