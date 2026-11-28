# W00 — Scaffolding. Sourced by scripts/check.sh.

check_w00_1() {
    swift build --build-tests -Xswiftc -warnings-as-errors 2>&1 || { echo "swift build failed"; return 1; }
}

# Self-test: run check.sh against a temporary checks directory holding one
# passing and one failing check, and confirm the output and exit status.
check_w00_2() {
    local tmp status output
    tmp="$(mktemp -d)"
    cat > "$tmp/selftest.sh" <<'EOF'
selftest_pass() { echo fine; }
selftest_fail() { echo "deliberate failure"; return 1; }
register T.1 "always passes" selftest_pass
register T.2 "always fails" selftest_fail
EOF
    output="$(GIKH_CHECKS_DIR="$tmp" GIKH_CHECK_LOG_DIR="$tmp/logs" "$GIKH_ROOT/scripts/check.sh")"
    status=$?
    echo "$output"
    rm -rf "$tmp"
    [ "$status" -ne 0 ] || { echo "check.sh exited 0 although a check failed"; return 1; }
    echo "$output" | grep -q '^PASS T.1 always passes$' || { echo "no PASS line for the passing check"; return 1; }
    echo "$output" | grep -q '^FAIL T.2 always fails — deliberate failure' || { echo "no FAIL line with reason for the failing check"; return 1; }
    [ "$(echo "$output" | grep -c '^\(PASS\|FAIL\) ')" -eq 2 ] || { echo "expected exactly one line per check"; return 1; }

    tmp="$(mktemp -d)"
    cat > "$tmp/selftest.sh" <<'EOF'
selftest_pass() { echo fine; }
register T.1 "always passes" selftest_pass
EOF
    GIKH_CHECKS_DIR="$tmp" GIKH_CHECK_LOG_DIR="$tmp/logs" "$GIKH_ROOT/scripts/check.sh" >/dev/null
    status=$?
    rm -rf "$tmp"
    [ "$status" -eq 0 ] || { echo "check.sh exited non-zero although every check passed"; return 1; }
}

# The real manifest must verify, and the verifier must reject an edited file,
# an unlocked file and a missing file (self-test in a temporary tree).
check_w00_3() {
    python3 scripts/testlock.py verify || return 1
    local tmp
    tmp="$(mktemp -d)"
    mkdir -p "$tmp/Tests/T"
    echo "original" > "$tmp/Tests/T/a.swift"
    printf '%s  %s\n' "$(shasum -a 256 "$tmp/Tests/T/a.swift" | cut -d' ' -f1)" "Tests/T/a.swift" > "$tmp/Tests/tests.lock"
    python3 scripts/testlock.py verify --tree-only --root "$tmp" >/dev/null || { rm -rf "$tmp"; echo "verifier rejected an untouched tree"; return 1; }
    echo "edited" > "$tmp/Tests/T/a.swift"
    if python3 scripts/testlock.py verify --tree-only --root "$tmp" >/dev/null; then rm -rf "$tmp"; echo "verifier accepted an edited locked file"; return 1; fi
    echo "original" > "$tmp/Tests/T/a.swift"
    echo "new" > "$tmp/Tests/T/b.swift"
    if python3 scripts/testlock.py verify --tree-only --root "$tmp" >/dev/null; then rm -rf "$tmp"; echo "verifier accepted an unlocked test file"; return 1; fi
    rm "$tmp/Tests/T/b.swift"
    mkdir "$tmp/Elsewhere"
    ln -s ../../Elsewhere "$tmp/Tests/T/link"
    if python3 scripts/testlock.py verify --tree-only --root "$tmp" >/dev/null; then rm -rf "$tmp"; echo "verifier accepted a symlink under Tests/"; return 1; fi
    rm "$tmp/Tests/T/link" "$tmp/Tests/T/a.swift"
    if python3 scripts/testlock.py verify --tree-only --root "$tmp" >/dev/null; then rm -rf "$tmp"; echo "verifier accepted a missing locked file"; return 1; fi
    rm -rf "$tmp"
    echo "test lock verified; verifier self-test passed"
}

