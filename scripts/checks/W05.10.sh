#!/usr/bin/env bash
# name: every real keyword row round-trips through the real tool, gikh fmt cannot make a keyword's text out of a spelling variant (including after a #), and the new W05_10_ suites pass
# Tasks 0086 and 0088, D-0049. Part (a): every row of the compiled keyword table is placed in a Mode B
# context and goes fmt, verify, transpile-for-build, to-yiddish; the bytes must come back and the Mode C
# must hold the keyword's English text (waivers are listed in the script, each with its reason). Part (b):
# candidates generated from the two compiled table FILES (not through gikh) are run through gikh fmt; none
# may turn into a keyword's exact text unless it already was one, or is that text with its ligatures
# written as two letters (D-0152 item 3, task 0186: fmt rewrites that one). Part (c): the W05_10_ Swift suites.
# All three parts always run; the last line names what failed.
set -u
fail() { echo "$1"; exit 1; }
ROOT="${GIKH_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
KW="$ROOT/Sources/GikhCore/Generated/CompiledKeywordTable.swift"
SP="$ROOT/Sources/GikhCore/Generated/CompiledSpellingTable.swift"
[ -f "$KW" ] || fail "Sources/GikhCore/Generated/CompiledKeywordTable.swift does not exist"
[ -f "$SP" ] || fail "Sources/GikhCore/Generated/CompiledSpellingTable.swift does not exist"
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

swift build --package-path "$ROOT" --product gikh -Xswiftc -warnings-as-errors > "$WORK/gbuild.log" 2>&1 \
    || { tail -n 25 "$WORK/gbuild.log"; fail "swift build --product gikh failed in the root package"; }
GBIN="$(swift build --package-path "$ROOT" --show-bin-path 2>/dev/null)" || fail "cannot find the build products directory"
[ -x "$GBIN/gikh" ] || fail "the gikh executable was not built at $GBIN/gikh"

cat > "$WORK/sweep.py" <<'PYTHON'
import itertools, os, re, subprocess, sys

GIKH, KWF, SPF, WORK = sys.argv[1:5]
MAQAF = "\u05be"
MARKERS = "\u200f\u2067\u2066\u2068\u2069"

def read(p):
    with open(p, encoding="utf-8", newline="") as f:
        return f.read()

def unescape(s):
    r = re.sub(r"\\u\{([0-9A-Fa-f]+)\}", lambda m: chr(int(m.group(1), 16)), s)
    if "\\" in r:
        print("an unrecognized escape in a compiled table: %s" % s); sys.exit(2)
    return r

kw = [(e, unescape(y)) for e, y in re.findall(r'KeywordRow\(english: "([^"]*)", yiddish: "((?:[^"\\]|\\.)*)"', read(KWF))]
sp = [(unescape(v), unescape(o)) for v, o in re.findall(r'SpellingRow\(variant: "((?:[^"\\]|\\.)*)", official: "((?:[^"\\]|\\.)*)"\)', read(SPF))]
if len(kw) < 100 or len(sp) < 100:
    print("the compiled tables look empty: %d keyword rows, %d spelling rows" % (len(kw), len(sp))); sys.exit(2)
YID = dict(kw)

def run(args, stdin=None):
    return subprocess.run([GIKH] + args, input=stdin, capture_output=True, text=True, encoding="utf-8")

# ---------------------------------------------------------------- part (a)
# Contexts: @english@ is replaced by the keyword's Yiddish text. Names are Hebrew letters.
T = {}
def ctx(names, text):
    for n in names.split():
        T[n] = text
