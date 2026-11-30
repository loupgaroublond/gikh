#!/usr/bin/env bash
# name: gikh compile finds ביבליאָטעק only when every wrapper module is there (an incomplete or empty library is refused, or treated as not found, and never leaks the implicit-imports file name); a Swift.print written by A→B as ״גיך.דרוקן compiles and means Swift's, also next to an own print (task 0120, F2 and F4)
#
# Task 0120 (D-0080 items 3 and 4; evidence/W04/0104-review.md §3 F2, F4). Rules:
# evidence/W09/btoc-tests-report.md §7. Non-GUI; builds only the root package and files under a
# temporary directory. Sections:
#   D (F4): --bibliotek <dir> holding only the umbrella's .swiftmodule and lib….a, or empty files,
#     exits 1 before compiling with a `gikh:` line naming the directory and the missing file; no
#     output line names _GikhImplicitImports. A lone gikh with only those two files beside it treats
#     the library as not found: hello builds, a program with wrapped names fails with the note.
#   E (F2): English `Swift.print(…)` through `gikh to-yiddish`, then `gikh compile` next to the tool:
#     with no import, and in a file that declares its own `print`, the program prints what the
#     English program prints.
set -u
export NO_COLOR=1
fail() { echo "$1"; exit 1; }
ROOT="${GIKH_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
F="$ROOT/Tests/Fixtures/W04/bibliotek-compile"
MAIN="$F/main.gikh"
HELLO="$ROOT/Spikes/compile-hello/hello.gikh"
for f in "$MAIN" "$HELLO" "$ROOT/Spikes/compile-hello/expected-output.txt"; do
    [ -s "$f" ] || fail "fixture missing or empty: ${f#$ROOT/}"
done
UMB="$(python3 -I -c 'print("ביבליאָטעק")')"
SWIFTMOD="$(python3 -I -c 'print("_גיך")')"
WORK="$(mktemp -d)" || fail "cannot create a temporary directory"
WORK="$(cd "$WORK" && pwd -P)"
trap 'rm -rf "${WORK:?}"' EXIT
mkdir -p "$WORK/tmp" || fail "cannot create $WORK/tmp"

swift build --package-path "$ROOT" --product gikh > "$WORK/gbuild.log" 2>&1 \
    || { tail -n 25 "$WORK/gbuild.log"; fail "swift build --product gikh failed in the root package"; }
swift build --package-path "$ROOT" --product "$UMB" > "$WORK/lbuild.log" 2>&1 \
    || { tail -n 25 "$WORK/lbuild.log"; fail "swift build --product $UMB failed in the root package"; }
BIN="$(swift build --package-path "$ROOT" --show-bin-path 2>/dev/null)" || fail "cannot find the root build products directory"
BIN="$(cd "$BIN" && pwd -P)"
[ -x "$BIN/gikh" ] || fail "the gikh executable was not built at $BIN/gikh"
[ -e "$BIN/$UMB.swiftmodule" ] && [ -f "$BIN/lib$UMB.a" ] || fail "the library was not built next to gikh"
[ -e "$BIN/$SWIFTMOD.swiftmodule" ] || fail "the Swift group's wrapper module $SWIFTMOD.swiftmodule is not next to gikh"

# run <name> <gikh> <args...>: gikh compile in a fresh working directory $WORK/<name>, TMPDIR empty.
run() {
    local name="$1"; shift
    local tool="$1"; shift
    mkdir -p "$WORK/$name" || fail "cannot create $WORK/$name"
    (cd "$WORK/$name" && TMPDIR="$WORK/tmp/" "$tool" compile "$@") > "$WORK/$name.log" 2>&1 < /dev/null
    status=$?
    [ -z "$(ls -A "$WORK/tmp")" ] || { ls -A "$WORK/tmp"; fail "$name: gikh compile left files in TMPDIR"; }
}
no_leak() {
    if grep -q '_GikhImplicitImports' "$WORK/$1.log"; then cat "$WORK/$1.log"; fail "$1: an output line names _GikhImplicitImports"; fi
}

# --- D (F4): an incomplete library -----------------------------------------------------------------
# D1: only the umbrella's two files.
mkdir -p "$WORK/partial" || fail "cannot create $WORK/partial"
cp -R "$BIN/$UMB.swiftmodule" "$WORK/partial/" && cp "$BIN/lib$UMB.a" "$WORK/partial/" || fail "cannot copy the umbrella's files"
run d1 "$BIN/gikh" "$MAIN" -o out/prog --bibliotek "$WORK/partial"
no_leak d1
[ "$status" -eq 1 ] || { cat "$WORK/d1.log"; fail "D1: --bibliotek <dir without the wrapper modules> exited with $status, not 1"; }
grep "^gikh: " "$WORK/d1.log" | grep -F "${WORK#/private}/partial" | grep -qF "$SWIFTMOD.swiftmodule" \
    || { cat "$WORK/d1.log"; fail "D1: no 'gikh:' line naming the directory and the missing $SWIFTMOD.swiftmodule"; }
if grep -q ': error: ' "$WORK/d1.log"; then cat "$WORK/d1.log"; fail "D1: the compiler ran although the library is incomplete"; fi
[ ! -e "$WORK/d1/out" ] || fail "D1: something was written at -o"
# D1b: the review's reproduction, a program with a wrapped stdlib name and no import (A→B of
# English): the compile must not run, so the implicit file cannot be named.
mkdir -p "$WORK/noimp/en" || fail "cannot create $WORK/noimp"
printf 'let s = "abc"\nprint(s.count)\n' > "$WORK/noimp/en/noimp.swift"
"$BIN/gikh" to-yiddish "$WORK/noimp/en/noimp.swift" -o "$WORK/noimp/yi" > "$WORK/noimp.ab.log" 2>&1 \
    || { cat "$WORK/noimp.ab.log"; fail "D1b: gikh to-yiddish of noimp.swift failed"; }
