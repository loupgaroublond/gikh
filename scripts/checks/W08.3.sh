#!/usr/bin/env bash
# name: gikh audit --compiled lists the framework symbols a real Gikh build still uses in English that ביבליאטעק does not cover, matching the fixture
# Plan: docs/w08-test-plan.md §4 (W08.3), spec docs/tooling.md §4. Step 1 runs the locked W08_3_ suite. Steps 2-5 build the
# fixture package Tests/Fixtures/W08/audit-build/ (a Mode B client of a one-file wrapper module) in a scratch copy
# with `swift build --enable-index-store` and run the real `gikh audit --compiled` on its index store.
# Steps 6-7 (task 0116, D-0072 items 2-3): --compiled at the bare index store (no Mode C under it) exits 2; a
# Mode B line `Dictionary<String, Int>(uniqueKeysWithValues: …)` added to the copy gives that initializer's row.
# GIKH_ROOT (default: the repository containing this script) names the tree to check.
set -u
export NO_COLOR=1   # compiler and test output without colour codes (task 0111)
fail() { echo "$1"; exit 1; }
ROOT="${GIKH_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
FIX="$ROOT/Tests/Fixtures/W08"
AUD="$FIX/audit"
AB="$FIX/audit-build"
CLIENT="קליענט"
WRAPMOD="״פרוב"

# --- preconditions ------------------------------------------------------------------------------------
for f in config.yaml manifest.yaml macros-and-selectors.yaml expected.txt; do
    [ -s "$AUD/$f" ] || fail "Tests/Fixtures/W08/audit/$f does not exist or is empty"
done
[ -f "$AB/Package.swift" ] || fail "Tests/Fixtures/W08/audit-build/Package.swift does not exist (the audit build fixture is written by the test writer at lock time)"
[ -f "$AB/Sources/$CLIENT/main.gikh" ] || fail "Tests/Fixtures/W08/audit-build/Sources/$CLIENT/main.gikh does not exist"
[ -f "$AB/Sources/$WRAPMOD/Wrap.swift" ] || fail "Tests/Fixtures/W08/audit-build/Sources/$WRAPMOD/Wrap.swift does not exist"
[ -f "$ROOT/Package.swift" ] && [ -d "$ROOT/Plugins" ] || fail "$ROOT is not a Gikh root (no Package.swift or Plugins/)"

WORK="$(mktemp -d)" || fail "cannot create a temporary directory"
list_build_dirs() {
    local d
    for d in "$ROOT/Tests" "$ROOT/scripts" "$ROOT/Spikes"; do
        [ -d "$d" ] && find "$d" \( -name .build -o -name .swiftpm \) -type d -prune
    done | sort
    return 0
}
PRE="$(list_build_dirs)"
cleanup() {
    local d
    while IFS= read -r d; do
        [ -n "$d" ] || continue
        grep -qxF -- "$d" <<<"$PRE" || rm -rf -- "$d"
    done < <(list_build_dirs)
    rm -rf "${WORK:?}"
}
trap cleanup EXIT

# --- 1. the locked Swift suite ------------------------------------------------------------------------------
output="$(swift test --package-path "$ROOT" --filter '\.W08_3_' -Xswiftc -warnings-as-errors 2>&1)"
status=$?
echo "$output" | tail -n 40
[ "$status" -eq 0 ] || fail "the W08_3_ tests failed or crashed (swift test exit $status)"
count="$(echo "$output" | sed -n 's/.*Test run with \([0-9][0-9]*\) tests\{0,1\} .*passed.*/\1/p' | tail -n 1)"
[ -n "$count" ] || fail "could not read the test count from swift test output"
[ "$count" -gt 0 ] || fail "no W08_3_ test ran"
echo "$count W08_3_ tests ran and passed"

# --- the real tool -----------------------------------------------------------------------------------------------
swift build --package-path "$ROOT" --product gikh -Xswiftc -warnings-as-errors > "$WORK/gbuild.log" 2>&1 \
    || { tail -n 25 "$WORK/gbuild.log"; fail "swift build --product gikh failed in the root package"; }
