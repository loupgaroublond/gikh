#!/usr/bin/env bash
# name: the Yiddish viewer opens a .gikh file with open -a and from the open dialog: the document type is declared in the built app's Info.plist and read by the app, and each way opens the file in the app's own window (screenshots)
# GUI check for its screen part: its parts without the screen run first; then it refuses to go on (NOT RUN) unless GIKH_GUI_LOCK names the GUI queue's lock, and needs an unlocked screen, Screen Recording and Accessibility permission; without them it prints NOT RUN and fails. Its open-dialog half also needs the user at the screen (GIKH_W10_ASSISTED=1); without it, NOT RUN.
# docs/w10-test-plan.md §2.2 W10.1. The shared helper does the work: scripts/examples/check-w10.sh.
export NO_COLOR=1  # task 0111, D-0076
exec bash "$(dirname "${BASH_SOURCE[0]}")/../examples/check-w10.sh" 1
