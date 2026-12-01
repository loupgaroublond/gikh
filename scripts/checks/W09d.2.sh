#!/usr/bin/env bash
# name: the Mode A original of swiftdata built without warnings and launched (log, 10 s, screenshot), and evidence/W09/swiftdata/mode-a-sources.sha256 equals Examples/swiftdata/mode-a.sha256
# GUI check only with GIKH_REBUILD=1 (rebuild and relaunch; it then refuses to run unless GIKH_GUI_LOCK names the GUI queue's lock, and needs an unlocked screen, Screen Recording and Accessibility); by default it checks the committed evidence and needs no screen.
# docs/w09-test-plan.md §2.2 W09x.2. The shared helper does the work: scripts/examples/check-2.sh.
export NO_COLOR=1  # task 0111, D-0076
exec bash "$(dirname "${BASH_SOURCE[0]}")/../examples/check-2.sh" swiftdata
