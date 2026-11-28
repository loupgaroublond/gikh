#!/usr/bin/env bash
# name: the Mode B lexer accounts for every input scalar, reports exact positions and rejects malformed input
# Runs the locked test suite W03_0_* and requires that it ran at least one
# test and that every test passed.
set -u
fail() { echo "$1"; exit 1; }
output="$(swift test --filter '\.W03_0_' -Xswiftc -warnings-as-errors 2>&1)"
status=$?
echo "$output" | tail -n 60
[ "$status" -eq 0 ] || fail "the W03_0_ tests failed or crashed (swift test exit $status)"
count="$(echo "$output" | sed -n 's/.*Test run with \([0-9][0-9]*\) tests\{0,1\} .*passed.*/\1/p' | tail -n 1)"
[ -n "$count" ] || fail "could not read the test count from swift test output"
[ "$count" -gt 0 ] || fail "no W03_0_ test ran"
echo "$count W03_0_ tests ran and passed"
