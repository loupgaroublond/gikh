#!/usr/bin/env bash
# name: Mode C maps every line with #sourceLocation, and the source map in .build/ maps every Mode C token back to its .gikh position and Yiddish word
# Plan: docs/w04-test-plan.md §4.6. Locked W04_3_ suite, then a real swift build of
# hello-package and a full verification of the generated main.swift and main.gikhmap.
set -u
fail() { echo "$1"; exit 1; }
ROOT="${GIKH_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
PKG="$ROOT/Tests/Fixtures/W04/builds/hello-package"
GIKH_FILE="$PKG/Sources/hello/main.gikh"
[ -f "$PKG/Package.swift" ] || fail "Tests/Fixtures/W04/builds/hello-package/Package.swift does not exist"
[ -f "$GIKH_FILE" ] || fail "Tests/Fixtures/W04/builds/hello-package/Sources/hello/main.gikh does not exist"
WORK="$(mktemp -d)" || fail "cannot create a temporary directory"
FIXB="$ROOT/Tests/Fixtures/W04/builds"
# Build output left under the fixtures (.build, and Xcode's .swiftpm) must not outlive the check:
# Tests/ is a lock root. Runs on every exit path.
cleanup_fixtures() {
    [ -d "${FIXB:?}" ] || return 0
    find "${FIXB:?}" \( -name .build -o -name .swiftpm \) -type d -prune -exec rm -rf {} + 2>/dev/null
    return 0
}
trap 'cleanup_fixtures; rm -rf "${WORK:?}"' EXIT

# 1. The locked suite.
output="$(swift test --filter '\.W04_3_' -Xswiftc -warnings-as-errors 2>&1)"
status=$?
echo "$output" | tail -n 60
[ "$status" -eq 0 ] || fail "the W04_3_ tests failed or crashed (swift test exit $status)"
count="$(echo "$output" | sed -n 's/.*Test run with \([0-9][0-9]*\) tests\{0,1\} .*passed.*/\1/p' | tail -n 1)"
[ -n "$count" ] || fail "could not read the test count from swift test output"
[ "$count" -gt 0 ] || fail "no W04_3_ test ran"
echo "$count W04_3_ tests ran and passed"

# 2. A clean build, so the generated files come from this run.
rm -rf "$PKG/.build"
swift build --package-path "$PKG" > "$WORK/build.log" 2>&1 \
    || { tail -n 25 "$WORK/build.log"; fail "swift build failed in hello-package"; }

# 3 + 4. Find the generated pair and verify every entry against both files.
python3 -I - "$PKG/.build" "$GIKH_FILE" <<'PYTHON' || exit 1
import os, re, sys
build, gikh_path = sys.argv[1:3]
def fail(msg):
    print(msg); sys.exit(1)

def cps(s):
    return "".join(chr(int(h, 16)) for h in s.split())
KW = {
    "import": cps("05D0 05D9 05DE 05E4 05BC 05D0 05B8 05E8 05D8"),
    "struct": cps("05E1 05D8 05E8 05D5 05E7 05D8 05D5 05E8"),
    "let":    cps("05DC 05D0 05B8 05D6"),
    "func":   cps("05E4 05BF 05D5 05E0 05E7 05E6 05D9 05E2"),
    "return": cps("05E6 05D5 05E8 05D9 05E7"),
    "for":    cps("05E4 05BF 05D0 05B7 05E8"),
    "in":     cps("05D0 05D9 05DF"),
}
MOD_SWIFT = cps("005F 05E4 05E8 05D5 05D1 005F 05D9 05E1 05D5 05D3")
MOD_GIKH = cps("05F4 05E4 05E8 05D5 05D1 05BE 05D9 05E1 05D5 05D3")
EXPECTED = [
    (2, 1, 1, 3, "keyword", "import", KW["import"]),
    (2, 8, 1, 13, "module", MOD_SWIFT, MOD_GIKH),
    (4, 1, 3, 3, "keyword", "struct", KW["struct"]),
    (5, 5, 4, 7, "keyword", "let", KW["let"]),
    (7, 5, 6, 7, "keyword", "func", KW["func"]),
    (8, 9, 7, 11, "keyword", "return", KW["return"]),
    (12, 1, 11, 3, "keyword", "let", KW["let"]),
    (14, 1, 13, 3, "keyword", "for", KW["for"]),
    (14, 26, 13, 20, "keyword", "in", KW["in"]),
    (15, 5, 14, 7, "module", MOD_SWIFT, MOD_GIKH),
]

