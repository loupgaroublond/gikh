#!/usr/bin/env bash
# name: an XcodeGen app project outside the repository, with .gikh sources, one wrapper product and the plugin, generates with xcodegen and builds with xcodebuild
set -u
ROOT="${GIKH_ROOT:?GIKH_ROOT is not set}"
exec bash "$ROOT/scripts/release/proof-build.sh" xcode path "$ROOT"
