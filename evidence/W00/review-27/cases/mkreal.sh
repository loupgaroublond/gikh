#!/bin/bash
# mkreal.sh <case dir>: a/ and c/ compiled against the real library products, as parity.sh does; then orig, patched, fixed.
S=$S
d="$(cd "$1" && pwd)" || exit 1; [ -n "$d" ] || exit 1; b="$d/build"; mkdir -p "$b"
GBIN=$S/root/.build/out/Products/Debug
SDK="$(xcrun --sdk macosx --show-sdk-path)"
FL=(-sdk "$SDK" -target arm64-apple-macosx27.0 -swift-version 6 -I "$GBIN")
cp $S/keep/viewer/c/_GikhImplicitImports.swift "$d/c/"
for m in a c; do up=$(echo $m | tr ac AC)
  ( cd "$d/$m" && xcrun swiftc -emit-sil "${FL[@]}" -module-name App -parse-as-library -g -Xllvm -sil-print-debuginfo -wmo *.swift -o "$b/$up.sil" ) > "$b/$up.err" 2>&1 || { echo "$up FAILED"; grep error: "$b/$up.err" | head -5; exit 1; }
done
( cd "$d/c" && xcrun swiftc -emit-silgen "${FL[@]}" -module-name App -parse-as-library -g -Xllvm -sil-print-debuginfo -wmo *.swift -o "$b/C.raw.sil" ) > "$b/Craw.err" 2>&1 || { echo "Craw FAILED"; exit 1; }
for v in orig.py patched.py fixed.py; do for mode in resolution witness; do
  if [ "$v" = orig.py ]; then raw=""; else raw="$b/C.raw.sil"; fi
  python3 -I $S/v/$v $mode "$d/a" "$b/A.sil" "$d/c" "$b/C.sil" "$b/out-$v-$mode.txt" 1 $raw > "$b/stdout-$v-$mode.txt" 2>&1
  rc=$?; echo "$(basename $d) $v $mode exit=$rc :: $(tail -n 1 "$b/stdout-$v-$mode.txt" | cut -c1-300)"
done; done
