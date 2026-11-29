#!/usr/bin/env bash
# name: gikh verify fails on an unformatted file, a misplaced marker, a non-official spelling and a presentation-form letter, naming each; it passes on fmt output
# Plan: docs/w05-test-plan.md §5. Step 1 runs the locked W05_4_ suite. Step 2 uses the real tool:
# verify on four decoded problem files and on one file built from the real spelling table, then
# fmt followed by verify on every decoded fmt fixture, then the usage errors.
set -u
fail() { echo "$1"; exit 1; }
ROOT="${GIKH_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
FIX="$ROOT/Tests/Fixtures/W05"
TABLE="$ROOT/Sources/GikhCore/Generated/CompiledSpellingTable.swift"
KWTABLE="$ROOT/Sources/GikhCore/Generated/CompiledKeywordTable.swift"
for f in verify/unformatted.gikh verify/misplaced.gikh verify/inside-token.gikh verify/presentation-form.gikh; do
    [ -f "$FIX/$f" ] || fail "Tests/Fixtures/W05/$f does not exist"
done
[ -d "$FIX/fmt" ] || fail "Tests/Fixtures/W05/fmt does not exist"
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
output="$(swift test --package-path "$ROOT" --filter '\.W05_4_' -Xswiftc -warnings-as-errors 2>&1)"
status=$?
echo "$output" | tail -n 60
[ "$status" -eq 0 ] || fail "the W05_4_ tests failed or crashed (swift test exit $status)"
count="$(echo "$output" | sed -n 's/.*Test run with \([0-9][0-9]*\) tests\{0,1\} .*passed.*/\1/p' | tail -n 1)"
[ -n "$count" ] || fail "could not read the test count from swift test output"
[ "$count" -gt 0 ] || fail "no W05_4_ test ran"
echo "$count W05_4_ tests ran and passed"

# 2. The real tool.
swift build --package-path "$ROOT" --product gikh -Xswiftc -warnings-as-errors > "$WORK/gbuild.log" 2>&1 \
    || { tail -n 25 "$WORK/gbuild.log"; fail "swift build --product gikh failed in the root package"; }
GBIN="$(swift build --package-path "$ROOT" --show-bin-path 2>/dev/null)" || fail "cannot find the build products directory"
[ -x "$GBIN/gikh" ] || fail "the gikh executable was not built at $GBIN/gikh"

cat > "$WORK/tool.py" <<'PYTHON'
import glob, os, re, sys
OPEN, CLOSE = chr(0x27E8), chr(0x27E9)
NAMES = {"RLM": 0x200F, "RLI": 0x2067, "LRI": 0x2066, "FSI": 0x2068, "PDI": 0x2069}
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
def read(p):
    with open(p, encoding="utf-8", newline="") as f:
        return f.read()
def write(p, text):
    os.makedirs(os.path.dirname(p), exist_ok=True)
    with open(p, "wb") as f:
        f.write(text.encode("utf-8"))
def unescape(s):
    r = re.sub(r"\\u\{([0-9A-Fa-f]+)\}", lambda m: chr(int(m.group(1), 16)), s)
    if "\\" in r:
        fail("an unrecognized escape in the compiled spelling table: %s" % s)
    return r
def mark(names):
    return "".join(chr(NAMES[n]) for n in names)
def ang(names):
    return "".join(OPEN + n + CLOSE for n in names)

cmd = sys.argv[1]
if cmd == "decode":
    fix, out = sys.argv[2:4]
    for n in ("unformatted", "misplaced", "inside-token", "presentation-form"):
        write(os.path.join(out, n + ".gikh"), decode(read(os.path.join(fix, "verify", n + ".gikh")), n + ".gikh"))
    files = sorted(glob.glob(os.path.join(fix, "fmt", "*.gikh")))
    if len(files) < 20:
        fail("only %d fmt fixtures were found, expected at least 20" % len(files))
    # fmt/ltr-runs.gikh writes #selector in Latin. #selector is a keyword of the REAL compiled keyword
    # table, and FV section 5.4 says a keyword typed in Latin does not survive B->C->B, so verify must
    # report it. That one fixture therefore cannot be verify-clean under the real tables; it is left
    # out of the "passes on fmt output" step and asserted separately (it must be reported).
    used = 0
    for f in files:
        base = os.path.basename(f)
        if base == "ltr-runs.gikh":
            write(os.path.join(out, "latin", base), decode(read(f), base))
            continue
        write(os.path.join(out, "fmtdir", base), decode(read(f), base))
        used += 1
    if not os.path.isfile(os.path.join(out, "latin", "ltr-runs.gikh")):
        fail("fmt/ltr-runs.gikh does not exist")
    print("%d" % used)
