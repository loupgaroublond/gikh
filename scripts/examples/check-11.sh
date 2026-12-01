#!/usr/bin/env bash
# name: W09x.11: Mode C resolves every reference as Mode A does
# W09x.11 (docs/w09-test-plan.md §2.2): see parity.sh. Usage: check-11.sh <app>
export NO_COLOR=1  # task 0111, D-0076 (lib.sh sets it too)
exec bash "$(dirname "${BASH_SOURCE[0]}")/parity.sh" 11 "$@"
