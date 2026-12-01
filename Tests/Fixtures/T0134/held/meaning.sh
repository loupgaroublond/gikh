#!/usr/bin/env bash
# name: the review's reproductions of task 0134 mean the same through the Yiddish source as in English
# HELD (task 0134; D-0098): becomes a check (scripts/checks/<id>.sh, the id is the checks lane's to
# give) when the fix is merged; at 216767e9 it fails on every case. For each program under
# Tests/Fixtures/T0134/held/e2e/<case>/ (English Swift, top-level code in main.swift): swiftc on the
# English must print expected.txt; `gikh to-yiddish` then `gikh compile` of the Yiddish must build
# without an "was never used" warning and print the same. Words the lexicon lacks stay English in
# Mode B (to-yiddish warns); that does not matter here. All cases always run; the last line names
# what failed. GIKH_BIN names a built gikh; without it the root package's is built.
set -u
fail() { echo "$1"; exit 1; }
ROOT="${GIKH_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../../.." && pwd)}"
CASES="${GIKH_T0134_CASES:-$ROOT/Tests/Fixtures/T0134/held/e2e}"
[ -d "$CASES" ] || fail "$CASES does not exist"
WORK="$(mktemp -d)" || fail "cannot create a temporary directory"
trap 'rm -rf "${WORK:?}"' EXIT
if [ -n "${GIKH_BIN:-}" ]; then
    GIKH="$GIKH_BIN"
else
    swift build --package-path "$ROOT" --product gikh -Xswiftc -warnings-as-errors > "$WORK/gbuild.log" 2>&1 \
        || { tail -n 25 "$WORK/gbuild.log"; fail "swift build --product gikh failed in the root package"; }
    GIKH="$(swift build --package-path "$ROOT" --show-bin-path 2>/dev/null)/gikh"
fi
[ -x "$GIKH" ] || fail "no gikh executable at $GIKH"

failed=""
count=0
for dir in "$CASES"/*/; do
    name="$(basename "$dir")"
    count=$((count + 1))
    w="$WORK/$name"
    mkdir -p "$w/a"
    cp "$dir"*.swift "$w/a/"
    if ! swiftc "$w"/a/*.swift -o "$w/english" > "$w/english.log" 2>&1; then
        cat "$w/english.log"; echo "FAIL $name: the English program does not compile"; failed="$failed $name"; continue
    fi
    "$w/english" > "$w/english.out" 2>&1
    if ! cmp -s "$w/english.out" "$dir/expected.txt"; then
        echo "FAIL $name: the English program does not print expected.txt"; failed="$failed $name"; continue
    fi
    if ! (cd "$ROOT" && "$GIKH" to-yiddish "$w/a" -o "$w/b") > "$w/to-yiddish.log" 2>&1; then
        tail -n 10 "$w/to-yiddish.log"; echo "FAIL $name: gikh to-yiddish failed"; failed="$failed $name"; continue
    fi
    if ! (cd "$ROOT" && "$GIKH" compile "$w/b" -o "$w/yiddish") > "$w/compile.log" 2>&1; then
        grep -E 'error:' "$w/compile.log" | head -n 5
        echo "FAIL $name: gikh compile of the Yiddish source failed"; failed="$failed $name"; continue
    fi
    "$w/yiddish" > "$w/yiddish.out" 2>&1
    if ! cmp -s "$w/yiddish.out" "$w/english.out"; then
        echo "FAIL $name: English prints '$(tr '\n' ' ' < "$w/english.out")', through Yiddish '$(tr '\n' ' ' < "$w/yiddish.out")'"
        failed="$failed $name"; continue
    fi
    if grep -q 'was never used' "$w/compile.log"; then
        grep 'was never used' "$w/compile.log" | head -n 3
        echo "FAIL $name: the Yiddish source compiles with an unused binding"; failed="$failed $name"; continue
    fi
    echo "ok $name: $(tr '\n' ' ' < "$w/yiddish.out")"
done
[ "$count" -gt 0 ] || fail "no cases under $CASES"
[ -z "$failed" ] || fail "changed meaning or no build:$failed"
echo "$count programs mean the same through the Yiddish source"
