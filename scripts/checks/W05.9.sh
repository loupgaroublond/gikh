#!/usr/bin/env bash
# name: gikh fmt never turns a name into a keyword through a spelling variant, verify reports the word with both remedies, and a backticked word is left alone
# Task 0085, D-0045. Step 1 runs the locked W05_9_ suite. Step 2 uses the real tool and the real
# compiled tables: a program that names a function with an unpointed variant of the word of `init`
# compiles and runs before and after `gikh fmt`; fmt warns, verify exits 1 naming the word; with the
# name in backticks both are clean and the program still runs.
set -u
fail() { echo "$1"; exit 1; }
ROOT="${GIKH_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
KW="$ROOT/Sources/GikhCore/Generated/CompiledKeywordTable.swift"
SP="$ROOT/Sources/GikhCore/Generated/CompiledSpellingTable.swift"
[ -f "$KW" ] || fail "Sources/GikhCore/Generated/CompiledKeywordTable.swift does not exist"
[ -f "$SP" ] || fail "Sources/GikhCore/Generated/CompiledSpellingTable.swift does not exist"
[ -d "$ROOT/Tests/Fixtures/W05/keyword-variants" ] || fail "Tests/Fixtures/W05/keyword-variants does not exist"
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
output="$(swift test --package-path "$ROOT" --filter '\.W05_9_' -Xswiftc -warnings-as-errors 2>&1)"
status=$?
echo "$output" | tail -n 60
[ "$status" -eq 0 ] || fail "the W05_9_ tests failed or crashed (swift test exit $status)"
count="$(echo "$output" | sed -n 's/.*Test run with \([0-9][0-9]*\) tests\{0,1\} .*passed.*/\1/p' | tail -n 1)"
[ -n "$count" ] || fail "could not read the test count from swift test output"
[ "$count" -gt 0 ] || fail "no W05_9_ test ran"
echo "$count W05_9_ tests ran and passed"

# 2. The real tool.
swift build --package-path "$ROOT" --product gikh -Xswiftc -warnings-as-errors > "$WORK/gbuild.log" 2>&1 \
    || { tail -n 25 "$WORK/gbuild.log"; fail "swift build --product gikh failed in the root package"; }
GBIN="$(swift build --package-path "$ROOT" --show-bin-path 2>/dev/null)" || fail "cannot find the build products directory"
[ -x "$GBIN/gikh" ] || fail "the gikh executable was not built at $GBIN/gikh"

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
RLM, RLI, PDI = chr(0x200F), chr(0x2067), chr(0x2069)
PLACEHOLDER = chr(0x5D6) * 3

def keyword_word(table, english):
    m = re.search(r'KeywordRow\(english: "%s", yiddish: "((?:[^"\\]|\\.)*)"' % re.escape(english), read(table))
    if not m:
        fail("the compiled keyword table has no row for %s" % english)
    return unescape(m.group(1))

def message(v, o):
    return '"%s" is a spelling variant of the keyword "%s" (init); write it as "%s" if the keyword is meant, or in backticks if it is a name' % (v, o, o)

def positions(text, word):
    # (line, column) of every occurrence of word, by scanning scalars; independent of the tool
    out = []
    for n, line in enumerate(text.split("\n"), 1):
        i = line.find(word)
        while i >= 0:
            out.append((n, i + 1))
            i = line.find(word, i + 1)
    return out

cmd = sys.argv[1]
if cmd == "gen":
    kw, sp, out = sys.argv[2:5]
    func, ret, init = keyword_word(kw, "func"), keyword_word(kw, "return"), keyword_word(kw, "init")
    rows = re.findall(r'SpellingRow\(variant: "((?:[^"\\]|\\.)*)", official: "((?:[^"\\]|\\.)*)"\)', read(sp))
    if not rows:
        fail("the compiled spelling table has no rows")
    chosen = [(unescape(v), unescape(o)) for v, o in rows if unescape(o) == init]
    if not chosen:
        fail("no row of the compiled spelling table has the word of init as its official spelling")
    v, o = chosen[0]
    if v == o or not v:
        fail("the chosen row is not a variant")
    # Unformatted source with a placeholder name; the shell runs fmt on it for the markers.
    src = "%s %s() -> Int {\n    %s 7\n}\nprint(%s())\n" % (func, PLACEHOLDER, ret, PLACEHOLDER)
    write(os.path.join(out, "placeholder.gikh"), src)
    write(os.path.join(out, "word.txt"), v + "\n" + o + "\n")
elif cmd == "subst":
    d = sys.argv[2]
    v = read(os.path.join(d, "word.txt")).split("\n")[0]
    text = read(os.path.join(d, "placeholder.gikh"))
    if text.count(PLACEHOLDER) != 2:
        fail("the formatted placeholder program does not hold the placeholder twice (fmt changed the program)")
    write(os.path.join(d, "prog.gikh"), text.replace(PLACEHOLDER, v))
    write(os.path.join(d, "prog.orig"), text.replace(PLACEHOLDER, v))
elif cmd == "backtick":
    d = sys.argv[2]
    v = read(os.path.join(d, "word.txt")).split("\n")[0]
    text = read(os.path.join(d, "prog.orig"))
    write(os.path.join(d, "prog.gikh"), text.replace(v, "`" + v + "`"))
