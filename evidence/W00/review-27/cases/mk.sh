#!/bin/bash
# mk.sh <case dir> [variants...] : builds Orig, Wrap, A.sil, C.sil, C.raw.sil and runs the helper variants in both modes.
# Case dir: Orig.swift, Wrap.swift, a/*.swift, c/*.swift. Optional file WRAP_TARGET with a deployment target for Wrap.
S=$S
d="$(cd "$1" && pwd)" || exit 1; [ -n "$d" ] || exit 1; shift
SDK="$(xcrun --sdk macosx --show-sdk-path)"
T=arm64-apple-macosx27.0
WT=$T; [ -f "$d/WRAP_TARGET" ] && WT="$(cat "$d/WRAP_TARGET")"
b="$d/build"; mkdir -p "$b"
( cd "$d" && xcrun swiftc -sdk "$SDK" -target $WT -swift-version 6 -parse-as-library -emit-module -module-name Orig -emit-module-path "$b/Orig.swiftmodule" Orig.swift -emit-object -o "$b/Orig.o" ) > "$b/orig.err" 2>&1 || { echo "ORIG FAILED"; cat "$b/orig.err"; exit 1; }
( cd "$d" && xcrun swiftc -sdk "$SDK" -target $WT -swift-version 6 -parse-as-library -emit-module -module-name Wrap -I "$b" -emit-module-path "$b/Wrap.swiftmodule" Wrap.swift -emit-object -o "$b/Wrap.o" ) > "$b/wrap.err" 2>&1 || { echo "WRAP FAILED"; cat "$b/wrap.err"; exit 1; }
for m in a c; do
  up=$(echo $m | tr ac AC)
  ( cd "$d/$m" && xcrun swiftc -emit-sil -sdk "$SDK" -target $T -swift-version 6 -I "$b" -module-name App -parse-as-library -g -Xllvm -sil-print-debuginfo -wmo *.swift -o "$b/$up.sil" ) > "$b/$up.err" 2>&1 || { echo "$up FAILED"; cat "$b/$up.err"; exit 1; }
done
( cd "$d/c" && xcrun swiftc -emit-silgen -sdk "$SDK" -target $T -swift-version 6 -I "$b" -module-name App -parse-as-library -g -Xllvm -sil-print-debuginfo -wmo *.swift -o "$b/C.raw.sil" ) > "$b/Craw.err" 2>&1 || { echo "Craw FAILED"; cat "$b/Craw.err"; exit 1; }
[ $# -gt 0 ] || set -- orig.py patched.py
for v in "$@"; do for mode in resolution witness; do
  if [ "$v" = orig.py ]; then raw=""; else raw="$b/C.raw.sil"; fi
  python3 -I $S/v/$v $mode "$d/a" "$b/A.sil" "$d/c" "$b/C.sil" "$b/out-$v-$mode.txt" 1 $raw > "$b/stdout-$v-$mode.txt" 2>&1
  rc=$?; echo "$(basename $d) $v $mode exit=$rc :: $(tail -n 1 "$b/stdout-$v-$mode.txt" | cut -c1-330)"
done; done
