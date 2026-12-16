#!/usr/bin/env bash
# name: the known-differences list of W09x.11 fails on an unlisted, a stale, a changed and a malformed entry and passes on an exact one, and the helper's name rules hide no planted difference (task 0184)
# scripts/examples/known_differences_selftest.py: part 1 is Python only; part 2 compiles a one-file made-up app to
# canonical SIL with xcrun swiftc (no library, no screen) and runs sil_parity.py on it.
export NO_COLOR=1
exec python3 -I "$(dirname "${BASH_SOURCE[0]}")/../examples/known_differences_selftest.py"