ctx("associatedtype", "@protocol@ א { @associatedtype@ ב }")
ctx("borrowing", "@func@ א(ב: @borrowing@ ג) {}")
ctx("class", "@class@ א {}")
ctx("consuming", "@func@ א(ב: @consuming@ ג) {}")
ctx("deinit", "@class@ א { @deinit@ {} }")
ctx("enum", "@enum@ א {}")
ctx("extension", "@extension@ א {}")
ctx("fileprivate", "@fileprivate@ @let@ א = 1")
ctx("func", "@func@ א() {}")
ctx("import", "@import@ א")
ctx("init", "@struct@ א { @init@() {} }")
ctx("inout", "@func@ א(ב: @inout@ ג) {}")
ctx("internal", "@internal@ @let@ א = 1")
ctx("let", "@let@ א = 1")
ctx("nonisolated", "@nonisolated@ @func@ א() {}")
ctx("open", "@open@ @class@ א {}")
ctx("operator infix", "@infix@ @operator@ +++")
ctx("precedencegroup", "@precedencegroup@ א {}")
ctx("private", "@private@ @let@ א = 1")
ctx("protocol", "@protocol@ א {}")
ctx("public", "@public@ @let@ א = 1")
ctx("rethrows", "@func@ א(ב: () @throws@ -> ()) @rethrows@ {}")
ctx("static", "@struct@ א { @static@ @let@ ב = 1 }")
ctx("struct", "@struct@ א {}")
ctx("subscript", "@struct@ א { @subscript@(ב: ג) -> ג { ב } }")
ctx("typealias", "@typealias@ א = ב")
ctx("var", "@var@ א = 1")
ctx("break while true", "@while@ @true@ { @break@ }")
ctx("continue", "@while@ @true@ { @continue@ }")
ctx("switch case default", "@switch@ א { @case@ 1: @break@ @default@: @break@ }")
ctx("catch do try", "@do@ { @try@ א() } @catch@ {}")
ctx("defer", "@func@ א() { @defer@ {} }")
ctx("else if", "@if@ @true@ {} @else@ {}")
ctx("fallthrough", "@switch@ א { @case@ 1: @fallthrough@ @default@: @break@ }")
ctx("for in", "@for@ ב @in@ ג {}")
ctx("guard", "@func@ א() { @guard@ @true@ @else@ { @return@ } }")
ctx("repeat", "@repeat@ {} @while@ @true@")
ctx("return", "@func@ א() { @return@ }")
ctx("throw throws", "@func@ א() @throws@ { @throw@ ב }")
ctx("where", "@for@ ב @in@ ג @where@ ד {}")
ctx("Any", "@let@ א: @Any@ = 1")
ctx("as", "@let@ א = ב @as@ ג")
ctx("await async", "@func@ א() @async@ { @await@ ב() }")
ctx("false", "@let@ א = @false@")
ctx("is", "@let@ א = ב @is@ ג")
ctx("nil", "@let@ א = @nil@")
ctx("self", "@struct@ א { @func@ ב() { @self@ } }")
ctx("Self", "@struct@ א { @let@ ב: @Self@? = @nil@ }")
ctx("super override", "@class@ א: ב { @override@ @func@ ג() { @super@.ג() } }")
ctx("#available", "@if@ @#available@(macOS 12, *) {}")
ctx("#unavailable", "@if@ @#unavailable@(macOS 12) {}")
ctx("#colorLiteral", "@let@ א = @#colorLiteral@(red: 1, green: 1, blue: 1, alpha: 1)")
ctx("#fileLiteral", "@let@ א = @#fileLiteral@(resourceName: \"ב\")")
ctx("#imageLiteral", "@let@ א = @#imageLiteral@(resourceName: \"ב\")")
ctx("#if #endif", "@#if@ א\n@#endif@")
ctx("#else", "@#if@ א\n@#else@\n@#endif@")
ctx("#elseif", "@#if@ א\n@#elseif@ ב\n@#endif@")
ctx("#keyPath", "@let@ א = @#keyPath@(ב.ג)")
ctx("#selector", "@let@ א = @#selector@(ב.ג)")
ctx("associativity left right none", "@precedencegroup@ א { @associativity@: @left@ @right@ @none@ }")
ctx("convenience", "@class@ א { @convenience@ @init@() {} }")
ctx("didSet", "@var@ א = 1 { @didSet@ {} }")
ctx("willSet", "@var@ א = 1 { @willSet@ {} }")
ctx("dynamic", "@class@ א { @dynamic@ @var@ ב = 1 }")
ctx("final", "@final@ @class@ א {}")
ctx("get set", "@var@ א: ב { @get@ { ג } @set@ {} }")
ctx("nonmutating", "@struct@ א { @var@ ב: ג { @get@ { ד } @nonmutating@ @set@ {} } }")
ctx("indirect", "@indirect@ @enum@ א { @case@ ב }")
ctx("lazy", "@struct@ א { @lazy@ @var@ ב = 1 }")
ctx("mutating", "@struct@ א { @mutating@ @func@ ב() {} }")
ctx("optional", "@protocol@ א { @optional@ @func@ ב() }")
ctx("package", "@package@ @let@ א = 1")
ctx("postfix", "@postfix@ @operator@ +++")
ctx("prefix", "@prefix@ @operator@ +++")
ctx("Protocol", "@let@ א = ב.@Protocol@")
ctx("required", "@class@ א { @required@ @init@() {} }")
ctx("some", "@let@ א: @some@ ב = ג")
ctx("Type", "@let@ א = ב.@Type@")
ctx("unowned", "@class@ א { @unowned@ @var@ ב: ג }")
ctx("weak", "@class@ א { @weak@ @var@ ב: ג? }")
ctx("actor", "@actor@ א {}")
ctx("any", "@let@ א: @any@ ב = ג")
ctx("assignment", "@precedencegroup@ א { @assignment@: @true@ }")
ctx("consume", "@let@ א = @consume@ ב")
ctx("copy", "@let@ א = @copy@ ב")
ctx("discard", "@consuming@ @func@ ב() { @discard@ @self@ }")
ctx("distributed", "@distributed@ @actor@ א {}")
ctx("each", "@func@ א<@each@ ב>() {}")
ctx("higherThan lowerThan", "@precedencegroup@ א { @higherThan@: ב @lowerThan@: ג }")
ctx("isolated", "@func@ א(ב: @isolated@ ג) {}")
ctx("macro", "@macro@ א() = ב")
ctx("sending", "@func@ א(ב: @sending@ ג) {}")
# Waivers, each with its reason. The round trip must still hold; only the "English text in Mode C" check is waived.
WAIVE_ENGLISH = {
    "precedence": "no place for it in current Swift syntax: a context is impossible (review N5)",
    "nonsending": "B->C leaves the word in nonisolated(nonsending) in Yiddish (review section 5, a B->C defect)",
    "safe": "B->C leaves the word in unowned(safe) in Yiddish (review section 5, a B->C defect)",
    "unsafe": "B->C leaves the word in unowned(unsafe) in Yiddish (review section 5, a B->C defect)",
}
T["precedence"] = "@let@ @precedence@ = 1"
T["nonsending"] = "@func@ א() @nonisolated@(@nonsending@) {}"
T["safe"] = "@class@ א { @unowned@(@safe@) @var@ ב: ג }"
T["unsafe"] = "@class@ א { @unowned@(@unsafe@) @var@ ב: ג }"
# Refused by design.
REFUSED = {"#sourceLocation": "@#sourceLocation@(file: \"ב\", line: 1)"}

