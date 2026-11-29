#!/usr/bin/env bash
# name: a deliberate error at line N, column M is reported as <file>.gikh:N:M with the Yiddish name through gikh, and as <file>.gikh:N through xcodebuild
# Plan: docs/w04-test-plan.md §6.3. Locked W04_5_ suite, then gikh compile and build.sh on the error fixtures.
set -u
fail() { echo "$1"; exit 1; }
ROOT="${GIKH_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
B="$ROOT/Tests/Fixtures/W04/builds"
EC="$B/error-compile/main.gikh"
EA="$B/error-app"
WRAP="$B/wrapper/Sources/״פרוב־יסוד/יסוד.swift"
[ -f "$EC" ] || fail "Tests/Fixtures/W04/builds/error-compile/main.gikh does not exist"
[ -f "$WRAP" ] || fail "the wrapper module source builds/wrapper/Sources/״פרוב־יסוד/יסוד.swift does not exist"
[ -f "$EA/build.sh" ] || fail "Tests/Fixtures/W04/builds/error-app/build.sh does not exist"
[ -f "$EA/Sources/main.gikh" ] || fail "Tests/Fixtures/W04/builds/error-app/Sources/main.gikh does not exist"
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

# 1. The locked suite.
output="$(swift test --filter '\.W04_5_' -Xswiftc -warnings-as-errors 2>&1)"
status=$?
echo "$output" | tail -n 60
[ "$status" -eq 0 ] || fail "the W04_5_ tests failed or crashed (swift test exit $status)"
count="$(echo "$output" | sed -n 's/.*Test run with \([0-9][0-9]*\) tests\{0,1\} .*passed.*/\1/p' | tail -n 1)"
[ -n "$count" ] || fail "could not read the test count from swift test output"
[ "$count" -gt 0 ] || fail "no W04_5_ test ran"
echo "$count W04_5_ tests ran and passed"

# 2. Through gikh compile.
swift build --package-path "$ROOT" --product gikh > "$WORK/gbuild.log" 2>&1 \
    || { tail -n 25 "$WORK/gbuild.log"; fail "swift build --product gikh failed in the root package"; }
GBIN="$(swift build --package-path "$ROOT" --show-bin-path 2>/dev/null)" || fail "cannot find the root build products directory"
[ -x "$GBIN/gikh" ] || fail "the gikh executable was not built at $GBIN/gikh"
mkdir -p "$WORK/lib" "$WORK/cwd" "$WORK/tmp" "$WORK/out" || fail "cannot create work directories"
xcrun swiftc -parse-as-library -emit-library -static -emit-module -module-name _פרוב_יסוד \
    -emit-module-path "$WORK/lib/_פרוב_יסוד.swiftmodule" "$WRAP" -o "$WORK/lib/lib_פרוב_יסוד.a" \
    > "$WORK/wrap.log" 2>&1 || { tail -n 20 "$WORK/wrap.log"; fail "the wrapper module _פרוב_יסוד does not build with swiftc"; }

if (cd "$WORK/cwd" && TMPDIR="$WORK/tmp/" "$GBIN/gikh" compile "$EC" -o "$WORK/out/e" \
        -- -I "$WORK/lib" -L "$WORK/lib" -l_פרוב_יסוד) > "$WORK/compile.log" 2>&1 < /dev/null; then
    tail -n 15 "$WORK/compile.log"
    fail "gikh compile of error-compile/main.gikh succeeded; it must fail because of the deliberate error"
fi
python3 -I - "$WORK/compile.log" "$EC" "$WORK/tmp" <<'PYTHON' || exit 1
import os, re, sys
log, gikh, tmp = sys.argv[1:4]
def fail(msg):
    print(msg); sys.exit(1)
def cps(s):
    return "".join(chr(int(h, 16)) for h in s.split())
GIKH_MOD = cps("05F4 05E4 05E8 05D5 05D1 05BE 05D9 05E1 05D5 05D3")   # the Yiddish module name
SWIFT_MOD = cps("005F 05E4 05E8 05D5 05D1 005F 05D9 05E1 05D5 05D3")  # its Mode C form
MEMBER = cps("05E0 05D9 05D8 05BE 05D3 05D0")                          # the missing member
text = re.sub(r"\x1b\[[0-9;]*m", "", open(log, encoding="utf-8", errors="replace").read())
lines = text.splitlines()
prefixes = {gikh + ":4:23: error: ", os.path.realpath(gikh) + ":4:23: error: "}
hit = [l for l in lines if any(l.startswith(p) for p in prefixes)]
if not hit:
    near = [l for l in lines if "error:" in l][:3]
    fail("no line starts with '<error-compile/main.gikh>:4:23: error: ' (error lines seen: %s)" % (near or "none"))
if not any(GIKH_MOD in l and MEMBER in l for l in hit):
    fail("the :4:23 error line lacks the Yiddish module name or the member name: %s" % hit[0])
for l in lines:
    if "error:" in l and SWIFT_MOD in l:
        fail("an error line still shows the Mode C module name: %s" % l[:200])
tmps = {tmp, os.path.realpath(tmp)}
for l in lines:
    if "main.swift" in l or any(t in l for t in tmps):
        fail("a diagnostic line names the generated file or the temporary directory: %s" % l[:200])
print("gikh compile: " + hit[0][:200])
PYTHON

# 3. Through xcodebuild.
rm -rf "${EA:?}/.build"
if bash "$EA/build.sh" > "$WORK/xcode.log" 2>&1 < /dev/null; then
    tail -n 15 "$WORK/xcode.log"
    fail "error-app/build.sh succeeded; it must fail because of the deliberate error"
fi
python3 -I - "$WORK/xcode.log" "$EA/Sources/main.gikh" <<'PYTHON' || exit 1
import os, re, sys
log, gikh = sys.argv[1:3]
text = re.sub(r"\x1b\[[0-9;]*m", "", open(log, encoding="utf-8", errors="replace").read())
want = os.path.realpath(gikh)
pat = re.compile(r"""(?:^|[/\s'"(])([^\s'"(]*main\.gikh):13:[0-9]+: .*\berror:""")
for line in text.splitlines():
    m = pat.search(line)
    if m and os.path.realpath(m.group(1)) == want:
        print("xcodebuild: " + line.strip()[:200]); sys.exit(0)
near = [l.strip()[:200] for l in text.splitlines() if "main.gikh" in l and "error" in l][:3]
print("the xcodebuild output has no 'error:' line naming error-app/Sources/main.gikh:13: (lines mentioning the file: %s)" % (near or "none"))
sys.exit(1)
PYTHON
echo "gikh reported the error at .gikh:4:23 with the Yiddish names; xcodebuild reported it at main.gikh:13"
