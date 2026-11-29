#!/usr/bin/env bash
# name: A→B of the W06 corpus equals the golden Mode B byte for byte, in fmt form, with the exact warnings (W06_1_ suite, with the W06_0_ parts)
# Plan: docs/w06-test-plan.md §2 (and §7 for the parts the other suites rely on). The goldens
# (names, syntax, senses, missing, rewrites, and the store) are compared inside the locked Swift
# suite W06_1_Golden by Array(utf8) equality, as the plan specifies; the CLI writes different
# keyword words from the compiled table, so no script compares the CLI's Mode B with a golden.
# This script runs W06_1_ and W06_0_ and refuses to pass if either ran no test.
set -u
fail() { echo "$1"; exit 1; }
ROOT="${GIKH_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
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

for f in corpus/names.swift corpus/syntax.swift corpus/senses.swift corpus/missing.swift corpus/rewrites.swift \
         corpus/names.gikh.expected corpus/syntax.gikh.expected corpus/senses.gikh.expected \
         corpus/missing.gikh.expected corpus/rewrites.gikh.expected store/main.swift store/main.gikh.expected \
         lexicon/canonical.yaml lexicon/suggested.yaml lexicon/candidates.yaml; do
    [ -s "$FIX/$f" ] || fail "Tests/Fixtures/W06/$f does not exist or is empty"
done
ls "$FIX"/store/*.yaml.expected > /dev/null 2>&1 || fail "Tests/Fixtures/W06/store/*.yaml.expected does not exist"

run_suite W06_1_
run_suite W06_0_
echo "A→B goldens (W06_1_) and the smaller parts (W06_0_) pass"