def expand(template):
    return re.sub(r"@([^@]+)@", lambda m: YID[m.group(1)], template)

def english_in(modec, e):
    if e.startswith("#"):
        return re.search(r"(?<![A-Za-z0-9_])" + re.escape(e) + r"(?![A-Za-z0-9_])", modec) is not None
    return re.search(r"(?<![A-Za-z0-9_#.])" + re.escape(e) + r"(?![A-Za-z0-9_])", modec) is not None or \
        re.search(r"(?<=\.)" + re.escape(e) + r"(?![A-Za-z0-9_])", modec) is not None

def part_a():
    bad = []
    covered = set()
    for english, yiddish in kw:
        d = os.path.join(WORK, "a", re.sub(r"[^A-Za-z0-9]", "_", english))
        os.makedirs(d, exist_ok=True)
        if english in REFUSED:
            src = expand(REFUSED[english]) + "\n"
            open(os.path.join(d, "main.gikh"), "w", encoding="utf-8", newline="").write(src)
            f = run(["fmt", os.path.join(d, "main.gikh")])
            r = run(["transpile-for-build", os.path.join(d, "main.gikh"), os.path.join(d, "main.swift")])
            if r.returncode != 1 or "#sourceLocation cannot be used in a .gikh file" not in r.stderr \
                    or os.path.exists(os.path.join(d, "main.swift")):
                bad.append("%s: expected a refusal (exit 1, '#sourceLocation cannot be used in a .gikh file', no output file); got exit %d, %r" % (english, r.returncode, r.stderr.strip()[:120]))
            covered.add(english)
            continue
        if english not in T:
            bad.append("%s: the script has no context for this row" % english)
            continue
        covered.add(english)
        src = expand(T[english]) + "\n"
        path = os.path.join(d, "main.gikh")
        open(path, "w", encoding="utf-8", newline="").write(src)
        f = run(["fmt", path])
        if f.returncode != 0 or f.stderr.strip():
            bad.append("%s: gikh fmt exit %d %r" % (english, f.returncode, f.stderr.strip()[:120])); continue
        formatted = open(path, encoding="utf-8", newline="").read()
        v = run(["verify", path])
        if v.returncode != 0:
            bad.append("%s: gikh verify exit %d: %s" % (english, v.returncode, v.stdout.strip().split("\n")[0][:160])); continue
        swift = os.path.join(d, "out", "main.swift")
        os.makedirs(os.path.dirname(swift), exist_ok=True)
        t = run(["transpile-for-build", path, swift])
        if t.returncode != 0:
            bad.append("%s: transpile-for-build exit %d %r" % (english, t.returncode, t.stderr.strip()[:140])); continue
        y = run(["to-yiddish", swift])
        if y.returncode != 0:
            bad.append("%s: to-yiddish exit %d %r" % (english, y.returncode, y.stderr.strip()[:140])); continue
        if y.stdout.encode("utf-8") != formatted.encode("utf-8"):
            bad.append("%s: B->C->B does not give the file back byte for byte" % english); continue
        modec = open(swift, encoding="utf-8").read()
        if english in WAIVE_ENGLISH:
            continue
        if not english_in(modec, english):
            bad.append("%s: the round trip holds but Mode C has no token %s (the row was not used as a keyword)" % (english, english))
    missing = [e for e, _ in kw if e not in covered]
    for e in missing:
        bad.append("%s: not covered" % e)
    print("part (a): %d keyword rows, %d waived from the Mode C check %s" % (len(kw), len(WAIVE_ENGLISH), sorted(WAIVE_ENGLISH)))
    for e, why in sorted(WAIVE_ENGLISH.items()):
        print("  waived %s: %s" % (e, why))
    print("  refused by design: %s" % sorted(REFUSED))
    for b in bad:
        print("  FAIL " + b)
    return not bad

