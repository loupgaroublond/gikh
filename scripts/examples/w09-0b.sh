#!/usr/bin/env bash
# name: W09.0b: every app's Mode C compiles past type-checking (whole module, to SIL) against the library of the tree
# W09.0b (task 0151). W09.0 type-checks only, and a type check never reads the serialized body of a
# library wrapper: a `@_transparent` wrapper that the compiler cannot deserialize (task 0151: the
# accessors of `CGSize.width` compiled in a module that does not load CoreGraphics) passes W09.0 and
# first fails in xcodebuild (W09x.7), with a compiler crash and no error line. This check compiles
# each app's Mode C as one module through SIL generation and the mandatory passes
# (`swiftc -emit-sil -wmo`), where every transparent wrapper used is inlined, with -Onone and with -O
# (where `@inlinable` bodies are read too). Nothing is linked and nothing is run.
#
# The Mode C of each app is made as W09.0 makes it: from ${GIKH_MODE_A_DIR:-.mode-a}/<app>/Sources
# when that exists, otherwise from the Mode A regenerated from the committed Examples/<app>; then
# to-yiddish, target-facts, to-hybrid, implicit-imports. Every app is tried; the check fails at the
# end with a summary. A compiler crash is reported with its "While …" lines.
export NO_COLOR=1  # task 0111, D-0076 (lib.sh sets it too)
W09_CHECK_NUMBER="0b"
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
w09_init cli
CHECK_ID="W09.0b"
EVID="${EVID%/cli}"
build_gikh
swift_flags
FAILURES=()
note_failure() { FAILURES+=("$1"); echo "FAILED: $1"; }

for app in $W09_APPS; do
    set -- $(app_info "$app"); APP="$1"; MODULE="$3"; EX="$ROOT/Examples/$APP"
    W="$WORK/$APP"; mkdir -p "$W/proj"
    if [ -d "$MODE_A/$APP/Sources" ]; then
        ORIG="$MODE_A/$APP/Sources"; from="$MODE_A/$APP"
        if [ -f "$EX/לעקסיקאן.yaml" ]; then cp "$EX/לעקסיקאן.yaml" "$W/proj/"
        elif [ -f "$MODE_A/$APP/לעקסיקאן.yaml" ]; then cp "$MODE_A/$APP/לעקסיקאן.yaml" "$W/proj/"; fi
    elif [ -d "$EX/Sources" ] && [ -n "$(find "$EX/Sources" -name '*.gikh' | head -n 1)" ]; then
        mkdir -p "$W/a"
        regen_mode_a "$W/a/Sources" || { cat "$W/a/Sources.err"; note_failure "$APP: to-english of Examples/$APP failed"; continue; }
        rm -f "$W/a/Sources.log" "$W/a/Sources.err"
        ORIG="$W/a/Sources"; from="Examples/$APP (regenerated Mode A)"
        [ -f "$EX/לעקסיקאן.yaml" ] && cp "$EX/לעקסיקאן.yaml" "$W/proj/"
    else
        note_failure "$APP: no original to check: neither $MODE_A/$APP/Sources (set GIKH_MODE_A_DIR) nor a converted Examples/$APP"
        continue
    fi
    "$GIKH" to-yiddish "$ORIG" -o "$W/b" --project "$W/proj" --module "$MODULE" > "$W/ty.log" 2>&1 \
        || { tail -n 5 "$W/ty.log"; note_failure "$APP: gikh to-yiddish failed"; continue; }
    "$GIKH" target-facts "$W/b" -o "$W/facts.txt" > "$W/tf.log" 2>&1 \
        || { tail -n 5 "$W/tf.log"; note_failure "$APP: gikh target-facts failed"; continue; }
    "$GIKH" to-hybrid "$W/b" -o "$W/c" --target-facts "$W/facts.txt" > "$W/hy.log" 2>&1 \
        || { tail -n 5 "$W/hy.log"; note_failure "$APP: gikh to-hybrid failed"; continue; }
    mkdir -p "$W/m"
    (cd "$W/c" && find . -name '*.swift' -type f -print0 | xargs -0 -I{} cp {} "$W/m/") || { note_failure "$APP: cannot copy the Mode C"; continue; }
    [ -f "$W/m/_GikhImplicitImports.swift" ] || "$GIKH" implicit-imports "$W/m/_GikhImplicitImports.swift" > /dev/null 2>&1 \
        || { note_failure "$APP: gikh implicit-imports failed"; continue; }
    FILES=()
    while IFS= read -r -d '' f; do FILES+=("$f"); done < <(cd "$W/m" && find . -maxdepth 1 -name '*.swift' -type f -print0 | sort -z)
    [ "${#FILES[@]}" -gt 1 ] || { note_failure "$APP: no Mode C files to compile"; continue; }
    LIB=(-parse-as-library)
    [ "$APP" = "cli" ] && LIB=()   # as scripts/examples/tcpf.sh
    for level in -Onone -O; do
        log="$W/emit-sil$level.log"
        # The braces keep the shell's own "Segmentation fault" line for a crashed compiler out of the output.
        { (cd "$W/m" && xcrun swiftc -emit-sil -wmo "$level" "${LIB[@]}" "${SWIFT_FLAGS[@]}" -module-name App -o "$W/app$level.sil" "${FILES[@]}") > "$log" 2>&1; } 2> /dev/null
        status=$?
        cp "$log" "$EVID/w09.0b-$APP$level.log" 2>/dev/null
        if [ "$status" -eq 0 ] && [ -s "$W/app$level.sil" ]; then
            echo "$APP: Mode C from $from: ${#FILES[@]} files compiled to SIL ($level)"
        else
            why="$(grep -E -m 1 'While deserializing|: error: ' "$log" | cut -c 1-300)"
            [ -n "$why" ] || why="$(grep -E -m 1 'While running pass|error: ' "$log" | cut -c 1-300)"
            grep -E 'While |: error: ' "$log" | cut -c 1-300 | head -n 6 | sed 's/^/  /'
            note_failure "$APP: swiftc -emit-sil -wmo $level exit $status: ${why:-no error line (see the log)}"
        fi
        rm -f "$W/app$level.sil"
    done
done

echo "evidence: $EVID"
if [ "${#FAILURES[@]}" -gt 0 ]; then
    fail "W09.0b failed (${#FAILURES[@]} failures); first: ${FAILURES[0]}"
fi
echo "W09.0b: the Mode C of every app compiles to SIL, -Onone and -O"
