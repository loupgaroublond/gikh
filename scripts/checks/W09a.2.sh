#!/usr/bin/env bash
# name: the Mode A original of cli built without warnings and ran its transcript, and evidence/W09/cli/mode-a-sources.sha256 equals Examples/cli/mode-a.sha256
# docs/w09-test-plan.md §2.2 W09x.2. The shared helper does the work: scripts/examples/check-2.sh.
export NO_COLOR=1  # task 0111, D-0076
exec bash "$(dirname "${BASH_SOURCE[0]}")/../examples/check-2.sh" cli
