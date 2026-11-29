#!/usr/bin/env bash
# name: B→C→B reproduces fmt output byte for byte, raw bytes, nothing stripped
# Plan: docs/w05-test-plan.md §4. Step 1 runs the locked W05_3_ suite. Step 2 uses the real tool
# and the real tables on the four W04 build fixtures: gikh transpile-for-build, then
# gikh to-yiddish, then `cmp` of the result with the original file. Nothing is removed or
# normalized on either side.
set -u
fail() { echo "$1"; exit 1; }
ROOT="${GIKH_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
B="$ROOT/Tests/Fixtures/W04/builds"
# name | gikh file | fallbacks file ("-" for none)
FIXTURES=(
    "hello-package|$B/hello-package/Sources/hello/main.gikh|-"
    "error-compile|$B/error-compile/main.gikh|-"
    "hello-app|$B/hello-app/Sources/main.gikh|$B/hello-app/gikh-fallbacks.yaml"
    "error-app|$B/error-app/Sources/main.gikh|$B/error-app/gikh-fallbacks.yaml"
)
for row in "${FIXTURES[@]}"; do
    IFS='|' read -r name gikh fb <<<"$row"
    [ -f "$gikh" ] || fail "the W04 build fixture $name: ${gikh#"$ROOT"/} does not exist"
    [ "$fb" = "-" ] || [ -f "$fb" ] || fail "the W04 build fixture $name: ${fb#"$ROOT"/} does not exist"
done
WORK="$(mktemp -d)" || fail "cannot create a temporary directory"
list_build_dirs() {
    local d
    for d in "$ROOT/Tests" "$ROOT/scripts" "$ROOT/Spikes"; do
        [ -d "$d" ] && find "$d" \( -name .build -o -name .swiftpm \) -type d -prune
    done | sort
    return 0
}
PRE="$(list_build_dirs)"
cleanup() {
    local d
    while IFS= read -r d; do
        [ -n "$d" ] || continue
        grep -qxF -- "$d" <<<"$PRE" || rm -rf -- "$d"
    done < <(list_build_dirs)
    rm -rf "${WORK:?}"
}
trap cleanup EXIT

# 1. The locked suite.
output="$(swift test --package-path "$ROOT" --filter '\.W05_3_' -Xswiftc -warnings-as-errors 2>&1)"
status=$?
echo "$output" | tail -n 60
[ "$status" -eq 0 ] || fail "the W05_3_ tests failed or crashed (swift test exit $status)"
count="$(echo "$output" | sed -n 's/.*Test run with \([0-9][0-9]*\) tests\{0,1\} .*passed.*/\1/p' | tail -n 1)"
[ -n "$count" ] || fail "could not read the test count from swift test output"
[ "$count" -gt 0 ] || fail "no W05_3_ test ran"
echo "$count W05_3_ tests ran and passed"

# 2. The real tool, real keyword table, real fallbacks.
swift build --package-path "$ROOT" --product gikh -Xswiftc -warnings-as-errors > "$WORK/gbuild.log" 2>&1 \
    || { tail -n 25 "$WORK/gbuild.log"; fail "swift build --product gikh failed in the root package"; }
GBIN="$(swift build --package-path "$ROOT" --show-bin-path 2>/dev/null)" || fail "cannot find the build products directory"
[ -x "$GBIN/gikh" ] || fail "the gikh executable was not built at $GBIN/gikh"

# kinds <map> <kind>: number of lines of the source map whose kind field (5th, tab-separated) is <kind>.
kinds() {
    python3 -I - "$1" "$2" <<'PYTHON'
import sys
n = 0
with open(sys.argv[1], encoding="utf-8", newline="") as f:
    lines = f.read().split("\n")
for line in lines[2:]:
    parts = line.split("\t")
    if len(parts) == 7 and parts[4] == sys.argv[2]:
        n += 1
print(n)
PYTHON
}

done_count=0
for row in "${FIXTURES[@]}"; do
    IFS='|' read -r name gikh fb <<<"$row"
    W="$WORK/$name"
    mkdir -p "$W" || fail "cannot create $W"
    cp "$gikh" "$W/main.gikh" || fail "cannot copy the fixture $name"
    args=("$W/main.gikh" "$W/out/main.swift")
    [ "$fb" = "-" ] || args+=(--fallbacks "$fb")
    "$GBIN/gikh" transpile-for-build "${args[@]}" > "$W/t.out" 2> "$W/t.err" < /dev/null
    status=$?
    if [ "$status" -ne 0 ]; then
        head -n 5 "$W/t.err"
        fail "gikh transpile-for-build of $name exited $status: $(grep -v '^[[:space:]]*$' "$W/t.err" | tail -n 1)"
    fi
    [ -s "$W/out/main.swift" ] || fail "gikh transpile-for-build of $name wrote no $W/out/main.swift"
    [ -s "$W/out/main.gikhmap" ] || fail "gikh transpile-for-build of $name wrote no main.gikhmap next to main.swift"
    "$GBIN/gikh" to-yiddish "$W/out/main.swift" > "$W/back.gikh" 2> "$W/y.err" < /dev/null
    status=$?
    if [ "$status" -ne 0 ]; then
        head -n 5 "$W/y.err"
        fail "gikh to-yiddish of the Mode C of $name exited $status: $(grep -v '^[[:space:]]*$' "$W/y.err" | tail -n 1)"
    fi
    if ! cmp -s "$W/back.gikh" "$W/main.gikh"; then
        first="$(cmp "$W/back.gikh" "$W/main.gikh" 2>&1 | head -n 1)"
        fail "B→C→B of the build fixture $name does not reproduce it byte for byte: $first"
    fi
    modules="$(kinds "$W/out/main.gikhmap" module)"
    [ "$modules" -ge 1 ] || fail "the source map of $name has no module line: the map did not carry the module names"
    if [ "$fb" != "-" ]; then
        fallbacks="$(kinds "$W/out/main.gikhmap" fallback)"
        [ "$fallbacks" -ge 1 ] || fail "the source map of $name has no fallback line: the map did not carry the fallback"
    else
        fallbacks="-"
    fi
    echo "$name: B→C→B reproduced the file byte for byte (map: $modules module lines, $fallbacks fallback lines)"
    done_count=$((done_count + 1))
done
[ "$done_count" -eq 4 ] || fail "only $done_count of the four W04 build fixtures were round-tripped"
echo "all four W04 build fixtures round-trip byte for byte through the real tool"
