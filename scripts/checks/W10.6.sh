#!/usr/bin/env bash
# name: every W09e check (W09e.1 to W09e.12) still passes
# No GUI of its own: it runs the twelve W09e checks, so W09e.8 and W09e.9 need what they need (GIKH_GUI_LOCK, an unlocked screen).
# docs/w10-test-plan.md §2.2 W10.6. The shared helper does the work: scripts/examples/check-w10.sh.
export NO_COLOR=1  # task 0111, D-0076
exec bash "$(dirname "${BASH_SOURCE[0]}")/../examples/check-w10.sh" 6