elif cmd == "variant":
    table, dest, kwtable = sys.argv[2:5]
    rows = re.findall(r'SpellingRow\(variant: "((?:[^"\\]|\\.)*)", official: "((?:[^"\\]|\\.)*)"\)', read(table))
    if not rows:
        fail("the compiled spelling table has no rows; the non-official spelling check has nothing to use")
    # A variant of a KEYWORD's word is reported with a different message (D-0045; check W05.9), so the
    # row used here is the first whose official spelling is the Yiddish word of no keyword row.
    kwrows = re.findall(r'KeywordRow\(english: "[^"]*", yiddish: "((?:[^"\\]|\\.)*)"', read(kwtable))
    if not kwrows:
        fail("the compiled keyword table has no rows (or cannot be read); cannot tell keyword variants from others")
    keywords = set(unescape(k) for k in kwrows)
    chosen = None
    for rv, ro in rows:
        v, o = unescape(rv), unescape(ro)
        if v and o and v != o and o not in keywords:
            chosen = (v, o)
            break
    if chosen is None:
        fail("no row of the compiled spelling table has an official spelling that is not a keyword's Yiddish word")
    v, o = chosen
    write(dest, chr(0x200F) + chr(0x2067) + chr(0x5DC) + chr(0x5D0) + chr(0x5D6) + " " + v + " = 1" + chr(0x2069) + "\n")
    with open(dest + ".var", "wb") as f:
        f.write((v + "\n" + o + "\n").encode("utf-8"))
elif cmd == "expect":
    # expect <name> <output-file> <gikh-path> : checks the stdout of `gikh verify <gikh-path>`
    name, outfile, path = sys.argv[2:5]
    want = {
        "unformatted": [(1, 1, "not formatted: the file has no bidi markers")],
        "misplaced": [
            (2, 1, "bidi markers here are %s; gikh fmt writes %s" % (ang(["RLI"]), ang(["RLM", "RLI"]))),
            (3, 19, "bidi markers here are %s; gikh fmt writes none" % ang(["PDI"])),
            (5, 17, "bidi markers here are %s; gikh fmt writes none" % ang(["LRI"])),
        ],
        "inside-token": [(3, 16, "bidi marker LRI inside a token")],
        "presentation-form": [
            (1, 7, "presentation-form letter U+FB2E in a name; the stored form is U+05D0 U+05B7"),
            (2, 7, "marks on a letter not in canonical order"),
        ],
    }[name]
    lines = read(outfile).split("\n")
    if lines and lines[-1] == "":
        lines.pop()
    if not lines:
        fail("%s: gikh verify printed nothing on standard output" % name)
    for line, col, msg in want:
        text = "%s:%d:%d: %s" % (path, line, col, msg)
        if text not in lines:
            near = [l for l in lines if l.startswith("%s:%d:" % (path, line))]
            fail("%s: the output lacks the line %r (lines for that line number: %s)" % (name, text, near or "none"))
    summary = lines[-1]
    problems = lines[:-1]
    m = re.fullmatch(r"([0-9]+) problems in 1 of 1 files", summary)
    if not m:
        fail("%s: the last line is %r, expected '<m> problems in 1 of 1 files'" % (name, summary))
    if int(m.group(1)) != len(problems):
        fail("%s: the summary says %s problems but %d problem lines were printed" % (name, m.group(1), len(problems)))
    if len(problems) < len(want):
        fail("%s: fewer problem lines than expected" % name)
    for l in problems:
        if not l.startswith(path + ":"):
            fail("%s: a problem line does not start with the file path: %r" % (name, l))
    print("%s: %d expected lines found, summary '%s'" % (name, len(want), summary))
elif cmd == "expect-latin":
    outfile, path = sys.argv[2:4]
    lines = read(outfile).split("\n")
    if lines and lines[-1] == "":
        lines.pop()
    if len(lines) != 2:
        fail("ltr-runs: expected exactly one problem line and the summary, got %d lines: %s" % (len(lines), lines[:4]))
    m = re.fullmatch(re.escape(path) + r':([0-9]+):([0-9]+): B' + chr(0x2192) + 'C' + chr(0x2192) + 'B changes "selector" to "([^"]+)"', lines[0])
    if not m:
        fail("ltr-runs: the problem line is not '<file>:L:C: B->C->B changes \"selector\" to \"<Yiddish>\"': %r" % lines[0])
    if int(m.group(1)) != 5:
        fail("ltr-runs: the problem is on line %s, expected 5 (the #selector line)" % m.group(1))
    to = m.group(3)
    if not any(0x5D0 <= ord(c) <= 0x5EA for c in to) or any(ord(c) < 0x80 and c.isalpha() for c in to):
        fail("ltr-runs: the replacement %r is not a Yiddish word" % to)
    if lines[1] != "1 problems in 1 of 1 files":
        fail("ltr-runs: the last line is %r, expected '1 problems in 1 of 1 files'" % lines[1])
    print("ltr-runs: %s" % lines[0].replace(path, "<file>"))
elif cmd == "expect-variant":
    name_file, outfile, path = sys.argv[2:5]
    v, o = [x for x in read(name_file).split("\n") if x][:2]
    text = '%s:1:7: non-official spelling "%s"; the official spelling is "%s"' % (path, v, o)
    lines = read(outfile).split("\n")
    if lines and lines[-1] == "":
        lines.pop()
    if text not in lines:
        fail("variant: the output lacks the line %r (output: %s)" % (text, lines[:4]))
    m = re.fullmatch(r"([0-9]+) problems in 1 of 1 files", lines[-1])
    if not m or int(m.group(1)) != len(lines) - 1:
        fail("variant: the last line is %r, expected '<m> problems in 1 of 1 files' with m the number of problem lines" % lines[-1])
    print("variant: found %r" % text)
