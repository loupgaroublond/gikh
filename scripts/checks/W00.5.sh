#!/usr/bin/env bash
# name: PROGRESS.md ladder and DECISIONS.md template
set -u
fail() { echo "$1"; exit 1; }
[ -f PROGRESS.md ] || fail "PROGRESS.md is missing"
for id in W00 W01 W02 W03 W04 W05 W06 W07 W08 W09a W09b W09c W09d W09e W10 W11 W12; do
    grep -q "^| \*\*$id\*\* " PROGRESS.md || fail "PROGRESS.md ladder has no row for $id"
done
[ "$(grep -c '◀ WE ARE HERE' PROGRESS.md)" -eq 1 ] || fail "PROGRESS.md needs exactly one '◀ WE ARE HERE' marker"
[ -f DECISIONS.md ] || fail "DECISIONS.md is missing"
grep -q '^## Entry template' DECISIONS.md || fail "DECISIONS.md has no entry template"
echo "ladder complete, marker present, decision template present"
