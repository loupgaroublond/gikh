#!/usr/bin/env bash
# name: a Mode B hello (Yiddish keywords, ״ and ־ in names, a Yiddish-named module) builds and runs through swift build and gikh compile
# Plan: docs/w04-test-plan.md §5.1, plus task 0018 (the plugin build prints no 'warning:' line).
# The xcodebuild path is W04.4b.
set -u
fail() { echo "$1"; exit 1; }
ROOT="${GIKH_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
B="$ROOT/Tests/Fixtures/W04/builds"
PKG="$B/hello-package"
WRAP="$B/wrapper/Sources/״פרוב־יסוד/יסוד.swift"
[ -f "$PKG/Package.swift" ] || fail "Tests/Fixtures/W04/builds/hello-package/Package.swift does not exist"
[ -f "$PKG/Sources/hello/main.gikh" ] || fail "hello-package/Sources/hello/main.gikh does not exist"
[ -s "$PKG/expected-output.txt" ] || fail "hello-package/expected-output.txt is missing or empty"
[ -f "$WRAP" ] || fail "the wrapper module source builds/wrapper/Sources/״פרוב־יסוד/יסוד.swift does not exist"
WORK="$(mktemp -d)" || fail "cannot create a temporary directory"
FIXB="$ROOT/Tests/Fixtures/W04/builds"
# Build output left under the fixtures (.build, and Xcode's .swiftpm) must not outlive the check:
# Tests/ is a lock root. Runs on every exit path.
cleanup_fixtures() {
    [ -d "${FIXB:?}" ] || return 0
    find "${FIXB:?}" \( -name .build -o -name .swiftpm \) -type d -prune -exec rm -rf {} + 2>/dev/null
    return 0
}
trap 'cleanup_fixtures; rm -rf "${WORK:?}"' EXIT

# --- Path 1: swift build through GikhPlugin -------------------------------------------------
rm -rf "$PKG/.build"
swift build --package-path "$PKG" > "$WORK/build.log" 2>&1 \
    || { tail -n 25 "$WORK/build.log"; fail "swift build failed in hello-package"; }
# Task 0018 / D-0031: SwiftPM's "no rule to process file '....gikh'" warning cannot be removed with
# this toolchain, so it is the only warning allowed; any other 'warning:' line fails the check.
if grep 'warning:' "$WORK/build.log" | grep -v -E "warning: no rule to process file '.*\.gikh'" > "$WORK/warn.txt"; then
    head -n 5 "$WORK/warn.txt"
    fail "the swift build output of hello-package contains a 'warning:' line other than the .gikh 'no rule to process file' one (task 0018, D-0031): $(head -n 1 "$WORK/warn.txt")"
fi
BIN="$(swift build --package-path "$PKG" --show-bin-path 2>/dev/null)" || fail "cannot find the build products directory"
[ -x "$BIN/hello" ] || fail "the executable hello was not built at $BIN/hello"
"$BIN/hello" > "$WORK/run1.txt" 2> "$WORK/err1.txt" < /dev/null || { cat "$WORK/err1.txt"; fail "the swift-built hello exited with an error"; }
if ! cmp -s "$WORK/run1.txt" "$PKG/expected-output.txt"; then
    diff "$PKG/expected-output.txt" "$WORK/run1.txt" | head -n 20
    fail "the swift-built hello prints something other than expected-output.txt"
fi
# B→C ran: a generated main.swift naming the fixture holds the renamed module import.
python3 -I - "$PKG/.build" "$PKG/Sources/hello/main.gikh" <<'PYTHON' || exit 1
import os, re, sys
build, gikh = sys.argv[1:3]
want = os.path.realpath(gikh)
line = "import " + chr(0x5F) + "פרוב" + chr(0x5F) + "יסוד"
for dp, _d, files in os.walk(build):
    if "main.swift" not in files:
        continue
    text = open(os.path.join(dp, "main.swift"), encoding="utf-8").read()
    m = re.match(r'#sourceLocation\(file: "((?:[^"\\]|\\.)*)", line: 1\)\n', text)
    if m and os.path.realpath(re.sub(r"\\(.)", r"\1", m.group(1))) == want:
        if line in text.split("\n"):
            print("swift build: generated main.swift has the line '%s'" % line); sys.exit(0)
        print("the generated main.swift lacks the line '%s'" % line); sys.exit(1)
print("no generated main.swift with a #sourceLocation for hello-package's main.gikh exists under .build/")
sys.exit(1)
PYTHON

# --- Path 2: gikh compile --------------------------------------------------------------------
swift build --package-path "$ROOT" --product gikh > "$WORK/gbuild.log" 2>&1 \
    || { tail -n 25 "$WORK/gbuild.log"; fail "swift build --product gikh failed in the root package"; }
GBIN="$(swift build --package-path "$ROOT" --show-bin-path 2>/dev/null)" || fail "cannot find the root build products directory"
[ -x "$GBIN/gikh" ] || fail "the gikh executable was not built at $GBIN/gikh"
GIKH="$GBIN/gikh"

mkdir -p "$WORK/lib" "$WORK/cwd" "$WORK/tmp" "$WORK/out" || fail "cannot create work directories"
xcrun swiftc -parse-as-library -emit-library -static -emit-module -module-name _פרוב_יסוד \
    -emit-module-path "$WORK/lib/_פרוב_יסוד.swiftmodule" "$WRAP" -o "$WORK/lib/lib_פרוב_יסוד.a" \
    > "$WORK/wrap.log" 2>&1 || { tail -n 20 "$WORK/wrap.log"; fail "the wrapper module _פרוב_יסוד does not build with swiftc"; }

snapshot() { find "$B" -not -path '*/.build' -not -path '*/.build/*' -print0 | sort -z | xargs -0 shasum 2>&1; find "$B" -not -path '*/.build' -not -path '*/.build/*' | sort; }
snapshot > "$WORK/before.txt"

(cd "$WORK/cwd" && TMPDIR="$WORK/tmp/" "$GIKH" compile "$PKG/Sources/hello/main.gikh" -o "$WORK/out/hello" \
    -- -I "$WORK/lib" -L "$WORK/lib" -l_פרוב_יסוד) > "$WORK/compile.log" 2>&1 < /dev/null \
    || { tail -n 25 "$WORK/compile.log"; fail "gikh compile exited with an error"; }
[ -x "$WORK/out/hello" ] || fail "gikh compile did not produce an executable at the -o path"
"$WORK/out/hello" > "$WORK/run2.txt" 2> "$WORK/err2.txt" < /dev/null || { cat "$WORK/err2.txt"; fail "the compiled hello exited with an error"; }
if ! cmp -s "$WORK/run2.txt" "$PKG/expected-output.txt"; then
    diff "$PKG/expected-output.txt" "$WORK/run2.txt" | head -n 20
    fail "the gikh-compiled hello prints something other than expected-output.txt"
fi
[ -z "$(ls -A "$WORK/cwd")" ] || { ls -A "$WORK/cwd"; fail "gikh compile left files in its working directory"; }
[ -z "$(ls -A "$WORK/tmp")" ] || { ls -A "$WORK/tmp"; fail "gikh compile left files in TMPDIR"; }
snapshot > "$WORK/after.txt"
if ! cmp -s "$WORK/before.txt" "$WORK/after.txt"; then
    diff "$WORK/before.txt" "$WORK/after.txt" | head -n 20
    fail "gikh compile changed files in the fixture tree"
fi
echo "the Mode B hello printed exactly expected-output.txt through swift build (no new warnings) and gikh compile; nothing left behind"
