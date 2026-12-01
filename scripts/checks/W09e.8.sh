#!/usr/bin/env bash
# name: the Yiddish viewer launches with a sample document from a copy outside ~/Documents, shows that document in its own window, and stays up 10 s with no crash report
# GUI check: refuses to run (NOT RUN) unless GIKH_GUI_LOCK names the GUI queue's lock; needs an unlocked screen, Screen Recording and Accessibility permission; without them it prints NOT RUN and fails.
# docs/w09-test-plan.md §2.2 W09x.8. The shared helper does the work: scripts/examples/check-8.sh.
export NO_COLOR=1  # task 0111, D-0076
exec bash "$(dirname "${BASH_SOURCE[0]}")/../examples/check-8.sh" viewer
