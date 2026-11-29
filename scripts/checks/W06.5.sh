#!/usr/bin/env bash
# name: English words with no lexicon entry stay English in A→B and each one is reported (warnings with file:line:column, the untranslated-words summary)
# Plan: docs/w06-test-plan.md §6. Step 1 runs the locked W06_5_ suite. Step 2 runs the real
# gikh to-yiddish on corpus/missing.swift with the fixture lexicon (single file, standard output):
# exit 0; standard error holds exactly the five untranslated-word warnings of the plan, with the path as
# given, and no keyword warning (with the compiled keyword table "list" is not a collision); the summary
# line ends "untranslated words: widget, frobnicate, http"; standard output holds Widget,
# frobnicate־צאל and http־קעפל.
set -u
fail() { echo "$1"; exit 1; }
ROOT="${GIKH_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
ROOT="$(cd "$ROOT" 2>/dev/null && pwd)" || fail "GIKH_ROOT is not a directory"
FIX="$ROOT/Tests/Fixtures/W06"
WORK=""
# Build output must not outlive the check under a lock root (Tests/, scripts/, Spikes/): remove
# only .build and .swiftpm directories that this run created.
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
    [ -n "$WORK" ] && rm -rf "${WORK:?}"
    return 0
}
trap cleanup EXIT

# run_suite <prefix, e.g. W06_2_>: the locked Swift suite must run at least one test and pass.
run_suite() {
    local prefix="$1" output status count
    ls "$ROOT"/Tests/GikhCoreTests/"$prefix"*.swift > /dev/null 2>&1 \
        || fail "Tests/GikhCoreTests/${prefix}*.swift does not exist (the locked ${prefix} suite)"
    output="$(swift test --package-path "$ROOT" --filter "\\.$prefix" -Xswiftc -warnings-as-errors 2>&1)"
    status=$?
    echo "$output" | tail -n 60
    [ "$status" -eq 0 ] || fail "the ${prefix} tests failed or crashed (swift test exit $status)"
    count="$(echo "$output" | sed -n 's/.*Test run with \([0-9][0-9]*\) tests\{0,1\} .*passed.*/\1/p' | tail -n 1)"
    [ -n "$count" ] || fail "could not read the test count from swift test output (${prefix})"
    [ "$count" -gt 0 ] || fail "no ${prefix} test ran"
    echo "$count ${prefix} tests ran and passed"
}

# The real tool.
build_gikh() {
    swift build --package-path "$ROOT" --product gikh -Xswiftc -warnings-as-errors > "$WORK/gbuild.log" 2>&1 \
        || { tail -n 25 "$WORK/gbuild.log"; fail "swift build --product gikh failed in the root package"; }
    GBIN="$(swift build --package-path "$ROOT" --show-bin-path 2>/dev/null)" || fail "cannot find the build products directory"
    [ -x "$GBIN/gikh" ] || fail "the gikh executable was not built at $GBIN/gikh"
}

# The expected words are written below as explicit code points: the official spellings of D-0047
# (the tool always writes the compiled spelling table's spelling). This guard checks each pair
# against the generated table file itself (parsed here, not through gikh), so a changed table or a
# mistyped code point fails with a clear reason instead of a confusing mismatch later.
spelling_guard() {
    python3 -I - "$ROOT/Sources/GikhCore/Generated/CompiledSpellingTable.swift" "$@" <<'PYTHON' || exit 1
import re, sys
def h(*cps): return "".join(map(chr, cps))
def dec(s): return re.sub(r"\\u\{([0-9A-Fa-f]+)\}", lambda m: chr(int(m.group(1), 16)), s)
try:
    text = open(sys.argv[1], encoding="utf-8").read()
except OSError:
    print("Sources/GikhCore/Generated/CompiledSpellingTable.swift cannot be read"); sys.exit(1)
rows = {dec(a): dec(b) for a, b in re.findall(r'variant: "([^"]*)", official: "([^"]*)"', text)}
if not rows:
    print("no spelling rows found in CompiledSpellingTable.swift"); sys.exit(1)
PAIRS = {
    "pun": (h(0x5E4, 0x5D5, 0x5DF), h(0x5E4, 0x5BF, 0x5D5, 0x5DF)),
    "laden": (h(0x5DC, 0x5D0, 0x5D3, 0x5DF), h(0x5DC, 0x5D0, 0x5B8, 0x5D3, 0x5DF)),
    "gants": (h(0x5D2, 0x5D0, 0x5E0, 0x5E5), h(0x5D2, 0x5D0, 0x5B7, 0x5E0, 0x5E5)),
    "tsol": (h(0x5E6, 0x5D0, 0x5DC), h(0x5E6, 0x5D0, 0x5B8, 0x5DC)),
    "kepl": (h(0x5E7, 0x5E2, 0x5E4, 0x5DC), h(0x5E7, 0x5E2, 0x5E4, 0x5BC, 0x5DC)),
}
for key in sys.argv[2:]:
    variant, official = PAIRS[key]
    if rows.get(variant) != official:
        print("the compiled spelling table does not map %s to %s (it maps it to %r): the check's expected word is out of date"
              % (key, " ".join("U+%04X" % ord(c) for c in official), rows.get(variant))); sys.exit(1)
PYTHON
}

