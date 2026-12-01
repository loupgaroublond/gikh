#!/usr/bin/env bash
# name: the Yiddish cli runs its transcript byte for byte as expected-transcript.txt, which differs from the English transcript only by derived names
# docs/w09-test-plan.md §2.2 W09x.8. The shared helper does the work: scripts/examples/check-8.sh.
export NO_COLOR=1  # task 0111, D-0076
exec bash "$(dirname "${BASH_SOURCE[0]}")/../examples/check-8.sh" cli
