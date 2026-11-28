#!/usr/bin/env bash
# name: swift test runs exactly the expected number of tests and they pass
# Not a handover criterion. The expected number is the sum of the files in
# scripts/test-counts/ (one file per batch of locked tests, so adding tests
# adds a file and never edits one). A test that quietly stops running, or an
# extra unlocked one, changes the count.
set -u
fail() { echo "$1"; exit 1; }
expected=0
for file in scripts/test-counts/*; do
    value="$(cat "$file")"
    [[ "$value" =~ ^[0-9]+$ ]] || fail "$file must hold one non-negative integer"
    expected=$((expected + value))
done
output="$(swift test -Xswiftc -warnings-as-errors 2>&1)" || { echo "$output"; fail "swift test failed"; }
echo "$output"
count="$(echo "$output" | sed -n 's/.*Test run with \([0-9][0-9]*\) tests\{0,1\} .*passed.*/\1/p' | tail -n 1)"
[ -n "$count" ] || fail "could not read the test count from swift test output"
[ "$count" -eq "$expected" ] || fail "$count tests ran; scripts/test-counts/ expects exactly $expected"
echo "$count tests ran and passed, as expected"