gikh_real = os.path.realpath(gikh_path)
gikh_text = open(gikh_path, encoding="utf-8", newline="").read()
gikh_bytes_lines = None

def split_lines_str(s):
    return re.findall(r"[^\r\n]*(?:\r\n|\r|\n)|[^\r\n]+$", s)
def split_lines_bytes(b):
    return re.findall(rb"[^\r\n]*(?:\r\n|\r|\n)|[^\r\n]+$", b)
def strip_end(l):
    return l.rstrip("\r\n") if isinstance(l, str) else l.rstrip(b"\r\n")

# Candidates: main.gikhmap whose sibling main.swift names the fixture.
cands = []
for dirpath, _dirs, files in os.walk(build):
    if "main.gikhmap" in files and "main.swift" in files:
        sw = open(os.path.join(dirpath, "main.swift"), "rb").read()
        first = sw.split(b"\n", 1)[0].decode("utf-8", errors="replace")
        m = re.fullmatch(r'#sourceLocation\(file: "((?:[^"\\]|\\.)*)", line: 1\)', first)
        if not m:
            continue
        named = re.sub(r"\\(.)", r"\1", m.group(1))
        if os.path.realpath(named) == gikh_real:
            cands.append(dirpath)
if not cands:
    fail("no main.swift with '#sourceLocation(file: \"%s\", line: 1)' and a sibling main.gikhmap exists under hello-package/.build" % gikh_path)
cands.sort()
maps = [open(os.path.join(d, "main.gikhmap"), "rb").read() for d in cands]
if any(m != maps[0] for m in maps):
    fail("the main.gikhmap files under hello-package/.build differ from each other: %s" % ", ".join(cands))
d = cands[0]
print("generated: %s (%d copies)" % (os.path.relpath(d, build), len(cands)))
swift = open(os.path.join(d, "main.swift"), "rb").read()
mapb = maps[0]

# the map file
try:
    mtext = mapb.decode("utf-8")
except UnicodeDecodeError:
    fail("main.gikhmap is not UTF-8")
if not mtext.endswith("\n"):
    fail("main.gikhmap does not end with a line end")
mlines = mtext[:-1].split("\n")
if mlines[0] != "gikh-source-map 1":
    fail("main.gikhmap line 1 is not 'gikh-source-map 1': %r" % mlines[0])
hdr = mlines[1].split("\t") if len(mlines) > 1 else []
if len(hdr) != 2 or hdr[0] != "gikh":
    fail("main.gikhmap line 2 is not 'gikh<TAB><path>'")
def unesc(s, where):
    out, i = [], 0
    while i < len(s):
        c = s[i]
        if c != "\\":
            out.append(c); i += 1; continue
        if i + 1 >= len(s) or s[i + 1] not in "\\tnr":
            fail("%s: bad escape in %r" % (where, s))
        out.append({"\\": "\\", "t": "\t", "n": "\n", "r": "\r"}[s[i + 1]]); i += 2
    return "".join(out)
if os.path.realpath(unesc(hdr[1], "line 2")) != gikh_real:
    fail("the map's gikh path %r is not the fixture main.gikh" % hdr[1])

