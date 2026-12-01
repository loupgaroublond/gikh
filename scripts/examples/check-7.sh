#!/usr/bin/env bash
# name: W09x.7: xcodebuild with warnings as errors builds the product from the .gikh files
# W09x.7 (docs/w09-test-plan.md §2.2), no GUI: xcodebuild with warnings as errors builds the
# product from the .gikh sources.
# - Never an incremental no-op (review M4): when an earlier build is there, the app target's own
#   intermediates and product are deleted first (the packages' builds are kept), and the log must
#   then show Swift compile lines.
# - scripts/examples/build.sh <app> mode-b exits 0 and the log has `** BUILD SUCCEEDED **`; the
#   compile lines carry -warnings-as-errors; SWIFT_TREAT_WARNINGS_AS_ERRORS is YES for the built
#   target as xcodebuild -showBuildSettings resolves it (review S6: base, configs, project, target).
# - No `warning:` line except Xcode's own appintentsmetadataprocessor "Metadata extraction skipped"
#   (W04.4b's allow-list); so no "no rule to process file … .gikh" (D-0031).
# - The product exists under Examples/<app>/.build, and its name has no Latin letter (Q3: b–e a
#   Yiddish .app, a the Yiddish executable).
# - The .gikh files were compiled: for every .gikh source a generated .swift under .build/DerivedData
#   starts `#sourceLocation(file: "<that .gikh>", line: 1)`, at least one imports a wrapper module
#   (`import _…`), and each one's bytes after the first line equal `gikh to-hybrid` of the same file.
# - The tree is unchanged by the build and nothing exists outside .build/ (W04.6).
# Evidence: build.log, product path. Usage: check-7.sh <app>
export NO_COLOR=1  # task 0111, D-0076 (lib.sh sets it too)
W09_CHECK_NUMBER=7
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
w09_init "${1:-}"
require_converted
build_gikh
tree_state() {  # every file under Examples/<app> outside .build/, with its hash
    (cd "$EX" && find . -name .build -prune -o -type f -print0 | sort -z | xargs -0 shasum -a 256)
}
before="$(tree_state)"
command -v xcodegen > /dev/null || fail "xcodegen is not installed"
SETTINGS="$EX/.build/build-settings-mode-b.json"
# Review M4: never an incremental build that compiles nothing. When an earlier build is there, the
# app target's own intermediates (PROJECT_TEMP_DIR) and its product are deleted first; the
# packages' builds (SourcePackages, their intermediates) are kept. Then the build must compile.
if [ -f "$SETTINGS" ]; then
    python3 -I - "$SETTINGS" "$EX/.build/DerivedData" > "$WORK/stale.txt" <<'PYTHON' || fail "cannot read the earlier build's settings ($SETTINGS)"
import json, os, sys
settings, dd = sys.argv[1], os.path.realpath(sys.argv[2])
for entry in json.load(open(settings, encoding="utf-8")):
    s = entry["buildSettings"]
    for p in (s.get("PROJECT_TEMP_DIR"), os.path.join(s.get("TARGET_BUILD_DIR", ""), s.get("FULL_PRODUCT_NAME", ""))):
        if p and s.get("FULL_PRODUCT_NAME"):
            r = os.path.realpath(p)
            if not r.startswith(dd + os.sep):
                print("OUTSIDE " + r); sys.exit(1)
            print(r)
