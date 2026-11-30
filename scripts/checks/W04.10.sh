#!/usr/bin/env bash
# name: two .gikh files of one target with the same base name (any case, any normalization) or the reserved name are refused with one error naming them, through swift build and xcodebuild; nested folders with different base names build and run (task 0016)
# Task 0016 / D-0067; report: evidence/W04/0016-tests-report.md. Fixtures:
# Tests/Fixtures/W04/builds/nested-names (builds) and same-name (refused), each built from a
# temporary copy, never in place. No GUI.
set -u
fail() { echo "$1"; exit 1; }
# Task 0111: the SwiftBuild backend of swift build colours compiler diagnostics whenever NO_COLOR is
# absent, even into a file, and this check matches "file:line:col: error:" lines; set here too so
# that a direct run does not depend on the caller's environment (scripts/check.sh sets it as well).
export NO_COLOR=1
ROOT="${GIKH_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
B="$ROOT/Tests/Fixtures/W04/builds"
TEIL="״טייל־ב/אינעווייניק"
for f in nested-names/Package.swift nested-names/Package.resolved nested-names/expected-output.txt \
    nested-names/xcode/project.yml nested-names/xcode/build.sh nested-names/Sources/nested/main.gikh \
    nested-names/Sources/nested/A/x.gikh nested-names/Sources/nested/B/y.gikh "nested-names/Sources/nested/$TEIL/z.gikh" \
    same-name/Package.swift same-name/Package.resolved same-name/xcode/project.yml same-name/xcode/build.sh \
    same-name/Sources/same/main.gikh same-name/Sources/same/A/x.gikh same-name/Sources/same/B/x.gikh wrapper/Package.swift; do
    [ -f "$B/$f" ] || fail "Tests/Fixtures/W04/builds/$f does not exist"
done
for d in nested-names same-name; do
    grep -q 'path: "../../../../.."' "$B/$d/Package.swift" || fail "$d/Package.swift does not depend on the root package by path: \"../../../../..\""
done
WORK="$(mktemp -d)" || fail "cannot create a temporary directory"
WORK="$(cd "$WORK" && pwd -P)"
trap 'chmod -R u+w "${WORK:?}" 2>/dev/null; rm -rf "${WORK:?}"' EXIT

# 1. The gikh tool of the root package (gikh fmt and transpile-for-build below).
swift build --package-path "$ROOT" --product gikh > "$WORK/gbuild.log" 2>&1 \
    || { tail -n 25 "$WORK/gbuild.log"; fail "swift build --product gikh failed in the root package"; }
GBIN="$(swift build --package-path "$ROOT" --show-bin-path 2>/dev/null)" || fail "cannot find the root build products directory"
[ -x "$GBIN/gikh" ] || fail "the gikh executable was not built at $GBIN/gikh"

