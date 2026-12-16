#!/usr/bin/env bash
# Regenerates compiler.txt (the reproducer's compile), attempts.txt (every attempt-*.swift) and run.txt (every
# run-*.swift, built and run) of each task directory beside this script, from a clean scratch copy, so the recorded
# paths are relative. Usage: bash run.sh <scratch-dir-outside-the-tree> [task ids...]
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SCR="${1:?scratch dir}"; shift
IDS="${*:-0059 0060 0092 0093 0094 0095 0099 0107 0127 0128 0129}"
SDK=/Applications/Xcode.app/Contents/Developer/Platforms/MacOSX.platform/Developer/SDKs/MacOSX27.3.sdk
TOOL="Apple Swift version 6.4.4 (swiftlang-6.4.4.3.6 clang-2100.5.3.3), target arm64-apple-macosx27.0, SDK MacOSX27.3.sdk, -swift-version 6"
FLAGS="-sdk $SDK -target arm64-apple-macosx27.0 -swift-version 6 -parse-as-library"
swiftv="$(xcrun swiftc --version 2>&1 | grep -o "Apple Swift version.*")"
[ "$swiftv" = "Apple Swift version 6.4.4 (swiftlang-6.4.4.3.6 clang-2100.5.3.3)" ] || { echo "unexpected toolchain: $swiftv"; exit 1; }
for id in $IDS; do
  D="$SCR/$id"; rm -rf "$D"; mkdir -p "$D"; cp "$HERE/$id"/*.swift "$D"/; cd "$D" || exit 1
  OUT="$HERE/$id"; : > /dev/null
  {
    echo "# $TOOL"
    if [ -f lib.swift ]; then
      echo "\$ xcrun swiftc $FLAGS -module-name Lib -emit-module -emit-module-path Lib.swiftmodule -c lib.swift -o lib.o"
      xcrun swiftc $FLAGS -module-name Lib -emit-module -emit-module-path Lib.swiftmodule -c lib.swift -o lib.o 2>&1
      I="-I ."
    else I=""; fi
    echo "\$ xcrun swiftc $FLAGS -typecheck $I repro.swift"
    xcrun swiftc $FLAGS -typecheck $I repro.swift 2>&1
  } > "$OUT/compiler.txt"
  {
    echo "# $TOOL"
    for f in attempt-*.swift; do
      [ -f "$f" ] || continue
      echo; echo "=== $f"; echo "\$ xcrun swiftc $FLAGS -typecheck $I $f"
      o="$(xcrun swiftc $FLAGS -typecheck $I "$f" 2>&1)"; rc=$?
      [ -n "$o" ] && echo "$o"; echo "[exit $rc]"
    done
  } > "$OUT/attempts.txt"
  sed -i '' "s#$D/##g" "$OUT/compiler.txt" "$OUT/attempts.txt"
  if ls run-*.swift >/dev/null 2>&1; then
    {
      echo "# $TOOL"
      for f in run-*.swift; do
        echo; echo "=== $f"; echo "\$ xcrun swiftc -sdk $SDK -target arm64-apple-macosx27.0 -swift-version 6 $f -o run"
        xcrun swiftc -sdk $SDK -target arm64-apple-macosx27.0 -swift-version 6 "$f" -o run 2>&1 && { echo "\$ ./run"; ./run 2>&1; echo "[exit $?]"; }
      done
    } > "$OUT/run.txt"
  fi
done
