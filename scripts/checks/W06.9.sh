#!/usr/bin/env bash
# name: to-english with an unusable --index-store warns once and goes on without the index, an empty project dictionary loads and can be appended to, and the W06_11_ small points pass
# Task 0091 (evidence/W06/review.md F5, N2, N4; review-2.md N2). Step 1 runs the W06_11_ suite
# (platform names in availability, the empty project dictionary through the API, B→A warning
# positions in the input). Step 2 uses the real tool on the store fixture:
#   F5a  --index-store <a path that does not exist>: exit 0, the same files as without the option,
#        and standard error is exactly the run without the option plus one first line
#        "gikh: to-english: warning: …" naming the path; nothing is created at the path.
#   F5b  no libIndexStore.dylib (DEVELOPER_DIR points at a directory that does not exist, so
#        `xcrun --find swift` fails): the same, the one line naming libIndexStore.
#   N4   a project dictionary that is exactly "format: 1\nnames:\n": to-english --project loads
#        it (exit 0, no error line); to-yiddish --project appends the store's entries to it, and the
#        result is the store's expected dictionary byte for byte.
# Both F5 runs convert two files, so "once" means once per run, not once per file.
set -u
fail() { echo "$1"; exit 1; }
ROOT="${GIKH_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
ROOT="$(cd "$ROOT" 2>/dev/null && pwd)" || fail "GIKH_ROOT is not a directory"
FIX="$ROOT/Tests/Fixtures/W06"
WORK=""
cleanup() {
    [ -n "$WORK" ] && rm -rf "${WORK:?}"
    return 0
}
trap cleanup EXIT

# run_suite <prefix>: the Swift suite must run at least one test and pass.
run_suite() {
    local prefix="$1" output status count
    ls "$ROOT"/Tests/GikhCoreTests/"$prefix"*.swift > /dev/null 2>&1 \
        || fail "Tests/GikhCoreTests/${prefix}*.swift does not exist"
    output="$(swift test --package-path "$ROOT" --filter "\\.$prefix" -Xswiftc -warnings-as-errors 2>&1)"
    status=$?
    echo "$output" | tail -n 30
    [ "$status" -eq 0 ] || fail "the ${prefix} tests failed or crashed (swift test exit $status)"
    count="$(echo "$output" | sed -n 's/.*Test run with \([0-9][0-9]*\) tests\{0,1\} .*passed.*/\1/p' | tail -n 1)"
    [ -n "$count" ] || fail "could not read the test count from swift test output (${prefix})"
    [ "$count" -gt 0 ] || fail "no ${prefix} test ran"
    echo "$count ${prefix} tests ran and passed"
}

# 1. The suite.
run_suite W06_11_

# 2. The real tool.
for f in store/main.swift lexicon/canonical.yaml lexicon/suggested.yaml lexicon/candidates.yaml; do
    [ -s "$FIX/$f" ] || fail "Tests/Fixtures/W06/$f does not exist or is empty"
