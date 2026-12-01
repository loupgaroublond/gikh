#!/usr/bin/env bash
# name: the cli transcript is saved and includes --help of the root command and of every subcommand
# docs/w09-test-plan.md §2.2 W09x.9. The shared helper does the work: scripts/examples/check-9.sh.
export NO_COLOR=1  # task 0111, D-0076
exec bash "$(dirname "${BASH_SOURCE[0]}")/../examples/check-9.sh" cli