GBIN="$(swift build --package-path "$ROOT" --show-bin-path 2>/dev/null)" || fail "cannot find the build products directory"
GIKH="$GBIN/gikh"
[ -x "$GIKH" ] || fail "the gikh executable was not built at $GIKH"
"$GIKH" audit > "$WORK/probe.out" 2> "$WORK/probe.err" < /dev/null
status=$?
if [ "$status" -ge 128 ] || grep -q -e 'unimplemented' -e 'unknown command' "$WORK/probe.err"; then
    fail "gikh audit is not implemented (exit $status: $(grep -v '^[[:space:]]*$' "$WORK/probe.err" | head -n 1))"
fi

# --- 2. a scratch copy of the fixture package, at the depth its path dependency expects ---------------------
# Package.swift of audit-build depends on the root package at ../../../.. , so the copy sits at
# <WORK>/Tests/Fixtures/W08/audit-build and <WORK> holds a copy of the root package's sources.
BR="$WORK/broot"
mkdir -p "$BR/Tests/Fixtures/W08" || fail "cannot create the scratch package root"
cp -R "$ROOT/Package.swift" "$ROOT/Plugins" "$ROOT/Sources" "$BR/" || fail "cannot copy the root package into the scratch directory"
[ -f "$ROOT/Package.resolved" ] && cp "$ROOT/Package.resolved" "$BR/"
cp -R "$AB" "$BR/Tests/Fixtures/W08/audit-build" || fail "cannot copy audit-build"
rm -rf "$BR/Tests/Fixtures/W08/audit-build/.build" "$BR/Tests/Fixtures/W08/audit-build/.swiftpm"
PKG="$BR/Tests/Fixtures/W08/audit-build"
swift build --package-path "$PKG" --enable-index-store > "$WORK/abuild.log" 2>&1 \
    || { tail -n 30 "$WORK/abuild.log"; fail "swift build --enable-index-store failed in the audit-build fixture"; }
[ -d "$PKG/.build" ] || fail "the build left no .build directory in the audit-build copy"

# --- the expected text ------------------------------------------------------------------------------------------------------
# Preferred: Tests/Fixtures/W08/audit-build/expected.txt (written by the test writer, TL §4.4). Otherwise audit/expected.txt
# with `fixture` replaced by audit-build, Sources/main.gikh by Sources/קליענט/main.gikh, and the columns re-padded.
python3 -I - "$AUD/expected.txt" "$AB/expected.txt" "$WORK/expected.txt" "$CLIENT" <<'PYTHON' || fail "cannot derive the expected audit text"
import os, re, sys
src, own, dest, client = sys.argv[1:5]
if os.path.isfile(own) and os.path.getsize(own) > 0:
    open(dest, "wb").write(open(own, "rb").read()); sys.exit(0)
lines = open(src, encoding="utf-8", newline="").read().split("\n")
assert lines[-1] == "", "expected.txt must end in one newline"
lines = lines[:-1]
head = lines[0].replace("gikh audit: fixture:", "gikh audit: audit-build:")
rows = []
for line in lines[2:]:
    cols = re.split(r" {2,}", line, maxsplit=6)
    assert len(cols) == 7, line
    cols[5] = cols[5].replace("Sources/main.gikh", "Sources/%s/main.gikh" % client)
    rows.append(cols)
widths = [max(len(r[i]) for r in rows) for i in range(6)]
out = [head, ""]
for r in rows:
    out.append("  ".join([r[i].ljust(widths[i]) for i in range(6)] + [r[6]]).rstrip(" "))
open(dest, "w", encoding="utf-8", newline="").write("\n".join(out) + "\n")
PYTHON

