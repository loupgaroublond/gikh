#!/bin/bash
# probe.sh <gikh> <probe dir holding gikh-src/ (English, becomes .gikh) and swift/ (stays .swift, may have subdirs)>
# SCRATCH: where probes/mods holds ZzLib built in English (en) and in Mode C (c); WORKSPACE: this repository, built.
G=$1; W=$2; M=${SCRATCH:?}/probes/mods; LIBN=ביבליאָטעק
cd $W && rm -rf eng t c h out && mkdir -p eng t c out
cp -R gikh-src/. eng/; [ -d swift ] && cp -R swift/. eng/
xcrun swiftc $(find eng -name '*.swift') -I $M/en -L $M/en -lZzLib -o out/eng 2>out/eng.err && echo "English prints: $(out/eng)" || { echo "English refused:"; head -3 out/eng.err; }
$G to-yiddish gikh-src -o t >/dev/null 2>&1; [ -d swift ] && cp -R swift/. t/
echo "--- plugin flow: target-facts t -o facts.txt"
$G target-facts t -o facts.txt; echo "facts:"; sed 's/^/    /' facts.txt
for f in $(cd t && find . -name '*.gikh'); do mkdir -p c/$(dirname $f); $G transpile-for-build t/$f c/${f%.gikh}.swift --target-facts facts.txt || echo "transpile-for-build failed $f"; done
(cd t && find . -name '*.swift' -exec cp {} ../c/ \;)
$G implicit-imports c/_GikhImplicitImports.swift $(find t -name '*.gikh')
echo "Mode C lines with drop:"; grep -rh "drop" c --include='*.swift' | grep -v '^#' | sed 's/^/    /'
xcrun swiftc -swift-version 6 $(find c -name '*.swift') -I ${WORKSPACE:?}/.build/debug -L ${WORKSPACE:?}/.build/debug -l$LIBN -I $M/c -L $M/c -lZzLib -o out/c 2>out/c.err && echo "Mode C prints: $(out/c)" || { echo "Mode C refused by swiftc:"; grep error out/c.err | head -3; }
echo "--- to-hybrid flow"
$G to-hybrid t -o h --fallback-report out/report.tsv 2>&1 | grep -v -e warning -e setpgid
find h -name '*.gikhmap' -delete
$G implicit-imports h/_GikhImplicitImports.swift
echo "Mode C lines with drop:"; grep -rh "drop" h --include='*.swift' | grep -v '^#' | sed 's/^/    /'
echo "untranslated rows: $(grep -c untranslated out/report.tsv)"
xcrun swiftc -swift-version 6 $(find h -name '*.swift') -I ${WORKSPACE:?}/.build/debug -L ${WORKSPACE:?}/.build/debug -l$LIBN -I $M/c -L $M/c -lZzLib -o out/h 2>out/h.err && echo "Mode C prints: $(out/h)" || { echo "Mode C refused by swiftc:"; grep error out/h.err | head -3; }
