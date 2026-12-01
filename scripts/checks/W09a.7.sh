#!/usr/bin/env bash
# name: xcodebuild with warnings as errors builds the Yiddish texttool executable from Examples/cli's .gikh files, and the generated Mode C is gikh to-hybrid's
# docs/w09-test-plan.md §2.2 W09x.7. The shared helper does the work: scripts/examples/check-7.sh.
export NO_COLOR=1  # task 0111, D-0076
exec bash "$(dirname "${BASH_SOURCE[0]}")/../examples/check-7.sh" cli
