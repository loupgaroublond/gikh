#!/usr/bin/env bash
# name: W09x.3 and 3b: to-english reproduces the originals, to-yiddish gives the .gikh back
# W09x.3 and 3b (docs/w09-test-plan.md §2.2, §1.4), no GUI.
#   3:  gikh to-english Examples/<app>/Sources --project --module exits 0, prints "0 ambiguous places",
#       writes no warning; the output files are exactly those of mode-a.sha256 and every SHA-256
#       matches; with ${GIKH_MODE_A_DIR:-.mode-a}/<app>/Sources present every file is also cmp-identical
#       to it; mode-a.sha256 equals evidence/W09/<app>/mode-a-sources.sha256 (the original seen running).
#   3b: to-yiddish of that Mode A (with a copy of the project dictionary), then gikh fmt, gives the
#       committed .gikh files byte for byte, and leaves the dictionary copy unchanged.
#   The viewer: the same for Harness/ (review S8: the harness is part of the app, E2/E3, Q15):
#       Harness/ must hold .gikh files, mode-a.sha256 lists `Harness/main.swift`, and 3b covers it.
#   mode-a.sha256 paths: relative to Sources/ (`X.swift`) or to the app (`Sources/X.swift`,
#   `Harness/main.swift`).
# Uses the gikh built from the tree being checked. Usage: check-3.sh <app>
export NO_COLOR=1  # task 0111, D-0076 (lib.sh sets it too)
W09_CHECK_NUMBER=3
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
w09_init "${1:-}"
require_converted
build_gikh
LOG="$EVID/to-english.log"
: > "$LOG"

# The parts round-tripped: Sources/, and for the viewer also Harness/ (review S8, decided: the
# harness is part of the app, E2/E3, Q15; mode-a.sha256 then lists `Harness/main.swift`).
PARTS="Sources"
if [ "$APP" = "viewer" ]; then
    [ -d "$EX/Harness" ] && [ -n "$(find "$EX/Harness" -name '*.gikh' -type f | head -n 1)" ] \
        || fail "Examples/viewer/Harness/ holds no .gikh file (E3, Q15: the highlighter harness is converted and round-trips too)"
    PARTS="Sources Harness"
fi
mkdir -p "$WORK/a"
for part in $PARTS; do
    project_copy "$WORK/proj-a-$part"
    "$GIKH" to-english "$EX/$part" -o "$WORK/a/$part" --project "$WORK/proj-a-$part" --module "$MODULE" > "$WORK/te.out" 2> "$WORK/te.err"
    status=$?
    { echo "\$ gikh to-english Examples/$APP/$part -o <work>/a/$part --project <copy> --module $MODULE"; cat "$WORK/te.out" "$WORK/te.err"; echo "[exit $status]"; } >> "$LOG"
    cat "$WORK/te.out"
    [ "$status" -eq 0 ] || { cat "$WORK/te.err"; fail "gikh to-english of $part/ failed (exit $status)"; }
    grep -qE '(^|[^0-9])0 ambiguous places' "$WORK/te.out" "$WORK/te.err" || fail "gikh to-english of $part/ did not print '0 ambiguous places' (R14: a word became ambiguous; a sense choice in the project dictionary is the remedy)"
    if grep -qi 'warning' "$WORK/te.err"; then
        grep -i 'warning' "$WORK/te.err" | head -n 5
        fail "gikh to-english of $part/ wrote $(grep -ci warning "$WORK/te.err") warnings on standard error; W09x.3 requires none"
    fi
done

# The set of files and their hashes. A listing path is relative to Sources/ (`X.swift`) or to the app
# (`Sources/X.swift`, `Harness/main.swift`).
python3 -I - "$WORK/a" "$EX/mode-a.sha256" <<'PYTHON' | tee -a "$LOG" || exit 1
import hashlib, os, sys
out, listing = sys.argv[1:3]
want = {}
for line in open(listing, encoding="utf-8"):
    line = line.rstrip("\n")
    if not line:
        continue
    digest, _, path = line.partition("  ")
    if len(digest) != 64 or not path:
        print("mode-a.sha256: malformed line %r (expected 'shasum -a 256' output)" % line); sys.exit(1)
    path = path[2:] if path.startswith("./") else path
    if not (path.startswith("Sources/") or path.startswith("Harness/")):
        path = "Sources/" + path
    want[path] = digest
have = {}
for dp, _d, files in os.walk(out):
    for f in files:
        p = os.path.join(dp, f)
        have[os.path.relpath(p, out)] = hashlib.sha256(open(p, "rb").read()).hexdigest()
missing, extra = sorted(set(want) - set(have)), sorted(set(have) - set(want))
if missing or extra:
    print("files missing from to-english: %s; files not in mode-a.sha256: %s" % (missing, extra))
    print("the regenerated Mode A has other files than mode-a.sha256 lists"); sys.exit(1)
