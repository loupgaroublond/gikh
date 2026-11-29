#!/usr/bin/env bash
# name: A↔B never makes or reads a keyword through a spelling change, and gikh to-yiddish asks for no project dictionary entry for an operator or a name it left as written
# Tasks 0089, 0090; D-0051; review evidence/W06/review.md F1, F2, F4. Step 1 runs the W06_7_ and
# W06_8_ suites and checks their count. Steps 2–4 are the reviewer's three F1 reproductions with the
# real tool and the real compiled tables (the words of init, false and nil and their unpointed
# variants are read from the compiled tables, not written here): to-english of a Mode B file naming
# a function with init's variant; to-yiddish of the same Mode B file; to-yiddish of Mode A with a
# scratch --lexicon whose words create, wrong, nothing are spelled as the variants of init, false,
# nil. Step 5 is the two F2 reproductions (an Equatable `==`; a top-level `café`), with and without
# --project, plus a function beside them whose entry is still written.
set -u
fail() { echo "$1"; exit 1; }
ROOT="${GIKH_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
ROOT="$(cd "$ROOT" 2>/dev/null && pwd)" || fail "GIKH_ROOT is not a directory"
KW="$ROOT/Sources/GikhCore/Generated/CompiledKeywordTable.swift"
SP="$ROOT/Sources/GikhCore/Generated/CompiledSpellingTable.swift"
FIXLEX="$ROOT/Tests/Fixtures/W06/lexicon"
[ -f "$KW" ] || fail "Sources/GikhCore/Generated/CompiledKeywordTable.swift does not exist"
[ -f "$SP" ] || fail "Sources/GikhCore/Generated/CompiledSpellingTable.swift does not exist"
[ -d "$FIXLEX" ] || fail "Tests/Fixtures/W06/lexicon does not exist"
[ -d "$ROOT/Tests/Fixtures/W06/keyword-variants" ] || fail "Tests/Fixtures/W06/keyword-variants does not exist"
WORK=""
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
    [ -n "$WORK" ] && rm -rf "${WORK:?}"
    return 0
}
trap cleanup EXIT
WORK="$(mktemp -d)" || fail "cannot create a temporary directory"

# 1. The suites. 24 active test functions; 29 once the held results file is activated.
for f in W06_7_KeywordVariants.swift W06_8_Operators.swift; do
    [ -f "$ROOT/Tests/GikhCoreTests/$f" ] || fail "Tests/GikhCoreTests/$f does not exist"
done
expected=24
[ -f "$ROOT/Tests/GikhCoreTests/W06_7_KeywordVariantsResults.swift" ] && expected=29
output="$(swift test --package-path "$ROOT" --filter '\.W06_(7|8)_' -Xswiftc -warnings-as-errors 2>&1)"
status=$?
echo "$output" | grep -E '^(✘|✔) (Test|Suite)' | sed 's/ after [0-9.]* seconds.*//' | sort -u | tail -n 60
[ "$status" -eq 0 ] || fail "the W06_7_/W06_8_ tests failed or crashed (swift test exit $status)"
count="$(echo "$output" | sed -n 's/.*Test run with \([0-9][0-9]*\) tests\{0,1\} .*passed.*/\1/p' | tail -n 1)"
[ -n "$count" ] || fail "could not read the test count from swift test output"
[ "$count" -eq "$expected" ] || fail "$count W06_7_/W06_8_ tests ran, expected $expected"
echo "$count W06_7_/W06_8_ tests ran and passed"

# The real tool.
swift build --package-path "$ROOT" --product gikh -Xswiftc -warnings-as-errors > "$WORK/gbuild.log" 2>&1 \
    || { tail -n 25 "$WORK/gbuild.log"; fail "swift build --product gikh failed"; }
GBIN="$(swift build --package-path "$ROOT" --show-bin-path 2>/dev/null)" || fail "cannot find the build products directory"
G="$GBIN/gikh"
[ -x "$G" ] || fail "the gikh executable was not built at $G"

cat > "$WORK/tool.py" <<'PYTHON'
import os, re, sys
def fail(msg):
    print(msg); sys.exit(1)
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
        fail("an unrecognized escape in a compiled table: %s" % s)
    return r