# ---------------------------------------------------------------- part (b)
def strip(text):
    return "".join(c for c in text if c not in MARKERS).strip()

def ligatures(text):
    # D-0141, D-0152 item 3 (task 0186): the two-letter spelling of a keyword's digraphs is the one
    # variant gikh fmt rewrites to the keyword's text. The digraphs written as ligatures, greedily
    # from the left; a letter with a point is never the first half of a pair, and the second half
    # may carry only a pasekh, on a yud after a yud.
    def mark(c):
        return "\u0591" <= c <= "\u05c7" and c not in "\u05be\u05c0\u05c3\u05c6"
    units = []
    for c in text:
        if mark(c) and units:
            units[-1][1] += c
        else:
            units.append([c, ""])
    out, i = [], 0
    while i < len(units):
        b, m = units[i]
        if i + 1 < len(units) and m == "":
            b2, m2 = units[i + 1]
            if b == "\u05d5" and b2 == "\u05d5" and m2 == "":
                out.append("\u05f0"); i += 2; continue
            if b == "\u05d5" and b2 == "\u05d9" and m2 == "":
                out.append("\u05f1"); i += 2; continue
            if b == "\u05d9" and b2 == "\u05d9" and m2 in ("", "\u05b7"):
                out.append("\u05f2" + m2); i += 2; continue
        out.append(b + m); i += 1
    return "".join(out)