# --- 3. the audit: exit 1, output equals the fixture --------------------------------------------------------------------
run_audit() { # run_audit <manifest> <out> <err>
    "$GIKH" audit --compiled "$PKG/.build" --project "$PKG" --config "$AUD/config.yaml" --manifest "$1" \
        --macros "$AUD/macros-and-selectors.yaml" --cache "$WORK/cache" > "$2" 2> "$3" < /dev/null
}
run_audit "$AUD/manifest.yaml" "$WORK/audit1.out" "$WORK/audit1.err"
status=$?
[ "$status" -eq 1 ] || { head -n 8 "$WORK/audit1.err"; head -n 8 "$WORK/audit1.out"; fail "gikh audit --compiled exited $status, expected 1 (an uncovered symbol)"; }
if ! cmp -s "$WORK/audit1.out" "$WORK/expected.txt"; then
    diff "$WORK/expected.txt" "$WORK/audit1.out" | head -n 20
    fail "gikh audit --compiled printed something other than the expected text (byte comparison)"
fi
grep -q '^uncovered ' "$WORK/audit1.out" || fail "internal: the expected text has no uncovered row"

# --- 4. with the missing entry added, nothing is uncovered: exit 0, first line shows 1 wrapped -----------------------------
python3 -I - "$AUD/manifest.yaml" "$WORK/manifest-fixed.yaml" <<'PYTHON' || fail "cannot add the init entry to the audit manifest"
import sys
src, dest = sys.argv[1:3]
lines = open(src, encoding="utf-8", newline="").read().split("\n")
new = '  - {namespace: "Foundation.URL", english: "init(fileURLWithPath:)", yiddish: "(טעקע־וועג:)", kind: init}'
out, done = [], False
for line in lines:
    if line.startswith('  - {namespace: "Foundation.URL", english: "path"') and not done:
        out.append(new); done = True
    out.append(line)
if not done:
    sys.exit(1)
open(dest, "w", encoding="utf-8", newline="").write("\n".join(out))
PYTHON
run_audit "$WORK/manifest-fixed.yaml" "$WORK/audit2.out" "$WORK/audit2.err"
status=$?
[ "$status" -eq 0 ] || { head -n 8 "$WORK/audit2.err"; head -n 8 "$WORK/audit2.out"; fail "gikh audit --compiled with the init entry in the manifest exited $status, expected 0"; }
want="gikh audit: audit-build: 3 symbols used in English in Mode C: 2 fallback, 1 wrapped, 0 uncovered"
[ "$(head -n 1 "$WORK/audit2.out")" = "$want" ] || fail "the first line with the init entry added is '$(head -n 1 "$WORK/audit2.out")', expected '$want'"
grep -q '^uncovered ' "$WORK/audit2.out" && fail "a row is still uncovered after the init entry was added to the manifest"

# --- 5. no index store: exit 2 ---------------------------------------------------------------------------------------------------
mkdir "$WORK/empty-build" || fail "cannot create a directory"
"$GIKH" audit --compiled "$WORK/empty-build" --project "$PKG" --config "$AUD/config.yaml" --manifest "$AUD/manifest.yaml" \
    --macros "$AUD/macros-and-selectors.yaml" --cache "$WORK/cache" > "$WORK/audit3.out" 2> "$WORK/audit3.err" < /dev/null
status=$?
[ "$status" -eq 2 ] || fail "gikh audit --compiled on a directory with no index store exited $status, expected 2"
[ -s "$WORK/audit3.err" ] || fail "gikh audit --compiled on a directory with no index store exited 2 but printed no message"

# --- 6. (0116 F2, D-0072 item 3) the index store alone, with no Mode C file under it: exit 2 -------------------------------
STORE="$(find "$PKG/.build" -type d -path '*/index/store' -prune 2>/dev/null | LC_ALL=C sort | head -n 1)"
[ -n "$STORE" ] || fail "the audit-build copy has no index/store directory under .build"
python3 -I - "$STORE" <<'PYTHON' || fail "internal: a Mode C file lies under the index store $STORE, so step 6 would not test F2"
import os, sys
for dp, _d, files in os.walk(sys.argv[1]):
    for f in files:
        if f.endswith(".swift"):
            with open(os.path.join(dp, f), "rb") as h:
                if h.readline().startswith(b'#sourceLocation(file: "'):
                    sys.exit(1)
