#!/usr/bin/env bash
# name: the real lexicon/ loads cleanly and no suggested entry conflicts with canonical
# Not a handover criterion. `gikh lexicon --check <directory>` loads the three
# tier files, prints every error or tier conflict, and exits non-zero if there
# is any.
set -u
fail() { echo "$1"; exit 1; }
swift build -Xswiftc -warnings-as-errors >/dev/null 2>&1 || fail "swift build failed"
bin="$(swift build --show-bin-path)/gikh"
[ -x "$bin" ] || fail "gikh executable not found at $bin"
"$bin" lexicon --check lexicon || fail "gikh lexicon --check lexicon reported problems"
echo "lexicon/ loads cleanly"
