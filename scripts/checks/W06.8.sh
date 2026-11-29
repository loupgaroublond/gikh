#!/usr/bin/env bash
# name: a --lexicon whose words the compiled spelling table makes one word is refused before any output, and a compound holding a keyword's variant is written in official spelling, passes verify and round-trips
# Tasks 0101, 0102; D-0053, D-0054; review evidence/W06/review-2.md R1, R2. Step 1 runs the W06_9_ and
# W06_10_ suites and checks their count. Steps 2–3 use the real tool and the real compiled tables:
# the reviewer's R2 reproduction (the locked keyword-variants fixture lexicon as --lexicon, whose
# create = שאפן the table respells onto init's שאַפֿן) must make to-yiddish and to-english exit 1,
# name both entries of every merge (computed here from the lexicon files and the compiled spelling
# table, not taken from the tool) and write nothing; the D-0053 compound fixture (isOpen with
# open = אפן, a variant of the keyword open's word) must be written in official spelling, pass
# gikh verify and come back byte for byte, with its dictionary-3 entry through --project.
set -u
fail() { echo "$1"; exit 1; }
ROOT="${GIKH_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
ROOT="$(cd "$ROOT" 2>/dev/null && pwd)" || fail "GIKH_ROOT is not a directory"
SP="$ROOT/Sources/GikhCore/Generated/CompiledSpellingTable.swift"
KVLEX="$ROOT/Tests/Fixtures/W06/keyword-variants/lexicon"
CPFIX="$ROOT/Tests/Fixtures/W06/compounds"
[ -f "$SP" ] || fail "Sources/GikhCore/Generated/CompiledSpellingTable.swift does not exist"
[ -d "$KVLEX" ] || fail "Tests/Fixtures/W06/keyword-variants/lexicon does not exist"
[ -d "$CPFIX" ] || fail "Tests/Fixtures/W06/compounds does not exist"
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
WORK="$(cd "$WORK" && pwd -P)"

# 1. The suites: 12 active test functions; 17 once the held check file is activated.
for f in W06_9_Compounds.swift W06_10_LexiconMerges.swift; do
    [ -f "$ROOT/Tests/GikhCoreTests/$f" ] || fail "Tests/GikhCoreTests/$f does not exist"
done
expected=12
[ -f "$ROOT/Tests/GikhCoreTests/W06_10_LexiconMergesCheck.swift" ] && expected=17
output="$(swift test --package-path "$ROOT" --filter '\.W06_(9|10)_' -Xswiftc -warnings-as-errors 2>&1)"
status=$?
echo "$output" | grep -E '^(✘|✔) (Test|Suite)' | sed 's/ after [0-9.]* seconds.*//' | sort -u | tail -n 40
[ "$status" -eq 0 ] || fail "the W06_9_/W06_10_ tests failed or crashed (swift test exit $status)"
count="$(echo "$output" | sed -n 's/.*Test run with \([0-9][0-9]*\) tests\{0,1\} .*passed.*/\1/p' | tail -n 1)"
[ -n "$count" ] || fail "could not read the test count from swift test output"
[ "$count" -eq "$expected" ] || fail "$count W06_9_/W06_10_ tests ran, expected $expected"
echo "$count W06_9_/W06_10_ tests ran and passed"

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
def unescape(s):
    r = re.sub(r"\\u\{([0-9A-Fa-f]+)\}", lambda m: chr(int(m.group(1), 16)), s)
    if "\\" in r:
        fail("an unrecognized escape in a compiled table: %s" % s)
    return r
def table(sp):
    rows = re.findall(r'SpellingRow\(variant: "((?:[^"\\]|\\.)*)", official: "((?:[^"\\]|\\.)*)"\)', read(sp))
    if not rows:
        fail("the compiled spelling table has no rows")
    return {unescape(v): unescape(o) for v, o in rows}
ENTRY = re.compile(r'^\s*- \{yiddish: "?([^,"]+)"?, english: "?([^,"}]+)"?(?:, sense: ([^,}]+))?')
def entries(lex):
    # (tier, line, yiddish, english, sense) in Lexicon.entries order: canonical, then suggested.
    out = []
    for tier in ["canonical", "suggested"]:
        for n, line in enumerate(read(os.path.join(lex, tier + ".yaml")).split("\n"), 1):
            m = ENTRY.match(line)
            if m:
                out.append((tier, n, m.group(1), m.group(2), m.group(3)))
    return out

cmd = sys.argv[1]
if cmd == "expect-refusal":
    sp, lex, err, label = sys.argv[2:6]
    t = table(sp)
    es = entries(lex)
    off = lambda w: t.get(w, w)
    want = []
    for j, e2 in enumerate(es):
        for e1 in es[:j]:
            if off(e1[2]) == off(e2[2]) and e1[2] != e2[2]:
                want.append((off(e2[2]), e1, e2))
                break
    if not any(e1[3] == "init" and e2[3] == "create" for _, e1, e2 in want):
        fail("internal: the compiled table no longer respells create's word onto init's word in %s" % lex)
    def desc(e):
        return "%s.yaml:%d [%s] %s = %s%s" % (e[0], e[1], e[0], e[2], e[3], (" (sense: %s)" % e[4]) if e[4] else "")
    got = [l for l in read(err).split("\n") if "after respelling" in l]
    if len(got) != len(want):
        fail("%s printed %d merge lines, expected %d naming both entries: %s; got %s" % (
            label, len(got), len(want), ["%s + %s" % (a[3], b[3]) for _, a, b in want], got[:4]))
    for line, (o, e1, e2) in zip(got, want):
        tail = "two entries are both written '%s' after respelling: " % o
        if tail not in line or desc(e2) + "; earlier: " not in line or not line.endswith(desc(e1)):
            fail("%s: the merge line %r does not name %s and %s" % (label, line, desc(e2), desc(e1)))
        prefix = line.split(": error: ")[0]
        if not prefix.endswith("%s.yaml:%d" % (e2[0], e2[1])):
            fail("%s: the merge line is not at the later entry %s.yaml:%d: %r" % (label, e2[0], e2[1], line))
