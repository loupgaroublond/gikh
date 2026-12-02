#!/usr/bin/env bash
# name: every example app's Mode C from its original compiles past type-checking: whole module to SIL, -Onone and -O, against the library built from the tree (no compiler crash on a wrapper's serialized body)
# Task 0151; the companion of W09.0, which only type-checks. Needs the originals: ${GIKH_MODE_A_DIR:-.mode-a}/<app>/Sources, or a converted Examples/<app>.
# The shared helper does the work: scripts/examples/w09-0b.sh.
export NO_COLOR=1  # task 0111, D-0076
exec bash "$(dirname "${BASH_SOURCE[0]}")/../examples/w09-0b.sh"