done
YAMLS=("$FIX"/store/*.yaml.expected)
[ ${#YAMLS[@]} -eq 1 ] && [ -f "${YAMLS[0]}" ] || fail "Tests/Fixtures/W06/store must hold exactly one *.yaml.expected (the project dictionary file name)"
DICT="${YAMLS[0]}"
DICTNAME="$(basename "$DICT" .expected)"
WORK="$(mktemp -d)" || fail "cannot create a temporary directory"
WORK="$(cd "$WORK" && pwd -P)"

swift build --package-path "$ROOT" --product gikh -Xswiftc -warnings-as-errors > "$WORK/gbuild.log" 2>&1 \
    || { tail -n 25 "$WORK/gbuild.log"; fail "swift build --product gikh failed in the root package"; }
GBIN="$(swift build --package-path "$ROOT" --show-bin-path 2>/dev/null)" || fail "cannot find the build products directory"
[ -x "$GBIN/gikh" ] || fail "the gikh executable was not built at $GBIN/gikh"
GIKH="$GBIN/gikh"

# The store's Mode B, and a second copy of it under another name.
mkdir -p "$WORK/p/a" "$WORK/p/src" "$WORK/p/src2" || fail "cannot create the work directories"
cp "$FIX/store/main.swift" "$WORK/p/a/main.swift" || fail "cannot copy store/main.swift"
(cd "$WORK" && "$GIKH" to-yiddish p/a/main.swift -o p/src --project p --module Store --lexicon "$FIX/lexicon") \
    > "$WORK/ty.out" 2> "$WORK/ty.err" < /dev/null
status=$?
[ "$status" -eq 0 ] || { head -n 10 "$WORK/ty.err"; fail "gikh to-yiddish of the store exited $status"; }
[ -s "$WORK/p/src/main.gikh" ] || fail "gikh to-yiddish did not write p/src/main.gikh"
cp "$WORK/p/src/main.gikh" "$WORK/p/src2/other.gikh" || fail "cannot copy main.gikh"

# to_english <name> [extra arguments...]: runs to-english of both files into $WORK/<name>/ with
# standard error in $WORK/<name>.err; sets STATUS. DEVELOPER_DIR is passed through from the caller.
to_english() {
    local name="$1"
    shift
    (cd "$WORK" && "$GIKH" to-english p/src/main.gikh p/src2/other.gikh -o "$name" --project p --module Store \
        --lexicon "$FIX/lexicon" "$@") > "$WORK/$name.out" 2> "$WORK/$name.err" < /dev/null
    STATUS=$?
}

# compare_runs <name> <pattern the one extra line must contain> <what>: exit 0, the same two files
# as the run without the option, and standard error = one first line + the control's lines.
compare_runs() {
    local name="$1" needle="$2" what="$3" f
    if [ "$STATUS" -ne 0 ]; then
        head -n 10 "$WORK/$name.err"
        fail "$what: gikh to-english exited $STATUS (it must warn and go on without the index)"
    fi
    for f in main.swift other.swift; do
        [ -s "$WORK/$name/$f" ] || fail "$what: gikh to-english did not write $f"
        cmp -s "$WORK/$name/$f" "$WORK/control/$f" \
            || { diff "$WORK/control/$f" "$WORK/$name/$f" | head -n 10; fail "$what: $f differs from the run without --index-store"; }
    done
    python3 -I - "$WORK/$name.err" "$WORK/control.err" "$needle" "$what" <<'PYTHON' || exit 1
import sys
got_path, control_path, needle, what = sys.argv[1:5]
def lines(p):
    return open(p, encoding="utf-8", errors="replace", newline="\n").read().split("\n")
got, control = lines(got_path), lines(control_path)
if len(got) != len(control) + 1:
    print("%s: standard error has %d lines, expected the %d of the run without --index-store plus one: %s"
          % (what, len(got), len(control), got[:3])); sys.exit(1)
first = got[0]
if not first.startswith("gikh: to-english: warning: "):
    print("%s: the first line of standard error is not 'gikh: to-english: warning: ...': %s" % (what, first)); sys.exit(1)
if needle not in first:
    print("%s: the warning does not name %s: %s" % (what, needle, first)); sys.exit(1)
if got[1:] != control:
    for k, (a, b) in enumerate(zip(got[1:], control)):
        if a != b:
            print("%s: after the warning, standard error differs from the run without --index-store at line %d: %r vs %r"
                  % (what, k + 2, a, b)); sys.exit(1)
    sys.exit(1)
print("%s: exit 0, the same files, one warning: %s" % (what, first))
PYTHON
}

# The control: no --index-store.
to_english control
[ "$STATUS" -eq 0 ] || { head -n 10 "$WORK/control.err"; fail "gikh to-english without --index-store exited $STATUS"; }
echo "control: exit 0, $(grep -c 'warning:' "$WORK/control.err") warning lines"

# F5a: a store path that does not exist.
to_english nostore-run --index-store "$WORK/nostore"
compare_runs nostore-run "nostore" "F5a (--index-store of a path that does not exist)"
[ ! -e "$WORK/nostore" ] || fail "F5a: gikh to-english created $WORK/nostore"

# F5b: no libIndexStore.dylib (the toolchain cannot be found). The store directory exists.
mkdir -p "$WORK/emptystore" || fail "cannot create emptystore"
[ ! -e "$WORK/nodev" ] || fail "$WORK/nodev exists"
DEVELOPER_DIR="$WORK/nodev" /usr/bin/xcrun --find swift > /dev/null 2>&1 \
    && fail "F5b: xcrun --find swift still succeeds with DEVELOPER_DIR=$WORK/nodev; the check cannot hide the library"
export DEVELOPER_DIR="$WORK/nodev"
to_english nolib-run --index-store "$WORK/emptystore"
unset DEVELOPER_DIR
compare_runs nolib-run "libIndexStore" "F5b (no libIndexStore.dylib)"

# N4: a project dictionary that is only the skeleton.
mkdir -p "$WORK/q" || fail "cannot create q"
printf 'format: 1\nnames:\n' > "$WORK/q/$DICTNAME" || fail "cannot write q/$DICTNAME"
(cd "$WORK" && "$GIKH" to-english p/src/main.gikh -o q/back --project q --module Store --lexicon "$FIX/lexicon") \
    > "$WORK/n4e.out" 2> "$WORK/n4e.err" < /dev/null
status=$?
if [ "$status" -ne 0 ] || grep -q 'error:' "$WORK/n4e.err"; then
    grep 'error:' "$WORK/n4e.err" | head -n 3
    fail "N4: gikh to-english --project with an empty project dictionary exited $status (the file must load)"
fi
[ -s "$WORK/q/back/main.swift" ] || fail "N4: gikh to-english did not write q/back/main.swift"
(cd "$WORK" && "$GIKH" to-yiddish p/a/main.swift -o q/src --project q --module Store --lexicon "$FIX/lexicon") \
    > "$WORK/n4y.out" 2> "$WORK/n4y.err" < /dev/null
status=$?
if [ "$status" -ne 0 ]; then
    head -n 5 "$WORK/n4y.err"
    fail "N4: gikh to-yiddish --project with an empty project dictionary exited $status"
fi
cmp -s "$WORK/q/$DICTNAME" "$DICT" \
    || { diff "$DICT" "$WORK/q/$DICTNAME" | head -n 20; fail "N4: q/$DICTNAME is not the store's expected dictionary after to-yiddish"; }
echo "N4: the empty project dictionary loads; to-yiddish appended the store's entries to it"
echo "W06.9: all steps passed"
