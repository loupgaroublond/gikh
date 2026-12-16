#!/usr/bin/env bash
# name: a SwiftPM package outside the repository, written in .gikh and depending on the Gikh package by path and on one wrapper product, builds with swift build and runs with the expected output
set -u
ROOT="${GIKH_ROOT:?GIKH_ROOT is not set}"
exec bash "$ROOT/scripts/release/proof-build.sh" swiftpm path "$ROOT"
