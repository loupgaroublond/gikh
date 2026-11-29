#!/usr/bin/env bash
# name: a diagnostic's quoted keyword word is left alone only where the file uses it as a name and never as a keyword (the W04_7_ rewriter tests; D-0039, task 0073)
# One thing: the locked W04_7_ suite passes and really ran.
set -u
fail() { echo "$1"; exit 1; }
ROOT="${GIKH_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
[ -f "$ROOT/Tests/GikhCoreTests/W04_7_RewriterKeywordUses.swift" ] || fail "Tests/GikhCoreTests/W04_7_RewriterKeywordUses.swift does not exist"
output="$(swift test --package-path "$ROOT" --filter '\.W04_7_' -Xswiftc -warnings-as-errors 2>&1)"
status=$?
echo "$output" | tail -n 60
[ "$status" -eq 0 ] || fail "the W04_7_ tests failed or crashed (swift test exit $status)"
count="$(echo "$output" | sed -n 's/.*Test run with \([0-9][0-9]*\) tests\{0,1\} .*passed.*/\1/p' | tail -n 1)"
[ -n "$count" ] || fail "could not read the test count from swift test output"
[ "$count" -gt 0 ] || fail "no W04_7_ test ran"
echo "$count W04_7_ tests ran and passed"
