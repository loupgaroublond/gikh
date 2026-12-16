#!/usr/bin/env bash
# name: W09x.11 and W09x.12: Mode C and Mode A compared in canonical SIL
# W09x.11 and W09x.12 (docs/w09-test-plan.md §2.2, Q21), no GUI: Mode C means what Mode A means.
#
#   scripts/examples/parity.sh 11 <app>     resolution parity  (evidence resolution-parity.txt)
#   scripts/examples/parity.sh 12 <app>     witness parity     (evidence witnesses.txt)
#
# Both modes come from the committed .gikh: Mode A is regenerated with to-english (as mode-a.sh does),
# Mode C is to-hybrid plus implicit-imports (what the build plugin compiles). Each is compiled to
# canonical SIL of the whole module (swiftc -emit-sil -wmo -g, debug locations printed), against the
# library built from the tree. Every wrapper of ביבליאָטעק is @_transparent, so after the mandatory
# passes a Yiddish call shows up in Mode C's SIL as a reference to the very declaration the wrapper
# forwards to, at the call site. sil_parity.py compares the two (see its header). This observes
# resolution through SIL, not through -dump-ast plus the manifest (the plan's wording): see the
# report's choices.
#
# Known differences (task 0184, the user's decision of 2026-12-06): W09x.11 passes when every differing line
# is in the app's reviewed list scripts/examples/known-differences/<app>.txt, exactly, and no entry is stale
# (known_differences.py says how lines are identified and what fails). The file must exist; an empty list is
# the end state (task 0185). W09x.12 has no list.
#
# Floors (references or witness-table entries compared, per app): a check that compared almost
# nothing proves nothing. W09_PARITY_FLOOR lowers them for the scripts' own self-tests on tiny apps,
# and only together with W09_SELF_TEST=1; such a run prints its result, then a NOTE, and exits 3:
# it never counts as a pass (review S3). Without W09_SELF_TEST=1 the variable makes the check fail.
export NO_COLOR=1  # task 0111, D-0076 (lib.sh sets it too)
W09_CHECK_NUMBER="${1:-?}"
case "$W09_CHECK_NUMBER" in
    11) KIND=resolution; OUTNAME=resolution-parity.txt ;;
    12) KIND=witness; OUTNAME=witnesses.txt ;;
    *) echo "usage: scripts/examples/parity.sh <11|12> <app>"; exit 1 ;;
esac
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
w09_init "${2:-}"
require_converted
build_gikh
swift_flags

# Floors from the Mode A originals compiled against themselves (evidence/W09/checks-report.md):
# references cli 1164, swiftui 1171, charts 1569, swiftdata 1278, viewer 1540; witness entries
# 261, 137, 143, 135, 77.
if [ "$KIND" = resolution ]; then FLOOR=1000; else FLOOR=50; fi
SELF_TEST=0
if [ -n "${W09_PARITY_FLOOR:-}" ]; then
    # Review S3: only together with W09_SELF_TEST=1, and then the run never counts as a pass.
    [ "${W09_SELF_TEST:-}" = "1" ] || fail "W09_PARITY_FLOOR is set without W09_SELF_TEST=1; the floor is lowered only for the scripts' own self-tests"
    FLOOR="$W09_PARITY_FLOOR"
    SELF_TEST=1
    echo "NOTE: SELF-TEST: the floor is lowered to $FLOOR by W09_PARITY_FLOOR; this run exits 3 whatever it finds"
fi

regen_mode_a "$WORK/a" || { cat "$WORK/a.err"; fail "gikh to-english of Examples/$APP/Sources failed (W09$LETTER.3 says more)"; }
"$GIKH" to-hybrid "$EX/Sources" -o "$WORK/c" > "$WORK/hybrid.log" 2>&1 || { cat "$WORK/hybrid.log"; fail "gikh to-hybrid of Examples/$APP/Sources failed"; }
"$GIKH" implicit-imports "$WORK/c/_GikhImplicitImports.swift" > "$WORK/ii.log" 2>&1 || { cat "$WORK/ii.log"; fail "gikh implicit-imports failed"; }
find "$WORK/c" -name '*.gikhmap' -type f -delete

