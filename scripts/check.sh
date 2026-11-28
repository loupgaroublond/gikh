#!/usr/bin/env bash
# Gikh acceptance checks.
#
# Runs the lock verifier, then every check in scripts/checks/, prints one
# PASS/FAIL line per check, and exits non-zero if anything fails.
#
#   scripts/check.sh                 run everything
#   scripts/check.sh --only W02      run only checks whose ID starts with W02
#   scripts/check.sh --log FILE      also write the PASS/FAIL lines to FILE
#   scripts/check.sh --allow-dirty   let --log run with uncommitted changes
#                                    (for logged failure demonstrations; the
#                                    header then says "tree DIRTY")
#
# A check is one file, scripts/checks/<ID>.sh, for example W04.3.sh. Its
# second line is "# name: <what it proves>". It is run with bash as its own
# process from the repository root (GIKH_ROOT is set), so a check cannot change
# the runner or another check. It passes by exiting 0. On failure its last
# non-empty output line is shown as the reason; its full output is kept in
# .build/check-logs/<ID>.log.
#
# Before any check runs, the runner itself runs scripts/testlock.py verify:
# every file under Tests/ and scripts/ (the checks included) must match
# Tests/tests.lock. That result is the LOCK line.
#
# An evidence log (--log) is only written for a full run of the real checks
# from a tree with no uncommitted changes.
#
# GIKH_CHECKS_DIR points the runner at another checks directory and skips the
# lock; it exists only for the W00.2 self-test.

set -u

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT" || exit 2
export GIKH_ROOT="$ROOT"
export GIT_NO_REPLACE_OBJECTS=1

SELFTEST_DIR="${GIKH_CHECKS_DIR:-}"
CHECKS_DIR="${SELFTEST_DIR:-$ROOT/scripts/checks}"
LOG_DIR="${GIKH_CHECK_LOG_DIR:-$ROOT/.build/check-logs}"
ONLY=""
LOG_FILE=""
ALLOW_DIRTY=0

while [ $# -gt 0 ]; do
    case "$1" in
        --only) ONLY="$2"; shift 2 ;;
        --log) LOG_FILE="$2"; shift 2 ;;
        --allow-dirty) ALLOW_DIRTY=1; shift ;;
        *) echo "unknown argument: $1" >&2; exit 2 ;;
    esac
done

TREE_STATE="clean"
[ -n "$(git status --porcelain 2>/dev/null)" ] && TREE_STATE="DIRTY"

if [ -n "$LOG_FILE" ]; then
    if [ -n "$SELFTEST_DIR" ] || [ -n "$ONLY" ]; then
        echo "check.sh: --log needs a full run of the real checks (no GIKH_CHECKS_DIR, no --only)" >&2
        exit 2
    fi
    if [ "$TREE_STATE" = "DIRTY" ] && [ "$ALLOW_DIRTY" -eq 0 ]; then
        echo "check.sh: refusing to write an evidence log from a tree with uncommitted changes (use --allow-dirty for demonstrations)" >&2
        exit 2
    fi
    mkdir -p "$(dirname "$LOG_FILE")"
    : > "$LOG_FILE"
fi
mkdir -p "$LOG_DIR"

emit() {
    echo "$1"
    [ -n "$LOG_FILE" ] && echo "$1" >> "$LOG_FILE"
    return 0
}

passed=0
failed=0

# run_check <ID> <name> <command...>
run_check() {
    local id="$1" name="$2" out reason
    shift 2
    out="$LOG_DIR/$id.log"
    if "$@" > "$out" 2>&1; then
        emit "PASS $id $name"
        passed=$((passed + 1))
    else
        reason="$(grep -v '^[[:space:]]*$' "$out" | tail -n 1)"
        emit "FAIL $id $name — ${reason:-no output} (full log: ${out#"$ROOT"/})"
        failed=$((failed + 1))
    fi
}

emit "# check.sh $(date -u +%Y-%m-%dT%H:%M:%SZ) commit $(git rev-parse HEAD 2>/dev/null || echo none) tree $TREE_STATE"

if [ -z "$SELFTEST_DIR" ]; then
    run_check LOCK "Tests/ and scripts/ match Tests/tests.lock" python3 -I "$ROOT/scripts/testlock.py" verify
fi

shopt -s nullglob
files=("$CHECKS_DIR"/*.sh)
shopt -u nullglob
ran=0
for file in "${files[@]}"; do
    id="$(basename "$file" .sh)"
    case "$id" in "$ONLY"*) ;; *) continue ;; esac
    name="$(sed -n '2s/^# name: //p' "$file")"
    if [ -z "$name" ]; then
        emit "FAIL $id — line 2 of ${file#"$ROOT"/} must be '# name: <what it proves>'"
        failed=$((failed + 1))
        continue
    fi
    run_check "$id" "$name" bash "$file"
    ran=$((ran + 1))
done

if [ "$ran" -eq 0 ]; then
    emit "FAIL check.sh — no checks ran from ${CHECKS_DIR#"$ROOT"/}"
    failed=$((failed + 1))
fi

emit "# $passed passed, $failed failed"
[ "$failed" -eq 0 ]