entries = []
for n, line in enumerate(mlines[2:], start=3):
    f = line.split("\t")
    if len(f) != 7:
        fail("main.gikhmap line %d has %d fields, expected 7" % (n, len(f)))
    try:
        sl, sc, gl, gc = (int(x) for x in f[:4])
    except ValueError:
        fail("main.gikhmap line %d: a position field is not a number" % n)
    entries.append((sl, sc, gl, gc, f[4], unesc(f[5], "line %d" % n), unesc(f[6], "line %d" % n)))

# file contents split into lines
sw_lines = [strip_end(l) for l in split_lines_bytes(swift)]
gk_lines = [strip_end(l) for l in split_lines_str(gikh_text)]
sw_ends = len(re.findall(rb"\r\n|\r|\n", swift))
gk_ends = len(re.findall(r"\r\n|\r|\n", gikh_text))
if sw_ends != gk_ends + 1:
    fail("main.swift has %d line ends, main.gikh has %d; expected one more in main.swift" % (sw_ends, gk_ends))

# every entry against both files
rest = [bytearray(l) for l in sw_lines]       # Mode C lines with covered bytes blanked
blank = {}
prev_end = (1, 1)
for e in entries:
    sl, sc, gl, gc, kind, st, gt = e
    if kind not in ("keyword", "module", "fallback", "name", "text"):
        fail("unknown kind %r at swift %d:%d" % (kind, sl, sc))
    if not st or not gt:
        fail("empty text in the entry at swift %d:%d" % (sl, sc))
    if sl != gl + 1:
        fail("entry at swift %d:%d has gikh line %d; expected swiftLine == gikhLine + 1" % (sl, sc, gl))
    if not (1 <= sl <= len(sw_lines)):
        fail("entry at swift %d:%d is outside main.swift" % (sl, sc))
    sb = st.encode("utf-8")
    if sw_lines[sl - 1][sc - 1: sc - 1 + len(sb)] != sb:
        fail("swiftText %r is not in main.swift at %d:%d (byte column)" % (st, sl, sc))
    if (sl, sc) < prev_end:
        fail("entry at swift %d:%d overlaps or precedes the previous one" % (sl, sc))
    prev_end = (sl, sc + len(sb))
    if not (1 <= gl <= len(gk_lines)):
        fail("entry at swift %d:%d names gikh line %d, outside main.gikh" % (sl, sc, gl))
    if gk_lines[gl - 1][gc - 1: gc - 1 + len(gt)] != gt:
        fail("gikhText %r is not in main.gikh at %d:%d (scalar column)" % (gt, gl, gc))
    if gt in ("‏", "⁦", "⁧", "⁨", "⁩"):
        fail("gikhText at %d:%d is a bidi marker" % (gl, gc))
    for i in range(sc - 1, sc - 1 + len(sb)):
        rest[sl - 1][i] = 0x20
# Mode C with line 1 dropped and every swiftText removed: only spaces and tabs
for i, l in enumerate(rest[1:], start=2):
    if bytes(l).strip(b" \t") != b"":
        fail("main.swift line %d has text no map entry covers: %r" % (i, bytes(l).strip(b" \t").decode("utf-8", "replace")))

# the keyword and module entries are exactly the expected ten
got = [e for e in entries if e[4] in ("keyword", "module")]
if got != EXPECTED:
    for i, (g, w) in enumerate(zip(got + [None] * 10, EXPECTED + [None] * 10)):
        if g != w:
            fail("keyword/module entry %d differs: got %s, expected %s" % (i + 1, ascii(g), ascii(w)))
if len(entries) != 65:
    fail("the map has %d entries, expected 65" % len(entries))
others = [e for e in entries if e[4] not in ("keyword", "module")]
bad = [e for e in others if e[4] not in ("name", "text")]
if bad:
    fail("an entry other than the ten keyword/module ones has kind %s" % bad[0][4])
print("source map verified: %d entries, 10 keyword/module entries exact, every Mode C token mapped, one directive line, %d lines" % (len(entries), gk_ends))
PYTHON
