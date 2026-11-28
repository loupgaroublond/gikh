#!/usr/bin/env bash
# name: task files are valid
# The real tasks/ must validate, and the validator must reject bad task files
# (self-test in a temporary tree).
set -u
validate() { python3 -I "$GIKH_ROOT/scripts/validate_tasks.py" "$@"; }
fail() { echo "$1"; exit 1; }

validate || exit 1

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/tasks" "$tmp/evidence/dir" "$tmp/other"
echo log > "$tmp/evidence/real.log"
echo log > "$tmp/other/outside.log"
: > "$tmp/evidence/empty.log"
ln -s ../other "$tmp/evidence/link"

task() { # status evidence [extra sed expression]
    sed -e 's/^id = .*/id = "0001"/' -e "s/^status = .*/status = \"$1\"/" \
        -e "s|^evidence = .*|evidence = $2|" ${3:+-e "$3"} "$GIKH_ROOT/tasks/TEMPLATE.md" > "$tmp/tasks/0001-selftest.md"
}

task done '["evidence/real.log"]'
validate --root "$tmp" >/dev/null || fail "validator rejected a valid done task"

reject() { # label, then task arguments
    local label="$1"
    shift
    task "$@"
    validate --root "$tmp" >/dev/null && fail "validator accepted an invalid task ($label)"
    return 0
}
reject "done with no evidence" done '[]'
reject "evidence path missing" done '["evidence/absent.log"]'
reject "evidence is an empty file" done '["evidence/empty.log"]'
reject "evidence is a directory" done '["evidence/dir"]'
reject "evidence is an empty string" done '[""]'
reject "evidence is an absolute path" done '["/etc/hosts"]'
reject "evidence escapes with .." done '["evidence/../other/outside.log"]'
reject "evidence through a symlinked directory" done '["evidence/link/outside.log"]'
reject "invalid status" finished '[]'
reject "missing field" open '[]' '/^waypoint = /d'
reject "wontfix with no reason" wontfix '["evidence/real.log"]'

task open '[]'
cp "$tmp/tasks/0001-selftest.md" "$tmp/tasks/0001-duplicate.md"
validate --root "$tmp" >/dev/null && fail "validator accepted a duplicate id"
rm "$tmp/tasks/0001-duplicate.md"
echo "no frontmatter" > "$tmp/tasks/0002-bare.md"
validate --root "$tmp" >/dev/null && fail "validator accepted a file with no frontmatter"
echo "task files valid; validator self-test passed"