# 2. Temporary copies at the same depth below a stand-in root, so the fixtures' relative package
# paths (and so their committed Package.resolved files, whose originHash is the manifest's SHA-256)
# stay valid: the stand-in root links every top-level entry of the repository except Tests/ and
# build state; Tests/Fixtures/W04/builds holds real copies of the three packages.
R="$WORK/root"
mkdir -p "$R/Tests/Fixtures/W04/builds" || fail "cannot create $R"
for entry in "$ROOT"/* "$ROOT"/.[!.]*; do
    [ -e "$entry" ] || continue
    case "$(basename "$entry")" in
        Tests|.build|.jj|.git|.swiftpm|.worktrees|.mode-a|DerivedData) continue ;;
    esac
    ln -s "$entry" "$R/$(basename "$entry")" || fail "cannot link $entry"
done
cp -R "$B/nested-names" "$B/same-name" "$B/wrapper" "$R/Tests/Fixtures/W04/builds/" || fail "cannot copy the fixtures"
N="$R/Tests/Fixtures/W04/builds/nested-names"
S="$R/Tests/Fixtures/W04/builds/same-name"
NT="$N/Sources/nested"
ST="$S/Sources/same"

snapshot() {
    python3 -I - "$R/Tests" <<'PYTHON'
import hashlib, os, sys
top = sys.argv[1]
for dp, dn, fn in os.walk(top):
    dn[:] = sorted(d for d in dn if d != ".build")
    for f in sorted(fn):
        p = os.path.join(dp, f)
        print(hashlib.sha256(open(p, "rb").read()).hexdigest(), os.path.relpath(p, top))
PYTHON
}
snapshot > "$WORK/before.txt" || fail "cannot take a snapshot of the copies"

# Lines of a build log with 'warning:' other than the allowed ones (SwiftPM's .gikh "no rule to
# process file", task 0018 / D-0031; Xcode's appintents metadata line, W04.4b).
other_warnings() {
    grep 'warning:' "$1" | grep -v -E "warning: no rule to process file '.*\.gikh'|appintentsmetadataprocessor.*Metadata extraction skipped"
}

# The plugin work directory under <top> that holds main.swift naming <target>/main.gikh; it must hold
# exactly <name>.swift and <name>.gikhmap for the given relative .gikh paths, each naming its own file.
check_generated() {
    python3 -I - "$1" "$2" "${@:3}" <<'PYTHON'
import os, sys
top, target, rels = sys.argv[1], sys.argv[2], sys.argv[3:]
real = os.path.realpath
def directive(swift):
    first = open(swift, encoding="utf-8").read().split("\n", 1)[0]
    pre, post = '#sourceLocation(file: "', '", line: 1)'
    if not (first.startswith(pre) and first.endswith(post)):
        return None
    return first[len(pre):-len(post)].replace('\\"', '"').replace("\\\\", "\\")
dirs = []
for dp, dn, fn in os.walk(top):
    if "main.swift" in fn:
        p = directive(os.path.join(dp, "main.swift"))
        if p is not None and real(p) == real(os.path.join(target, "main.gikh")):
            dirs.append(dp)
if len(dirs) != 1:
    print("expected one plugin work directory with a main.swift naming %s/main.gikh under %s, found %d" % (target, top, len(dirs))); sys.exit(1)
d = dirs[0]
stems = [os.path.basename(r)[:-len(".gikh")] for r in rels]
want = sorted([s + ".swift" for s in stems] + [s + ".gikhmap" for s in stems])
have = sorted(f for f in os.listdir(d) if not f.startswith("."))
if [os.fsencode(x) for x in have] != [os.fsencode(x) for x in want]:
    print("the plugin work directory %s holds %s; expected exactly %s" % (d, have, want)); sys.exit(1)
for rel, stem in zip(rels, stems):
    p = directive(os.path.join(d, stem + ".swift"))
    if p is None or real(p) != real(os.path.join(target, rel)) or not p.endswith("/" + rel):
        print("%s.swift does not start with the #sourceLocation of %s (it names %r)" % (stem, rel, p)); sys.exit(1)
    m = open(os.path.join(d, stem + ".gikhmap"), encoding="utf-8").read().split("\n")
    if m[0] != "gikh-source-map 1" or m[1] != "gikh\t" + p:
        print("the source map beside %s.swift does not name %s" % (stem, rel)); sys.exit(1)
print("generated in %s: %s" % (d, ", ".join(have)))
PYTHON
}

# ---------------------------------------------------------------------------------------------
# Part A. nested-names: .gikh files in nested folders with different base names build and run.

swift build --package-path "$N" -Xswiftc -warnings-as-errors > "$WORK/n1.log" 2>&1
status=$?
[ "$status" -eq 0 ] || { tail -n 25 "$WORK/n1.log"; fail "swift build of nested-names failed (exit $status): $(grep -m 1 'error:' "$WORK/n1.log")"; }
if other_warnings "$WORK/n1.log" > "$WORK/warn.txt"; then
    head -n 5 "$WORK/warn.txt"; fail "swift build of nested-names printed a warning: $(head -n 1 "$WORK/warn.txt")"
fi
NBIN="$(swift build --package-path "$N" --show-bin-path 2>/dev/null)" || fail "cannot find nested-names' build products directory"
"$NBIN/nested" > "$WORK/n1.out" 2> "$WORK/n1.err" < /dev/null || { cat "$WORK/n1.err"; fail "the swift-built nested exited with an error"; }
cmp -s "$WORK/n1.out" "$N/expected-output.txt" || { diff "$N/expected-output.txt" "$WORK/n1.out" | head; fail "the swift-built nested prints something other than expected-output.txt (every file must run)"; }
check_generated "$N/.build" "$NT" main.gikh A/x.gikh B/y.gikh "$TEIL/z.gikh" \
    || fail "nested-names: the swift build's generated files are not <base name>.swift beside a map (D-0015 item 3, D-0067)"
GEN="$(python3 -I -c 'import os,sys; print(next(dp for dp,dn,fn in os.walk(sys.argv[1]) if "main.swift" in fn and "z.swift" in fn))' "$N/.build")"
echo "nested-names: swift build with warnings as errors; prints expected-output.txt"

# A second build changes nothing.
stamp() {
    python3 -I - "$GEN" <<'PYTHON'
import hashlib, os, sys
d = sys.argv[1]
for f in sorted(os.listdir(d)):
    p = os.path.join(d, f); st = os.stat(p)
    print(hashlib.sha256(open(p, "rb").read()).hexdigest(), st.st_mtime_ns, f)
PYTHON
}
stamp > "$WORK/g1.txt"
swift build --package-path "$N" -Xswiftc -warnings-as-errors > "$WORK/n2.log" 2>&1 \
    || { tail -n 25 "$WORK/n2.log"; fail "the second swift build of nested-names failed"; }
grep -q 'transpile-for-build' "$WORK/n2.log" && fail "the second swift build of nested-names reran gikh transpile-for-build although nothing changed"
stamp > "$WORK/g2.txt"
cmp -s "$WORK/g1.txt" "$WORK/g2.txt" || fail "the second swift build of nested-names changed the generated files"
echo "nested-names: a second build reran nothing and changed nothing"

# A deliberate error in B/y.gikh is reported at B/y.gikh line 4 (by that path).
cp "$NT/B/y.gikh" "$WORK/y.gikh.orig" || fail "cannot keep B/y.gikh"
python3 -I - "$NT/B/y.gikh" <<'PYTHON' || fail "cannot put the deliberate error into nested-names' B/y.gikh"
import sys
p = sys.argv[1]
lines = open(p, encoding="utf-8", newline="").read().split("\n")
old = "דרוקן(⁨\"ב\"⁩)"
if lines[3].count(old) != 1:
    print("B/y.gikh line 4 does not hold %r" % old); sys.exit(1)
lines[3] = lines[3].replace(old, "ניט־דא()")
open(p, "w", encoding="utf-8", newline="").write("\n".join(lines))
PYTHON
"$GBIN/gikh" fmt "$NT/B/y.gikh" > "$WORK/fmt.out" 2>&1 < /dev/null || { cat "$WORK/fmt.out"; fail "gikh fmt of the changed B/y.gikh failed"; }
swift build --package-path "$N" -Xswiftc -warnings-as-errors > "$WORK/n3.log" 2>&1 \
    && fail "swift build of nested-names succeeded although B/y.gikh calls a function that does not exist"
python3 -I - "$WORK/n3.log" "$NT" <<'PYTHON' || exit 1
import os, re, sys
log, target = sys.argv[1], sys.argv[2]
real = os.path.realpath
want = real(os.path.join(target, "B", "y.gikh"))
hit, bad = None, []
for line in open(log, encoding="utf-8", errors="replace").read().splitlines():
    m = re.match(r"^(.*?):(\d+):(\d+): error: ", line)
    if not m:
        continue
    if real(m.group(1)) == want and m.group(1).endswith("/Sources/nested/B/y.gikh") and m.group(2) == "4":
        hit = hit or line
    else:
        bad.append(line)
if bad:
    print("an error line names another place than B/y.gikh:4: %s" % bad[0][:300]); sys.exit(1)
if hit is None:
    print("no 'error:' line at B/y.gikh:4 in the build output"); sys.exit(1)
print("nested-names: the deliberate error is reported at B/y.gikh line 4")
PYTHON
cp "$WORK/y.gikh.orig" "$NT/B/y.gikh" || fail "cannot restore B/y.gikh"

# The same sources through Xcode.
bash "$N/xcode/build.sh" > "$WORK/nx.log" 2>&1
status=$?
[ "$status" -eq 0 ] || { grep 'error:' "$WORK/nx.log" | head -n 5; fail "xcode/build.sh of nested-names failed (exit $status): $(grep -m 1 'error:' "$WORK/nx.log")"; }
grep -q -- '-warnings-as-errors' "$WORK/nx.log" || fail "the nested-names xcodebuild log does not show -warnings-as-errors"
if other_warnings "$WORK/nx.log" > "$WORK/xwarn.txt"; then
    head -n 5 "$WORK/xwarn.txt"; fail "the nested-names xcodebuild printed a warning: $(head -n 1 "$WORK/xwarn.txt")"
fi
TOOL="$(tail -n 1 "$WORK/nx.log")"
case "$TOOL" in "$N/xcode/.build/"*) ;; *) fail "the last line of nested-names' xcode/build.sh is not a tool inside its .build: $TOOL" ;; esac
"$TOOL" > "$WORK/nx.out" 2> "$WORK/nx.err" < /dev/null || { cat "$WORK/nx.err"; fail "the Xcode-built nested-names tool exited with an error"; }
cmp -s "$WORK/nx.out" "$N/expected-output.txt" || { diff "$N/expected-output.txt" "$WORK/nx.out" | head; fail "the Xcode-built nested-names tool prints something other than expected-output.txt"; }
check_generated "$N/xcode/.build/DerivedData" "$NT" main.gikh A/x.gikh B/y.gikh "$TEIL/z.gikh" \
    || fail "nested-names: the Xcode build's generated files are not <base name>.swift beside a map"
echo "nested-names: xcodebuild with warnings as errors; prints expected-output.txt"

# ---------------------------------------------------------------------------------------------
# Part B. same-name: a target with two .gikh files of one base name is refused with one error
# naming both, and nothing is generated for it.

# <log> <plugin-output-top> <label> <path>...: the build failed with one diagnostic line that names
# every given path (in either the /private/var or the /var spelling of the temporary directory, compared
# after NFD), no
# Mode C file was generated, and nothing reached the compiler.
check_refused() {
    python3 -I - "$@" <<'PYTHON'
import os, re, sys, unicodedata
log, top, label, paths = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4:]
text = open(log, encoding="utf-8", errors="replace").read()
# SwiftPM hands the plugin decomposed (NFD) paths, so names are compared after NFD on both sides.
nfd = lambda s: unicodedata.normalize("NFD", s)
def spellings(p):
    s = {nfd(p)}
    if p.startswith("/private/"):
        s.add(nfd(p[len("/private"):]))
    return s
# SwiftPM prefixes the plugin's error with "error:"; Xcode prints the plugin's message alone under
# "Apply build tool plug-in" and then fails, so the message's own words count too.
said = lambda l: "error" in l or "same base name" in l or "_GikhImplicitImports" in l
lines = [l for l in text.splitlines() if said(l) and all(any(v in nfd(l) for v in spellings(p)) for p in paths)]
for bad in ("Multiple commands produce", "has already been registered", "#fileID", "used twice"):
    if bad in text:
        print("%s: the build reached the collision (%r) instead of refusing the target" % (label, bad)); sys.exit(1)
if not lines:
    print("%s: no error line names all of %s" % (label, paths)); sys.exit(1)
for l in text.splitlines():
    if re.search(r"\.swift:\d+:\d+: error:", l):
        print("%s: a compiler error means Mode C was compiled: %s" % (label, l[:200])); sys.exit(1)
gen = []
if os.path.isdir(top):
    for dp, dn, fn in os.walk(top):
        if "GikhPlugin" in dp.split(os.sep):
            gen += [os.path.join(dp, f) for f in fn if f.endswith((".swift", ".gikhmap"))]
if gen:
    print("%s: files were generated for the refused target: %s" % (label, gen[:3])); sys.exit(1)
print("%s: refused with: %s" % (label, lines[0].strip()[:300]))
PYTHON
}

# B1. A/x.gikh and B/x.gikh.
rm -rf "${S:?}/.build"
swift build --package-path "$S" -Xswiftc -warnings-as-errors > "$WORK/s1.log" 2>&1 \
    && fail "swift build of same-name succeeded although A/x.gikh and B/x.gikh have the same base name"
check_refused "$WORK/s1.log" "$S/.build/plugins" "same-name (x.gikh twice)" "$ST/A/x.gikh" "$ST/B/x.gikh" \
    || fail "same-name: two .gikh files named x.gikh were not refused with one error naming both (D-0067)"

# B2. Case: A/x.gikh and B/X.gikh.
mv "$ST/B/x.gikh" "$ST/B/X.gikh" || fail "cannot rename B/x.gikh"
swift build --package-path "$S" -Xswiftc -warnings-as-errors > "$WORK/s2.log" 2>&1 \
    && fail "swift build of same-name succeeded with A/x.gikh and B/X.gikh (names differing only in case)"
check_refused "$WORK/s2.log" "$S/.build/plugins" "same-name (x.gikh, X.gikh)" "$ST/A/x.gikh" "$ST/B/X.gikh" \
    || fail "same-name: x.gikh and X.gikh were not refused as one base name (D-0067)"

# B3. Normalization: A/<é NFC>.gikh and B/<e + combining acute, NFD>.gikh.
NFC="$(printf '\303\251')"; NFD="$(printf 'e\314\201')"
mv "$ST/A/x.gikh" "$ST/A/$NFC.gikh" && mv "$ST/B/X.gikh" "$ST/B/$NFD.gikh" || fail "cannot rename to the NFC and NFD names"
[ -f "$ST/A/$NFC.gikh" ] && [ -f "$ST/B/$NFD.gikh" ] || fail "the file system did not keep the NFC and NFD names"
swift build --package-path "$S" -Xswiftc -warnings-as-errors > "$WORK/s3.log" 2>&1 \
    && fail "swift build of same-name succeeded with an NFC and an NFD spelling of one base name"
check_refused "$WORK/s3.log" "$S/.build/plugins" "same-name (NFC, NFD)" "$ST/A/$NFC.gikh" "$ST/B/$NFD.gikh" \
    || fail "same-name: an NFC and an NFD spelling of one base name were not refused as one base name (D-0067)"

# B4. The reserved stem in another case: B/_gikhImplicitImports.gikh beside A/x.gikh.
mv "$ST/A/$NFC.gikh" "$ST/A/x.gikh" && mv "$ST/B/$NFD.gikh" "$ST/B/_gikhImplicitImports.gikh" || fail "cannot rename for the reserved-name case"
swift build --package-path "$S" -Xswiftc -warnings-as-errors > "$WORK/s4.log" 2>&1 \
    && fail "swift build of same-name succeeded with a file named _gikhImplicitImports.gikh"
check_refused "$WORK/s4.log" "$S/.build/plugins" "same-name (_gikhImplicitImports)" "$ST/B/_gikhImplicitImports.gikh" \
    || fail "same-name: B/_gikhImplicitImports.gikh was not refused (the reserved stem in any case, D-0067)"
grep -q '_GikhImplicitImports' "$WORK/s4.log" || fail "same-name: the refusal of _gikhImplicitImports.gikh does not mention the reserved name _GikhImplicitImports"

# B5. Xcode refuses A/x.gikh and B/x.gikh too.
rm -f "$ST/B/_gikhImplicitImports.gikh"
cp "$B/same-name/Sources/same/B/x.gikh" "$ST/B/x.gikh" || fail "cannot restore B/x.gikh"
bash "$S/xcode/build.sh" > "$WORK/sx.log" 2>&1 && fail "xcode/build.sh of same-name succeeded although A/x.gikh and B/x.gikh have the same base name"
check_refused "$WORK/sx.log" "$S/xcode/.build/DerivedData" "same-name through Xcode" "$ST/A/x.gikh" "$ST/B/x.gikh" \
    || fail "same-name: Xcode did not refuse x.gikh twice with one error naming both (D-0067)"

# ---------------------------------------------------------------------------------------------
# Part C. gikh transpile-for-build refuses the reserved stem in any case (it sees one file; the
# plugin sees the target) and writes nothing; an ordinary file still transpiles.
mkdir -p "$WORK/cli/in" "$WORK/cli/out" || fail "cannot create $WORK/cli"
cp "$B/same-name/Sources/same/A/x.gikh" "$WORK/cli/in/x.gikh" && cp "$B/same-name/Sources/same/A/x.gikh" "$WORK/cli/in/_GIKHimplicitImports.gikh" \
    || fail "cannot prepare the transpile-for-build inputs"
"$GBIN/gikh" transpile-for-build "$WORK/cli/in/x.gikh" "$WORK/cli/out/x.swift" > "$WORK/t1.out" 2>&1 < /dev/null \
    || { cat "$WORK/t1.out"; fail "gikh transpile-for-build of an ordinary x.gikh failed"; }
[ -s "$WORK/cli/out/x.swift" ] && [ -s "$WORK/cli/out/x.gikhmap" ] || fail "gikh transpile-for-build of x.gikh wrote no x.swift and x.gikhmap"
"$GBIN/gikh" transpile-for-build "$WORK/cli/in/_GIKHimplicitImports.gikh" "$WORK/cli/out/r.swift" > "$WORK/t2.out" 2>&1 < /dev/null \
    && fail "gikh transpile-for-build accepted _GIKHimplicitImports.gikh (the reserved stem in another case, D-0067)"
grep -q "_GIKHimplicitImports.gikh" "$WORK/t2.out" && grep -q '_GikhImplicitImports' "$WORK/t2.out" \
    || { cat "$WORK/t2.out"; fail "gikh transpile-for-build's refusal does not name the file and the reserved name"; }
[ ! -e "$WORK/cli/out/r.swift" ] && [ ! -e "$WORK/cli/out/r.gikhmap" ] || fail "gikh transpile-for-build wrote output for a refused file"
echo "gikh transpile-for-build: refuses _GIKHimplicitImports.gikh and writes nothing; x.gikh still transpiles"

# ---------------------------------------------------------------------------------------------
# Part D. One check, two identical copies (the plugin cannot import GikhCore).
CORE="$ROOT/Sources/GikhCore/GikhBaseNames.swift"
PLUG="$ROOT/Plugins/GikhPlugin/GikhBaseNames.swift"
[ -f "$CORE" ] || fail "Sources/GikhCore/GikhBaseNames.swift does not exist (the check's GikhCore copy)"
[ -f "$PLUG" ] || fail "Plugins/GikhPlugin/GikhBaseNames.swift does not exist (the plugin's copy)"
cmp -s "$CORE" "$PLUG" || fail "Sources/GikhCore/GikhBaseNames.swift and Plugins/GikhPlugin/GikhBaseNames.swift differ"
echo "the GikhCore and plugin copies of GikhBaseNames.swift are identical"

# ---------------------------------------------------------------------------------------------
# Part E. Nothing generated beside the sources (the same-name sources are back as they were).
snapshot > "$WORK/after.txt" || fail "cannot take a snapshot of the copies"
if ! cmp -s "$WORK/before.txt" "$WORK/after.txt"; then
    diff "$WORK/before.txt" "$WORK/after.txt" | head -n 10
    fail "the builds changed or added a file outside .build/: $(diff "$WORK/before.txt" "$WORK/after.txt" | grep -m 1 -E '^[<>]' | cut -c 68-)"
fi
echo "no file outside .build/ was added or changed"

# ---------------------------------------------------------------------------------------------
# Part F. The W04_10_ unit tests of the check.
output="$(swift test --package-path "$ROOT" --filter '\.W04_10_' -Xswiftc -warnings-as-errors 2>&1)"
status=$?
echo "$output" | tail -n 20
[ "$status" -eq 0 ] || fail "the W04_10_ tests failed or did not build (swift test exit $status)"
count="$(echo "$output" | sed -n 's/.*Test run with \([0-9][0-9]*\) tests\{0,1\} .*passed.*/\1/p' | tail -n 1)"
[ "$count" = "11" ] || fail "expected the 11 W04_10_ tests to run and pass, got '${count:-none}'"
echo "task 0016: same base names are refused through swift build, xcodebuild and transpile-for-build; nested folders build and run"
