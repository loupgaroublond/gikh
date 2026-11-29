#!/usr/bin/env bash
# name: B→A with a project that builds resolves a Yiddish word shared by two declarations through the compiler's index (SwiftPM build, --index-store)
# Plan: docs/w06-test-plan.md §4. Step 1 runs the locked W06_3_ suite. Step 2 uses the real tool on a
# real SwiftPM package that uses GikhPlugin: gikh to-yiddish of the store project, swift build, the
# index store (the v5 directory under .build), gikh to-english --index-store, byte comparison with the
# original; and the control without the index (exactly four warnings, a different result).
# The log of plan §4.2 is this script's standard output (check.sh keeps it in .build/check-logs).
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

for f in store/main.swift store/prelude.swift lexicon/canonical.yaml lexicon/suggested.yaml lexicon/candidates.yaml; do
    [ -s "$FIX/$f" ] || fail "Tests/Fixtures/W06/$f does not exist or is empty"
done
YAMLS=("$FIX"/store/*.yaml.expected)
[ ${#YAMLS[@]} -eq 1 ] && [ -f "${YAMLS[0]}" ] || fail "Tests/Fixtures/W06/store must hold exactly one *.yaml.expected (the project dictionary file name)"
DICT="${YAMLS[0]}"
DICTNAME="$(basename "$DICT" .expected)"
[ -d "$ROOT/Plugins/GikhPlugin" ] || fail "Plugins/GikhPlugin does not exist (the package needs the build plugin)"
WORK="$(mktemp -d)" || fail "cannot create a temporary directory"

# The Yiddish signature of the shared word and the shared word, in the official spellings (D-0047),
# as explicit code points (the fixture's unpointed words are variants of them in the spelling table).
spelling_guard pun laden gants
SIG="$(python3 -I -c 'print("".join(map(chr, [0x5DC, 0x5D0, 0x5B8, 0x5D3, 0x5DF, 0x28, 0x5E4, 0x5BF, 0x5D5, 0x5DF, 0x3A, 0x29])), end="")')"
[ -n "$SIG" ] || fail "cannot build the expected signature"

# check_warnings <stderr file> <expected line numbers, e.g. "19 20 21 21">: exactly that many
# warning lines, each of the form of plan §4.2 step 7, at exactly those lines in that order.
check_warnings() {
    python3 -I - "$1" "$2" "$SIG" <<'PYTHON'
import re, sys
path, lines, sig = sys.argv[1], [int(x) for x in sys.argv[2].split()], sys.argv[3]
word = sig[sig.index("(") + 1:sig.index(":")]
pat = re.compile(r'^.*main\.gikh:(\d+):(\d+): warning: "%s" in "%s" could be Store\.Box\.load\(from:\), Store\.Crate\.load\(of:\); wrote "from"$' % (re.escape(word), re.escape(sig)))
rows = [l.rstrip("\n") for l in open(path, encoding="utf-8", errors="replace", newline="\n") if "warning:" in l]
if len(rows) != len(lines):
    print("expected exactly %d warning lines, got %d%s" % (len(lines), len(rows), (": first: " + rows[0]) if rows else "")); sys.exit(1)
got = []
for r in rows:
    m = pat.match(r)
    if not m:
        print("a warning line is not of the form 'main.gikh:L:C: warning: \"%s\" in \"%s\" could be Store.Box.load(from:), Store.Crate.load(of:); wrote \"from\"': %s" % (word, sig, r)); sys.exit(1)
    got.append(int(m.group(1)))
if got != lines:
    print("the warnings are at lines %s, expected %s" % (got, lines)); sys.exit(1)
print("%d warnings at lines %s, each naming Store.Box.load(from:) and Store.Crate.load(of:)" % (len(rows), got))
PYTHON
}

# make_package <extra Mode A line or empty>: p/ = a SwiftPM package with the build plugin, the
# prelude, and a/main.swift = the store project in Mode A (plus the extra line); then the real
# gikh to-yiddish into Sources/Store (plan §4.2 steps 2-3).
make_package() {
    P="$WORK/p"
    mkdir -p "$P/Sources/Store" "$P/a" || fail "cannot create the package directory"
    cat > "$P/Package.swift" <<SWIFT
// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "Store",
    platforms: [.macOS("27.0")],
    dependencies: [.package(name: "gikh", path: "$ROOT")],
    targets: [
        .target(
            name: "Store",
            sources: ["main.gikh", "prelude.swift"],
            plugins: [.plugin(name: "GikhPlugin", package: "gikh")]
        ),
    ]
)
SWIFT
    # The fixture prelude declares the unpointed word (the Swift tests build with the test keyword table);
    # the CLI writes the official spelling (D-0047), so the package's prelude is the fixture with exactly
    # that one word replaced, by explicit code points.
    python3 -I - "$FIX/store/prelude.swift" "$P/Sources/Store/prelude.swift" <<'PYTHON' || exit 1
import sys
src, dst = sys.argv[1:3]
text = open(src, encoding="utf-8", newline="").read()
variant = "".join(map(chr, [0x5D2, 0x5D0, 0x5E0, 0x5E5]))
official = "".join(map(chr, [0x5D2, 0x5D0, 0x5B7, 0x5E0, 0x5E5]))
want = "typealias " + chr(0x5F4) + variant + " = Int"
if text.count(want) != 1:
    print("store/prelude.swift no longer holds exactly one '%s'" % want); sys.exit(1)
open(dst, "w", encoding="utf-8", newline="").write(text.replace(want, "typealias " + chr(0x5F4) + official + " = Int"))
PYTHON
    cp "$FIX/store/main.swift" "$P/a/main.swift" || fail "cannot copy store/main.swift"
    if [ -n "${1:-}" ]; then printf '%s\n' "$1" >> "$P/a/main.swift"; fi
    (cd "$WORK" && "$GBIN/gikh" to-yiddish p/a/main.swift -o p/Sources/Store --project p --module Store --lexicon "$FIX/lexicon") \
        > "$WORK/ty.out" 2> "$WORK/ty.err" < /dev/null
    status=$?
    if [ "$status" -ne 0 ]; then
        head -n 10 "$WORK/ty.err"
        fail "gikh to-yiddish p/a/main.swift exited $status: $(grep -v '^[[:space:]]*$' "$WORK/ty.err" | tail -n 1)"
    fi
    if grep -q 'warning:' "$WORK/ty.err"; then
        grep 'warning:' "$WORK/ty.err" | head -n 5
        fail "gikh to-yiddish on the store project warned (it must not): $(grep 'warning:' "$WORK/ty.err" | head -n 1)"
    fi
    [ -s "$P/Sources/Store/main.gikh" ] || fail "gikh to-yiddish did not write p/Sources/Store/main.gikh"
    [ -f "$P/$DICTNAME" ] || fail "gikh to-yiddish did not write the project dictionary p/$DICTNAME"
    cmp -s "$P/$DICTNAME" "$DICT" || { diff "$DICT" "$P/$DICTNAME" | head -n 20; fail "p/$DICTNAME differs from Tests/Fixtures/W06/store/$DICTNAME.expected (see the diff above)"; }
    echo "to-yiddish: p/Sources/Store/main.gikh written, $DICTNAME equals the expected file, no warning"
}

# 1. The locked suite.
run_suite W06_3_

# 2. The real tool.
build_gikh
make_package ""

# 4. The package builds.
(cd "$WORK/p" && swift build) > "$WORK/pbuild.log" 2>&1
status=$?
tail -n 25 "$WORK/pbuild.log" | cut -c1-300
[ "$status" -eq 0 ] || fail "swift build in the store package failed (exit $status): $(grep -v '^[[:space:]]*$' "$WORK/pbuild.log" | tail -n 1)"

# 5. The index store: the directory that contains v5.
STORES=()
while IFS= read -r d; do STORES+=("$(dirname "$d")"); done < <(find "$WORK/p/.build" -maxdepth 3 -type d -name v5 | LC_ALL=C sort)
[ ${#STORES[@]} -ge 1 ] || fail "swift build left no index store (no v5 directory within three levels of p/.build)"
[ ${#STORES[@]} -eq 1 ] || fail "swift build left ${#STORES[@]} index stores (${STORES[*]#"$WORK"/}); expected exactly one v5 directory"
STORE="${STORES[0]}"
[ -n "$(ls -A "$STORE/v5/units" 2>/dev/null)" ] || fail "the index store ${STORE#"$WORK"/} has no units (v5/units is empty or missing)"
echo "index store: ${STORE#"$WORK"/} ($(ls "$STORE/v5/units" | wc -l | tr -d ' ') units)"

# 6. With the index: byte-exact, no warning.
(cd "$WORK" && "$GBIN/gikh" to-english p/Sources/Store/main.gikh -o p/back --project p --module Store \
    --lexicon "$FIX/lexicon" --index-store "$STORE") > "$WORK/te1.out" 2> "$WORK/te1.err" < /dev/null
status=$?
if [ "$status" -ne 0 ]; then
    head -n 10 "$WORK/te1.err"
    fail "gikh to-english --index-store exited $status: $(grep -v '^[[:space:]]*$' "$WORK/te1.err" | tail -n 1)"
fi
if grep -q 'warning:' "$WORK/te1.err"; then
    grep 'warning:' "$WORK/te1.err" | head -n 5
    fail "gikh to-english --index-store warned (the index settles every spot): $(grep 'warning:' "$WORK/te1.err" | head -n 1)"
fi
[ -s "$WORK/p/back/main.swift" ] || fail "gikh to-english --index-store did not write p/back/main.swift"
if ! cmp -s "$WORK/p/back/main.swift" "$FIX/store/main.swift"; then
    diff "$FIX/store/main.swift" "$WORK/p/back/main.swift" | head -n 20
    fail "with the index, B→A is not byte-exact for main.swift (see the diff above)"
fi
echo "with the index: p/back/main.swift equals store/main.swift byte for byte, no warning"

# 7. Control: the same without the index.
(cd "$WORK" && "$GBIN/gikh" to-english p/Sources/Store/main.gikh -o p/back-noindex --project p --module Store \
    --lexicon "$FIX/lexicon") > "$WORK/te2.out" 2> "$WORK/te2.err" < /dev/null
status=$?
if [ "$status" -ne 0 ]; then
    head -n 10 "$WORK/te2.err"
    fail "the control gikh to-english (no index) exited $status: $(grep -v '^[[:space:]]*$' "$WORK/te2.err" | tail -n 1)"
fi
check_warnings "$WORK/te2.err" "19 20 21 21" > "$WORK/cw.txt" || { cat "$WORK/cw.txt"; fail "control (no index): $(tail -n 1 "$WORK/cw.txt")"; }
echo "control (no index): $(cat "$WORK/cw.txt")"
[ -s "$WORK/p/back-noindex/main.swift" ] || fail "the control wrote no p/back-noindex/main.swift"
if cmp -s "$WORK/p/back-noindex/main.swift" "$FIX/store/main.swift"; then
    fail "without the index the output equals store/main.swift: the index made no difference, so the control proves nothing"
fi
echo "control: the output without the index differs from store/main.swift, as it must"
echo "W06.3 passed: the index resolves load(from:) and load(of:) at every use"
