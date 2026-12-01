#!/usr/bin/env bash
# name: W09x.10: the English fallbacks by kind, recorded in PROGRESS.md
# W09x.10 (docs/w09-test-plan.md §2.2, Q20, P12), no GUI: the English fallbacks of the app's
# Mode C, by kind, recorded in PROGRESS.md.
# - `gikh to-hybrid Examples/<app>/Sources -o <work> --fallback-report <work>/f.tsv` exits 0.
# - Its Mode C equals the build's (the generated .swift files under Examples/<app>/.build/DerivedData,
#   after their first line) when a W09x.7 build is there; otherwise W09x.7's own comparison of the
#   build with to-hybrid carries that, and this check says so.
# - fallbacks.py: classes and tasks, counts per class, `untranslated` 0, nothing hidden (an
#   independent tokenizer and the keyword table read from the tool), PROGRESS.md's table row.
# Evidence: fallbacks.tsv, fallbacks-summary.txt. Usage: check-10.sh <app>
export NO_COLOR=1  # task 0111, D-0076 (lib.sh sets it too)
W09_CHECK_NUMBER=10
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
w09_init "${1:-}"
require_converted
build_gikh
(cd "$ROOT" && "$GIKH" lexicon --keyword-table lexicon) > "$WORK/keywords.swift" 2> "$WORK/keywords.err" \
    || { cat "$WORK/keywords.err"; fail "gikh lexicon --keyword-table lexicon failed"; }
"$GIKH" to-hybrid "$EX/Sources" -o "$WORK/c" --fallback-report "$WORK/f.tsv" > "$WORK/hybrid.out" 2>&1
status=$?
if [ "$status" -ne 0 ]; then
    cat "$WORK/hybrid.out"
    if grep -q -- '--fallback-report' "$WORK/hybrid.out"; then
        fail "gikh to-hybrid does not accept --fallback-report yet (P12 is not implemented)"
    fi
    fail "gikh to-hybrid --fallback-report failed (exit $status)"
fi
[ -f "$WORK/f.tsv" ] || fail "gikh to-hybrid --fallback-report wrote no report"
# Review S2: a Mode C for every .gikh file, so an empty Mode C never counts as "no fallback".
missing_c=0
while IFS= read -r -d '' g; do
    rel="${g#"$EX/Sources/"}"
    [ -f "$WORK/c/${rel%.gikh}.swift" ] || { echo "no Mode C for Sources/$rel"; missing_c=$((missing_c + 1)); }
done < <(find "$EX/Sources" -name '*.gikh' -type f -print0)
[ "$missing_c" -eq 0 ] || fail "gikh to-hybrid wrote no Mode C for $missing_c of the .gikh files"
grep -i 'gikh-fallbacks.yaml' "$WORK/hybrid.out" || echo "NOTE: to-hybrid named no gikh-fallbacks.yaml file it used (R12)"

if [ -d "$EX/.build/DerivedData" ]; then
    python3 -I - "$EX/.build/DerivedData" "$EX/Sources" "$WORK/c" <<'PYTHON' || exit 1
import os, re, sys, unicodedata
dd, src, modec = sys.argv[1:4]
norm = lambda p: unicodedata.normalize("NFC", os.path.realpath(p))
gen = {}
for dp, _d, fs in os.walk(dd):
    for f in fs:
        if f.endswith(".swift"):
            p = os.path.join(dp, f)
            first = open(p, encoding="utf-8", errors="replace", newline="").readline()
            m = re.match(r'#sourceLocation\(file: "((?:[^"\\]|\\.)*)", line: 1\)\n', first)
            if m:
                gen[norm(re.sub(r"\\(.)", r"\1", m.group(1)))] = p
n = 0
for dp, _d, fs in os.walk(src):
    for f in fs:
        if not f.endswith(".gikh"):
            continue
        g = os.path.join(dp, f)
        rel = os.path.relpath(g, src)
        if norm(g) not in gen:
            print("the W09x.7 build under .build/DerivedData has no Mode C of %s (stale build: rerun W09x.7)" % rel); sys.exit(1)
        built = open(gen[norm(g)], encoding="utf-8", newline="").read().split("\n", 1)[-1]
        mine = open(os.path.join(modec, os.path.splitext(rel)[0] + ".swift"), encoding="utf-8", newline="").read().split("\n", 1)[-1]
        if built != mine:
            print("the Mode C counted here differs from the build's for %s" % rel); sys.exit(1)
        n += 1
print("the Mode C counted here equals the build's for all %d files" % n)
PYTHON
else
    echo "NOTE: no W09x.7 build under Examples/$APP/.build; the equality of this Mode C with the build's rests on W09$LETTER.7"
fi
python3 -I "$W09_EXAMPLES_DIR/fallbacks.py" "$APP" "$WORK/f.tsv" "$WORK/c" "$WORK/keywords.swift" "$ROOT/tasks" "$ROOT/PROGRESS.md" "$EVID" \
    > "$WORK/fallbacks.out" 2>&1
status=$?
cat "$WORK/fallbacks.out"
[ "$status" -eq 0 ] || exit 1   # the last line printed (fallbacks.py's) says why
echo "evidence: $EVID/fallbacks.tsv, $EVID/fallbacks-summary.txt"
echo "W09$LETTER.10: every English fallback of Examples/$APP's Mode C is reported by class and task, none is hidden, PROGRESS.md records the counts"
