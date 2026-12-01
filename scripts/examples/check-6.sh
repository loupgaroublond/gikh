#!/usr/bin/env bash
# name: W09x.6: gikh verify passes and fmt is a no-op
# W09x.6 (docs/w09-test-plan.md §2.2), no GUI: gikh verify passes.
# - `gikh verify Examples/<app>` exits 0 and says "no problems"; it covers every .gikh file under the
#   app (the viewer's Harness/ and Samples/ included), and the count of files it verified equals the
#   number of .gikh files under Examples/<app> outside .build/.
# - `gikh fmt` on a copy of the app changes no byte.
# - viewer: `python3 -I Examples/viewer/tools/make-keywords.py --check` exits 0, and (stricter,
#   review choice 17) its `--stdout` output equals Resources/Keywords.txt byte for byte (E1).
# Evidence: verify.log. Usage: check-6.sh <app>
export NO_COLOR=1  # task 0111, D-0076 (lib.sh sets it too)
W09_CHECK_NUMBER=6
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
w09_init "${1:-}"
require_converted
build_gikh
LOG="$EVID/verify.log"
count="$(find "$EX" -name .build -prune -o -name '*.gikh' -type f -print | wc -l | tr -d ' ')"
(cd "$ROOT" && "$GIKH" verify "Examples/$APP") > "$WORK/verify.out" 2>&1
status=$?
{ echo "\$ gikh verify Examples/$APP"; cat "$WORK/verify.out"; echo "[exit $status]"; } > "$LOG"
cat "$WORK/verify.out"
[ "$status" -eq 0 ] || fail "gikh verify Examples/$APP failed (exit $status): $(tail -n 1 "$WORK/verify.out")"
grep -q 'no problems' "$WORK/verify.out" || fail "gikh verify did not say 'no problems'"
verified="$(sed -n 's/.*verified \([0-9][0-9]*\) files.*/\1/p' "$WORK/verify.out" | tail -n 1)"
[ "$verified" = "$count" ] || fail "gikh verify verified ${verified:-an unknown number of} files, but Examples/$APP holds $count .gikh files outside .build/"

mkdir -p "$WORK/copy"
(cd "$EX" && find . -name .build -prune -o -name '*.gikh' -type f -print0 | xargs -0 -I{} sh -c 'mkdir -p "$1/$(dirname "$2")" && cp "$2" "$1/$2"' _ "$WORK/copy" {}) \
    || fail "cannot copy the .gikh files"
"$GIKH" fmt "$WORK/copy" > "$WORK/fmt.out" 2>&1 || { cat "$WORK/fmt.out"; fail "gikh fmt on a copy failed"; }
while IFS= read -r -d '' f; do
    cmp -s "$EX/$f" "$WORK/copy/$f" || fail "gikh fmt changes ${f#./}: the committed file is not in fmt form"
done < <(cd "$WORK/copy" && find . -name '*.gikh' -type f -print0)
echo "gikh fmt on a copy of the $count files changes no byte" | tee -a "$LOG"

if [ "$APP" = "viewer" ]; then
    MK="$EX/tools/make-keywords.py"
    [ -f "$MK" ] || fail "Examples/viewer/tools/make-keywords.py does not exist (E1)"
    (cd "$ROOT" && PATH="$GBIN:$PATH" python3 -I "$MK" --check) > "$WORK/mk.out" 2>&1
    mk=$?
    { echo "\$ python3 -I Examples/viewer/tools/make-keywords.py --check"; cat "$WORK/mk.out"; echo "[exit $mk]"; } >> "$LOG"
    cat "$WORK/mk.out"
    [ "$mk" -eq 0 ] || fail "make-keywords.py --check: Resources/Keywords.txt does not match the compiled keyword table (E1): $(tail -n 1 "$WORK/mk.out")"
    # The stricter reading (review choice 17): the check does not rest on the script's own verdict.
    # `make-keywords.py --stdout` prints the file it would write now; it must equal the committed
    # Resources/Keywords.txt byte for byte. (Interface for lane L6: --check exits 0 only when the
    # file is current, 1 otherwise; --stdout prints the generated file and writes nothing.)
    (cd "$ROOT" && PATH="$GBIN:$PATH" python3 -I "$MK" --stdout) > "$WORK/keywords.txt" 2> "$WORK/mk-stdout.err" \
        || { cat "$WORK/mk-stdout.err"; fail "make-keywords.py --stdout failed"; }
    [ -f "$EX/Resources/Keywords.txt" ] || fail "Examples/viewer/Resources/Keywords.txt does not exist (E1)"
    cmp -s "$WORK/keywords.txt" "$EX/Resources/Keywords.txt" \
        || fail "Resources/Keywords.txt is not byte-identical to what make-keywords.py --stdout writes now (E1; its --check said current)"
    echo "Resources/Keywords.txt equals make-keywords.py --stdout byte for byte" | tee -a "$LOG"
fi
echo "evidence: $LOG"
echo "W09$LETTER.6: gikh verify passes on all $count .gikh files of Examples/$APP and fmt is a no-op"