PYTHON
    while IFS= read -r stale; do
        case "$stale" in "$(cd "$EX/.build/DerivedData" 2>/dev/null && pwd -P)"/*) rm -rf "${stale:?}" ;; *) fail "refusing to delete $stale (not under Examples/$APP/.build/DerivedData)" ;; esac
    done < "$WORK/stale.txt"
    rm -f "$SETTINGS"
fi

bash "$W09_EXAMPLES_DIR/build.sh" "$APP" mode-b > "$WORK/build.log" 2>&1 < /dev/null
status=$?
cp "$WORK/build.log" "$EVID/build.log"
[ "$status" -eq 0 ] || { tail -n 30 "$WORK/build.log"; fail "build.sh $APP mode-b failed: $(grep -v '^[[:space:]]*$' "$WORK/build.log" | tail -n 1)"; }
grep -q '\*\* BUILD SUCCEEDED \*\*' "$WORK/build.log" || fail "the xcodebuild log has no '** BUILD SUCCEEDED **'"
grep -qE '(swift-frontend|swiftc) .*-module-name' "$WORK/build.log" \
    || fail "the build compiled nothing (no Swift compile line), although the app's intermediates were deleted first"
grep -q -e '-warnings-as-errors' "$WORK/build.log" || fail "the build's compile lines do not carry -warnings-as-errors"
# Review S6: the setting as Xcode resolves it for the target built (base, configs, project or target).
[ -f "$SETTINGS" ] || fail "build.sh saved no build settings ($SETTINGS)"
TARGET_WAE="$(python3 -I - "$SETTINGS" <<'PYTHON'
import json, sys
entries = json.load(open(sys.argv[1], encoding="utf-8"))
apps = [e for e in entries if e["buildSettings"].get("PRODUCT_TYPE", "").startswith("com.apple.product-type.") and e["buildSettings"].get("FULL_PRODUCT_NAME")]
print(" ".join("%s=%s" % (e["target"], e["buildSettings"].get("SWIFT_TREAT_WARNINGS_AS_ERRORS", "unset")) for e in apps))
PYTHON
)"
case " $TARGET_WAE" in *=YES*) ;; *) fail "the built target does not have SWIFT_TREAT_WARNINGS_AS_ERRORS = YES (xcodebuild -showBuildSettings: ${TARGET_WAE:-nothing})" ;; esac
case " $TARGET_WAE" in *=NO*|*=unset*) fail "SWIFT_TREAT_WARNINGS_AS_ERRORS is not YES for every built target: $TARGET_WAE" ;; esac
echo "SWIFT_TREAT_WARNINGS_AS_ERRORS as built: $TARGET_WAE" | tee -a "$EVID/build.log"
python3 -I - "$WORK/build.log" <<'PYTHON' || exit 1
import re, sys
text = re.sub(r"\x1b\[[0-9;]*m", "", open(sys.argv[1], encoding="utf-8", errors="replace").read())
bad = [l.strip() for l in text.splitlines()
       if "warning:" in l and not ("appintentsmetadataprocessor" in l and "warning: Metadata extraction skipped" in l)]
for l in bad[:5]:
    print(l[:300])
if bad:
    print("the xcodebuild output has %d 'warning:' lines other than the allowed Xcode note; first: %s" % (len(bad), bad[0][:200]))
    sys.exit(1)
PYTHON
PRODUCT="$(grep -v '^[[:space:]]*$' "$WORK/build.log" | tail -n 1)"
[ -e "$PRODUCT" ] || fail "the last line of build.sh is not an existing product: $PRODUCT"
case "$APP" in
    cli) [ -f "$PRODUCT" ] && [ -x "$PRODUCT" ] || fail "the cli's product is not an executable file: $PRODUCT" ;;
    *) case "$PRODUCT" in *.app) [ -d "$PRODUCT" ] ;; *) false ;; esac || fail "the product is not a .app: $PRODUCT" ;;
esac
python3 -I -c 'import sys,os,unicodedata as u; n=os.path.basename(sys.argv[1]).rsplit(".app",1)[0]; sys.exit(1 if any(c.isalpha() and "LATIN" in u.name(c,"") for c in n) else 0)' "$PRODUCT" \
    || fail "the product name has Latin letters (Q3: Yiddish product names): $(basename "$PRODUCT")"
echo "product: $PRODUCT" | tee -a "$EVID/build.log"

# The .gikh files were compiled, and what was compiled is to-hybrid's Mode C.
"$GIKH" to-hybrid "$EX/Sources" -o "$WORK/c" > "$WORK/hybrid.log" 2>&1 || { cat "$WORK/hybrid.log"; fail "gikh to-hybrid of Examples/$APP/Sources failed"; }
python3 -I - "$EX/.build/DerivedData" "$EX/Sources" "$WORK/c" <<'PYTHON' || exit 1
import os, re, sys, unicodedata
dd, src, modec = sys.argv[1:4]
def norm(p):
    return unicodedata.normalize("NFC", os.path.realpath(p))
generated = {}
for dp, _d, files in os.walk(dd):
    for f in files:
        if not f.endswith(".swift"):
            continue
        p = os.path.join(dp, f)
        with open(p, encoding="utf-8", errors="replace", newline="") as h:
            first = h.readline()
        m = re.match(r'#sourceLocation\(file: "((?:[^"\\]|\\.)*)", line: 1\)\n', first)
        if m:
            generated.setdefault(norm(re.sub(r"\\(.)", r"\1", m.group(1))), []).append(p)
problems, imports = [], 0
gikh = []
for dp, _d, files in os.walk(src):
    gikh += [os.path.join(dp, f) for f in files if f.endswith(".gikh")]
for g in sorted(gikh):
    rel = os.path.relpath(g, src)
    found = generated.get(norm(g), [])
    if not found:
        problems.append("no generated .swift under .build/DerivedData starts with #sourceLocation naming %s" % rel); continue
    text = open(found[0], encoding="utf-8", newline="").read()
    lines = text.split("\n")
    if any(re.match(r"import _\S", l) for l in lines):
        imports += 1
    mc = os.path.join(modec, os.path.splitext(rel)[0] + ".swift")
    if not os.path.isfile(mc):
        problems.append("gikh to-hybrid wrote no %s" % os.path.relpath(mc, modec)); continue
    want = open(mc, encoding="utf-8", newline="").read().split("\n", 1)[-1]
    if text.split("\n", 1)[-1] != want:
        problems.append("the build's Mode C of %s differs from gikh to-hybrid after the first line" % rel)
for p in problems:
    print("PROBLEM: " + p)
if not problems and imports == 0:
    problems.append("no generated file imports a wrapper module (import _…): the library was not used")
if problems:
    print("the build did not compile the .gikh files as expected: " + problems[0]); sys.exit(1)
print("%d .gikh files compiled: each generated .swift names its .gikh, equals to-hybrid after line 1; %d import a wrapper module" % (len(gikh), imports))
PYTHON

after="$(tree_state)"
[ "$before" = "$after" ] || { diff <(echo "$before") <(echo "$after") | head -n 10; fail "the build changed files in Examples/$APP outside .build/"; }
stray="$(cd "$ROOT/Examples" && find . \( -name .build -prune \) -o \( -name '*.swift' -o -name '*.xcodeproj' \) -print)"
[ -z "$stray" ] || fail "Examples/ holds .swift or .xcodeproj outside .build/ after the build (W04.6): $(echo "$stray" | head -n 1)"
echo "evidence: $EVID/build.log"
echo "W09$LETTER.7: xcodebuild with warnings as errors built $(basename "$PRODUCT") from Examples/$APP's .gikh files, with no stray warning"
