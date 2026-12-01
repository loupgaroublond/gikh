#!/usr/bin/env bash
# name: W09.0: every app's Mode C type-checks file by file, no word missing, nothing unselected
# W09.0 (docs/w09-test-plan.md §2.1): the gate "P1–P13 done". For each of the five apps, Mode B from
# the original (to-yiddish), Mode C (to-hybrid) and the per-file type check against the library built
# at the tree give 0 errors; `gikh bridge --missing-words` prints nothing; `gikh scan` of the five
# Mode A apps (index stores from swiftc) with `--format diff` against bibliotek/selection.yaml has no
# `+` line. Before it passes it prints the errors grouped by the causes of §0: the work list.
#
# The original of each app is ${GIKH_MODE_A_DIR:-.mode-a}/<app>/Sources when that exists (before the
# app is converted); otherwise the Mode A regenerated from the committed Examples/<app> (after).
# With neither, the app fails by name. Every step runs; the check fails at the end with a summary.
export NO_COLOR=1  # task 0111, D-0076 (lib.sh sets it too)
W09_CHECK_NUMBER="0"
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
w09_init cli
CHECK_ID="W09.0"
EVID="${EVID%/cli}"
build_gikh
export GIKH GBIN
swift_flags
FAILURES=()
note_failure() { FAILURES+=("$1"); echo "FAILED: $1"; }

TOTAL=0
SCAN_ARGS=()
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
    # The target facts first, as the build plugin's prepass does (D-0096, D-0113): without them a fallback
    # that depends on a declaration in another file of the target is not applied.
    "$GIKH" target-facts "$W/b" -o "$W/facts.txt" > "$W/tf.log" 2>&1 \
        || { tail -n 5 "$W/tf.log"; note_failure "$APP: gikh target-facts failed"; continue; }
    "$GIKH" to-hybrid "$W/b" -o "$W/c" --target-facts "$W/facts.txt" > "$W/hy.log" 2>&1 \
        || { tail -n 5 "$W/hy.log"; note_failure "$APP: gikh to-hybrid failed"; continue; }
    bash "$W09_EXAMPLES_DIR/tcpf.sh" "$APP" "$W/c" > "$W/tcpf.out" 2>&1
    status=$?
    grep -E ': error: ' "$W/tcpf.out" > "$W/errors.txt"
    n="$(wc -l < "$W/errors.txt" | tr -d ' ')"
    if [ "$status" -ne 0 ] && [ "$n" -eq 0 ]; then
        tail -n 5 "$W/tcpf.out"; note_failure "$APP: the per-file type check did not run: $(tail -n 1 "$W/tcpf.out")"; continue
    fi
    echo "$APP: Mode C from $from: $n errors in the per-file type check"
    if [ "$n" -gt 0 ]; then
        python3 -I "$W09_EXAMPLES_DIR/classify.py" "$APP" "$W/errors.txt" "$ORIG" > "$W/classified.tsv"
        grep -v $'\t' "$W/classified.tsv" | sed 's/^/  /'
        TOTAL=$((TOTAL + n))
        note_failure "$APP: $n type-check errors in Mode C (first: $(head -n 1 "$W/errors.txt"))"
    fi
    cat "$W/errors.txt" "$W/classified.tsv" > "$EVID/w09.0-$APP.txt" 2>/dev/null
    # The index store of the original, for the scan: swiftc -c with indexing, one unit per source file
    # (D-0103); the object files go to $W/objects, inside the work directory.
    mkdir -p "$W/built"
    [ "$APP" = "cli" ] && cp -R "$GBIN/ArgumentParser.swiftmodule" "$W/built/"
    LIB=(-parse-as-library)   # every original uses @main (a lone file would otherwise be a main file)
    mkdir -p "$W/objects"; ORIG_ABS="$(cd "$ORIG" && pwd)"
    if (cd "$W/objects" && find "$ORIG_ABS" -name '*.swift' -print0 | sort -z | xargs -0 xcrun swiftc -c "${LIB[@]}" "${SWIFT_FLAGS[@]}" \
            -module-name "$MODULE" -index-store-path "$W/built/index") > "$W/index.log" 2>&1; then
        SCAN_ARGS+=("${ORIG%/Sources}" --built "$W/built")
    else
        grep -E 'error:' "$W/index.log" | head -n 3
        note_failure "$APP: the original does not compile, so it has no index store for the scan"
    fi
done

echo "every app: $TOTAL type-check errors in Mode C"

(cd "$ROOT" && "$GIKH" bridge --missing-words) > "$WORK/missing.txt" 2>&1 || note_failure "gikh bridge --missing-words failed: $(tail -n 1 "$WORK/missing.txt")"
if [ -s "$WORK/missing.txt" ]; then
    head -n 10 "$WORK/missing.txt"
    note_failure "gikh bridge --missing-words prints $(wc -l < "$WORK/missing.txt" | tr -d ' ') lines (words the library needs and the lexicon lacks)"
else
    echo "gikh bridge --missing-words: nothing missing"
fi

if [ "${#SCAN_ARGS[@]}" -eq 15 ]; then
    if (cd "$ROOT" && "$GIKH" scan "${SCAN_ARGS[@]}" --format diff) > "$WORK/scan.diff" 2> "$WORK/scan.err"; then
        plus="$(grep -c '^+ ' "$WORK/scan.diff")"
        cp "$WORK/scan.diff" "$EVID/w09.0-scan.diff"
        if [ "$plus" -gt 0 ]; then
            grep '^+ ' "$WORK/scan.diff" | head -n 10
            note_failure "gikh scan --format diff of the five apps has $plus '+' lines (symbols the apps use that bibliotek/selection.yaml lacks)"
        else
            echo "gikh scan --format diff: no '+' line ($(grep -c '^- ' "$WORK/scan.diff") '-' lines, informative)"
        fi
    else
        tail -n 5 "$WORK/scan.err"; note_failure "gikh scan of the five apps failed: $(tail -n 1 "$WORK/scan.err")"
    fi
else
    note_failure "gikh scan --format diff was not run: not every app has an index store"
fi
echo "evidence: $EVID"
if [ "${#FAILURES[@]}" -gt 0 ]; then
    fail "W09.0 failed (${#FAILURES[@]} failures; $TOTAL type-check errors in all); first: ${FAILURES[0]}"
fi
echo "W09.0: every app's Mode C type-checks file by file with 0 errors, no word is missing, and the scan finds nothing unselected"
