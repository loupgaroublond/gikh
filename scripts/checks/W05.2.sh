#!/usr/bin/env bash
# name: bidi markers follow the design rule for every line kind; none inside a name, string text or comment
# Plan: docs/w05-test-plan.md §3. Step 1 runs the locked W05_2_ suite. Step 2 runs the real
# `gikh fmt -` on every fmt fixture except `spelling` and compares with the fixture's .expected,
# byte for byte. The real spelling table may rewrite a placeholder word, so every Hebrew letter
# U+05D0..U+05EA is replaced by U+05D0 in BOTH the input and the expected text before formatting
# (test data prepared identically on both sides; the formatted output is compared whole, and
# nothing is ever removed from it).
set -u
fail() { echo "$1"; exit 1; }
ROOT="${GIKH_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
FMT="$ROOT/Tests/Fixtures/W05/fmt"
TABLE="$ROOT/Sources/GikhCore/Generated/CompiledSpellingTable.swift"
[ -d "$FMT" ] || fail "Tests/Fixtures/W05/fmt does not exist"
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
output="$(swift test --package-path "$ROOT" --filter '\.W05_2_' -Xswiftc -warnings-as-errors 2>&1)"
status=$?
echo "$output" | tail -n 60
[ "$status" -eq 0 ] || fail "the W05_2_ tests failed or crashed (swift test exit $status)"
count="$(echo "$output" | sed -n 's/.*Test run with \([0-9][0-9]*\) tests\{0,1\} .*passed.*/\1/p' | tail -n 1)"
[ -n "$count" ] || fail "could not read the test count from swift test output"
[ "$count" -gt 0 ] || fail "no W05_2_ test ran"
echo "$count W05_2_ tests ran and passed"

# 2. Precondition: no recorded variant is made only of U+05D0, or the replacement could trigger it.
[ -f "$TABLE" ] || fail "Sources/GikhCore/Generated/CompiledSpellingTable.swift does not exist"
cat > "$WORK/prep.py" <<'PYTHON'
import glob, os, re, sys
OPEN, CLOSE = chr(0x27E8), chr(0x27E9)
NAMES = {"RLM": 0x200F, "RLI": 0x2067, "LRI": 0x2066, "FSI": 0x2068, "PDI": 0x2069}
ALEF = chr(0x5D0)
def fail(msg):
    print(msg); sys.exit(1)
def decode(text, what):
    out, i = [], 0
    while i < len(text):
        c = text[i]
        if c == CLOSE:
            fail("%s: unmatched closing bracket" % what)
        if c != OPEN:
            out.append(c); i += 1; continue
        j = text.find(CLOSE, i + 1)
        k = text.find(OPEN, i + 1)
        if j < 0 or (0 <= k < j):
            fail("%s: unterminated or nested opening bracket" % what)
        name = text[i + 1:j]
        if name in NAMES:
            out.append(chr(NAMES[name]))
        elif re.fullmatch(r"U\+[0-9A-F]{4,6}", name) and int(name[2:], 16) <= 0x10FFFF \
                and not 0xD800 <= int(name[2:], 16) <= 0xDFFF:
            out.append(chr(int(name[2:], 16)))
        else:
            fail("%s: unknown or invalid escape %s" % (what, name))
        i = j + 1
    res = "".join(out)
    if OPEN in res or CLOSE in res:
        fail("%s: a bracket is left in the decoded text" % what)
    return res
def prep(text):
    return "".join(ALEF if 0x5D0 <= ord(c) <= 0x5EA else c for c in text)
def read(p):
    with open(p, encoding="utf-8", newline="") as f:
        return f.read()
cmd = sys.argv[1]
if cmd == "table":
    text = read(sys.argv[2])
    rows = re.findall(r'SpellingRow\(variant: "((?:[^"\\]|\\.)*)", official: "((?:[^"\\]|\\.)*)"\)', text)
    for v, _o in rows:
        rest = re.sub(r"\\u\{([0-9A-Fa-f]+)\}", lambda m: chr(int(m.group(1), 16)), v)
        if "\\" in rest:
            fail("an unrecognized escape in a variant of the compiled spelling table: %s" % v)
        if rest and all(c == ALEF for c in rest):
            fail("the compiled spelling table has a variant made only of U+05D0 (%d scalars); the letter replacement of this check would trigger it" % len(rest))
    print("compiled spelling table: %d rows, none made only of U+05D0" % len(rows))
elif cmd == "prepare":
    fmt, out = sys.argv[2:4]
    names = sorted(os.path.basename(p)[:-len(".gikh")] for p in glob.glob(os.path.join(fmt, "*.gikh")))
    names = [n for n in names if n != "spelling"]
    if len(names) < 19:
        fail("only %d fmt fixtures besides spelling were found, expected at least 19" % len(names))
    for n in names:
        exp = os.path.join(fmt, n + ".expected")
        if not os.path.isfile(exp):
            fail("fixture %s.expected is missing" % n)
        for src, dst in ((os.path.join(fmt, n + ".gikh"), n + ".in"), (exp, n + ".exp")):
            with open(os.path.join(out, dst), "wb") as f:
                f.write(prep(decode(read(src), os.path.basename(src))).encode("utf-8"))
    with open(os.path.join(out, "names.txt"), "w", encoding="utf-8") as f:
        f.write("\n".join(names) + "\n")
    print("prepared %d fixtures" % len(names))
PYTHON
python3 -I "$WORK/prep.py" table "$TABLE" || exit 1

# 3. The real tool.
swift build --package-path "$ROOT" --product gikh -Xswiftc -warnings-as-errors > "$WORK/gbuild.log" 2>&1 \
    || { tail -n 25 "$WORK/gbuild.log"; fail "swift build --product gikh failed in the root package"; }
GBIN="$(swift build --package-path "$ROOT" --show-bin-path 2>/dev/null)" || fail "cannot find the build products directory"
[ -x "$GBIN/gikh" ] || fail "the gikh executable was not built at $GBIN/gikh"
mkdir -p "$WORK/p" || fail "cannot create a work directory"
python3 -I "$WORK/prep.py" prepare "$FMT" "$WORK/p" || exit 1
n=0
while IFS= read -r name; do
    [ -n "$name" ] || continue
    "$GBIN/gikh" fmt - < "$WORK/p/$name.in" > "$WORK/p/$name.out" 2> "$WORK/p/$name.err"
    status=$?
    if [ "$status" -ne 0 ]; then
        head -n 5 "$WORK/p/$name.err"
        fail "gikh fmt - on fixture $name exited $status: $(grep -v '^[[:space:]]*$' "$WORK/p/$name.err" | tail -n 1)"
    fi
    if ! cmp -s "$WORK/p/$name.out" "$WORK/p/$name.exp"; then
        first="$(cmp "$WORK/p/$name.out" "$WORK/p/$name.exp" 2>&1 | head -n 1)"
        fail "gikh fmt - on fixture $name differs from its .expected (raw bytes): $first"
    fi
    n=$((n + 1))
done < "$WORK/p/names.txt"
[ "$n" -ge 19 ] || fail "only $n fixtures were compared, expected at least 19"
echo "gikh fmt - reproduced the .expected bytes of $n fixtures (letters replaced by U+05D0 on both sides)"
