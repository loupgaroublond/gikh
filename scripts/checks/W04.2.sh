#!/usr/bin/env bash
# name: the body fallback applies only in conformance context, and every fallback-table entry references a task file of kind fallback
# Plan: docs/w04-test-plan.md §3.5. Locked W04_2_ suite, then gikh fallbacks --check on the real
# tasks/ and every tracked gikh-fallbacks.yaml, then a negative control on problems.yaml.
set -u
fail() { echo "$1"; exit 1; }
ROOT="${GIKH_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
FIXFB="$ROOT/Tests/Fixtures/W04/fallbacks"
[ -f "$FIXFB/problems.yaml" ] || fail "Tests/Fixtures/W04/fallbacks/problems.yaml does not exist"
[ -d "$FIXFB/tasks" ] || fail "Tests/Fixtures/W04/fallbacks/tasks does not exist"
[ -d "$ROOT/tasks" ] || fail "tasks/ does not exist"
WORK="$(mktemp -d)" || fail "cannot create a temporary directory"
trap 'rm -rf "$WORK"' EXIT

# 1. The locked suite.
output="$(swift test --filter '\.W04_2_' -Xswiftc -warnings-as-errors 2>&1)"
status=$?
echo "$output" | tail -n 60
[ "$status" -eq 0 ] || fail "the W04_2_ tests failed or crashed (swift test exit $status)"
count="$(echo "$output" | sed -n 's/.*Test run with \([0-9][0-9]*\) tests\{0,1\} .*passed.*/\1/p' | tail -n 1)"
[ -n "$count" ] || fail "could not read the test count from swift test output"
[ "$count" -gt 0 ] || fail "no W04_2_ test ran"
echo "$count W04_2_ tests ran and passed"

# 2. The tool.
swift build --package-path "$ROOT" --product gikh > "$WORK/build.log" 2>&1 \
    || { tail -n 25 "$WORK/build.log"; fail "swift build --product gikh failed in the root package"; }
BIN="$(swift build --package-path "$ROOT" --show-bin-path 2>/dev/null)" || fail "cannot find the build products directory"
[ -x "$BIN/gikh" ] || fail "the gikh executable was not built at $BIN/gikh"

files=()
while IFS= read -r -d '' f; do files+=("$ROOT/$f"); done < <(git -C "$ROOT" ls-files -z -- '*gikh-fallbacks.yaml')
[ "${#files[@]}" -ge 2 ] || fail "expected at least two tracked gikh-fallbacks.yaml files, found ${#files[@]}"

"$BIN/gikh" fallbacks --check "$ROOT/tasks" "${files[@]}" > "$WORK/check.txt" 2>&1 < /dev/null
status=$?
cat "$WORK/check.txt"
[ "$status" -eq 0 ] || fail "gikh fallbacks --check reported problems or failed (exit $status): $(grep -v '^[[:space:]]*$' "$WORK/check.txt" | tail -n 1)"
last="$(grep -v '^[[:space:]]*$' "$WORK/check.txt" | tail -n 1)"
n="$(printf '%s\n' "$last" | sed -n 's/^\([0-9][0-9]*\) fallback entries checked, no problems$/\1/p')"
[ -n "$n" ] || fail "the last line of gikh fallbacks --check is not '<n> fallback entries checked, no problems': $last"
[ "$n" -ge 4 ] || fail "only $n fallback entries were checked, expected at least 4"
echo "$n fallback entries across ${#files[@]} files reference task files of kind fallback"

# 3. Negative control: problems.yaml against the fixture tasks must be refused.
"$BIN/gikh" fallbacks --check "$FIXFB/tasks" "$FIXFB/problems.yaml" > "$WORK/neg.txt" 2>&1 < /dev/null
status=$?
cat "$WORK/neg.txt"
[ "$status" -eq 1 ] || fail "the negative control (fixtures/problems.yaml) exited $status, expected 1"
grep -q 'error:' "$WORK/neg.txt" || fail "the negative control exited 1 but printed no 'error:' line"
echo "negative control: problems.yaml was refused with exit 1"
