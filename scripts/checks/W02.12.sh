#!/usr/bin/env bash
# name: a project dictionary entry with Latin letters in its Yiddish fails loading (task 0027)
# Runs the locked test suite W02_12_* and requires that it ran at least one
# test and that every test passed.
set -u
fail() { echo "$1"; exit 1; }
output="$(swift test --filter '\.W02_12_' -Xswiftc -warnings-as-errors 2>&1)"
status=$?
echo "$output" | tail -n 60
[ "$status" -eq 0 ] || fail "the W02_12_ tests failed or crashed (swift test exit $status)"
count="$(echo "$output" | sed -n 's/.*Test run with \([0-9][0-9]*\) tests\{0,1\} .*passed.*/\1/p' | tail -n 1)"
[ -n "$count" ] || fail "could not read the test count from swift test output"
[ "$count" -gt 0 ] || fail "no W02_12_ test ran"
echo "$count W02_12_ tests ran and passed"