elif cmd == "expect-official":
    sp, gikh = sys.argv[2:4]
    t = table(sp)
    open_v = chr(0x05D0) + chr(0x05E4) + chr(0x05DF)
    if open_v not in t:
        fail("internal: the compiled spelling table has no row for the unpointed word of open")
    text = read(gikh)
    is_ = chr(0x05D0) + chr(0x05D9) + chr(0x05D6)
    if (is_ + chr(0x05BE) + t[open_v]) not in text:
        fail("%s does not hold isOpen written in official spelling" % gikh)
    if (chr(0x05BE) + open_v) in text or (open_v + chr(0x05BE)) in text:
        fail("%s holds the unpointed variant inside a compound" % gikh)
elif cmd == "same":
    a, b = sys.argv[2:4]
    if open(a, "rb").read() != open(b, "rb").read():
        sys.exit(1)
PYTHON
T="python3 -I $WORK/tool.py"

# 2. R2: a --lexicon whose words merge after respelling is refused, with nothing written.
cp -R "$KVLEX" "$WORK/lex"
mkdir -p "$WORK/r2"
cat > "$WORK/r2/a.swift" <<'SWIFT'
func load() {
    let initCount = 1
    let createCount = 2
    print(initCount, createCount)
}
SWIFT
(cd "$WORK" && "$G" to-yiddish r2/a.swift -o r2/out --lexicon lex > "$WORK/ty.out" 2> "$WORK/ty.err" < /dev/null)
status=$?
[ "$status" -eq 1 ] || { head -n 6 "$WORK/ty.err"; fail "gikh to-yiddish with the merging --lexicon exited $status, expected 1"; }
[ ! -e "$WORK/r2/out/a.gikh" ] || fail "gikh to-yiddish wrote r2/out/a.gikh although it refused the lexicon"
$T expect-refusal "$SP" "$WORK/lex" "$WORK/ty.err" "to-yiddish" || exit 1
# to-english: a Mode B file (any) with the same --lexicon.
printf '%s\n' "$(printf '\xd7\x9c\xd7\x90\xd7\x96') x = 1" > "$WORK/r2/b.gikh"
(cd "$WORK" && "$G" to-english r2/b.gikh -o r2/back --lexicon lex > "$WORK/te.out" 2> "$WORK/te.err" < /dev/null)
status=$?
[ "$status" -eq 1 ] || { head -n 6 "$WORK/te.err"; fail "gikh to-english with the merging --lexicon exited $status, expected 1"; }
[ ! -e "$WORK/r2/back/b.swift" ] || fail "gikh to-english wrote r2/back/b.swift although it refused the lexicon"
$T expect-refusal "$SP" "$WORK/lex" "$WORK/te.err" "to-english" || exit 1
echo "the merging --lexicon is refused by to-yiddish and to-english (exit 1, every merge named, nothing written)"

# 3. D-0053: the compound fixture through the real tool.
mkdir -p "$WORK/cp/a" "$WORK/cp/proj"
cp -R "$CPFIX/lexicon" "$WORK/cp/lex"
cp "$CPFIX/mode-a/compounds.swift" "$WORK/cp/a/compounds.swift"
printf 'format: 1\nnames:\n  - namespace: Main.Door\n    english: ajar\n    yiddish: "\xd7\x94\xd7\x90\xd7\x9c\xd7\x91\xd6\xbe\xd7\x90\xd7\xa4\xd7\x9f"\n' \
    > "$WORK/cp/proj/$(printf '\xd7\x9c\xd7\xa2\xd7\xa7\xd7\xa1\xd7\x99\xd7\xa7\xd7\x90\xd7\x9f').yaml"
(cd "$WORK/cp" && "$G" to-yiddish a -o b --project proj --module Main --lexicon lex > /dev/null 2> "$WORK/cp/ty.err" < /dev/null)
status=$?
[ "$status" -eq 0 ] || { head -n 6 "$WORK/cp/ty.err"; fail "gikh to-yiddish of the compound fixture exited $status, expected 0"; }
! grep -q ': warning: ' "$WORK/cp/ty.err" || { grep -m3 ': warning: ' "$WORK/cp/ty.err"; fail "gikh to-yiddish of the compound fixture printed a warning"; }
$T expect-official "$SP" "$WORK/cp/b/compounds.gikh" || exit 1
"$G" verify "$WORK/cp/b" > "$WORK/cp/v.out" 2>&1 < /dev/null || { head -n 6 "$WORK/cp/v.out"; fail "gikh verify of the compound output failed"; }
(cd "$WORK/cp" && "$G" to-english b -o c --project proj --module Main --lexicon lex > /dev/null 2> "$WORK/cp/te.err" < /dev/null) \
    || { head -n 5 "$WORK/cp/te.err"; fail "gikh to-english of the compound output failed"; }
! grep -q ': warning: ' "$WORK/cp/te.err" || { grep -m3 ': warning: ' "$WORK/cp/te.err"; fail "gikh to-english of the compound output printed a warning"; }
$T same "$WORK/cp/c/compounds.swift" "$WORK/cp/a/compounds.swift" || fail "A→B→A of the compound fixture is not byte-exact"
echo "the compound fixture is written in official spelling, passes gikh verify and round-trips byte for byte"
echo "a merging --lexicon is refused before any output, and compounds with a keyword's variant are written officially and read back"