PYTHON
"$GIKH" audit --compiled "$STORE" --project "$PKG" --config "$AUD/config.yaml" --manifest "$AUD/manifest.yaml" \
    --macros "$AUD/macros-and-selectors.yaml" --cache "$WORK/cache" > "$WORK/audit4.out" 2> "$WORK/audit4.err" < /dev/null
status=$?
[ "$status" -eq 2 ] || { head -n 5 "$WORK/audit4.out"; fail "gikh audit --compiled <the index store> (no Mode C file under it) exited $status, expected 2 (D-0072 item 3: a report over no Mode C is not a pass)"; }
[ -s "$WORK/audit4.err" ] || fail "gikh audit --compiled <the index store> exited 2 but printed no message"

# --- 7. (0116 F1, D-0072 item 2) a label after a generic argument list keeps the initializer row ----------------------------
# One Mode B line is appended to the copy's main.gikh (English names in isolates, so Mode C keeps them English; it is what
# `gikh fmt` writes), the copy is rebuilt with its index, and the audit must list Swift.Dictionary init(uniqueKeysWithValues:)
# at main.gikh:4, next to the three rows of step 3.
MAIN="$PKG/Sources/$CLIENT/main.gikh"
[ "$(wc -l < "$MAIN" | tr -d ' ')" = "3" ] || fail "internal: the copy's main.gikh does not have 3 lines"
printf '\xe2\x80\x8f\xe2\x81\xa7לאָז \xe2\x81\xa6d\xe2\x81\xa9 = \xe2\x81\xa6Dictionary\xe2\x81\xa9<\xe2\x81\xa6String\xe2\x81\xa9, \xe2\x81\xa6Int\xe2\x81\xa9>(\xe2\x81\xa6uniqueKeysWithValues\xe2\x81\xa9: [(\xe2\x81\xa8"a"\xe2\x81\xa9, 1)])\xe2\x81\xa9\n' >> "$MAIN" \
    || fail "cannot extend the copy's main.gikh"
"$GIKH" verify "$MAIN" > "$WORK/verify7.out" 2>&1 < /dev/null || { cat "$WORK/verify7.out"; fail "internal: the appended Mode B line does not pass gikh verify"; }
swift build --package-path "$PKG" --enable-index-store > "$WORK/abuild2.log" 2>&1 \
    || { tail -n 30 "$WORK/abuild2.log"; fail "swift build --enable-index-store failed after the Dictionary line was added"; }
run_audit "$AUD/manifest.yaml" "$WORK/audit5.out" "$WORK/audit5.err"
status=$?
[ "$status" -eq 1 ] || { head -n 8 "$WORK/audit5.err"; head -n 8 "$WORK/audit5.out"; fail "gikh audit --compiled with the Dictionary line exited $status, expected 1"; }
python3 -I - "$WORK/audit5.out" "$WORK/audit1.out" "$CLIENT" <<'PYTHON' || exit 1
import re, sys
out, before, client = sys.argv[1:4]
def rows(p):
    return [re.split(r" {2,}", l, maxsplit=6) for l in open(p, encoding="utf-8").read().split("\n")[2:] if l.strip()]
now = rows(out)
want = [r for r in now if r[1:3] == ["Swift.Dictionary", "init(uniqueKeysWithValues:)"] and r[5] == "Sources/%s/main.gikh:4" % client]
if not want:
    print("gikh audit did not list Swift.Dictionary init(uniqueKeysWithValues:) at main.gikh:4 (0116 F1: the label after a generic argument list spells English)")
    print("\n".join("  ".join(r) for r in now)); sys.exit(1)
keys = lambda rs: {tuple(r[1:3] + [r[5]]) for r in rs}
missing = keys(rows(before)) - keys(now)
if missing:
    print("the rows of step 3 are no longer all listed after the Dictionary line was added: %s" % sorted(missing)); sys.exit(1)
PYTHON
echo "gikh audit --compiled on a real index-store build listed the 3 English symbols exactly as expected (exit 1); with the init entry added: 1 wrapped, 0 uncovered (exit 0); no index store: exit 2; index store alone (no Mode C): exit 2; Dictionary<String, Int>(uniqueKeysWithValues:) listed"
