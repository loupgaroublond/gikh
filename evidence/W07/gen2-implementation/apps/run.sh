#!/usr/bin/env bash
# Per-app measurement (the design agent's method, evidence/W09/design-report.md item 2):
# to-yiddish, to-english, cmp, verify, to-hybrid, then a per-file type check of Mode C.
# usage: run.sh <gikh binary> <label> <library dir (-I)> [facts]
set -u
G=$1; LABEL=$2; B=$3; FACTS=${4:-}
S=/Users/yankee/.claude/jobs/7b2fa5e1/tmp/impl-gen2/apps
M=/Users/yankee/Documents/Projects/gikh/.mode-a
SDK=$(xcrun --sdk macosx --show-sdk-path)
X=/Applications/Xcode.app/Contents/Developer
total=0
for a in cli swiftui charts swiftdata viewer; do
  case $a in cli) mod=TextTool;; swiftui) mod=RecipeBook;; charts) mod=WeatherCharts;; swiftdata) mod=Library;; viewer) mod=GikhViewer;; esac
  W=$S/out-$LABEL/$a; rm -rf $W; mkdir -p $W/proj
  [ -f $M/$a/לעקסיקאן.yaml ] && cp $M/$a/לעקסיקאן.yaml $W/proj/
  cd $W
  $G to-yiddish $M/$a/Sources -o b --project proj --module $mod > ty.out 2> ty.err; ty=$?
  $G to-english b -o c --project proj --module $mod > te.out 2> te.err; te=$?
  n=0; ok=0
  for f in $(cd $M/$a/Sources && find . -name '*.swift'); do n=$((n+1)); cmp -s $M/$a/Sources/$f c/$f && ok=$((ok+1)) || echo "DIFF $a $f"; done
  $G verify b > verify.out 2>&1; v=$?
  if [ -n "$FACTS" ]; then
    $G target-facts b -o facts.txt > tf.out 2>&1; tf=$?
    $G to-hybrid b -o h --target-facts facts.txt --fallback-report report.tsv > hy.out 2> hy.err; hy=$?
  else
    tf=-; $G to-hybrid b -o h > hy.out 2> hy.err; hy=$?
  fi
  mkdir -p tc; cp h/*.swift tc/; $G implicit-imports tc/_GikhImplicitImports.swift
  extra=""; [ $a = cli ] || extra="-parse-as-library"
  cd tc; : > ../tcpf.log
  for f in *.swift; do
    xcrun swift-frontend -frontend -typecheck -external-plugin-path $X/Platforms/MacOSX.platform/Developer/usr/lib/swift/host/plugins#$X/Platforms/MacOSX.platform/Developer/usr/bin/swift-plugin-server -external-plugin-path $X/Platforms/MacOSX.platform/Developer/usr/local/lib/swift/host/plugins#$X/Platforms/MacOSX.platform/Developer/usr/bin/swift-plugin-server -in-process-plugin-server-path $X/Toolchains/XcodeDefault.xctoolchain/usr/lib/swift/host/libSwiftInProcPluginServer.dylib -plugin-path $X/Toolchains/XcodeDefault.xctoolchain/usr/lib/swift/host/plugins -plugin-path $X/Toolchains/XcodeDefault.xctoolchain/usr/local/lib/swift/host/plugins $extra -swift-version 6 -module-name App -sdk $SDK -I $B -target arm64-apple-macosx27.0 -primary-file $f $(ls *.swift | grep -vx "$f") >> ../tcpf.log 2>&1
  done
  cd ..
  grep -E '^/.*: error:' tcpf.log | sed 's#^.*/b/##' | sort -u > tcpf-errors.txt
  e=$(wc -l < tcpf-errors.txt | tr -d ' ')
  total=$((total+e))
  echo "$a: files $n ty=$ty te=$te exact $ok/$n verify=$v ($(tail -n1 verify.out)) facts=$tf hybrid=$hy warn=$(grep -c warning: ty.err) errors=$e"
done
echo "total errors: $total"