bad = [p for p in sorted(want) if want[p] != have[p]]
for p in bad:
    print("SHA-256 differs: %s" % p)
if bad:
    print("%d of %d regenerated files differ from mode-a.sha256 (first: %s)" % (len(bad), len(want), bad[0])); sys.exit(1)
print("%d files: every SHA-256 equals mode-a.sha256" % len(want))
PYTHON

for part in $PARTS; do
    ORIG="$MODE_A/$APP/$part"
    if [ -d "$ORIG" ]; then
        n=0
        while IFS= read -r -d '' f; do
            f="${f#./}"
            n=$((n + 1))
            [ -f "$ORIG/$f" ] || fail "the original $ORIG has no $f"
            cmp -s "$WORK/a/$part/$f" "$ORIG/$f" || { cmp "$WORK/a/$part/$f" "$ORIG/$f"; fail "to-english of $part/$f differs from the original in $ORIG"; }
        done < <(cd "$WORK/a/$part" && find . -type f -print0)
        extra="$(cd "$ORIG" && find . -name '*.swift' -type f | while read -r f; do [ -f "$WORK/a/$part/${f#./}" ] || echo "$f"; done)"
        [ -z "$extra" ] || fail "the original has .swift files that to-english did not produce: $extra"
        echo "$part: $n files cmp-identical to $ORIG" | tee -a "$LOG"
    else
        echo "$part: the originals are not here ($ORIG); compared by SHA-256 only (a fresh clone, §1.4)" | tee -a "$LOG"
    fi
done

EVSHA="$ROOT/evidence/W09/$APP/mode-a-sources.sha256"
[ -f "$EVSHA" ] || fail "evidence/W09/$APP/mode-a-sources.sha256 does not exist: the W09$LETTER.2 evidence run (the original built and seen running) is missing (§1.4)"
cmp -s "$EVSHA" "$EX/mode-a.sha256" || fail "Examples/$APP/mode-a.sha256 differs from evidence/W09/$APP/mode-a-sources.sha256: the committed .gikh is not the original that was seen running; redo W09$LETTER.2's evidence (§1.4)"
echo "mode-a.sha256 equals evidence/W09/$APP/mode-a-sources.sha256" | tee -a "$LOG"

# 3b: back to Yiddish, then fmt, byte for byte, for every part.
total=0
for part in $PARTS; do
    project_copy "$WORK/proj-b-$part"
    before="$(cd "$WORK/proj-b-$part" && find . -type f -exec shasum -a 256 {} + | sort)"
    "$GIKH" to-yiddish "$WORK/a/$part" -o "$WORK/b/$part" --project "$WORK/proj-b-$part" --module "$MODULE" > "$WORK/ty.out" 2> "$WORK/ty.err" \
        || { cat "$WORK/ty.err"; fail "3b: gikh to-yiddish of the regenerated Mode A of $part/ failed"; }
    { echo "\$ gikh to-yiddish <work>/a/$part -o <work>/b/$part --project <copy> --module $MODULE"; cat "$WORK/ty.out" "$WORK/ty.err"; } >> "$LOG"
    after="$(cd "$WORK/proj-b-$part" && find . -type f -exec shasum -a 256 {} + | sort)"
    [ "$before" = "$after" ] || fail "3b: to-yiddish of $part/ changed the project dictionary (it appended names that were missing; the committed dictionary is incomplete)"
    "$GIKH" fmt "$WORK/b/$part" > "$WORK/fmt.out" 2>&1 || { cat "$WORK/fmt.out"; fail "3b: gikh fmt of the regenerated Mode B of $part/ failed"; }
    committed="$(cd "$EX/$part" && find . -type f | sort)"
    produced="$(cd "$WORK/b/$part" && find . -type f | sort)"
    [ "$committed" = "$produced" ] || { diff <(echo "$committed") <(echo "$produced"); fail "3b: to-yiddish produced other files than Examples/$APP/$part holds"; }
    while IFS= read -r f; do
        cmp -s "$EX/$part/$f" "$WORK/b/$part/$f" || { cmp "$EX/$part/$f" "$WORK/b/$part/$f"; fail "3b: Examples/$APP/$part/${f#./} is not what the transpiler writes (a hand edit, or a lexicon or library change since conversion: convert again, §1.4)"; }
    done <<< "$committed"
    total=$((total + $(echo "$committed" | wc -l | tr -d ' ')))
done
echo "3b: to-yiddish + fmt of the regenerated Mode A equals the $total committed .gikh files ($PARTS) byte for byte" | tee -a "$LOG"
echo "evidence: $LOG"
echo "W09$LETTER.3: to-english reproduces the Mode A originals byte for byte (0 ambiguous, 0 warnings) and to-yiddish gives the committed .gikh back"
