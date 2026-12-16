#!/usr/bin/env bash
# name: the viewer's highlighter classifies tokens as the locked cases say, and keywords, names, strings and comments are drawn in colours far apart (probe, ΔE, and a screenshot whose pixels show each colour)
# GUI check for its screen part: its parts without the screen run first; then it refuses to go on (NOT RUN) unless GIKH_GUI_LOCK names the GUI queue's lock, and needs an unlocked screen, Screen Recording and Accessibility permission; without them it prints NOT RUN and fails.
# docs/w10-test-plan.md §2.2 W10.3. The shared helper does the work: scripts/examples/check-w10.sh.
export NO_COLOR=1  # task 0111, D-0076
exec bash "$(dirname "${BASH_SOURCE[0]}")/../examples/check-w10.sh" 3