elif cmd == "expect-warnings":
    d, errfile, path = sys.argv[2:5]
    v, o = read(os.path.join(d, "word.txt")).split("\n")[:2]
    text = read(os.path.join(d, "prog.orig"))
    want = ["%s:%d:%d: warning: %s" % (path, l, c, message(v, o)) for l, c in positions(text, v)]
    if len(want) != 2:
        fail("internal: the program holds the variant %d times, expected 2" % len(want))
    got = [l for l in read(errfile).split("\n") if l]
    if got != want:
        fail("gikh fmt printed on standard error %s, expected exactly %s" % (got[:3] or "nothing", want))
elif cmd == "expect-verify":
    d, outfile, path = sys.argv[2:5]
    v, o = read(os.path.join(d, "word.txt")).split("\n")[:2]
    text = read(os.path.join(d, "prog.orig"))
    want = ["%s:%d:%d: %s" % (path, l, c, message(v, o)) for l, c in positions(text, v)] + ["2 problems in 1 of 1 files"]
    got = [l for l in read(outfile).split("\n") if l]
    if got != want:
        fail("gikh verify printed %s, expected exactly %s" % (got[:4] or "nothing", want))
elif cmd == "same":
    a, b = sys.argv[2:4]
    if open(a, "rb").read() != open(b, "rb").read():
        sys.exit(1)
PYTHON

P="$WORK/prog"
mkdir -p "$P"
python3 -I "$WORK/tool.py" gen "$KW" "$SP" "$P" || exit 1
"$GBIN/gikh" fmt "$P/placeholder.gikh" > "$WORK/pf.out" 2> "$WORK/pf.err" < /dev/null \
    || { head -n 5 "$WORK/pf.err"; fail "gikh fmt on the placeholder program failed"; }
python3 -I "$WORK/tool.py" subst "$P" || exit 1
SRC="$P/prog.gikh"

compile_and_run() { # $1 label, $2 output name
    "$GBIN/gikh" compile "$SRC" -o "$WORK/$2" > "$WORK/$2.log" 2>&1 < /dev/null
    local s=$?
    if [ "$s" -ne 0 ]; then
        echo "$(grep -m1 -E 'error' "$WORK/$2.log" | cut -c1-200)"
        fail "the program $1 does not compile (gikh compile exit $s)"
    fi
    "$WORK/$2" > "$WORK/$2.run" 2>&1 < /dev/null || fail "the program $1 compiled but failed to run"
    [ "$(cat "$WORK/$2.run")" = "7" ] || fail "the program $1 prints '$(head -c 80 "$WORK/$2.run")', expected 7"
}

# The program, in fmt form, with a function named by a variant of init's word: builds and runs.
compile_and_run "before gikh fmt" before
echo "before gikh fmt: compiles and prints 7"

# gikh fmt: the name must stay; the program must still build; a warning names each use.
"$GBIN/gikh" fmt "$SRC" > "$WORK/fmt.out" 2> "$WORK/fmt.err" < /dev/null
status=$?
[ "$status" -eq 0 ] || { head -n 5 "$WORK/fmt.err"; fail "gikh fmt on the program exited $status, expected 0"; }
compile_and_run "after gikh fmt" after
python3 -I "$WORK/tool.py" same "$SRC" "$P/prog.orig" || fail "gikh fmt changed the program: the name written as a variant of init's word was rewritten"
python3 -I "$WORK/tool.py" expect-warnings "$P" "$WORK/fmt.err" "$SRC" || exit 1
echo "after gikh fmt: the file is unchanged, fmt warned about both uses, the program prints 7"

# gikh verify: exit 1, both uses reported with the exact message and position.
"$GBIN/gikh" verify "$SRC" > "$WORK/v.out" 2> "$WORK/v.err" < /dev/null
status=$?
[ "$status" -eq 1 ] || { head -n 6 "$WORK/v.out"; fail "gikh verify on the program exited $status, expected 1"; }
python3 -I "$WORK/tool.py" expect-verify "$P" "$WORK/v.out" "$SRC" || exit 1
echo "gikh verify exited 1 and reported both uses"

# The remedy for a name: backticks.
python3 -I "$WORK/tool.py" backtick "$P" || exit 1
"$GBIN/gikh" fmt "$SRC" > "$WORK/fmt2.out" 2> "$WORK/fmt2.err" < /dev/null
status=$?
[ "$status" -eq 0 ] || { head -n 5 "$WORK/fmt2.err"; fail "gikh fmt on the backticked program exited $status, expected 0"; }
[ ! -s "$WORK/fmt2.err" ] || { head -n 3 "$WORK/fmt2.err"; fail "gikh fmt printed a warning for a backticked name"; }
"$GBIN/gikh" verify "$SRC" > "$WORK/v2.out" 2> "$WORK/v2.err" < /dev/null
status=$?
[ "$status" -eq 0 ] || { head -n 6 "$WORK/v2.out"; fail "gikh verify on the backticked program exited $status, expected 0"; }
compile_and_run "with the name in backticks" backticked
echo "gikh fmt and gikh verify accept the backticked name and the program prints 7"
echo "a variant of init's word stays a name through gikh fmt, is reported by fmt and verify, and is accepted in backticks"
