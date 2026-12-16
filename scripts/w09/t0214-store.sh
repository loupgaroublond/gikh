#!/usr/bin/env bash
# Task 0214 (tests first): a SwiftData program written in Yiddish runs. No screen, no app with a window.
#
# Takes the Mode B program of Tests/Fixtures/T0214/store (two `@״מאָדעל` classes with a to-many relationship, Yiddish
# property names), runs `gikh to-hybrid` on it, compiles the Mode C with swiftc against the built library, and runs
# the program: it makes an IN-MEMORY and an ON-DISK (a temporary directory) ModelContainer, inserts, saves, fetches
# with a predicate and a sort, and prints; the output must be Tests/Fixtures/T0214/store/expected.txt and the exit
# status 0. Two variants, each its own program: `names` (the project's names table, the fixture's לעקסיקאן.yaml, gives
# the English names) and `fixed` (no table: D-0179's fixed ASCII spelling).
#
#   GIKH_ROOT=<checkout> scripts/w09/t0214-store.sh
#
# Red at the base: Mode C keeps the Yiddish model names and Core Data aborts building its model:
#   NSUnknownKeyException, "The key '״מחבר' is not defined for this NSKnownKeysDictionary" (exit 134, SIGABRT).
# Passes when B→C writes the model classes and their stored properties with ASCII names plus the Yiddish forwarders
# and the alias (D-0179, forwarder design; the hand-written control has that shape).
#
# Environment (all optional):
#   GIKH_T0214_SKIP_BUILD  1: `gikh` and the library are already built (the bin path of `swift build --show-bin-path`)
#   GIKH_T0214_CONTROL     1: the `names` variant compiles the hand-written Mode C of Tests/Fixtures/T0214/store/control
#                          instead of B→C's output (a control of this script's logic: it must pass at the base); the
#                          `fixed` variant is skipped
#   GIKH_T0214_SDK         the SDK path (default: the Xcode SDK of `xcode-select -p`)
#   GIKH_T0214_TARGET      the compiler's -target (default arm64-apple-macosx27.0)
#   GIKH_T0214_LIMIT       seconds the program may run (default 120)
set -u
export NO_COLOR=1
ROOT="${GIKH_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
cd "$ROOT" || { echo "cannot enter $ROOT"; exit 1; }
fail() { echo "t0214-store: $1"; exit 1; }
FIX="$ROOT/Tests/Fixtures/T0214/store"
RUN="$ROOT/scripts/w09/t0214_run.py"
SDK="${GIKH_T0214_SDK:-$(xcode-select -p)/Platforms/MacOSX.platform/Developer/SDKs/MacOSX.sdk}"
TARGET="${GIKH_T0214_TARGET:-arm64-apple-macosx27.0}"
LIMIT="${GIKH_T0214_LIMIT:-120}"
[ -d "$SDK" ] || fail "no SDK at $SDK (set GIKH_T0214_SDK)"
WORK="$(mktemp -d)" || fail "cannot create a temporary directory"
trap 'rm -rf "${WORK:?}"' EXIT

if [ "${GIKH_T0214_SKIP_BUILD:-0}" != 1 ]; then
    swift build --product gikh > "$WORK/build.log" 2>&1 || { tail -n 25 "$WORK/build.log"; fail "swift build --product gikh failed"; }
    swift build --product ביבליאָטעק > "$WORK/build.log" 2>&1 \
        || { tail -n 25 "$WORK/build.log"; fail "swift build --product ביבליאָטעק failed"; }
fi
BIN="$(swift build --show-bin-path 2>/dev/null)" || fail "cannot find the build products directory"
GIKH="$BIN/gikh"
[ -x "$GIKH" ] || fail "no gikh executable at $GIKH"
[ -d "$BIN/_גיך_דאַטן.swiftmodule" ] || [ -d "$BIN/Modules/_גיך_דאַטן.swiftmodule" ] || fail "the library's modules were not built in $BIN"
MODULES="$BIN"
[ -d "$BIN/_גיך_דאַטן.swiftmodule" ] || MODULES="$BIN/Modules"
# The objects the program needs: the SwiftData wrapper and what it imports.
OBJECTS=()
for name in גיך־דאַטן יסוד גיך אָביעקטיװ־צע באַאָבאַכטונג; do
    [ -f "$BIN/״$name.o" ] || fail "no object $BIN/״$name.o"
    OBJECTS+=("$BIN/״$name.o")
done

status=0
for variant in names fixed; do
    if [ "$variant" = fixed ] && [ "${GIKH_T0214_CONTROL:-0}" = 1 ]; then echo "SKIP fixed (control mode)"; continue; fi
    dir="$WORK/$variant"; mkdir -p "$dir/in" "$dir/c" "$dir/disk"
    cp "$FIX/Models.gikh" "$FIX/main.gikh" "$dir/in/"
    if [ "${GIKH_T0214_CONTROL:-0}" = 1 ]; then
        cp "$FIX/control/Models.swift" "$FIX/control/main.swift" "$dir/c/"
    else
        options=(--module Store --fallback-report "$dir/report.tsv")
        [ "$variant" = names ] && options+=(--project "$FIX/proj")
        "$GIKH" to-hybrid "$dir/in/Models.gikh" "$dir/in/main.gikh" -o "$dir/c" "${options[@]}" > "$dir/to-hybrid.log" 2>&1 \
            || { cat "$dir/to-hybrid.log"; echo "FAIL $variant: gikh to-hybrid failed"; status=1; continue; }
    fi
    xcrun swiftc -sdk "$SDK" -target "$TARGET" -swift-version 6 -I "$MODULES" -module-name Store \
        "$dir/c/Models.swift" "$dir/c/main.swift" "${OBJECTS[@]}" -o "$dir/program" > "$dir/swiftc.log" 2>&1 \
        || { grep -E "error" "$dir/swiftc.log" | head -n 15; echo "FAIL $variant: the Mode C does not compile"; status=1; continue; }
    python3 -I "$RUN" "$LIMIT" "$dir/program" "$dir/disk" > "$dir/output.txt" 2>&1
    code=$?
    if [ "$code" -eq 0 ] && cmp -s "$dir/output.txt" "$FIX/expected.txt"; then
        echo "PASS $variant: exit 0, output as expected"
    else
        exception="$(grep -m1 -E "NSUnknownKeyException|NSInvalidArgumentException|Fatal error|limit of" "$dir/output.txt" | cut -c1-200)"
        echo "FAIL $variant: exit $code${exception:+; $exception}"
        [ "$code" -eq 0 ] && diff "$FIX/expected.txt" "$dir/output.txt" | head -n 10
        status=1
    fi
done
[ "$status" -eq 0 ] && echo "t0214-store: passes"
exit "$status"
