#!/usr/bin/env bash
# name: check.sh prints PASS/FAIL per check and fails on any FAIL
# Self-test: run check.sh against temporary checks directories and confirm
# the output lines and the exit status.
set -u
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
fail() { echo "$1"; exit 1; }

mkdir "$tmp/mixed" "$tmp/good" "$tmp/empty" "$tmp/unnamed"
printf '%s\n' '#!/usr/bin/env bash' '# name: always passes' 'echo fine' > "$tmp/mixed/T.1.sh"
printf '%s\n' '#!/usr/bin/env bash' '# name: always fails' 'echo "deliberate failure"' 'exit 1' > "$tmp/mixed/T.2.sh"
cp "$tmp/mixed/T.1.sh" "$tmp/good/T.1.sh"
printf '%s\n' '#!/usr/bin/env bash' 'echo fine' > "$tmp/unnamed/T.1.sh"

output="$(GIKH_CHECKS_DIR="$tmp/mixed" GIKH_CHECK_LOG_DIR="$tmp/logs" "$GIKH_ROOT/scripts/check.sh")"
status=$?
echo "$output"
[ "$status" -ne 0 ] || fail "check.sh exited 0 although a check failed"
echo "$output" | grep -q '^PASS T.1 always passes$' || fail "no PASS line for the passing check"
echo "$output" | grep -q '^FAIL T.2 always fails — deliberate failure' || fail "no FAIL line with a reason for the failing check"
[ "$(echo "$output" | grep -c '^\(PASS\|FAIL\) ')" -eq 2 ] || fail "expected exactly one line per check"

GIKH_CHECKS_DIR="$tmp/good" GIKH_CHECK_LOG_DIR="$tmp/logs" "$GIKH_ROOT/scripts/check.sh" >/dev/null \
    || fail "check.sh exited non-zero although every check passed"
if GIKH_CHECKS_DIR="$tmp/empty" GIKH_CHECK_LOG_DIR="$tmp/logs" "$GIKH_ROOT/scripts/check.sh" >/dev/null; then
    fail "check.sh exited 0 with no checks at all"
fi
if GIKH_CHECKS_DIR="$tmp/unnamed" GIKH_CHECK_LOG_DIR="$tmp/logs" "$GIKH_ROOT/scripts/check.sh" >/dev/null; then
    fail "check.sh accepted a check with no name line"
fi
if GIKH_CHECKS_DIR="$tmp/good" GIKH_CHECK_LOG_DIR="$tmp/logs" "$GIKH_ROOT/scripts/check.sh" --log "$tmp/forged.log" 2>/dev/null; then
    fail "check.sh wrote an evidence log for a substitute checks directory"
fi
if "$GIKH_ROOT/scripts/check.sh" --only W00.5 --log "$tmp/partial.log" 2>/dev/null; then
    fail "check.sh wrote an evidence log for a partial run"
fi
echo "runner self-test passed"
