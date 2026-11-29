#!/usr/bin/env bash
# name: the detail of a declaration modifier (private(set), unowned(safe), nonisolated(unsafe)) is written in English in Mode C and restored by C to B; a program using it compiles, runs and verifies (D-0041, task 0075)
# Order: the real tool first (the compiler's error is the evidence of the defect), then the locked W04_9_ suite.
set -u
fail() { echo "$1"; exit 1; }
ROOT="${GIKH_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
WRAP="$ROOT/Tests/Fixtures/W04/builds/wrapper/Sources/״פרוב־יסוד/יסוד.swift"
TABLE="$ROOT/Sources/GikhCore/Generated/CompiledKeywordTable.swift"
[ -f "$WRAP" ] || fail "the wrapper module source builds/wrapper/Sources/״פרוב־יסוד/יסוד.swift does not exist"
[ -f "$TABLE" ] || fail "Sources/GikhCore/Generated/CompiledKeywordTable.swift does not exist"
[ -f "$ROOT/Tests/GikhCoreTests/W04_9_ModifierDetails.swift" ] || fail "Tests/GikhCoreTests/W04_9_ModifierDetails.swift does not exist"
WORK="$(mktemp -d)" || fail "cannot create a temporary directory"
trap 'rm -rf "${WORK:?}"' EXIT

swift build --package-path "$ROOT" --product gikh > "$WORK/gbuild.log" 2>&1 \
    || { tail -n 25 "$WORK/gbuild.log"; fail "swift build --product gikh failed in the root package"; }
GBIN="$(swift build --package-path "$ROOT" --show-bin-path 2>/dev/null)" || fail "cannot find the root build products directory"
[ -x "$GBIN/gikh" ] || fail "the gikh executable was not built at $GBIN/gikh"

mkdir -p "$WORK/lib" "$WORK/tmp" "$WORK/cwd" || fail "cannot create work directories"
xcrun swiftc -parse-as-library -emit-library -static -emit-module -module-name _פרוב_יסוד \
    -emit-module-path "$WORK/lib/_פרוב_יסוד.swiftmodule" "$WRAP" -o "$WORK/lib/lib_פרוב_יסוד.a" \
    > "$WORK/wrap.log" 2>&1 || { tail -n 20 "$WORK/wrap.log"; fail "the wrapper module _פרוב_יסוד does not build with swiftc"; }

# The Mode B program, written with the REAL keyword table's words (read from the generated table)
# and explicit code points for the characters that need them; `gikh fmt` then adds the bidi markers.
python3 -I - "$TABLE" "$WORK/prog.gikh" "$WORK/expected.txt" <<'PYEOF' || fail "cannot write the Mode B program from the keyword table"
import re, sys
table, out, expected = sys.argv[1:4]
src = open(table, encoding="utf-8").read()
def w(english):
    m = re.search(r'english: "%s", yiddish: "([^"]*)"' % re.escape(english), src)
    if not m:
        sys.exit("no keyword row for " + english)
    return re.sub(r"\\u\{([0-9A-F]+)\}", lambda x: chr(int(x.group(1), 16)), m.group(1))
GER = "\u05F4"      # gershayim, the type-name prefix
MAQ = "\u05BE"      # maqaf
def q(s):           # a string literal
    return '"' + s + '"'
a, b, d = "\u05D0", "\u05D1", "\u05D3"
strings = ["\u05E2\u05E8\u05E9\u05D8", "\u05E6\u05D5\u05F2\u05D9\u05D9\u05D8", "\u05D3\u05E8\u05D9\u05D8"]
typeA = GER + "\u05D0"
lines = [
    w("import") + " " + GER + "\u05E4\u05E8\u05D5\u05D1" + MAQ + "\u05D9\u05E1\u05D5\u05D3",
    "",
    w("struct") + " " + typeA + " {",
    "    " + w("private") + "(" + w("set") + ") " + w("var") + " " + a + " = " + q(strings[0]),
    "    " + w("fileprivate") + "(" + w("set") + ") " + w("var") + " " + b + " = " + q(strings[1]),
    "}",
    w("nonisolated") + "(" + w("unsafe") + ") " + w("var") + " " + d + " = " + q(strings[2]),
    "",
    w("let") + " " + "\u05D6" + " = " + typeA + "()",
    "\u05D3\u05E8\u05D5\u05E7\u05DF(\u05D6." + a + ")",
    "\u05D3\u05E8\u05D5\u05E7\u05DF(\u05D6." + b + ")",
    "\u05D3\u05E8\u05D5\u05E7\u05DF(" + d + ")",
]
open(out, "w", encoding="utf-8").write("\n".join(lines) + "\n")
open(expected, "w", encoding="utf-8").write("\n".join(strings) + "\n")
PYEOF
[ -s "$WORK/prog.gikh" ] || fail "the Mode B program was not written"
cp "$WORK/prog.gikh" "$WORK/unformatted.gikh"

"$GBIN/gikh" fmt "$WORK/prog.gikh" > "$WORK/fmt.log" 2>&1 || { cat "$WORK/fmt.log"; fail "gikh fmt failed on the Mode B program"; }
cmp -s "$WORK/prog.gikh" "$WORK/unformatted.gikh" && fail "gikh fmt did not change the program (it did not add bidi markers)"

(cd "$WORK/cwd" && TMPDIR="$WORK/tmp/" "$GBIN/gikh" compile "$WORK/prog.gikh" -o out/prog \
    -- -I "$WORK/lib" -L "$WORK/lib" -l_פרוב_יסוד) > "$WORK/compile.log" 2>&1 < /dev/null
status=$?
[ "$status" -eq 0 ] || { tail -n 15 "$WORK/compile.log"; fail "gikh compile of the private(set) program exited with status $status (the compiler's message is above)"; }
[ -x "$WORK/cwd/out/prog" ] || fail "gikh compile did not produce out/prog"
"$WORK/cwd/out/prog" > "$WORK/run.txt" 2> "$WORK/err.txt" < /dev/null || { cat "$WORK/err.txt"; fail "the compiled program exited with an error"; }
if ! cmp -s "$WORK/run.txt" "$WORK/expected.txt"; then
    diff "$WORK/expected.txt" "$WORK/run.txt" | head -n 20
    fail "the compiled program prints something other than the three expected lines"
fi
"$GBIN/gikh" verify "$WORK/prog.gikh" > "$WORK/verify.log" 2>&1 < /dev/null \
    || { cat "$WORK/verify.log"; fail "gikh verify reports a problem in the formatted program"; }
# The program really has Yiddish details: no ASCII 'set' or 'unsafe' stands in the Mode B file.
if LC_ALL=C grep -qE '\((set|safe|unsafe)\)' "$WORK/prog.gikh"; then fail "the Mode B program contains an English detail (the check would be vacuous)"; fi
echo "the program with private(set), fileprivate(set) and nonisolated(unsafe) compiled, printed its three lines and verified"

# The locked unit tests.
output="$(swift test --package-path "$ROOT" --filter '\.W04_9_' -Xswiftc -warnings-as-errors 2>&1)"
status=$?
echo "$output" | tail -n 40
[ "$status" -eq 0 ] || fail "the W04_9_ tests failed or crashed (swift test exit $status)"
count="$(echo "$output" | sed -n 's/.*Test run with \([0-9][0-9]*\) tests\{0,1\} .*passed.*/\1/p' | tail -n 1)"
[ -n "$count" ] || fail "could not read the test count from swift test output"
[ "$count" -ge 19 ] || fail "only $count W04_9_ tests ran, at least 19 are expected"
echo "$count W04_9_ tests ran and passed"