for f in corpus/missing.swift lexicon/canonical.yaml lexicon/suggested.yaml lexicon/candidates.yaml; do
    [ -s "$FIX/$f" ] || fail "Tests/Fixtures/W06/$f does not exist or is empty"
done
WORK="$(mktemp -d)" || fail "cannot create a temporary directory"

# 1. The locked suite.
run_suite W06_5_

# 2. The real tool, run from the repository root with the path relative, as the plan writes it.
spelling_guard tsol kepl
build_gikh
REL="Tests/Fixtures/W06/corpus/missing.swift"
(cd "$ROOT" && "$GBIN/gikh" to-yiddish "$REL" --lexicon Tests/Fixtures/W06/lexicon) \
    > "$WORK/out.txt" 2> "$WORK/err.txt" < /dev/null
status=$?
if [ "$status" -ne 0 ]; then
    head -n 10 "$WORK/err.txt"
    fail "gikh to-yiddish $REL exited $status (missing words are reported, not refused): $(grep -v '^[[:space:]]*$' "$WORK/err.txt" | tail -n 1)"
fi
python3 -I - "$WORK/out.txt" "$WORK/err.txt" "$REL" <<'PYTHON' || exit 1
import sys
out_path, err_path, rel = sys.argv[1:4]
out = open(out_path, encoding="utf-8", newline="").read()
err = open(err_path, encoding="utf-8", newline="").read()
def fail(msg):
    print(msg); sys.exit(1)
want = [
    '%s:1:8: warning: no lexicon word for "Widget"; it stays English in "Widget"' % rel,
    '%s:2:9: warning: no lexicon word for "frobnicate"; it stays English in "frobnicateCount"' % rel,
    '%s:3:9: warning: no lexicon word for "http"; it stays English in "httpHeader"' % rel,
    '%s:7:5: warning: no lexicon word for "widget"; it stays English in "widget"' % rel,
    '%s:7:14: warning: no lexicon word for "Widget"; it stays English in "Widget"' % rel,
]
lines = err.split("\n")
warns = [l for l in lines if "warning:" in l]
if warns != want:
    for w in want:
        if w not in warns:
            fail("missing warning on standard error: %s" % w)
    fail("standard error has %d warning lines, expected exactly the %d of the plan; unexpected: %s" %
         (len(warns), len(want), [w for w in warns if w not in want][0] if [w for w in warns if w not in want] else "(order or duplicates)"))
kw = [l for l in lines if "keyword" in l]
if kw:
    fail("a keyword warning appears (with the compiled keyword table 'list' is not a collision): %s" % kw[0])
summary = [l for l in lines if l.startswith("to-yiddish:")]
if len(summary) != 1:
    fail("expected exactly one 'to-yiddish:' summary line on standard error, got %d" % len(summary))
if not summary[0].endswith("untranslated words: widget, frobnicate, http"):
    fail("the summary line does not end 'untranslated words: widget, frobnicate, http': %s" % summary[0])
maqaf = chr(0x5BE)
# The official spellings of D-0047: tsol = tsade aleph qamats lamed, kepl = qof ayin pe dagesh lamed.
need = ["Widget", "frobnicate" + maqaf + "".join(map(chr, [0x5E6, 0x5D0, 0x5B8, 0x5DC])), "http" + maqaf + "".join(map(chr, [0x5E7, 0x5E2, 0x5E4, 0x5BC, 0x5DC]))]
for n in need:
    if n not in out:
        fail("standard output does not contain %r" % n)
if out.count("\n") < 6:
    fail("standard output has only %d lines: not the converted file" % out.count("\n"))
print("5 untranslated-word warnings with file:line:column, no keyword warning, summary %r, output has Widget, frobnicate-צאל, http-קעפל" % summary[0])
PYTHON
echo "W06.5 passed: the three missing words stay English and are reported"
