#!/usr/bin/env bash
# name: lock verifier rejects edited, unlocked, missing and symlinked files
# The real tree is verified by the runner's LOCK line and again here. Then the
# verifier is exercised on a temporary tree.
set -u
verify() { python3 -I "$GIKH_ROOT/scripts/testlock.py" verify "$@"; }
fail() { echo "$1"; exit 1; }

verify || exit 1

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/Tests/T" "$tmp/Elsewhere"
echo "original" > "$tmp/Tests/T/a.swift"
printf '%s  %s\n' "$(shasum -a 256 "$tmp/Tests/T/a.swift" | cut -d' ' -f1)" "Tests/T/a.swift" > "$tmp/Tests/tests.lock"

verify --tree-only --root "$tmp" >/dev/null || fail "verifier rejected an untouched tree"
echo "edited" > "$tmp/Tests/T/a.swift"
verify --tree-only --root "$tmp" >/dev/null && fail "verifier accepted an edited locked file"
echo "original" > "$tmp/Tests/T/a.swift"
echo "new" > "$tmp/Tests/T/b.swift"
verify --tree-only --root "$tmp" >/dev/null && fail "verifier accepted an unlocked test file"
rm "$tmp/Tests/T/b.swift"
mkdir "$tmp/scripts"
echo "echo hi" > "$tmp/scripts/new.sh"
verify --tree-only --root "$tmp" >/dev/null && fail "verifier accepted an unlocked script"
rm -r "$tmp/scripts"
ln -s ../../Elsewhere "$tmp/Tests/T/link"
verify --tree-only --root "$tmp" >/dev/null && fail "verifier accepted a symlink under Tests/"
rm "$tmp/Tests/T/link" "$tmp/Tests/T/a.swift"
verify --tree-only --root "$tmp" >/dev/null && fail "verifier accepted a missing locked file"
echo "lock verified; verifier self-test passed"
