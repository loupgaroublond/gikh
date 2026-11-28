#!/usr/bin/env bash
# name: w02-done tagged and contained in the pushed branch
# The tag must exist and be an ancestor of HEAD, and the pushed branch must
# contain it. Uses remote-tracking refs, so it needs no network.
set -u
fail() { echo "$1"; exit 1; }
git rev-parse -q --verify refs/tags/w02-done >/dev/null || fail "tag w02-done does not exist"
git merge-base --is-ancestor refs/tags/w02-done HEAD || fail "tag w02-done is not an ancestor of HEAD"
git rev-parse -q --verify refs/remotes/origin/attempt-003 >/dev/null || fail "branch attempt-003 has not been pushed to origin"
git merge-base --is-ancestor refs/tags/w02-done refs/remotes/origin/attempt-003 || fail "the pushed attempt-003 does not contain w02-done"
echo "w02-done tagged; pushed attempt-003 contains it"