def keyword_word(kw, english):
    m = re.search(r'KeywordRow\(english: "%s", yiddish: "((?:[^"\\]|\\.)*)"' % re.escape(english), read(kw))
    if not m:
        fail("the compiled keyword table has no row for %s" % english)
    return unescape(m.group(1))
def variant_of(sp, official):
    rows = re.findall(r'SpellingRow\(variant: "((?:[^"\\]|\\.)*)", official: "((?:[^"\\]|\\.)*)"\)', read(sp))
    for v, o in rows:
        if unescape(o) == official and unescape(v) != official:
            return unescape(v)
    fail("no row of the compiled spelling table is a variant of %r" % official)
def words(d):
    return dict(l.split("\t") for l in read(os.path.join(d, "words.tsv")).split("\n") if l)
def positions(text, word):
    out = []
    for n, line in enumerate(text.split("\n"), 1):
        i = line.find(word)
        while i >= 0:
            out.append((n, len(line[:i]) + 1))
            i = line.find(word, i + 1)
    return out
def variant_message(v, o, k):
    return '"%s" is a spelling variant of the keyword "%s" (%s); write it as "%s" if the keyword is meant, or in backticks if it is a name' % (v, o, k, o)
def lines(p):
    return [l for l in read(p).split("\n") if l]

cmd, d = sys.argv[1], sys.argv[2]
if cmd == "gen":
    kw, sp = sys.argv[3:5]
    w = {}
    for k in ["func", "let", "init", "false", "nil"]:
        w[k] = keyword_word(kw, k)
    for k in ["init", "false", "nil"]:
        w[k + "-variant"] = variant_of(sp, w[k])
    write(os.path.join(d, "words.tsv"), "".join("%s\t%s\n" % kv for kv in w.items()))
    # Reproductions 1 and 2: a Mode B file naming a function with init's variant.
    write(os.path.join(d, "h", "h.gikh"), "%s %s() {}\n%s()\n" % (w["func"], w["init-variant"], w["init-variant"]))
    # Reproduction 3: a --lexicon whose words are the variants.
    lex = os.path.join(d, "lex")
    for f in ["canonical.yaml", "suggested.yaml", "candidates.yaml"]:
        write(os.path.join(lex, f), read(os.path.join(sys.argv[5], f)))
    sug = read(os.path.join(lex, "suggested.yaml"))
    for yi, en in [(w["init-variant"], "create"), (w["false-variant"], "wrong"), (w["nil-variant"], "nothing")]:
        sug += "  - {yiddish: %s, english: %s, note: placeholder}\n" % (yi, en)
    write(os.path.join(lex, "suggested.yaml"), sug)
    write(os.path.join(d, "a", "main.swift"), "func create() -> Int {\n    1\n}\n\nlet wrong = create()\nlet nothing = wrong\n")
elif cmd == "expect-to-english":
    out, err = sys.argv[3:5]
    w = words(d)
    v = w["init-variant"]
    want_text = "func %s() {}\n%s()\n" % (v, v)
    got = read(out)
    if got != want_text:
        fail("to-english wrote %r, expected %r (the name the build compiles, not the keyword)" % (got, want_text))
    src = read(os.path.join(d, "h", "h.gikh"))
    want = ["h.gikh:%d:%d: warning: %s" % (l, c, variant_message(v, w["init"], "init")) for l, c in positions(src, v)]
    if len(want) != 2:
        fail("internal: the file holds the variant %d times" % len(want))
    got_lines = lines(err)
    missing = [x for x in want if x not in got_lines]
    if missing:
        fail("to-english did not warn %s; standard error was %s" % (missing, got_lines[:6]))
elif cmd == "expect-same-warnings":
    a, b = sys.argv[3:5]
    wa = [l for l in lines(a) if ": warning: " in l]
    wb = [l for l in lines(b) if ": warning: " in l]
    if not wb:
        fail("gikh fmt printed no keyword-variant warning (internal)")
    if wa != wb:
        fail("to-yiddish warned %s, gikh fmt warned %s" % (wa[:4], wb[:4]))
