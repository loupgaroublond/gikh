#!/usr/bin/env bash
# name: gikh fmt is idempotent: running it twice gives the same bytes as running it once, on the whole corpus
# Plan: docs/w05-test-plan.md §2. Step 1 runs the locked W05_1_ suite. Step 2 decodes the corpus
# (fmt inputs and outputs, W04 corpus outputs, showcase, W04 corpus inputs, W03 fixtures) into a
# temporary directory, runs the real `gikh fmt <dir>` twice and compares SHA-256 snapshots of every
# file: nothing is removed or normalized, the comparison is of raw bytes.
set -u
fail() { echo "$1"; exit 1; }
ROOT="${GIKH_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
FIX="$ROOT/Tests/Fixtures"
for d in W05/fmt W05/w04-corpus W05/showcase W04/corpus W03/corpus W03/slashes W03/strings; do
    [ -d "$FIX/$d" ] || fail "Tests/Fixtures/$d does not exist"
done
WORK="$(mktemp -d)" || fail "cannot create a temporary directory"
# Build output must not outlive the check under a lock root (Tests/, scripts/, Spikes/): remove
# only .build and .swiftpm directories that this run created.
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
output="$(swift test --package-path "$ROOT" --filter '\.W05_1_' -Xswiftc -warnings-as-errors 2>&1)"
status=$?
echo "$output" | tail -n 60
[ "$status" -eq 0 ] || fail "the W05_1_ tests failed or crashed (swift test exit $status)"
count="$(echo "$output" | sed -n 's/.*Test run with \([0-9][0-9]*\) tests\{0,1\} .*passed.*/\1/p' | tail -n 1)"
[ -n "$count" ] || fail "could not read the test count from swift test output"
[ "$count" -gt 0 ] || fail "no W05_1_ test ran"
echo "$count W05_1_ tests ran and passed"

# 2. The real tool.
swift build --package-path "$ROOT" --product gikh -Xswiftc -warnings-as-errors > "$WORK/gbuild.log" 2>&1 \
    || { tail -n 25 "$WORK/gbuild.log"; fail "swift build --product gikh failed in the root package"; }
GBIN="$(swift build --package-path "$ROOT" --show-bin-path 2>/dev/null)" || fail "cannot find the build products directory"
[ -x "$GBIN/gikh" ] || fail "the gikh executable was not built at $GBIN/gikh"

# Decoder (escape notation of docs/w05-test-plan.md §0.1) and snapshot tool.
cat > "$WORK/tool.py" <<'PYTHON'
import glob, hashlib, json, os, re, sys
OPEN, CLOSE = chr(0x27E8), chr(0x27E9)
NAMES = {"RLM": 0x200F, "RLI": 0x2067, "LRI": 0x2066, "FSI": 0x2068, "PDI": 0x2069}
def fail(msg):
    print(msg); sys.exit(1)
def decode(text, what):
    out, i, n = [], 0, len(text)
    while i < n:
        c = text[i]
        if c == CLOSE:
            fail("%s: unmatched closing bracket at scalar %d" % (what, i))
        if c != OPEN:
            out.append(c); i += 1; continue
        j = text.find(CLOSE, i + 1)
        k = text.find(OPEN, i + 1)
        if j < 0 or (0 <= k < j):
            fail("%s: unterminated or nested opening bracket at scalar %d" % (what, i))
        name = text[i + 1:j]
        if name in NAMES:
            out.append(chr(NAMES[name]))
        elif re.fullmatch(r"U\+[0-9A-F]{4,6}", name):
            v = int(name[2:], 16)
            if v > 0x10FFFF or 0xD800 <= v <= 0xDFFF:
                fail("%s: %s is not a Unicode scalar" % (what, name))
            out.append(chr(v))
        else:
            fail("%s: unknown escape %s" % (what, name))
        i = j + 1
    res = "".join(out)
    if OPEN in res or CLOSE in res:
        fail("%s: a bracket is left in the decoded text" % what)
    return res
def read(path):
    with open(path, encoding="utf-8", newline="") as f:
        return f.read()
def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as f:
        f.write(text.encode("utf-8"))
def snapshot(root):
    rows = {}
    for dp, _d, files in os.walk(root):
        for f in files:
            p = os.path.join(dp, f)
            with open(p, "rb") as h:
                rows[os.path.relpath(p, root)] = hashlib.sha256(h.read()).hexdigest()
    return rows
