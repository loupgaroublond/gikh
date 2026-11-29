#!/usr/bin/env bash
# name: the SDK diff of two fixture versions of an interface lists exactly the added and removed symbols
# Plan: docs/w07-test-plan.md §9.2 (criterion W07.7). The locked suite W07_7_, then `gikh bridge --diff` of the fixture
# interfaces: the eight lines of §9.1 byte for byte, the reverse direction swaps + and -, and a diff of a file with itself is empty.
set -u
fail() { echo "$1"; exit 1; }
ROOT="${GIKH_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
cd "$ROOT" || fail "cannot enter $ROOT"
WORK="$(mktemp -d)" || fail "cannot create a temporary directory"
trap 'rm -rf "${WORK:?}"' EXIT
# Builds the root package with warnings as errors and finds the gikh executable.
build_gikh() {
    swift build -Xswiftc -warnings-as-errors > "$WORK/build.log" 2>&1 \
        || { tail -n 25 "$WORK/build.log"; fail "swift build -Xswiftc -warnings-as-errors failed in the root package"; }
    GBIN="$(swift build --show-bin-path 2>/dev/null)" || fail "cannot find the build products directory"
    [ -x "$GBIN/gikh" ] || fail "the gikh executable was not built at $GBIN/gikh"
}
# bridge <args...>: runs `gikh bridge <args...>` in the current directory. The
# output is in BRIDGE_OUT and printed; a non-zero exit fails the check.
bridge() {
    BRIDGE_OUT="$("$GBIN/gikh" bridge "$@" 2>&1)"
    local status=$?
    printf '%s\n' "$BRIDGE_OUT" | tail -n 40
    if [ "$status" -ne 0 ]; then
        case "$BRIDGE_OUT" in
            *"unknown command"*) fail "gikh has no 'bridge' subcommand yet (gikh bridge $* printed: unknown command)" ;;
        esac
        fail "gikh bridge $* failed (exit $status)"
    fi
}
# bridge_expect_failure <args...>: the same command must exit non-zero (not 64, usage).
bridge_expect_failure() {
    BRIDGE_OUT="$("$GBIN/gikh" bridge "$@" 2>&1)"
    BRIDGE_STATUS=$?
}
# run_suite <N>: the locked suite W07_<N>_ ran at least one test and all passed.
run_suite() {
    local n="$1" output status count
    output="$(swift test --filter "\\.W07_${n}_" -Xswiftc -warnings-as-errors 2>&1)"
    status=$?
    echo "$output" | tail -n 60
    [ "$status" -eq 0 ] || fail "the W07_${n}_ tests failed or crashed (swift test exit $status)"
    count="$(echo "$output" | sed -n 's/.*Test run with \([0-9][0-9]*\) tests\{0,1\} .*passed.*/\1/p' | tail -n 1)"
    [ -n "$count" ] || fail "could not read the test count from swift test output"
    [ "$count" -gt 0 ] || fail "no W07_${n}_ test ran"
    echo "$count W07_${n}_ tests ran and passed"
}

FIXDIR="Tests/Fixtures/W07"
for f in Kit.swiftinterface Kit-v2.swiftinterface; do
    [ -s "$FIXDIR/$f" ] || fail "$FIXDIR/$f does not exist or is empty"
done

run_suite 7
build_gikh

cat > "$WORK/expected.txt" <<'TEXT'
+ Kit type Grid
+ Kit.Box func shuffled()
+ Kit.Grid init init(rows:)
+ Kit.Side case center
+ Kit.Store func load(force:)
- Kit func frobnicate()
- Kit.Shape func describe()
- Kit.Store func load()
TEXT
# The same symbols with the direction reversed: what was removed is added and the other way round, each list sorted again.
cat > "$WORK/expected-reverse.txt" <<'TEXT'
+ Kit func frobnicate()
+ Kit.Shape func describe()
+ Kit.Store func load()
- Kit type Grid
- Kit.Box func shuffled()
- Kit.Grid init init(rows:)
- Kit.Side case center
- Kit.Store func load(force:)
TEXT
run_diff() { # old new outfile
    "$GBIN/gikh" bridge --diff "$FIXDIR/$1" "$FIXDIR/$2" --module Kit > "$3" 2> "$WORK/diff.err"
    local status=$?
    if [ "$status" -ne 0 ]; then
        cat "$WORK/diff.err" | tail -n 10
        grep -q 'unknown command' "$WORK/diff.err" && fail "gikh has no 'bridge' subcommand yet (gikh bridge --diff printed: unknown command)"
        fail "gikh bridge --diff $1 $2 --module Kit failed (exit $status)"
    fi
}
run_diff Kit.swiftinterface Kit-v2.swiftinterface "$WORK/got.txt"
cmp -s "$WORK/got.txt" "$WORK/expected.txt" || { diff "$WORK/expected.txt" "$WORK/got.txt" | head -n 20; fail "gikh bridge --diff Kit.swiftinterface Kit-v2.swiftinterface --module Kit does not print exactly the eight expected lines"; }
run_diff Kit-v2.swiftinterface Kit.swiftinterface "$WORK/got-reverse.txt"
cmp -s "$WORK/got-reverse.txt" "$WORK/expected-reverse.txt" || { diff "$WORK/expected-reverse.txt" "$WORK/got-reverse.txt" | head -n 20; fail "the reverse diff (Kit-v2 to Kit) does not swap the added and removed symbols"; }
run_diff Kit.swiftinterface Kit.swiftinterface "$WORK/got-same.txt"
[ ! -s "$WORK/got-same.txt" ] || { head -n 10 "$WORK/got-same.txt"; fail "the diff of an interface with itself is not empty"; }
echo "W07.7: gikh bridge --diff lists exactly the 5 added and 3 removed symbols; the reverse diff and the self diff are right"
