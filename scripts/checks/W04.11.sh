#!/usr/bin/env bash
# name: gikh compile links the built ביבליאָטעק (found next to the tool or given with --bibliotek) and adds the implicit stdlib import; a one-file program with wrapped names runs, programs without them behave as before, a missing library is reported with its remedy (task 0104)
#
# Sections A and B hold under every lookup rule that has an explicit --bibliotek <dir> and a search
# next to the (symlink-resolved) gikh executable. Section C is the part that depends on the rule
# chosen in evidence/W04/0104-tests-report.md section 1: with no library found and no option,
# gikh compile builds as before (no implicit import, no -I/-L) and, if the compiler fails, adds a
# note naming the remedy. Non-GUI; builds only the root package and files under a temporary directory.
set -u
export NO_COLOR=1
fail() { echo "$1"; exit 1; }
ROOT="${GIKH_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
F="$ROOT/Tests/Fixtures/W04/bibliotek-compile"
MAIN="$F/main.gikh"
ERR="$F/error.gikh"
HELLO="$ROOT/Spikes/compile-hello/hello.gikh"
B="$ROOT/Tests/Fixtures/W04/builds"
WRAP="$B/wrapper/Sources/״פרוב־יסוד/יסוד.swift"
for f in "$MAIN" "$ERR" "$F/expected-output.txt" "$HELLO" "$ROOT/Spikes/compile-hello/expected-output.txt" \
    "$B/hello-package/Sources/hello/main.gikh" "$B/hello-package/expected-output.txt" "$WRAP"; do
    [ -s "$f" ] || fail "fixture missing or empty: ${f#$ROOT/}"
done
# The product name, by scalars (the same as the plugin's `bibliotekProduct`).
UMB="$(python3 -I -c 'print("ביבליאָטעק")')"
WORK="$(mktemp -d)" || fail "cannot create a temporary directory"
WORK="$(cd "$WORK" && pwd -P)"
trap 'rm -rf "${WORK:?}"' EXIT
mkdir -p "$WORK/tmp" || fail "cannot create $WORK/tmp"

# --- Build gikh and the library in the root package ---------------------------------------------
swift build --package-path "$ROOT" --product gikh > "$WORK/gbuild.log" 2>&1 \
    || { tail -n 25 "$WORK/gbuild.log"; fail "swift build --product gikh failed in the root package"; }
swift build --package-path "$ROOT" --product "$UMB" > "$WORK/lbuild.log" 2>&1 \
    || { tail -n 25 "$WORK/lbuild.log"; fail "swift build --product $UMB failed in the root package"; }
BIN="$(swift build --package-path "$ROOT" --show-bin-path 2>/dev/null)" || fail "cannot find the root build products directory"
BIN="$(cd "$BIN" && pwd -P)"
[ -x "$BIN/gikh" ] || fail "the gikh executable was not built at $BIN/gikh"
[ -e "$BIN/$UMB.swiftmodule" ] || fail "swift build --product $UMB wrote no $UMB.swiftmodule next to gikh"
[ -f "$BIN/lib$UMB.a" ] || fail "swift build --product $UMB wrote no lib$UMB.a next to gikh"

snapshot() { (cd "$1" && find . -print0 | LC_ALL=C sort -z | xargs -0 shasum 2>&1; find . | LC_ALL=C sort); }
snapshot "$F" > "$WORK/fixture-before.txt"
snapshot "$ROOT/Spikes/compile-hello" > "$WORK/hello-before.txt"