# The real tasks/ must validate, and the validator must reject a missing
# field, an invalid value, a done task with no evidence and an evidence path
# that does not exist (self-test in a temporary tree).
check_w00_4() {
    python3 scripts/validate_tasks.py || return 1
    local tmp case_name
    tmp="$(mktemp -d)"
    mkdir -p "$tmp/tasks" "$tmp/evidence"
    echo log > "$tmp/evidence/real.log"
    _w00_task() { # status evidence [extra sed expression]
        sed -e 's/^id = .*/id = "0001"/' -e "s/^status = .*/status = \"$1\"/" \
            -e "s|^evidence = .*|evidence = $2|" ${3:+-e "$3"} tasks/TEMPLATE.md > "$tmp/tasks/0001-selftest.md"
    }
    _w00_task done '["evidence/real.log"]'
    python3 scripts/validate_tasks.py --root "$tmp" >/dev/null || { rm -rf "$tmp"; echo "validator rejected a valid done task"; return 1; }
    for case_name in no-evidence missing-path bad-status missing-field; do
        case "$case_name" in
            no-evidence) _w00_task done '[]' ;;
            missing-path) _w00_task done '["evidence/absent.log"]' ;;
            bad-status) _w00_task finished '[]' ;;
            missing-field) _w00_task open '[]' '/^waypoint = /d' ;;
        esac
        if python3 scripts/validate_tasks.py --root "$tmp" >/dev/null; then
            rm -rf "$tmp"; echo "validator accepted an invalid task ($case_name)"; return 1
        fi
    done
    rm -rf "$tmp"
    echo "task files valid; validator self-test passed"
}

check_w00_5() {
    local id
    [ -f PROGRESS.md ] || { echo "PROGRESS.md is missing"; return 1; }
    for id in W00 W01 W02 W03 W04 W05 W06 W07 W08 W09a W09b W09c W09d W09e W10 W11 W12; do
        grep -q "^| \*\*$id\*\* " PROGRESS.md || { echo "PROGRESS.md ladder has no row for $id"; return 1; }
    done
    [ "$(grep -c '◀ WE ARE HERE' PROGRESS.md)" -eq 1 ] || { echo "PROGRESS.md needs exactly one '◀ WE ARE HERE' marker"; return 1; }
    [ -f DECISIONS.md ] || { echo "DECISIONS.md is missing"; return 1; }
    grep -q '^## Entry template' DECISIONS.md || { echo "DECISIONS.md has no entry template"; return 1; }
    echo "ladder complete, marker present, decision template present"
}

# Every waypoint tag must exist and be an ancestor of HEAD, and the working
# branch must have been pushed. Uses remote-tracking refs, so no network.
check_w00_6() {
    git rev-parse -q --verify refs/tags/w00-done >/dev/null || { echo "tag w00-done does not exist"; return 1; }
    git merge-base --is-ancestor refs/tags/w00-done HEAD || { echo "tag w00-done is not an ancestor of HEAD"; return 1; }
    git rev-parse -q --verify refs/remotes/origin/attempt-003 >/dev/null || { echo "branch attempt-003 has not been pushed to origin"; return 1; }
    git merge-base --is-ancestor refs/tags/w00-done refs/remotes/origin/attempt-003 || { echo "the pushed attempt-003 does not contain w00-done"; return 1; }
    echo "w00-done tagged; attempt-003 pushed"
}

# Not a handover criterion: the locked tests must actually run and pass, and
# at least as many as the lock expects (a test cannot quietly stop running).
check_w00_7() {
    local output count expected
    output="$(swift test -Xswiftc -warnings-as-errors 2>&1)" || { echo "$output"; echo "swift test failed"; return 1; }
    echo "$output"
    count="$(echo "$output" | sed -n 's/.*Test run with \([0-9][0-9]*\) tests\{0,1\}.*passed.*/\1/p' | tail -n 1)"
    expected="$(grep -v '^#' scripts/checks/expected-test-count)"
    [ -n "$count" ] || { echo "could not read the test count from swift test output"; return 1; }
    [ "$count" -ge "$expected" ] || { echo "only $count tests ran; scripts/checks/expected-test-count requires at least $expected"; return 1; }
    echo "$count tests ran and passed (at least $expected required)"
}

register W00.7 "swift test: locked tests run and pass" check_w00_7
register W00.1 "swift build (with tests), warnings as errors" check_w00_1
register W00.2 "check.sh prints PASS/FAIL per check and fails on any FAIL" check_w00_2
register W00.3 "locked test files match Tests/tests.lock" check_w00_3
register W00.4 "task files are valid" check_w00_4
register W00.5 "PROGRESS.md ladder and DECISIONS.md template" check_w00_5
register W00.6 "working branch pushed and w00-done tagged" check_w00_6