NOIMP="$(find "$WORK/noimp/yi" -name "*.gikh" | head -n 1)"
[ -n "$NOIMP" ] || fail "D1b: gikh to-yiddish wrote no .gikh"
run d1b "$BIN/gikh" "$NOIMP" -o out/prog --bibliotek "$WORK/partial"
no_leak d1b
[ "$status" -eq 1 ] || { cat "$WORK/d1b.log"; fail "D1b: --bibliotek <dir without the wrapper modules> exited with $status, not 1"; }
[ ! -e "$WORK/d1b/out" ] || fail "D1b: something was written at -o"

# D2: every module present by name, but the archive is empty.
mkdir -p "$WORK/hollow" || fail "cannot create $WORK/hollow"
for module in "$BIN"/*.swiftmodule; do cp -R "$module" "$WORK/hollow/" || fail "cannot copy $module"; done
: > "$WORK/hollow/lib$UMB.a"
run d2 "$BIN/gikh" "$MAIN" -o out/prog --bibliotek "$WORK/hollow"
no_leak d2
[ "$status" -eq 1 ] || { cat "$WORK/d2.log"; fail "D2: --bibliotek <dir with an empty lib$UMB.a> exited with $status, not 1"; }
grep "^gikh: " "$WORK/d2.log" | grep -qF "${WORK#/private}/hollow" \
    || { cat "$WORK/d2.log"; fail "D2: no 'gikh:' line naming the directory"; }
[ ! -e "$WORK/d2/out" ] || fail "D2: something was written at -o"

# D3: a lone gikh with only the umbrella's two files beside it: the library is not found.
mkdir -p "$WORK/lone" || fail "cannot create $WORK/lone"
cp "$BIN/gikh" "$WORK/lone/gikh" && cp -R "$BIN/$UMB.swiftmodule" "$WORK/lone/" && cp "$BIN/lib$UMB.a" "$WORK/lone/" \
    || fail "cannot set up the lone gikh"
run d3a "$WORK/lone/gikh" "$HELLO" -o out/prog
no_leak d3a
[ "$status" -eq 0 ] || { tail -n 20 "$WORK/d3a.log"; fail "D3: hello does not build with an incomplete library beside gikh"; }
"$WORK/d3a/out/prog" > "$WORK/d3a.run" 2>&1 < /dev/null && cmp -s "$WORK/d3a.run" "$ROOT/Spikes/compile-hello/expected-output.txt" \
    || fail "D3: hello's output differs"
run d3b "$WORK/lone/gikh" "$MAIN" -o out/prog
no_leak d3b
[ "$status" -ne 0 ] || fail "D3: a program with wrapped names compiled although the library beside gikh is incomplete"
grep "^gikh: " "$WORK/d3b.log" | grep -F "$UMB" | grep -qF -- "--bibliotek" \
    || { cat "$WORK/d3b.log"; fail "D3: no 'gikh:' note naming $UMB and --bibliotek"; }

# --- E (F2): Swift.print through A→B and B→C -------------------------------------------------------
mkdir -p "$WORK/e/en" || fail "cannot create $WORK/e"
printf 'Swift.print("a", "b", separator: "-")\n' > "$WORK/e/en/qualified.swift"
printf 'func print(_ x: Int) {\n    Swift.print("own", x)\n}\nprint(1)\n' > "$WORK/e/en/own.swift"
printf 'a-b\n' > "$WORK/e/qualified.out"
printf 'own 1\n' > "$WORK/e/own.out"
for name in qualified own; do
    swiftc -swift-version 6 "$WORK/e/en/$name.swift" -o "$WORK/e/$name.en" > "$WORK/e/$name.en.log" 2>&1 \
        || { cat "$WORK/e/$name.en.log"; fail "E: the English $name.swift does not compile"; }
    "$WORK/e/$name.en" | cmp -s - "$WORK/e/$name.out" || fail "E: the English $name.swift prints something else"
    "$BIN/gikh" to-yiddish "$WORK/e/en/$name.swift" -o "$WORK/e/yi-$name" > "$WORK/e/$name.ab.log" 2>&1 \
        || { cat "$WORK/e/$name.ab.log"; fail "E: gikh to-yiddish of $name.swift failed"; }
    gikhfile="$(find "$WORK/e/yi-$name" -name "*.gikh" | head -n 1)"
    [ -n "$gikhfile" ] || fail "E: gikh to-yiddish wrote no .gikh for $name.swift"
    mv "$gikhfile" "$WORK/e/$name.gikh" || fail "E: cannot move $gikhfile"
    run "e-$name" "$BIN/gikh" "$WORK/e/$name.gikh" -o out/prog
    no_leak "e-$name"
    [ "$status" -eq 0 ] || { cat "$WORK/e/$name.gikh"; tail -n 20 "$WORK/e-$name.log"; fail "E: A→B's $name.gikh does not compile through gikh compile"; }
    "$WORK/e-$name/out/prog" > "$WORK/e/$name.run" 2>&1 < /dev/null || fail "E: $name: the program exited with an error"
    cmp -s "$WORK/e/$name.run" "$WORK/e/$name.out" || { cat "$WORK/e/$name.run"; fail "E: $name prints something other than the English program"; }
done

echo "an incomplete or empty ביבליאָטעק is refused or not found, without naming the implicit file; Swift.print written by A→B compiles and keeps its meaning, also next to an own print"