# run <name> <gikh> <args...>: gikh compile in a fresh working directory $WORK/<name>, TMPDIR empty.
run() {
    local name="$1"; shift
    local tool="$1"; shift
    mkdir -p "$WORK/$name" || fail "cannot create $WORK/$name"
    (cd "$WORK/$name" && TMPDIR="$WORK/tmp/" "$tool" compile "$@") > "$WORK/$name.log" 2>&1 < /dev/null
    status=$?
    [ -z "$(ls -A "$WORK/tmp")" ] || { ls -A "$WORK/tmp"; fail "$name: gikh compile left files in TMPDIR"; }
}
# only_out <name>: the working directory holds nothing but out/prog (or nothing at all).
only_out() {
    local listing
    listing="$(cd "$WORK/$1" && find . -mindepth 1 | LC_ALL=C sort | tr '\n' ' ')"
    case "$listing" in
        "./out ./out/prog " | "") ;;
        *) fail "$1: the working directory holds more than out/prog: $listing" ;;
    esac
}
# runs_as <name> <expected-output>: out/prog prints exactly the expected output.
runs_as() {
    [ -x "$WORK/$1/out/prog" ] || { tail -n 15 "$WORK/$1.log"; fail "$1: no executable at out/prog"; }
    "$WORK/$1/out/prog" > "$WORK/$1.run" 2> "$WORK/$1.err" < /dev/null || { cat "$WORK/$1.err"; fail "$1: the program exited with an error"; }
    cmp -s "$WORK/$1.run" "$2" || { diff "$2" "$WORK/$1.run" | head -n 20; fail "$1: the program's output differs from ${2#$ROOT/}"; }
}

# --- A: the library next to the tool -------------------------------------------------------------
# A1: the task's criterion. Uses stdlib names through the implicit import (״שטריקל, ״גאַנץ,
# אָנהענגען, צאָל), `אימפּאָרט ״יסוד`, the variadic דרוקן (task 0095) and a switch over an
# Optional with .קײנס / .עפּעס(לאָז …) (task 0094).
run a1 "$BIN/gikh" "$MAIN" -o out/prog
[ "$status" -eq 0 ] || { tail -n 20 "$WORK/a1.log"; fail "A1: gikh compile of a program with wrapped names exited with $status"; }
runs_as a1 "$F/expected-output.txt"
only_out a1

# A2: through a symlink to the tool, the library is still found next to the real executable.
mkdir -p "$WORK/linkbin" && ln -s "$BIN/gikh" "$WORK/linkbin/gikh" || fail "cannot create the symlink"
run a2 "$WORK/linkbin/gikh" "$MAIN" -o out/prog
[ "$status" -eq 0 ] || { tail -n 20 "$WORK/a2.log"; fail "A2: gikh compile through a symlink to gikh exited with $status"; }
runs_as a2 "$F/expected-output.txt"

# A3: programs without wrapped names behave as before with the library linked: W01.5's hello, and
# W04.7's hello with its own wrapper module passed after --.
run a3 "$BIN/gikh" "$HELLO" -o out/prog
[ "$status" -eq 0 ] || { tail -n 20 "$WORK/a3.log"; fail "A3: hello.gikh does not build with the library linked"; }
runs_as a3 "$ROOT/Spikes/compile-hello/expected-output.txt"
mkdir -p "$WORK/lib" || fail "cannot create $WORK/lib"
xcrun swiftc -parse-as-library -emit-library -static -emit-module -module-name _פרוב_יסוד \
    -emit-module-path "$WORK/lib/_פרוב_יסוד.swiftmodule" "$WRAP" -o "$WORK/lib/lib_פרוב_יסוד.a" \
    > "$WORK/wrap.log" 2>&1 || { tail -n 20 "$WORK/wrap.log"; fail "the wrapper module _פרוב_יסוד does not build with swiftc"; }
run a3b "$BIN/gikh" "$B/hello-package/Sources/hello/main.gikh" -o out/prog -- -I "$WORK/lib" -L "$WORK/lib" -l_פרוב_יסוד
[ "$status" -eq 0 ] || { tail -n 20 "$WORK/a3b.log"; fail "A3: W04.7's hello with its own wrapper does not build with the library linked"; }
runs_as a3b "$B/hello-package/expected-output.txt"

