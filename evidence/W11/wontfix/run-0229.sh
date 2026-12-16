#!/usr/bin/env bash
# Task 0229: regenerates the recorded outputs of the behaviour proofs, from a clean scratch copy, so that the recorded paths
# are relative. Builds the generated wrapper modules first (build-library.sh). Nothing is shown on screen, no app is launched.
# Usage: bash run-0229.sh <scratch-dir-outside-the-tree> [ids from 0098 0099 0100 0168]
#   0098: compiler.txt attempts.txt expansion.txt run.txt entry.txt   0099: behaviour.txt attempts-0229.txt
#   0100: compiler.txt attempts.txt run.txt                            0168: run.txt attempts.txt
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SCR="${1:?scratch dir}"; shift
IDS="${*:-0098 0099 0100 0168}"
SDK=/Applications/Xcode.app/Contents/Developer/Platforms/MacOSX.platform/Developer/SDKs/MacOSX27.3.sdk
TOOL="Apple Swift version 6.4.4 (swiftlang-6.4.4.3.6 clang-2100.5.3.3), target arm64-apple-macosx27.0, SDK MacOSX27.3.sdk, -swift-version 6"
FLAGS="-sdk $SDK -target arm64-apple-macosx27.0 -swift-version 6"
swiftv="$(xcrun swiftc --version 2>&1 | grep -o "Apple Swift version.*")"
[ "$swiftv" = "Apple Swift version 6.4.4 (swiftlang-6.4.4.3.6 clang-2100.5.3.3)" ] || { echo "unexpected toolchain: $swiftv"; exit 1; }
mkdir -p "$SCR"; SCR="$(cd "$SCR" && pwd)"
bash "$HERE/build-library.sh" "$SCR/out" >/dev/null || exit 1

# rec <file> <cmd...>: prints "$ cmd" then its combined output (and the exit status of a failing command)
rec() { echo "\$ $*"; "$@" 2>&1; local rc=$?; [ $rc -ne 0 ] && echo "[exit $rc]"; return 0; }
recx() { echo "\$ $1"; bash -c "$1" 2>&1; local rc=$?; [ $rc -ne 0 ] && echo "[exit $rc]"; return 0; }
setup() { D="$SCR/$1"; rm -rf "$D"; mkdir -p "$D"; cp -R "$HERE/$1"/. "$D"/; ln -s "$SCR/out/lib" "$D/wrappers"; cd "$D" || exit 1; OUT="$HERE/$1"; }
trim() { sed -i '' -e "s#$SCR/##g" -e "s#$D/##g" "$@"; }
LIBMOD="xcrun swiftc $FLAGS -parse-as-library -module-name Lib -emit-module -emit-module-path Lib.swiftmodule -c lib.swift -o Lib.o"