def part_b():
    texts = {y: e for e, y in kw}
    by_official = {}
    for v, o in sp:
        by_official.setdefault(o, []).append(v)
    cands = {}  # candidate text -> description
    for v, o in sp:
        cands.setdefault(v, "variant alone")
        cands.setdefault("#" + v, "# + variant")
    for e, y in kw:
        if not y.startswith("#"):
            continue
        words = y[1:].split(MAQAF)
        options = [[w] + by_official.get(w, []) for w in words]
        for combo in itertools.product(*options):
            if list(combo) == words:
                continue
            cands.setdefault("#" + MAQAF.join(combo), "combination for " + e)
    lines = sorted(cands)
    out = run(["fmt", "-"], stdin="\n".join(lines) + "\n")
    if out.returncode != 0:
        print("part (b): gikh fmt - exited %d: %s" % (out.returncode, out.stderr.strip()[:200])); return False
    outputs = out.stdout.split("\n")
    if outputs and outputs[-1] == "":
        outputs.pop()
    if len(outputs) != len(lines):
        print("part (b): gikh fmt - returned %d lines for %d candidates" % (len(outputs), len(lines))); return False
    produced = []
    for text, result in zip(lines, outputs):
        got = strip(result)
        if got in texts and text not in texts and ligatures(text) != got:
            produced.append((text, got))
    print("part (b): %d candidates from %d spelling rows and %d keyword rows; %d turned into a keyword's text" % (len(lines), len(sp), len(kw), len(produced)))
    rows = set()
    for text, got in produced:
        print("  FAIL %s  ->  %s  (%s)" % (text, got, texts[got]))
        for v, o in sp:
            if v in text.lstrip("#").split(MAQAF):
                rows.add(v)
    if produced:
        print("  spelling rows involved: %d" % len(rows))
        for v in sorted(rows):
            print("    variant %s" % " ".join("U+%04X" % ord(c) for c in v))
    return not produced

which = sys.argv[5]
ok = part_a() if which == "a" else part_b()
sys.exit(0 if ok else 1)
PYTHON

failed=""
# Part (a)
python3 -I "$WORK/sweep.py" "$GBIN/gikh" "$KW" "$SP" "$WORK" a; sa=$?
[ "$sa" -eq 0 ] || failed="$failed (a) a keyword row does not round-trip;"
# Part (b)
python3 -I "$WORK/sweep.py" "$GBIN/gikh" "$KW" "$SP" "$WORK" b; sb=$?
[ "$sb" -eq 0 ] || failed="$failed (b) gikh fmt turns a spelling variant into a keyword's text (listed above);"

# Part (c): the Swift suites.
output="$(swift test --package-path "$ROOT" --filter '\.W05_10_' -Xswiftc -warnings-as-errors 2>&1)"
status=$?
echo "$output" | tail -n 30
count="$(echo "$output" | grep -Eo 'Test run with [0-9]+ tests?' | tail -n 1 | grep -Eo '[0-9]+')"
if [ "$status" -ne 0 ]; then
    failed="$failed (c) the W05_10_ tests failed or crashed (swift test exit $status);"
elif [ -z "$count" ] || [ "$count" -le 0 ]; then
    failed="$failed (c) no W05_10_ test ran;"
else
    echo "$count W05_10_ tests ran and passed"
fi

[ -z "$failed" ] || fail "W05.10 failed:$failed"
echo "every keyword row round-trips through the real tool, gikh fmt makes no keyword text out of any spelling variant, and the W05_10_ suites pass"
