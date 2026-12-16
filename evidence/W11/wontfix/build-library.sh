#!/usr/bin/env bash
# Task 0229: builds the generated ביבליאָטעק wrapper modules that the behaviour proofs need, straight from
# Sources/ביבליאָטעק/ with swiftc (no SwiftPM, no gikh build), the way Package.swift configures them (language mode 5
# except ״אָביעקטיװ־צע). Output: <out>/lib/*.swiftmodule and <out>/lib/*.o. Usage: build-library.sh <out-dir>
set -eu
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/../../.." && pwd)"
OUT="${1:?output dir}"; mkdir -p "$OUT/lib"; cd "$OUT/lib"
SDK=/Applications/Xcode.app/Contents/Developer/Platforms/MacOSX.platform/Developer/SDKs/MacOSX27.3.sdk
# target name | language mode
for spec in "״גיך|5" "״אָביעקטיװ־צע|6" "״באַאָבאַכטונג|5" "״יסוד|5" "״קערן־גראַפֿיק|5" \
            "״אײנהײטלעך־טיפּ־אידענטיפֿיקאַטאָרן|5" "״סימבאָלן|5" "״גיך־ו״י|5" "״גיך־דאַטן|5"; do
  t="${spec%|*}"; mode="${spec#*|}"
  m="$(printf '%s' "$t" | sed -e 's/״/_/g' -e 's/־/_/g')"
  xcrun swiftc -sdk "$SDK" -target arm64-apple-macosx27.0 -swift-version "$mode" -parse-as-library \
    -module-name "$m" -emit-module -emit-module-path "$m.swiftmodule" -I . -c "$ROOT/Sources/ביבליאָטעק/$t/$t.swift" -o "$m.o" 2>&1 | grep -E "error" | head -5
  [ -f "$m.o" ] || { echo "build of $m failed"; exit 1; }
done
ls *.o | tr '\n' ' '; echo