elif cmd == "no-keyword-words":
    p = sys.argv[3]
    w = words(d)
    text = read(p)
    for k in ["init", "false", "nil"]:
        if w[k] in text:
            fail("%s holds the word of the keyword %s (%r): a name was turned into the keyword" % (p, k, w[k]))
    for n in ["create", "wrong", "nothing"]:
        if n not in text:
            fail("%s does not hold the English name %s" % (p, n))
elif cmd == "expect-collisions":
    err = sys.argv[3]
    w = words(d)
    def c(l, col, name, k):
        return 'a/main.swift:%d:%d: warning: "%s" would be written "%s", the word of the keyword "%s"; the name stays English' % (l, col, name, w[k], k)
    want = [c(1, 6, "create", "init"), c(5, 5, "wrong", "false"), c(5, 13, "create", "init"),
            c(6, 5, "nothing", "nil"), c(6, 15, "wrong", "false")]
    got = [l for l in lines(err) if "would be written" in l]
    if got != want:
        fail("to-yiddish printed the collision warnings %s, expected exactly %s" % (got, want))
elif cmd == "same":
    a, b = sys.argv[2:4]
    if open(a, "rb").read() != open(b, "rb").read():
        sys.exit(1)
PYTHON
T="python3 -I $WORK/tool.py"
$T gen "$WORK" "$KW" "$SP" "$FIXLEX" || exit 1

# 2. Reproduction 1: to-english of a Mode B function named with init's variant.
(cd "$WORK/h" && "$G" to-english h.gikh > "$WORK/te.out" 2> "$WORK/te.err" < /dev/null)
status=$?
[ "$status" -eq 0 ] || { head -n 5 "$WORK/te.err"; fail "gikh to-english h.gikh exited $status, expected 0"; }
$T expect-to-english "$WORK" "$WORK/te.out" "$WORK/te.err" || exit 1
echo "to-english: the variant stays the name the build compiles, with the keyword-variant warning"

# 3. Reproduction 2: to-yiddish of the same Mode B file writes what gikh fmt writes and warns the same.
mkdir -p "$WORK/h/fmt" && cp "$WORK/h/h.gikh" "$WORK/h/fmt/h.gikh"
(cd "$WORK/h" && "$G" to-yiddish h.gikh -o ty > "$WORK/ty.out" 2> "$WORK/ty.err" < /dev/null)
status=$?
[ "$status" -eq 0 ] || { head -n 5 "$WORK/ty.err"; fail "gikh to-yiddish h.gikh exited $status, expected 0"; }
(cd "$WORK/h/fmt" && "$G" fmt h.gikh > "$WORK/fmt.out" 2> "$WORK/fmt.err" < /dev/null) \
    || { head -n 5 "$WORK/fmt.err"; fail "gikh fmt h.gikh failed"; }
$T same "$WORK/h/ty/h.gikh" "$WORK/h/fmt/h.gikh" \
    || fail "to-yiddish of the Mode B file differs from gikh fmt of it (the variant was rewritten into the keyword)"
$T expect-same-warnings "$WORK" "$WORK/ty.err" "$WORK/fmt.err" || exit 1
echo "to-yiddish of Mode B: the same text and the same keyword-variant warnings as gikh fmt"

# 4. Reproduction 3: A→B with a --lexicon whose words are variants of keywords' words.
(cd "$WORK" && "$G" to-yiddish a/main.swift -o b --lexicon lex > "$WORK/ab.out" 2> "$WORK/ab.err" < /dev/null)
status=$?
[ "$status" -eq 0 ] || { head -n 8 "$WORK/ab.err"; fail "gikh to-yiddish a/main.swift exited $status, expected 0"; }
$T no-keyword-words "$WORK" "$WORK/b/main.gikh" || exit 1
$T expect-collisions "$WORK" "$WORK/ab.err" || exit 1
"$G" verify "$WORK/b" > "$WORK/v.out" 2>&1 < /dev/null || { head -n 6 "$WORK/v.out"; fail "gikh verify of the A→B output failed"; }
(cd "$WORK" && "$G" to-english b -o c --lexicon lex > /dev/null 2> "$WORK/ba.err" < /dev/null) \
    || { head -n 5 "$WORK/ba.err"; fail "gikh to-english of the A→B output failed"; }
