#!/usr/bin/env bash
# Gikh acceptance checks.
#
# Runs every check registered by the files in scripts/checks/*.sh, prints one
# PASS/FAIL line per check, and exits non-zero if any check fails.
#
#   scripts/check.sh                 run everything
#   scripts/check.sh --only W02      run only checks whose ID starts with W02
#   scripts/check.sh --log FILE      also write the PASS/FAIL lines to FILE
#                                    (refused when the tree has uncommitted
#                                    changes, unless --allow-dirty)
#
# Every waypoint lists its check IDs in scripts/checks/<waypoint>.ids. An ID
# listed there, now or at any w*-done tag, must stay registered.
#
# A check is a shell function. It passes by returning 0. On failure, its last
# non-empty output line is shown as the reason; its full output is kept in
# .build/check-logs/<ID>.log.
#
# Register checks in scripts/checks/<waypoint>.sh:
#   register W00.1 "swift build, warnings as errors" check_w00_1
#
# GIKH_CHECKS_DIR overrides the checks directory (used by the W00.2 self-test).

set -u

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT" || exit 2
export GIKH_ROOT="$ROOT"

CHECKS_DIR="${GIKH_CHECKS_DIR:-$ROOT/scripts/checks}"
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

CHECK_IDS=()
CHECK_NAMES=()
CHECK_FUNCS=()

register() {
    local id="$1" name="$2" func="$3" existing
    for existing in "${CHECK_IDS[@]:-}"; do
        if [ "$existing" = "$id" ]; then
            echo "check.sh: duplicate check ID $id" >&2
            exit 2
        fi
    done
    if ! declare -F "$func" >/dev/null; then
        echo "check.sh: check $id names missing function $func" >&2
        exit 2
    fi
    CHECK_IDS+=("$id")
    CHECK_NAMES+=("$name")
    CHECK_FUNCS+=("$func")
}

shopt -s nullglob
for file in "$CHECKS_DIR"/*.sh; do
    # shellcheck disable=SC1090
    source "$file"
done
shopt -u nullglob

if [ "${#CHECK_IDS[@]}" -eq 0 ]; then
    echo "FAIL check.sh — no checks registered in $CHECKS_DIR"
    exit 1
fi

# Required check IDs: every ID listed in scripts/checks/*.ids, now and at every
# waypoint tag (w*-done). Removing a check that a reached waypoint registered
# is a failure, so later waypoints cannot drop earlier checks.
REQUIRED_IDS=""
if [ -z "${GIKH_CHECKS_DIR:-}" ]; then
    shopt -s nullglob
    for file in "$CHECKS_DIR"/*.ids; do
        REQUIRED_IDS+="$(grep -v '^#' "$file")"$'\n'
    done
    shopt -u nullglob
    for tag in $(git tag --list 'w*-done'); do
        for file in $(git ls-tree --name-only "$tag" scripts/checks/ | grep '\.ids$'); do
            REQUIRED_IDS+="$(git show "$tag:$file" | grep -v '^#')"$'\n'
        done
    done
    REQUIRED_IDS="$(echo "$REQUIRED_IDS" | grep -v '^[[:space:]]*$' | sort -u)"
fi

TREE_STATE="clean"
[ -n "$(git status --porcelain 2>/dev/null)" ] && TREE_STATE="DIRTY"
if [ -n "$LOG_FILE" ] && [ "$TREE_STATE" = "DIRTY" ] && [ "$ALLOW_DIRTY" -eq 0 ]; then
    echo "check.sh: refusing to write an evidence log from a tree with uncommitted changes (use --allow-dirty for demonstrations)" >&2
    exit 2
fi

mkdir -p "$LOG_DIR"
if [ -n "$LOG_FILE" ]; then
    mkdir -p "$(dirname "$LOG_FILE")"
    : > "$LOG_FILE"
fi

emit() {
    echo "$1"
    [ -n "$LOG_FILE" ] && echo "$1" >> "$LOG_FILE"
    return 0
}

emit "# check.sh $(date -u +%Y-%m-%dT%H:%M:%SZ) commit $(git rev-parse HEAD 2>/dev/null || echo none) tree $TREE_STATE"

passed=0
failed=0
for id in $REQUIRED_IDS; do
    case "$id" in "$ONLY"*) ;; *) continue ;; esac
    found=0
    for existing in "${CHECK_IDS[@]}"; do
        [ "$existing" = "$id" ] && found=1
    done
    if [ "$found" -eq 0 ]; then
        emit "FAIL $id — this required check is no longer registered"
        failed=$((failed + 1))
    fi
done
for i in "${!CHECK_IDS[@]}"; do
    id="${CHECK_IDS[$i]}"
    name="${CHECK_NAMES[$i]}"
    func="${CHECK_FUNCS[$i]}"
    case "$id" in "$ONLY"*) ;; *) continue ;; esac
    out="$LOG_DIR/$id.log"
    if ( cd "$ROOT" && "$func" ) > "$out" 2>&1; then
        emit "PASS $id $name"
        passed=$((passed + 1))
    else
        reason="$(grep -v '^[[:space:]]*$' "$out" | tail -n 1)"
        emit "FAIL $id $name — ${reason:-no output} (full log: ${out#"$ROOT"/})"
        failed=$((failed + 1))
    fi
done

emit "# $passed passed, $failed failed"
[ "$failed" -eq 0 ] && [ "$passed" -gt 0 ]
