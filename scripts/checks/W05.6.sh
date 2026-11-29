#!/usr/bin/env bash
# name: the build plugin rejects an unformatted .gikh with a message that names the file and says to run gikh fmt
# Plan: docs/w05-test-plan.md §7. Step 1 runs the locked W05_6_ suite. Step 2 builds a package
# in a temporary directory whose only source is the unformatted fixture: swift build must fail
# with the line <file>:1:1: error: this file is not in gikh fmt form; run: gikh fmt <file>;
# gikh transpile-for-build and gikh compile print it on standard error and write nothing; a
# build-form file (the W04 hello) is accepted; and no file outside .build/ appears in the repository.
set -u
fail() { echo "$1"; exit 1; }
ROOT="${GIKH_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
B4="$ROOT/Tests/Fixtures/W04/builds"
BAD="$ROOT/Tests/Fixtures/W05/builds/unformatted/main.gikh"
for f in "$B4/hello-package/Package.swift" "$B4/hello-package/Package.resolved" \
         "$B4/hello-package/Sources/hello/main.gikh" "$B4/wrapper/Package.swift" "$BAD"; do
    [ -f "$f" ] || fail "${f#"$ROOT"/} does not exist"
done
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
output="$(swift test --package-path "$ROOT" --filter '\.W05_6_' -Xswiftc -warnings-as-errors 2>&1)"
status=$?
echo "$output" | tail -n 60
[ "$status" -eq 0 ] || fail "the W05_6_ tests failed or crashed (swift test exit $status)"
count="$(echo "$output" | sed -n 's/.*Test run with \([0-9][0-9]*\) tests\{0,1\} .*passed.*/\1/p' | tail -n 1)"
[ -n "$count" ] || fail "could not read the test count from swift test output"
[ "$count" -gt 0 ] || fail "no W05_6_ test ran"
echo "$count W05_6_ tests ran and passed"

# 2. The tool.
swift build --package-path "$ROOT" --product gikh -Xswiftc -warnings-as-errors > "$WORK/gbuild.log" 2>&1 \
    || { tail -n 25 "$WORK/gbuild.log"; fail "swift build --product gikh failed in the root package"; }
GBIN="$(swift build --package-path "$ROOT" --show-bin-path 2>/dev/null)" || fail "cannot find the build products directory"
[ -x "$GBIN/gikh" ] || fail "the gikh executable was not built at $GBIN/gikh"

snapshot() {   # snapshot <out-file>: "<sha256> TAB <path>" per file, sorted by path (as W04.6)
    python3 -I - "$ROOT" > "$1" <<'PYTHON'
import hashlib, os, sys
root = sys.argv[1]
rows = []
for dp, dirs, files in os.walk(root):
    dirs[:] = [d for d in dirs if d not in (".git", ".jj", ".build") and not (dp == root and d == ".worktrees")]
    for f in files:
        p = os.path.join(dp, f)
        rel = os.path.relpath(p, root)
        if os.path.islink(p):
            h = "link:" + os.readlink(p)
        else:
            try:
                h = hashlib.sha256(open(p, "rb").read()).hexdigest()
            except OSError as e:
                h = "unreadable:%s" % e.errno
        rows.append((rel, h))
rows.sort()
for rel, h in rows:
    sys.stdout.write("%s\t%s\n" % (h, rel))
PYTHON
}
snapshot "$WORK/before.txt" || fail "cannot snapshot the repository"
[ -s "$WORK/before.txt" ] || fail "the snapshot of the repository is empty"

# The package: the W04 hello-package with its two dependency paths made absolute, and the
# unformatted fixture as its only source.
P="$WORK/pkg"
mkdir -p "$P/Sources/hello" || fail "cannot create $P"
python3 -I - "$B4/hello-package/Package.swift" "$P/Package.swift" "$ROOT" "$B4/wrapper" <<'PYTHON' || exit 1
import sys
src, dst, root, wrapper = sys.argv[1:5]
text = open(src, encoding="utf-8", newline="").read()
for old, new in (('path: "../../../../.."', 'path: "%s"' % root), ('path: "../wrapper"', 'path: "%s"' % wrapper)):
    if text.count(old) != 1:
        print("the W04 hello-package/Package.swift does not contain exactly one %s" % old); sys.exit(1)
    text = text.replace(old, new)
with open(dst, "w", encoding="utf-8", newline="") as f:
    f.write(text)
PYTHON
cp "$B4/hello-package/Package.resolved" "$P/Package.resolved" || fail "cannot copy Package.resolved"
cp "$BAD" "$P/Sources/hello/main.gikh" || fail "cannot copy the unformatted fixture"
python3 -I - "$P/Sources/hello/main.gikh" <<'PYTHON' || exit 1
import sys
text = open(sys.argv[1], encoding="utf-8", newline="").read()
bad = [c for c in text if ord(c) in (0x200F, 0x2066, 0x2067, 0x2068, 0x2069)]
if bad:
    print("the fixture builds/unformatted/main.gikh contains bidi markers; it must have none"); sys.exit(1)
if not text.strip():
    print("the fixture builds/unformatted/main.gikh is empty"); sys.exit(1)