# A4: an error still points at the .gikh line (the implicit-import file moves no line and is never named).
run a4 "$BIN/gikh" "$ERR" -o out/prog
[ "$status" -ne 0 ] || fail "A4: error.gikh compiled although it has a type error"
grep -q "^$ERR:2:[0-9]*: error: " "$WORK/a4.log" || { cat "$WORK/a4.log"; fail "A4: no 'error:' line at error.gikh:2"; }
if grep -E '_GikhImplicitImports|main\.swift' "$WORK/a4.log"; then fail "A4: the diagnostics name a generated file"; fi
[ ! -e "$WORK/a4/out" ] || fail "A4: a failed compile wrote something at -o"

# --- B: an explicit --bibliotek <dir> ------------------------------------------------------------
mkdir -p "$WORK/lone" "$WORK/empty" && cp "$BIN/gikh" "$WORK/lone/gikh" || fail "cannot copy gikh"
# B1: a gikh with no library beside it, given the directory.
run b1 "$WORK/lone/gikh" "$MAIN" -o out/prog --bibliotek "$BIN"
[ "$status" -eq 0 ] || { tail -n 20 "$WORK/b1.log"; fail "B1: gikh compile --bibliotek <bin> exited with $status"; }
runs_as b1 "$F/expected-output.txt"
# B2: a directory without the library is refused before compiling, naming the directory and the remedy.
run b2 "$BIN/gikh" "$MAIN" -o out/prog --bibliotek "$WORK/empty"
[ "$status" -eq 1 ] || { cat "$WORK/b2.log"; fail "B2: --bibliotek <empty dir> exited with $status, not 1"; }
# The directory as /var/… or /private/var/…: the first is a substring of the second.
grep "^gikh: " "$WORK/b2.log" | grep -F "${WORK#/private}/empty" | grep -qF "swift build --product $UMB" \
    || { cat "$WORK/b2.log"; fail "B2: no 'gikh:' line naming the directory and 'swift build --product $UMB'"; }
if grep -q ': error: ' "$WORK/b2.log"; then cat "$WORK/b2.log"; fail "B2: the compiler ran although the library is missing"; fi
[ ! -e "$WORK/b2/out" ] || fail "B2: something was written at -o"

# --- C: no library found, no option (depends on the lookup rule; report section 1) --------------
# C1: a program with wrapped names fails, and a note names the library, the remedy and the option.
run c1 "$WORK/lone/gikh" "$MAIN" -o out/prog
[ "$status" -ne 0 ] || fail "C1: a program with wrapped names compiled without the library"
grep "^gikh: " "$WORK/c1.log" | grep -F "$UMB" | grep -F "swift build --product $UMB" | grep -qF -- "--bibliotek" \
    || { cat "$WORK/c1.log"; fail "C1: no 'gikh:' line naming $UMB, 'swift build --product $UMB' and --bibliotek"; }
[ ! -e "$WORK/c1/out" ] || fail "C1: something was written at -o"
# C2: a program without wrapped names builds as before.
run c2 "$WORK/lone/gikh" "$HELLO" -o out/prog
[ "$status" -eq 0 ] || { tail -n 20 "$WORK/c2.log"; fail "C2: hello.gikh does not build with a gikh that has no library"; }
runs_as c2 "$ROOT/Spikes/compile-hello/expected-output.txt"
if grep -q "^gikh: " "$WORK/c2.log"; then cat "$WORK/c2.log"; fail "C2: a successful compile printed a gikh: line"; fi

# --- Nothing written beside the sources ----------------------------------------------------------
snapshot "$F" > "$WORK/fixture-after.txt"
cmp -s "$WORK/fixture-before.txt" "$WORK/fixture-after.txt" || fail "gikh compile changed files beside the fixture sources"
snapshot "$ROOT/Spikes/compile-hello" > "$WORK/hello-after.txt"
cmp -s "$WORK/hello-before.txt" "$WORK/hello-after.txt" || fail "gikh compile changed files beside hello.gikh"

echo "gikh compile linked $UMB next to the tool, through a symlink and with --bibliotek: the program with wrapped names printed expected-output.txt; both hello programs built and ran with the library linked and without it; errors stay on .gikh lines; a missing library is reported with its remedy"