cmd = sys.argv[1]
if cmd == "decode":
    fix, out = sys.argv[2:4]
    groups = [
        ("fmt-input", "W05/fmt", ".gikh"),
        ("fmt-output", "W05/fmt", ".expected"),
        ("w04-corpus-output", "W05/w04-corpus", ".expected"),
        ("showcase-input", "W05/showcase", ".gikh"),
        ("showcase-output", "W05/showcase", ".expected"),
        ("w04-corpus-input", "W04/corpus", ".gikh"),
        ("w03-corpus", "W03/corpus", ".gikh"),
        ("w03-slashes", "W03/slashes", ".gikh"),
        ("w03-strings", "W03/strings", ".gikh"),
    ]
    minimum = {"fmt-input": 20, "fmt-output": 20, "w04-corpus-output": 6, "showcase-input": 1,
               "showcase-output": 1, "w04-corpus-input": 6, "w03-corpus": 1, "w03-slashes": 1,
               "w03-strings": 1}
    total = 0
    for name, sub, ext in groups:
        files = sorted(glob.glob(os.path.join(fix, sub, "*" + ext)))
        if len(files) < minimum[name]:
            fail("the corpus group %s has %d files, expected at least %d" % (name, len(files), minimum[name]))
        for f in files:
            stem = os.path.basename(f)[:-len(ext)]
            write(os.path.join(out, name, stem + ".gikh"), decode(read(f), os.path.relpath(f, fix)))
        total += len(files)
        print("%s: %d files" % (name, len(files)))
    print("TOTAL %d" % total)
elif cmd == "snapshot":
    root, dest = sys.argv[2:4]
    rows = snapshot(root)
    if not rows:
        fail("the corpus directory is empty")
    with open(dest, "w", encoding="utf-8") as f:
        json.dump(rows, f, sort_keys=True)
elif cmd == "compare":
    before, once, twice = [json.load(open(p, encoding="utf-8")) for p in sys.argv[2:5]]
    if set(before) != set(once) or set(once) != set(twice):
        fail("the set of files changed while gikh fmt ran")
    bad = sorted(k for k in once if once[k] != twice[k])
    if bad:
        fail("gikh fmt is not idempotent: the second run changed %d of %d files, first %s" % (len(bad), len(once), bad[0]))
    inputs = sorted(k for k in before if k.startswith("fmt-input" + os.sep))
    if len(inputs) < 20:
        fail("only %d decoded fmt/*.gikh inputs were found, expected at least 20" % len(inputs))
    same = [k for k in inputs if before[k] == once[k]]
    if same:
        fail("the first gikh fmt run did not change %d of the %d marker-free fmt inputs, first %s" % (len(same), len(inputs), same[0]))
    print("%d files: the second run changed none; the first run changed all %d fmt inputs" % (len(once), len(inputs)))
else:
    fail("unknown command")
PYTHON
CORP="$WORK/corpus"
python3 -I "$WORK/tool.py" decode "$FIX" "$CORP" > "$WORK/decode.txt" 2>&1 \
    || { tail -n 5 "$WORK/decode.txt"; fail "$(grep -v '^[[:space:]]*$' "$WORK/decode.txt" | tail -n 1)"; }
cat "$WORK/decode.txt"
python3 -I "$WORK/tool.py" snapshot "$CORP" "$WORK/s0.json" || fail "cannot snapshot the decoded corpus"
"$GBIN/gikh" fmt "$CORP" > "$WORK/fmt1.out" 2> "$WORK/fmt1.err" < /dev/null
status=$?
if [ "$status" -ne 0 ]; then
    head -n 10 "$WORK/fmt1.err"
    fail "gikh fmt <corpus> (first run) exited $status: $(grep -v '^[[:space:]]*$' "$WORK/fmt1.err" | tail -n 1)"
fi
python3 -I "$WORK/tool.py" snapshot "$CORP" "$WORK/s1.json" || fail "cannot snapshot the corpus after the first run"
"$GBIN/gikh" fmt "$CORP" > "$WORK/fmt2.out" 2> "$WORK/fmt2.err" < /dev/null
status=$?
if [ "$status" -ne 0 ]; then
    head -n 10 "$WORK/fmt2.err"
    fail "gikh fmt <corpus> (second run) exited $status: $(grep -v '^[[:space:]]*$' "$WORK/fmt2.err" | tail -n 1)"
fi
python3 -I "$WORK/tool.py" snapshot "$CORP" "$WORK/s2.json" || fail "cannot snapshot the corpus after the second run"
python3 -I "$WORK/tool.py" compare "$WORK/s0.json" "$WORK/s1.json" "$WORK/s2.json" || exit 1
