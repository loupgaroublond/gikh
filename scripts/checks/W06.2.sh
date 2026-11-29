#!/usr/bin/env bash
# name: A→B→A is byte-exact on the covered corpus: to-yiddish, verify, to-english reproduce names, syntax, senses and missing exactly
# Plan: docs/w06-test-plan.md §3. Step 1 runs the locked W06_2_ suite. Step 2 uses the real tool with
# the fixture lexicon: gikh to-yiddish on a copy of the four corpus files (with the two P6 entries in
# a project dictionary), gikh verify on the result, gikh to-english, then `cmp` of every result with
# its original. Nothing is removed or normalized on either side.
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

NAMES=(names syntax senses missing)
for n in "${NAMES[@]}"; do
    [ -s "$FIX/corpus/$n.swift" ] || fail "Tests/Fixtures/W06/corpus/$n.swift does not exist or is empty"
done
for f in canonical suggested candidates; do
    [ -s "$FIX/lexicon/$f.yaml" ] || fail "Tests/Fixtures/W06/lexicon/$f.yaml does not exist or is empty"
done
YAMLS=("$FIX"/store/*.yaml.expected)
[ ${#YAMLS[@]} -eq 1 ] && [ -f "${YAMLS[0]}" ] || fail "Tests/Fixtures/W06/store must hold exactly one *.yaml.expected (the project dictionary file name)"
DICTNAME="$(basename "${YAMLS[0]}" .expected)"
WORK="$(mktemp -d)" || fail "cannot create a temporary directory"

# 1. The locked suite.
run_suite W06_2_

# 2. The real tool.
build_gikh
mkdir -p "$WORK/proj/a" || fail "cannot create work directories"
for n in "${NAMES[@]}"; do cp "$FIX/corpus/$n.swift" "$WORK/proj/a/$n.swift" || fail "cannot copy corpus/$n.swift"; done
# The two sense choices of the corpus (dictionary 3, P6, plan §1.3), in the project dictionary format.
cat > "$WORK/proj/$DICTNAME" <<'YAML'
format: 1
names:
  - namespace: Shop.Door
    english: "isOpen"
    yiddish: "איז־אפן"
    note: "placeholder"
  - namespace: Shop.Door
    english: "open()"
    yiddish: "עפענען()"
    note: "placeholder"
YAML
cp "$WORK/proj/$DICTNAME" "$WORK/dict.before"
LEX="$FIX/lexicon"
cd "$WORK" || fail "cannot enter the work directory"

"$GBIN/gikh" to-yiddish proj/a -o proj/b --project proj --module Shop --lexicon "$LEX" > "$WORK/ty.out" 2> "$WORK/ty.err" < /dev/null
status=$?
if [ "$status" -ne 0 ]; then
    head -n 10 "$WORK/ty.err"
    fail "gikh to-yiddish exited $status: $(grep -v '^[[:space:]]*$' "$WORK/ty.err" | tail -n 1)"
fi
for n in "${NAMES[@]}"; do
    [ -s "proj/b/$n.gikh" ] || fail "gikh to-yiddish did not write proj/b/$n.gikh"
done
cmp -s "$WORK/dict.before" "proj/$DICTNAME" || fail "gikh to-yiddish changed the project dictionary although both entries were already there (nothing should be added)"

python3 -I - "$WORK/proj/b" "${NAMES[@]}" <<'PYTHON' || exit 1
import sys
d, names = sys.argv[1], sys.argv[2:]
for n in names:
    t = open("%s/%s.gikh" % (d, n), encoding="utf-8", newline="").read()
    if not any(0x590 <= ord(c) <= 0x5FF for c in t):
        print("proj/b/%s.gikh has no Hebrew letter: it is not Yiddish Mode B" % n); sys.exit(1)
    if chr(0x200F) not in t:
        print("proj/b/%s.gikh has no RLM marker: it is not bidi-marked Mode B" % n); sys.exit(1)
    if t == open("%s/../a/%s.swift" % (d, n), encoding="utf-8", newline="").read():
        print("proj/b/%s.gikh is a copy of the Mode A input" % n); sys.exit(1)
PYTHON

"$GBIN/gikh" verify proj/b > "$WORK/verify.out" 2> "$WORK/verify.err" < /dev/null
status=$?
if [ "$status" -ne 0 ]; then
    head -n 10 "$WORK/verify.out" "$WORK/verify.err"
    fail "gikh verify proj/b exited $status: $(cat "$WORK/verify.out" "$WORK/verify.err" | grep -v '^[[:space:]]*$' | tail -n 1)"
fi

"$GBIN/gikh" to-english proj/b -o proj/c --project proj --module Shop --lexicon "$LEX" > "$WORK/te.out" 2> "$WORK/te.err" < /dev/null
status=$?
if [ "$status" -ne 0 ]; then
    head -n 10 "$WORK/te.err"
    fail "gikh to-english exited $status: $(grep -v '^[[:space:]]*$' "$WORK/te.err" | tail -n 1)"
fi
if grep -q 'warning:' "$WORK/te.err"; then
    grep 'warning:' "$WORK/te.err" | head -n 5
    fail "gikh to-english warned on the covered corpus (W06.2 expects none): $(grep 'warning:' "$WORK/te.err" | head -n 1)"
fi
found="$(find proj/c -type f | LC_ALL=C sort | tr '\n' ' ')"
want="proj/c/missing.swift proj/c/names.swift proj/c/senses.swift proj/c/syntax.swift "
[ "$found" = "$want" ] || fail "gikh to-english wrote [$found], expected exactly [$want]"
for n in "${NAMES[@]}"; do
    if ! cmp -s "proj/c/$n.swift" "$FIX/corpus/$n.swift"; then
        diff "$FIX/corpus/$n.swift" "proj/c/$n.swift" | head -n 20
        fail "A→B→A is not byte-exact for $n.swift (see the diff above)"
    fi
    cmp -s "proj/a/$n.swift" "$FIX/corpus/$n.swift" || fail "the input proj/a/$n.swift was modified"
done
echo "A→B→A byte-exact for ${NAMES[*]} (gikh to-yiddish, gikh verify, gikh to-english, cmp)"
