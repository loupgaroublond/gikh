#!/usr/bin/env bash
# name: gikh to-english of Examples/swiftdata reproduces the Mode A originals byte for byte (mode-a.sha256), and to-yiddish plus fmt of that gives the committed .gikh files back
# docs/w09-test-plan.md §2.2 W09x.3. The shared helper does the work: scripts/examples/check-3.sh.
export NO_COLOR=1  # task 0111, D-0076
exec bash "$(dirname "${BASH_SOURCE[0]}")/../examples/check-3.sh" swiftdata