for id in $IDS; do
  setup "$id"
  case "$id" in
  0168)
    { echo "# $TOOL"
      for O in -Onone -O; do
        echo; echo "=== repro.swift at $O"
        recx "xcrun swiftc $FLAGS $O -I wrappers repro.swift wrappers/*.o -o run"; echo "\$ ./run"; ./run 2>&1; echo "[exit $?]"
      done; } > "$OUT/run.txt"
    { echo "# $TOOL"
      echo; echo "=== attempt-1-static-constant.swift (builds and runs)"
      recx "xcrun swiftc $FLAGS -I wrappers attempt-1-static-constant.swift wrappers/*.o -o a1"; echo "\$ ./a1"; ./a1 2>&1; echo "[exit $?]"
      echo; echo "=== attempt-2-static-as-function.swift"
      recx "xcrun swiftc $FLAGS -I wrappers -typecheck attempt-2-static-as-function.swift"; } > "$OUT/attempts.txt"
    trim "$OUT/run.txt" "$OUT/attempts.txt" ;;
  0099)
    { echo "# $TOOL"
      for O in -Onone -O; do
        echo; echo "=== repro-behaviour.swift at $O"
        recx "xcrun swiftc $FLAGS $O repro-behaviour.swift -o run"; echo "\$ ./run"; ./run 2>&1; echo "[exit $?]"
      done; } > "$OUT/behaviour.txt"
    { echo "# $TOOL"
      echo; echo "=== alt-static-selector.swift (builds and runs)"
      recx "xcrun swiftc $FLAGS alt-static-selector.swift -o a3"; echo "\$ ./a3"; ./a3 2>&1; echo "[exit $?]"; } > "$OUT/attempts-0229.txt"
    trim "$OUT/behaviour.txt" "$OUT/attempts-0229.txt" ;;
  0100)
    xcrun swiftc $FLAGS -parse-as-library -module-name PredLib -emit-module -emit-module-path PredLib.swiftmodule -c plib.swift -o plib.o || exit 1
    { echo "# $TOOL"; recx "xcrun swiftc $FLAGS -parse-as-library -typecheck -I . -I wrappers repro.swift"; } > "$OUT/compiler.txt"
    { echo "# $TOOL"
      for f in attempt-1-control-english-method attempt-2-contains-method; do
        echo; echo "=== $f.swift"; recx "xcrun swiftc $FLAGS -parse-as-library -typecheck -I . -I wrappers $f.swift"; done; } > "$OUT/attempts.txt"
    { echo "# $TOOL"
      for O in -Onone -O; do
        echo; echo "=== run-properties.swift at $O"
        recx "xcrun swiftc $FLAGS $O -I . -I wrappers run-properties.swift plib.o wrappers/*.o -o run"; echo "\$ ./run"; ./run 2>&1; echo "[exit $?]"
      done; } > "$OUT/run.txt"
    trim "$OUT/compiler.txt" "$OUT/attempts.txt" "$OUT/run.txt" ;;
  0098)
    xcrun swiftc $FLAGS -parse-as-library -module-name Lib -emit-module -emit-module-path Lib.swiftmodule -c lib.swift -o Lib.o || exit 1
    { echo "# $TOOL"; recx "xcrun swiftc $FLAGS -parse-as-library -typecheck repro.swift"; } > "$OUT/compiler.txt"
    { echo "# $TOOL"
      echo; echo "=== attempt-1-typealias.swift"; recx "xcrun swiftc $FLAGS -parse-as-library -typecheck attempt-1-typealias.swift"
      for f in attempt-2-original-name attempt-3-yiddish-model attempt-4-typealias-attribute; do
        echo; echo "=== $f.swift (expansion of the model macro)"
        recx "xcrun swiftc $FLAGS -parse-as-library -typecheck -I . $f.swift -Xfrontend -dump-macro-expansions 2>&1 | grep -E 'PropertyMetadata\\(|error:'"
      done; } > "$OUT/attempts.txt"
    { echo "# $TOOL"
      echo "=== entry-route (main.swift calling the type) against @main"
      recx "xcrun swiftc $FLAGS -parse-as-library run-entry-attributed.swift -o e1"; recx "xcrun swiftc $FLAGS entry-route/a.swift entry-route/main.swift -o e2"
      echo "\$ ./e1"; A="$(./e1 2>&1)"; echo "$A"; echo "\$ ./e2"; B="$(./e2 2>&1)"; echo "$B"
      [ "$A" != "$B" ] && echo "DIFFERENT: the main.swift route runs an async main off the main thread; @main runs it on the main thread"; } > "$OUT/entry.txt"
    { echo "# $TOOL"
      echo "=== the English control and the Yiddish attribute under the English @Model"
      recx "xcrun swiftc $FLAGS -parse-as-library -typecheck control-attribute.swift -Xfrontend -dump-macro-expansions 2>&1 | grep 'PropertyMetadata('"
      recx "xcrun swiftc $FLAGS -parse-as-library -typecheck -I . repro-attribute.swift -Xfrontend -dump-macro-expansions 2>&1 | grep 'PropertyMetadata('"
      E="$(xcrun swiftc $FLAGS -parse-as-library -typecheck control-attribute.swift -Xfrontend -dump-macro-expansions 2>&1 | grep 'PropertyMetadata(' | sed -E 's/.*(metadata: .*)[)]$/\1/')"
      Y="$(xcrun swiftc $FLAGS -parse-as-library -typecheck -I . repro-attribute.swift -Xfrontend -dump-macro-expansions 2>&1 | grep 'PropertyMetadata(' | sed -E 's/.*(metadata: .*)[)]$/\1/')"
      [ "$E" != "$Y" ] && echo "DIFFERENT: the expansion of @Model for repro-attribute.swift has \`$Y\` where the English attribute gives \`$E\`: the unique constraint is lost"; } > "$OUT/expansion.txt"
    { echo "# $TOOL"
      for O in -Onone -O; do
        echo; echo "=== run-members.swift at $O"
        recx "xcrun swiftc $FLAGS $O -I . run-members.swift Lib.o -o run"; echo "\$ ./run"; ./run 2>&1; echo "[exit $?]"
      done; } > "$OUT/run.txt"
    trim "$OUT/compiler.txt" "$OUT/attempts.txt" "$OUT/entry.txt" "$OUT/expansion.txt" "$OUT/run.txt" ;;
  esac
done