PYTHON
GIVEN="$P/Sources/hello/main.gikh"
REAL="$(python3 -I -c 'import os, sys; print(os.path.realpath(sys.argv[1]))' "$GIVEN")"

# line_check <file> <mode>: mode "prefix" (swift build output) or "exact" (a tool's standard error).
cat > "$WORK/line.py" <<'PYTHON'
import re, sys
log, mode, given, real = sys.argv[1:5]
text = re.sub(r"\x1b\[[0-9;]*m", "", open(log, encoding="utf-8", errors="replace").read())
lines = text.splitlines()
for p in dict.fromkeys((given, real)):
    want = "%s:1:1: error: this file is not in gikh fmt form; run: gikh fmt %s" % (p, p)
    for l in lines:
        if (mode == "prefix" and l.startswith(want)) or (mode == "exact" and l == want):
            print(l); sys.exit(0)
near = [l for l in lines if "gikh fmt" in l or "main.gikh" in l][:3]
print("no line %s '%s:1:1: error: this file is not in gikh fmt form; run: gikh fmt %s' (lines naming the file or gikh fmt: %s)" % (
    "starts with" if mode == "prefix" else "equals", real, real, near or "none"))
sys.exit(1)
PYTHON

# 1. swift build through the plugin must fail with the message.
swift build --package-path "$P" > "$WORK/pkgbuild.log" 2>&1 < /dev/null
status=$?
if [ "$status" -eq 0 ]; then
    tail -n 10 "$WORK/pkgbuild.log"
    fail "swift build of the package with the unformatted main.gikh succeeded; it must fail"
fi
msg="$(python3 -I "$WORK/line.py" "$WORK/pkgbuild.log" prefix "$GIVEN" "$REAL")" \
    || { tail -n 10 "$WORK/pkgbuild.log"; fail "swift build failed, but: $msg"; }
echo "swift build: $msg"

# 2. gikh transpile-for-build: exit 1, the line on standard error, no output files.
mkdir -p "$WORK/out" || fail "cannot create $WORK/out"
"$GBIN/gikh" transpile-for-build "$GIVEN" "$WORK/out/main.swift" > "$WORK/t.out" 2> "$WORK/t.err" < /dev/null
status=$?
[ "$status" -eq 1 ] || { head -n 5 "$WORK/t.err"; fail "gikh transpile-for-build of the unformatted file exited $status, expected 1"; }
msg="$(python3 -I "$WORK/line.py" "$WORK/t.err" exact "$GIVEN" "$REAL")" || { head -n 5 "$WORK/t.err"; fail "gikh transpile-for-build: $msg"; }
[ ! -e "$WORK/out/main.swift" ] || fail "gikh transpile-for-build wrote main.swift for an unformatted file"
[ ! -e "$WORK/out/main.gikhmap" ] || fail "gikh transpile-for-build wrote main.gikhmap for an unformatted file"
echo "transpile-for-build: $msg"

# 3. gikh compile: exit 1, the line, no executable.
mkdir -p "$WORK/cwd" "$WORK/tmp" || fail "cannot create work directories"
(cd "$WORK/cwd" && TMPDIR="$WORK/tmp/" "$GBIN/gikh" compile "$GIVEN" -o "$WORK/x") > "$WORK/c.out" 2> "$WORK/c.err" < /dev/null
status=$?
[ "$status" -eq 1 ] || { head -n 5 "$WORK/c.err"; fail "gikh compile of the unformatted file exited $status, expected 1"; }
msg="$(python3 -I "$WORK/line.py" "$WORK/c.err" exact "$GIVEN" "$REAL")" || { head -n 5 "$WORK/c.err"; fail "gikh compile: $msg"; }
[ ! -e "$WORK/x" ] || fail "gikh compile created an executable for an unformatted file"
echo "compile: $msg"

# 4. Control: a build-form file is accepted.
mkdir -p "$WORK/ctl" || fail "cannot create $WORK/ctl"
"$GBIN/gikh" transpile-for-build "$B4/hello-package/Sources/hello/main.gikh" "$WORK/ctl/main.swift" > "$WORK/k.out" 2> "$WORK/k.err" < /dev/null
status=$?
[ "$status" -eq 0 ] || { head -n 5 "$WORK/k.err"; fail "control: gikh transpile-for-build of the W04 hello-package main.gikh exited $status, expected 0: $(grep -v '^[[:space:]]*$' "$WORK/k.err" | tail -n 1)"; }
[ -s "$WORK/ctl/main.swift" ] || fail "control: gikh transpile-for-build of the W04 hello wrote no main.swift"
echo "control: the W04 hello-package main.gikh is accepted"

# 5. Nothing was written in the repository outside .build/.
snapshot "$WORK/after.txt" || fail "cannot snapshot the repository after the builds"
if ! cmp -s "$WORK/before.txt" "$WORK/after.txt"; then
    first="$(diff "$WORK/before.txt" "$WORK/after.txt" | grep '^[<>]' | head -n 1 | cut -f2-)"
    diff "$WORK/before.txt" "$WORK/after.txt" | head -n 20
    fail "a file outside .build/ was created, changed or removed in the repository: $first"
fi
echo "the unformatted file was rejected by swift build, transpile-for-build and compile with the fmt message; the repository is unchanged"
