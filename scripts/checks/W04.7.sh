#!/usr/bin/env bash
# name: gikh compile resolves relative -o, -I and -L against the caller's directory and leaves nothing in it except what -o names (D-0039, task 0072)
set -u
fail() { echo "$1"; exit 1; }
ROOT="${GIKH_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
B="$ROOT/Tests/Fixtures/W04/builds"
PKG="$B/hello-package"
SRC="$PKG/Sources/hello/main.gikh"
WRAP="$B/wrapper/Sources/״פרוב־יסוד/יסוד.swift"
[ -f "$SRC" ] || fail "hello-package/Sources/hello/main.gikh does not exist"
[ -s "$PKG/expected-output.txt" ] || fail "hello-package/expected-output.txt is missing or empty"
[ -f "$WRAP" ] || fail "the wrapper module source builds/wrapper/Sources/״פרוב־יסוד/יסוד.swift does not exist"
WORK="$(mktemp -d)" || fail "cannot create a temporary directory"
cleanup_fixtures() {
    [ -d "${B:?}" ] || return 0
    find "${B:?}" \( -name .build -o -name .swiftpm \) -type d -prune -exec rm -rf {} + 2>/dev/null
    return 0
}
trap 'cleanup_fixtures; rm -rf "${WORK:?}"' EXIT

swift build --package-path "$ROOT" --product gikh > "$WORK/gbuild.log" 2>&1 \
    || { tail -n 25 "$WORK/gbuild.log"; fail "swift build --product gikh failed in the root package"; }
GBIN="$(swift build --package-path "$ROOT" --show-bin-path 2>/dev/null)" || fail "cannot find the root build products directory"
[ -x "$GBIN/gikh" ] || fail "the gikh executable was not built at $GBIN/gikh"

# The working directory holds lib/ (the wrapper library, built here); gikh compile may add only out/hello.
mkdir -p "$WORK/cwd/lib" "$WORK/tmp" || fail "cannot create work directories"
xcrun swiftc -parse-as-library -emit-library -static -emit-module -module-name _פרוב_יסוד \
    -emit-module-path "$WORK/cwd/lib/_פרוב_יסוד.swiftmodule" "$WRAP" -o "$WORK/cwd/lib/lib_פרוב_יסוד.a" \
    > "$WORK/wrap.log" 2>&1 || { tail -n 20 "$WORK/wrap.log"; fail "the wrapper module _פרוב_יסוד does not build with swiftc"; }

(cd "$WORK/cwd" && find . -mindepth 1 | LC_ALL=C sort) > "$WORK/before.txt"

(cd "$WORK/cwd" && TMPDIR="$WORK/tmp/" "$GBIN/gikh" compile "$SRC" -o out/hello \
    -- -I lib -L lib -l_פרוב_יסוד) > "$WORK/compile.log" 2>&1 < /dev/null
status=$?
[ "$status" -eq 0 ] || { tail -n 15 "$WORK/compile.log"; fail "gikh compile with relative -o, -I and -L exited with status $status (see the log lines above)"; }
[ -x "$WORK/cwd/out/hello" ] || fail "gikh compile did not produce the executable out/hello relative to the working directory"
"$WORK/cwd/out/hello" > "$WORK/run.txt" 2> "$WORK/err.txt" < /dev/null || { cat "$WORK/err.txt"; fail "the compiled hello exited with an error"; }
if ! cmp -s "$WORK/run.txt" "$PKG/expected-output.txt"; then
    diff "$PKG/expected-output.txt" "$WORK/run.txt" | head -n 20
    fail "the compiled hello prints something other than expected-output.txt"
fi
(cd "$WORK/cwd" && find . -mindepth 1 | LC_ALL=C sort) > "$WORK/listing.txt"
{ cat "$WORK/before.txt"; printf '%s\n' ./out ./out/hello; } | LC_ALL=C sort > "$WORK/want.txt"
if ! cmp -s "$WORK/listing.txt" "$WORK/want.txt"; then
    diff "$WORK/want.txt" "$WORK/listing.txt" | head -n 20
    fail "the working directory holds something other than what it held before plus out/hello after gikh compile"
fi
[ -z "$(ls -A "$WORK/tmp")" ] || { ls -A "$WORK/tmp"; fail "gikh compile left files in TMPDIR"; }
echo "gikh compile with relative -o, -I and -L built hello, which printed exactly expected-output.txt; gikh compile added only out/hello to the working directory and TMPDIR is empty"
