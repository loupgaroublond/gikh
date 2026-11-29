#!/usr/bin/env bash
# name: B→C on the fixture corpus matches the locked golden Mode C files, and every golden type-checks
# Plan: docs/w04-test-plan.md §2.3. Step 1 runs the locked W04_1_ suite (goldens byte for byte);
# step 2 type-checks every decoded golden with swiftc against the prelude modules.
set -u
fail() { echo "$1"; exit 1; }
ROOT="${GIKH_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
FIX="$ROOT/Tests/Fixtures/W04"
CORPUS="$FIX/corpus"
PRELUDE="$FIX/prelude"
[ -d "$CORPUS" ] || fail "Tests/Fixtures/W04/corpus does not exist"
[ -d "$PRELUDE" ] || fail "Tests/Fixtures/W04/prelude does not exist"
WORK="$(mktemp -d)" || fail "cannot create a temporary directory"
trap 'rm -rf "$WORK"' EXIT

# Preconditions: the six corpus fixtures and the three prelude modules.
for x in basics names modules fallback crlf sourcemap; do
    [ -f "$CORPUS/$x.gikh" ] || fail "corpus fixture $x.gikh is missing"
    [ -f "$CORPUS/$x.expected" ] || fail "corpus fixture $x.expected is missing"
done
for m in _פרוב _פרוב_צוגאב פראסט; do
    [ -f "$PRELUDE/$m.swift" ] || fail "prelude module $m.swift is missing"
done

# 1. The locked suite.
output="$(swift test --filter '\.W04_1_' -Xswiftc -warnings-as-errors 2>&1)"
status=$?
echo "$output" | tail -n 60
[ "$status" -eq 0 ] || fail "the W04_1_ tests failed or crashed (swift test exit $status)"
count="$(echo "$output" | sed -n 's/.*Test run with \([0-9][0-9]*\) tests\{0,1\} .*passed.*/\1/p' | tail -n 1)"
[ -n "$count" ] || fail "could not read the test count from swift test output"
[ "$count" -gt 0 ] || fail "no W04_1_ test ran"
echo "$count W04_1_ tests ran and passed"

# 2. Prelude modules, in dependency order (the stem is the module name).
mkdir -p "$WORK/mod" "$WORK/src"
for m in _פרוב _פרוב_צוגאב פראסט; do
    xcrun swiftc -parse-as-library -emit-module -module-name "$m" \
        -emit-module-path "$WORK/mod/$m.swiftmodule" "$PRELUDE/$m.swift" > "$WORK/prelude.log" 2>&1 \
        || { tail -n 20 "$WORK/prelude.log"; fail "the prelude module $m does not build"; }
done

# 3. Decode every golden (escape notation of the W03 plan §0.1) and type-check it.
python3 -I - "$CORPUS" "$WORK/src" <<'PYTHON' || exit 1
import glob, os, re, sys
corpus, out = sys.argv[1:3]
OPEN, CLOSE = chr(0x27E8), chr(0x27E9)
names = {"RLM": 0x200F, "RLI": 0x2067, "LRI": 0x2066, "FSI": 0x2068, "PDI": 0x2069}
def repl(m):
    k = m.group(1)
    if k in names:
        return chr(names[k])
    if re.fullmatch(r"U\+[0-9A-F]{4,6}", k):
        return chr(int(k[2:], 16))
    return m.group(0)
files = sorted(glob.glob(os.path.join(corpus, "*.expected")))
if not files:
    print("no .expected file found in the corpus"); sys.exit(1)
for f in files:
    stem = os.path.basename(f)[:-len(".expected")]
    text = open(f, encoding="utf-8", newline="").read()
    text = re.sub(OPEN + r"([^" + CLOSE + r"]*)" + CLOSE, repl, text)
    if OPEN in text or CLOSE in text:
        print("%s.expected: an escape was left undecoded" % stem); sys.exit(1)
    with open(os.path.join(out, stem + ".swift"), "w", encoding="utf-8", newline="") as o:
        o.write(text)
print("decoded %d goldens" % len(files))
PYTHON
n=0
for f in "$WORK"/src/*.swift; do
    [ -f "$f" ] || fail "no decoded golden exists"
    x="$(basename "$f" .swift)"
    xcrun swiftc -typecheck -swift-version 6 -warnings-as-errors -I "$WORK/mod" "$f" > "$WORK/tc.log" 2>&1 \
        || { tail -n 25 "$WORK/tc.log"; fail "the golden $x.expected does not type-check"; }
    n=$((n + 1))
done
[ "$n" -ge 6 ] || fail "only $n goldens were type-checked, expected at least 6"
echo "$n goldens type-check against the prelude modules"