# emit_sil <dir> <out.sil> <err file>: canonical SIL of every .swift file in <dir>, module App.
emit_sil() {
    local files=()
    while IFS= read -r -d '' f; do files+=("$f"); done < <(cd "$1" && find . -name '*.swift' -type f -print0 | sort -z)
    [ "${#files[@]}" -gt 0 ] || { echo "no .swift file in $1" > "$3"; return 1; }
    (cd "$1" && xcrun swiftc -emit-sil "${SWIFT_FLAGS[@]}" -module-name App -parse-as-library -g \
        -Xllvm -sil-print-debuginfo -wmo "${files[@]}" -o "$2") > "$3" 2>&1
}
emit_sil "$WORK/a" "$WORK/A.sil" "$WORK/A.err" \
    || { grep -E 'error:' "$WORK/A.err" | head -n 5; fail "the regenerated Mode A does not compile, so there is nothing to compare with: $(grep -m1 -E 'error:' "$WORK/A.err" || tail -n 1 "$WORK/A.err")"; }
emit_sil "$WORK/c" "$WORK/C.sil" "$WORK/C.err" \
    || { grep -E 'error:' "$WORK/C.err" | head -n 5; fail "Mode C does not compile ($(grep -c -E ': error:' "$WORK/C.err") errors; W09.0 and W09$LETTER.7 say more): $(grep -m1 -E 'error:' "$WORK/C.err" | sed "s#$WORK/c/##" || tail -n 1 "$WORK/C.err")"; }

# Mode C's raw SIL too: there a wrapper's default-argument generator is still a reference at the
# call, which tells sil_parity.py which inlined references come from redeclared defaults (task 0147).
emit_raw_sil() {
    local files=()
    while IFS= read -r -d '' f; do files+=("$f"); done < <(cd "$1" && find . -name '*.swift' -type f -print0 | sort -z)
    (cd "$1" && xcrun swiftc -emit-silgen "${SWIFT_FLAGS[@]}" -module-name App -parse-as-library -g \
        -Xllvm -sil-print-debuginfo -wmo "${files[@]}" -o "$2") > "$3" 2>&1
}
RAW=()
KNOWN=()
if [ "$KIND" = resolution ]; then
    KNOWN_LIST="$W09_EXAMPLES_DIR/known-differences/$APP.txt"
    [ -f "$KNOWN_LIST" ] || fail "the known-differences list $KNOWN_LIST does not exist (task 0184: every app has one, empty when nothing differs)"
    KNOWN=(--known "$KNOWN_LIST")
fi
if [ "$KIND" = resolution ]; then   # the witness comparison does not read it
    emit_raw_sil "$WORK/c" "$WORK/C.raw.sil" "$WORK/Craw.err" \
        || fail "Mode C's raw SIL could not be emitted: $(grep -m1 -E 'error:' "$WORK/Craw.err" || tail -n 1 "$WORK/Craw.err")"
    RAW=("$WORK/C.raw.sil")
fi

python3 -I "$W09_EXAMPLES_DIR/sil_parity.py" "$KIND" "$WORK/a" "$WORK/A.sil" "$WORK/c" "$WORK/C.sil" "$EVID/$OUTNAME" "$FLOOR" ${RAW[@]+"${RAW[@]}"} ${KNOWN[@]+"${KNOWN[@]}"} > "$WORK/parity.out" 2>&1
status=$?
tail -n 40 "$WORK/parity.out"
[ "$status" -eq 0 ] || fail "W09$LETTER.$W09_CHECK_NUMBER: $(tail -n 1 "$WORK/parity.out")"
echo "evidence: $EVID/$OUTNAME"
if [ "$KIND" = resolution ]; then
    if grep -q "^LISTED " "$WORK/parity.out"; then
        echo "W09$LETTER.11: every reference of Examples/$APP's Mode C reaches the declaration Mode A's reaches, line by line, except $(grep -c '^LISTED ' "$WORK/parity.out") lines that the reviewed known-differences list names exactly"
    else
        echo "W09$LETTER.11: every reference of Examples/$APP's Mode C reaches the declaration Mode A's reaches, line by line"
    fi
else
    echo "W09$LETTER.12: every protocol requirement of Examples/$APP is witnessed in Mode C by the declaration that witnesses it in Mode A"
fi
if [ "$SELF_TEST" -eq 1 ]; then
    echo "NOTE: SELF-TEST run with a lowered floor (W09_PARITY_FLOOR=$FLOOR): the result above is for the self-test only and is not a pass"
    exit 3
fi