$T same "$WORK/c/main.swift" "$WORK/a/main.swift" || fail "A→B→A of a/main.swift is not byte-exact"
(cd "$WORK" && "$G" to-hybrid b -o hy > /dev/null 2> "$WORK/hy.err" < /dev/null) \
    || { head -n 5 "$WORK/hy.err"; fail "gikh to-hybrid of the A→B output failed"; }
xcrun swiftc -parse "$WORK/hy/main.swift" > "$WORK/parse.log" 2>&1 \
    || { head -n 5 "$WORK/parse.log"; fail "the Mode C of the A→B output does not parse (a name became a keyword)"; }
echo "to-yiddish with variant-spelled words: names stay English with keywordCollision, verify passes, the round trip is exact, Mode C parses"

# 5. F2: operators and a name left as written ask for no entry; a function that needs one gets it.
mkdir -p "$WORK/op/a" "$WORK/op/proj"
cat > "$WORK/op/a/point.swift" <<'SWIFT'
struct Point: Equatable {
    var x: Int

    static func == (left: Point, right: Point) -> Bool {
        left.x == right.x
    }

    static func + (left: Point, right: Point) -> Point {
        Point(x: left.x + right.x)
    }
}
SWIFT
printf 'let caf\xc3\xa9 = 1\n' > "$WORK/op/a/cafe.swift"
cat > "$WORK/op/a/load.swift" <<'SWIFT'
func load(from start: Int) -> Int {
    start
}
SWIFT
for f in point cafe; do
    (cd "$WORK/op" && "$G" to-yiddish "a/$f.swift" > /dev/null 2> "$WORK/op/$f.err" < /dev/null)
    status=$?
    grep -q 'needs a project dictionary entry' "$WORK/op/$f.err" && { grep -m2 'needs a project' "$WORK/op/$f.err"; fail "to-yiddish a/$f.swift asks for a project dictionary entry"; }
    [ "$status" -eq 0 ] || { tail -n 3 "$WORK/op/$f.err"; fail "to-yiddish a/$f.swift (no --project) exited $status, expected 0"; }
done
(cd "$WORK/op" && "$G" to-yiddish a -o b --project proj --module Main --lexicon "$FIXLEX" > /dev/null 2> "$WORK/op/p.err" < /dev/null)
status=$?
[ "$status" -eq 0 ] || { grep -m3 'error' "$WORK/op/p.err"; fail "to-yiddish a --project exited $status, expected 0"; }
LEXFILE="$WORK/op/proj/$(printf '\xd7\x9c\xd7\xa2\xd7\xa7\xd7\xa1\xd7\x99\xd7\xa7\xd7\x90\xd7\x9f').yaml"
[ -f "$LEXFILE" ] || fail "to-yiddish --project wrote no project dictionary for load(from:)"
printf 'format: 1\nnames:\n  - namespace: Main\n    english: "load(from:)"\n    yiddish: "\xd7\x9c\xd7\x90\xd7\x93\xd7\x9f(\xd7\xa4\xd7\x95\xd7\x9f:)"\n    note: "Added by gikh to-yiddish: its Yiddish has more than one English reading."\n' > "$WORK/op/expected.yaml"
$T same "$LEXFILE" "$WORK/op/expected.yaml" || { cat "$LEXFILE"; fail "the project dictionary is not exactly the load(from:) entry"; }
(cd "$WORK/op" && "$G" to-english b -o c --project proj --module Main --lexicon "$FIXLEX" > /dev/null 2> "$WORK/op/back.err" < /dev/null) \
    || { head -n 5 "$WORK/op/back.err"; fail "to-english of the operators output failed"; }
for f in point cafe load; do
    $T same "$WORK/op/c/$f.swift" "$WORK/op/a/$f.swift" || fail "A→B→A of $f.swift is not byte-exact"
done
# A second run appends nothing.
(cd "$WORK/op" && "$G" to-yiddish a -o b2 --project proj --module Main --lexicon "$FIXLEX" > /dev/null 2>&1 < /dev/null) \
    || fail "the second to-yiddish --project run failed"
$T same "$LEXFILE" "$WORK/op/expected.yaml" || fail "the second run changed the project dictionary"
echo "operators and café: no entry asked, exit 0; load(from:) gets its entry; the round trip is exact"
echo "A↔B never turns a name into a keyword through a spelling change, and asks no entry for operators or names left as written"