PYTHON

n="$(python3 -I "$WORK/tool.py" decode "$FIX" "$WORK/v")" || { echo "$n"; fail "$(echo "$n" | grep -v '^[[:space:]]*$' | tail -n 1)"; }
nfmt="$n"

# Four problem files: exit 1 and the lines of the plan.
for name in unformatted misplaced inside-token presentation-form; do
    f="$WORK/v/$name.gikh"
    "$GBIN/gikh" verify "$f" > "$WORK/$name.out" 2> "$WORK/$name.err" < /dev/null
    status=$?
    if [ "$status" -ne 1 ]; then
        head -n 8 "$WORK/$name.out" "$WORK/$name.err"
        fail "gikh verify on $name.gikh exited $status, expected 1"
    fi
    python3 -I "$WORK/tool.py" expect "$name" "$WORK/$name.out" "$f" || exit 1
done

# A non-official spelling from the real lexicon's generated table.
[ -f "$TABLE" ] || fail "Sources/GikhCore/Generated/CompiledSpellingTable.swift does not exist"
[ -f "$KWTABLE" ] || fail "Sources/GikhCore/Generated/CompiledKeywordTable.swift does not exist"
python3 -I "$WORK/tool.py" variant "$TABLE" "$WORK/v/realvariant.gikh" "$KWTABLE" || exit 1
"$GBIN/gikh" verify "$WORK/v/realvariant.gikh" > "$WORK/rv.out" 2> "$WORK/rv.err" < /dev/null
status=$?
if [ "$status" -ne 1 ]; then
    head -n 8 "$WORK/rv.out" "$WORK/rv.err"
    fail "gikh verify on a file with a real non-official spelling exited $status, expected 1"
fi
python3 -I "$WORK/tool.py" expect-variant "$WORK/v/realvariant.gikh.var" "$WORK/rv.out" "$WORK/v/realvariant.gikh" || exit 1

# fmt output passes.
D="$WORK/v/fmtdir"
"$GBIN/gikh" fmt "$D" > "$WORK/fmt.out" 2> "$WORK/fmt.err" < /dev/null
status=$?
if [ "$status" -ne 0 ]; then
    head -n 8 "$WORK/fmt.err"
    fail "gikh fmt on the $nfmt decoded fmt fixtures exited $status: $(grep -v '^[[:space:]]*$' "$WORK/fmt.err" | tail -n 1)"
fi
"$GBIN/gikh" verify "$D" > "$WORK/pass.out" 2> "$WORK/pass.err" < /dev/null
status=$?
if [ "$status" -ne 0 ]; then
    head -n 12 "$WORK/pass.out" "$WORK/pass.err"
    fail "gikh verify on gikh fmt output exited $status, expected 0 ($(grep -v '^[[:space:]]*$' "$WORK/pass.out" | tail -n 1))"
fi
last="$(grep -v '^[[:space:]]*$' "$WORK/pass.out" | tail -n 1)"
[ "$nfmt" -ge 19 ] || fail "only $nfmt fmt fixtures were used for the pass step, expected at least 19"
[ "$last" = "verified $nfmt files: no problems" ] || fail "the last line of gikh verify on fmt output is '$last', expected 'verified $nfmt files: no problems'"
echo "$last"

# The excluded fixture: a Latin #selector (a keyword of the real table) is reported, and only that.
LD="$WORK/v/latin"
"$GBIN/gikh" fmt "$LD" > "$WORK/lfmt.out" 2> "$WORK/lfmt.err" < /dev/null
status=$?
[ "$status" -eq 0 ] || { head -n 5 "$WORK/lfmt.err"; fail "gikh fmt on fmt/ltr-runs exited $status"; }
"$GBIN/gikh" verify "$LD/ltr-runs.gikh" > "$WORK/lv.out" 2> "$WORK/lv.err" < /dev/null
status=$?
[ "$status" -eq 1 ] || { head -n 5 "$WORK/lv.out" "$WORK/lv.err"; fail "gikh verify on fmt output of ltr-runs exited $status, expected 1 (a Latin keyword of the real table, FV 5.4)"; }
python3 -I "$WORK/tool.py" expect-latin "$WORK/lv.out" "$LD/ltr-runs.gikh" || exit 1

# Usage errors exit 64.
"$GBIN/gikh" verify > /dev/null 2> "$WORK/u1.err" < /dev/null
status=$?
[ "$status" -eq 64 ] || fail "gikh verify with no argument exited $status, expected 64"
printf 'x\n' > "$WORK/x.txt"
"$GBIN/gikh" verify "$WORK/x.txt" > /dev/null 2> "$WORK/u2.err" < /dev/null
status=$?
[ "$status" -eq 64 ] || fail "gikh verify x.txt exited $status, expected 64"
echo "gikh verify named all four problems, a real non-official spelling, passed on fmt output and rejected both usage errors with 64"
