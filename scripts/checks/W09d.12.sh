#!/usr/bin/env bash
# name: every protocol requirement of Examples/swiftdata is witnessed in Mode C by the declaration that witnesses it in Mode A, never by a protocol extension's default
# docs/w09-test-plan.md §2.2 W09x.12. The shared helper does the work: scripts/examples/check-12.sh.
export NO_COLOR=1  # task 0111, D-0076
exec bash "$(dirname "${BASH_SOURCE[0]}")/../examples/check-12.sh" swiftdata
