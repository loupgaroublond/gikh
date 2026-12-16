#!/usr/bin/env bash
# Task 0227: the macro expansion of each of the five macros is the same under the English name and under the Yiddish
# declaration the generator writes (docs/w11-plan.md §1.3, experiment S1). Not a `swift test`: it builds the library
# (`swift build --product ביבליאָטעק`, minutes) and runs the compiler on five pairs of files,
# Tests/Fixtures/T0227/expansion/<macro>.{en,yi}.swift, with -dump-macro-expansions; the two outputs are normalised
# (scripts/w11/t0227_normalize.py: mangled names, base64 strings, positions, the macro's name) and must be equal.
#
#   GIKH_ROOT=<checkout> scripts/w11/t0227-expansion.sh
#
# Red at the base: the generated library declares no Yiddish macro (the first step names the five that are missing).
# Passes when the generator has written, and the library built, `public macro ״צושטאַנד`, `״באַאָבאַכטבאַר`,
# `״מאָדעל`, `״אָנפֿרעג` (with the `סאָרטירן` overload, whose Yiddish initializer the library has) and `״פּרעדיקאַט`.
#
# Environment (all optional):
#   GIKH_T0227_SDK          the SDK path (default: the Xcode SDK of `xcode-select -p`)
#   GIKH_T0227_TARGET       the compiler's -target (default arm64-apple-macosx27.0)
#   GIKH_T0227_DECLARATIONS a Swift file declaring the Yiddish macros, compiled as module M2 and imported in place of the
#                           library (a control of this script's logic with experiment S1's evidence/W11/spikes/M2.swift;
#                           `query-sort` is then skipped because M2 has no Yiddish-labelled initializer, S2)
#   GIKH_T0227_SKIP_BUILD   1: the library is already built (the bin path is the one of `swift build --show-bin-path`)
set -u
export NO_COLOR=1
ROOT="${GIKH_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
cd "$ROOT" || { echo "cannot enter $ROOT"; exit 1; }
fail() { echo "t0227-expansion: $1"; exit 1; }
FIX="$ROOT/Tests/Fixtures/T0227/expansion"
NORM="$ROOT/scripts/w11/t0227_normalize.py"
SDK="${GIKH_T0227_SDK:-$(xcode-select -p)/Platforms/MacOSX.platform/Developer/SDKs/MacOSX.sdk}"
TARGET="${GIKH_T0227_TARGET:-arm64-apple-macosx27.0}"
[ -d "$SDK" ] || fail "no SDK at $SDK (set GIKH_T0227_SDK)"
WORK="$(mktemp -d)" || fail "cannot create a temporary directory"
trap 'rm -rf "${WORK:?}"' EXIT
SWIFTC=(xcrun swiftc -sdk "$SDK" -target "$TARGET" -swift-version 6 -parse-as-library)

# Step 1: the declarations exist (the generated sources, or the control's file).
INCLUDE=()
SKIP=""
if [ -n "${GIKH_T0227_DECLARATIONS:-}" ]; then
    DECL="$GIKH_T0227_DECLARATIONS"
    [ -f "$DECL" ] || fail "no such file: $DECL"
    mkdir -p "$WORK/m2" && cp "$DECL" "$WORK/m2/M2.swift"
    "${SWIFTC[@]}" -emit-module -module-name M2 "$WORK/m2/M2.swift" -o "$WORK/m2/M2.swiftmodule" > "$WORK/m2.log" 2>&1 \
        || { tail -n 20 "$WORK/m2.log"; fail "the declarations file does not compile"; }
    INCLUDE=(-I "$WORK/m2")
    LIBRARY=M2
    SKIP="query-sort"
else
    LIBRARY=ביבליאָטעק
    missing=""
    for name in צושטאַנד באַאָבאַכטבאַר מאָדעל אָנפֿרעג פּרעדיקאַט; do
        grep -rqF "public macro ״${name}" "$ROOT/Sources/$LIBRARY" 2>/dev/null || missing="$missing ״$name"
    done
    [ -z "$missing" ] || fail "the generated library declares no macro named:$missing (Sources/$LIBRARY)"
    if [ "${GIKH_T0227_SKIP_BUILD:-0}" != 1 ]; then
        swift build --product "$LIBRARY" > "$WORK/build.log" 2>&1 \
            || { tail -n 25 "$WORK/build.log"; fail "swift build --product $LIBRARY failed"; }
    fi
    BIN="$(swift build --show-bin-path 2>/dev/null)" || fail "cannot find the build products directory"
    # The module directory: `Modules/` under the products of the native build system, the products
    # directory itself under swiftbuild (as scripts/checks/W07.2.sh reads it).
    MODULES="$BIN/Modules"
    [ -d "$MODULES" ] || MODULES="$BIN"
    [ -d "$MODULES/$LIBRARY.swiftmodule" ] || fail "no $MODULES/$LIBRARY.swiftmodule: the library module was not built"
    INCLUDE=(-I "$MODULES")
fi

# Step 2: each pair compiles, and the normalised expansions are equal.
status=0
for pair in state observable model query query-sort predicate; do
    if [ "$pair" = "$SKIP" ]; then echo "SKIP $pair (control mode)"; continue; fi
    en="$FIX/$pair.en.swift"
    yi="$WORK/$pair.yi.swift"
    sed "s/^import ביבליאָטעק\$/import $LIBRARY/" "$FIX/$pair.yi.swift" > "$yi"
    "${SWIFTC[@]}" -typecheck "$en" -Xfrontend -dump-macro-expansions > "$WORK/$pair.en.out" 2>&1 \
        || { tail -n 15 "$WORK/$pair.en.out"; echo "FAIL $pair: the English file does not compile"; status=1; continue; }
    "${SWIFTC[@]}" -typecheck "${INCLUDE[@]}" "$yi" -Xfrontend -dump-macro-expansions > "$WORK/$pair.yi.out" 2>&1 \
        || { tail -n 15 "$WORK/$pair.yi.out"; echo "FAIL $pair: the Yiddish file does not compile"; status=1; continue; }
    python3 -I "$NORM" "$WORK/$pair.en.out" > "$WORK/$pair.en.norm"
    python3 -I "$NORM" "$WORK/$pair.yi.out" > "$WORK/$pair.yi.norm"
    [ -s "$WORK/$pair.en.norm" ] || { echo "FAIL $pair: the English dump is empty (no expansion was made)"; status=1; continue; }
    if diff -u "$WORK/$pair.en.norm" "$WORK/$pair.yi.norm" > "$WORK/$pair.diff"; then
        echo "PASS $pair: $(wc -l < "$WORK/$pair.en.norm" | tr -d ' ') normalised lines of expansion are equal"
    else
        head -n 30 "$WORK/$pair.diff"
        echo "FAIL $pair: the expansions differ"
        status=1
    fi
done
exit $status
