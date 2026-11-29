#!/usr/bin/env bash
# name: gikh fmt never changes ״ into " or the reverse; a mixed fixture comes out unchanged apart from markers
# Plan: docs/w05-test-plan.md §6. Step 1 runs the locked W05_5_ suite. Step 2 runs the real
# `gikh fmt -` on the decoded fmt/gershayim.gikh and checks, in python3 -I, that the sequence of
# U+05F4 and U+0022 scalars is identical in input and output (so the counts are too) and that
# the output is the input with only the five markers inserted. The insertion check runs on the
# decoded text with every Hebrew letter replaced by U+05D0, so that a variant the real lexicon
# may one day record for a placeholder word cannot make it fail; the sequence check runs on both
# the decoded and the prepared text. Nothing is removed from the output before comparing.
set -u
fail() { echo "$1"; exit 1; }
ROOT="${GIKH_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
SRC="$ROOT/Tests/Fixtures/W05/fmt/gershayim.gikh"
[ -f "$SRC" ] || fail "Tests/Fixtures/W05/fmt/gershayim.gikh does not exist"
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
output="$(swift test --package-path "$ROOT" --filter '\.W05_5_' -Xswiftc -warnings-as-errors 2>&1)"
status=$?
echo "$output" | tail -n 60
[ "$status" -eq 0 ] || fail "the W05_5_ tests failed or crashed (swift test exit $status)"
count="$(echo "$output" | sed -n 's/.*Test run with \([0-9][0-9]*\) tests\{0,1\} .*passed.*/\1/p' | tail -n 1)"
[ -n "$count" ] || fail "could not read the test count from swift test output"
[ "$count" -gt 0 ] || fail "no W05_5_ test ran"
echo "$count W05_5_ tests ran and passed"

# 2. The real tool.
swift build --package-path "$ROOT" --product gikh -Xswiftc -warnings-as-errors > "$WORK/gbuild.log" 2>&1 \
    || { tail -n 25 "$WORK/gbuild.log"; fail "swift build --product gikh failed in the root package"; }
GBIN="$(swift build --package-path "$ROOT" --show-bin-path 2>/dev/null)" || fail "cannot find the build products directory"
[ -x "$GBIN/gikh" ] || fail "the gikh executable was not built at $GBIN/gikh"

cat > "$WORK/g.py" <<'PYTHON'
import re, sys
OPEN, CLOSE = chr(0x27E8), chr(0x27E9)
NAMES = {"RLM": 0x200F, "RLI": 0x2067, "LRI": 0x2066, "FSI": 0x2068, "PDI": 0x2069}
MARKERS = set(chr(v) for v in NAMES.values())
GER, QUOTE, ALEF = chr(0x5F4), chr(0x22), chr(0x5D0)
def fail(msg):
    print(msg); sys.exit(1)
def decode(text):
    out, i = [], 0
    while i < len(text):
        c = text[i]
        if c == CLOSE:
            fail("gershayim.gikh: unmatched closing bracket")
        if c != OPEN:
            out.append(c); i += 1; continue
        j = text.find(CLOSE, i + 1)
        k = text.find(OPEN, i + 1)
        if j < 0 or (0 <= k < j):
            fail("gershayim.gikh: unterminated or nested opening bracket")
        name = text[i + 1:j]
        if name in NAMES:
            out.append(chr(NAMES[name]))
        elif re.fullmatch(r"U\+[0-9A-F]{4,6}", name) and int(name[2:], 16) <= 0x10FFFF \
                and not 0xD800 <= int(name[2:], 16) <= 0xDFFF:
            out.append(chr(int(name[2:], 16)))
        else:
            fail("gershayim.gikh: unknown or invalid escape %s" % name)
        i = j + 1
    res = "".join(out)
    if OPEN in res or CLOSE in res:
        fail("gershayim.gikh: a bracket is left in the decoded text")
    return res
def prep(t):
    return "".join(ALEF if 0x5D0 <= ord(c) <= 0x5EA else c for c in t)
def quotes(t):
    return [c for c in t if c in (GER, QUOTE)]
def insertion_only(x, y):
    """Every scalar of y that does not equal the next unmatched scalar of x is a marker; all of x is matched."""
    i = 0
    for pos, c in enumerate(y):
        if i < len(x) and c == x[i]:
            i += 1
        elif c in MARKERS:
            continue
        else:
            return "scalar U+%04X at output scalar %d is neither the next input scalar nor a marker" % (ord(c), pos)
    if i != len(x):
        return "input scalar %d (U+%04X) was not found in the output" % (i, ord(x[i]))
    return None
cmd = sys.argv[1]
with open(sys.argv[2], encoding="utf-8", newline="") as f:
    raw = f.read()
if cmd == "decode":
    x = decode(raw)
    with open(sys.argv[3], "wb") as o:
        o.write(x.encode("utf-8"))
    with open(sys.argv[4], "wb") as o:
        o.write(prep(x).encode("utf-8"))
    g, q = x.count(GER), x.count(QUOTE)
    if g == 0 or q == 0:
        fail("the decoded fixture must contain both U+05F4 and U+0022 (found %d and %d)" % (g, q))
    print("decoded gershayim.gikh: %d U+05F4, %d U+0022" % (g, q))
elif cmd == "check":
    with open(sys.argv[3], encoding="utf-8", newline="") as f:
        x = f.read()
    with open(sys.argv[4], encoding="utf-8", newline="") as f:
        y = f.read()
    label, insertion = sys.argv[5], sys.argv[6] == "insertion"
    if quotes(x) != quotes(y):
        fail("%s: the sequence of U+05F4 and U+0022 scalars changed (input %d + %d, output %d + %d)" % (
            label, x.count(GER), x.count(QUOTE), y.count(GER), y.count(QUOTE)))
    if y == x:
        fail("%s: the output equals the input: no markers were inserted" % label)
    if insertion:
        bad = insertion_only(x, y)
        if bad:
            fail("%s: the output is not the input plus markers: %s" % (label, bad))
    print("%s: %d U+05F4 and %d U+0022 in order, %s" % (label, y.count(GER), y.count(QUOTE),
          "output is the input plus markers only" if insertion else "sequence unchanged"))
PYTHON
python3 -I "$WORK/g.py" decode "$SRC" "$WORK/x.raw" "$WORK/x.prep" || exit 1
for v in raw prep; do
    "$GBIN/gikh" fmt - < "$WORK/x.$v" > "$WORK/y.$v" 2> "$WORK/err.$v"
    status=$?
    if [ "$status" -ne 0 ]; then
        head -n 5 "$WORK/err.$v"
        fail "gikh fmt - on the $v gershayim text exited $status: $(grep -v '^[[:space:]]*$' "$WORK/err.$v" | tail -n 1)"
    fi
done
python3 -I "$WORK/g.py" check "$WORK/x.raw" "$WORK/x.raw" "$WORK/y.raw" "decoded text" sequence || exit 1
python3 -I "$WORK/g.py" check "$WORK/x.prep" "$WORK/x.prep" "$WORK/y.prep" "prepared text" insertion || exit 1
