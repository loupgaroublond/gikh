#!/usr/bin/env bash
# name: a plugin build gets the implicit imports and the anchors: a .gikh file with no import builds through SwiftPM and Xcode, and a target that calls the wrappers of tag/task links in Debug and Release (tasks 0155 and 0146, D-0120)
# Tasks 0146 and 0155 (D-0122). The script is with its fixtures: Tests/Fixtures/T0155/check.sh.
export NO_COLOR=1  # task 0111, D-0076
exec bash "${GIKH_ROOT:?the runner sets GIKH_ROOT}/Tests/Fixtures/T0155/check.sh"
