#!/usr/bin/env bash
# name: builds an example app (Mode A or Mode B) with xcodegen and xcodebuild under Examples/<app>/.build
# Builds an example app with xcodebuild (docs/w09-test-plan.md §2.1, Q25).
#
#   scripts/examples/build.sh <app> mode-b     the committed Examples/<app> (.gikh through GikhPlugin)
#   scripts/examples/build.sh <app> mode-a     the Mode A regenerated from the committed .gikh, with
#                                              Examples/<app>/mode-a/project.yml
#
# Everything it writes is under Examples/<app>/.build/ (gitignored): mode-b generates the project
# into .build/xcode and builds into .build/DerivedData; mode-a regenerates the sources into
# .build/mode-a/ and builds into .build/mode-a/DerivedData. Paths in a project.yml are relative to
# that file (Examples/<app>/project.yml reaches the root package as `path: ../..`). Incremental: the
# checks W09x.7, .8, .11 share one build. The full xcodebuild output goes to standard output; the
# last line is the absolute path of the product (the .app, or the cli's executable), as W04's
# fixture build.sh does. Exit status: xcodebuild's, or 1.
# A failed package resolution is reported as such (R5: network or a warm SwiftPM cache is needed).
export NO_COLOR=1  # task 0111, D-0076 (lib.sh sets it too)
W09_CHECK_NUMBER="build"
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
[ $# -eq 2 ] || fail "usage: scripts/examples/build.sh <app> <mode-a|mode-b>"
w09_init "$1"
KIND="$2"
require_converted
check_disk
command -v xcodegen > /dev/null || fail "xcodegen is not installed"
# Recorded in every build log (review N6): the F1 workaround below was written against xcodegen 2.49.0
# and asserts what it rewrites, so another version fails loudly rather than silently.
echo "build.sh: $(xcodegen --version 2>&1 | head -n 1), $(xcodebuild -version 2>/dev/null | tr '\n' ' ')"

case "$KIND" in
    mode-b)
        SPEC="$EX/project.yml"; PROJ_DIR="$EX/.build/xcode"; DD="$EX/.build/DerivedData" ;;
    mode-a)
        [ -f "$EX/mode-a/project.yml" ] || fail "Examples/$APP/mode-a/project.yml (the Mode A spec, Q1) does not exist"
        build_gikh
        M="$EX/.build/mode-a"
        mkdir -p "$M" || fail "cannot create $M"
        rm -rf "$M/Sources"
        regen_mode_a "$M/Sources" || { cat "$M/Sources.err"; fail "gikh to-english of Examples/$APP/Sources failed"; }
        rm -f "$M/Sources.log" "$M/Sources.err"
        sha_check "$M/Sources" > /dev/null 2>&1 \
            || fail "the regenerated Mode A does not match Examples/$APP/mode-a.sha256 (run check W09$LETTER.3)"
        cp "$EX/mode-a/project.yml" "$M/project.yml" || fail "cannot copy mode-a/project.yml"
        for d in Resources Support Samples; do
            if [ -d "$EX/$d" ]; then rm -rf "${M:?}/$d"; cp -R "$EX/$d" "$M/$d"; fi
        done
        SPEC="$M/project.yml"; PROJ_DIR="$M"; DD="$M/DerivedData" ;;
    *) fail "the second argument must be mode-a or mode-b, not '$KIND'" ;;
esac

xcodegen dump --spec "$SPEC" --type json > "$WORK/spec.json" 2> "$WORK/spec.err" || { cat "$WORK/spec.err"; fail "xcodegen cannot read $SPEC"; }
read -r NAME TARGET < <(python3 -I - "$WORK/spec.json" <<'PYTHON'
import json, sys
spec = json.load(open(sys.argv[1], encoding="utf-8"))
targets = [n for n, t in spec.get("targets", {}).items() if t.get("type") in ("application", "tool")]
print(spec["name"], targets[0] if len(targets) == 1 else "")
PYTHON
)
[ -n "${TARGET:-}" ] || fail "$SPEC must have exactly one application or tool target"
mkdir -p "$PROJ_DIR" "$DD" || fail "cannot create the build directories"
xcodegen generate --spec "$SPEC" --project "$PROJ_DIR" || fail "xcodegen generate failed for $SPEC"
PROJECT="$PROJ_DIR/$NAME.xcodeproj"
[ -d "$PROJECT" ] || fail "xcodegen did not write $PROJECT"
# xcodegen (2.49.0) rebases source paths onto the project directory but writes a local package's
# `path:` verbatim as the XCLocalSwiftPackageReference's relativePath, which Xcode then resolves
# from the project directory (.build/xcode), not from the spec. The spec's paths are relative to
# the spec (as for sources, and as the plan writes `path: ../..`), so each one is rebased here.
python3 -I - "$WORK/spec.json" "$(dirname "$SPEC")" "$PROJ_DIR" "$PROJECT/project.pbxproj" <<'PYTHON' || fail "cannot point the generated project at the spec's local packages"
import json, os, re, sys
spec, spec_dir, proj_dir, pbx = sys.argv[1:5]
packages = json.load(open(spec, encoding="utf-8")).get("packages", {})
text = open(pbx, encoding="utf-8").read()
for name, p in packages.items():
    if "path" not in p:
        continue
    old = p["path"]
    new = os.path.relpath(os.path.normpath(os.path.join(spec_dir, old)), proj_dir)
    pat = re.compile(r'relativePath = (?:"%s"|%s);' % (re.escape(old), re.escape(old)))
    if len(pat.findall(text)) != 1:
        print("the generated project does not have exactly one relativePath for the local package %s (%s)" % (name, old)); sys.exit(1)
    text = pat.sub(lambda m: 'relativePath = "%s";' % new, text)
open(pbx, "w", encoding="utf-8").write(text)
PYTHON

xcodebuild -project "$PROJECT" -scheme "$TARGET" -configuration Debug -derivedDataPath "$DD" -showBuildSettings -json \
    > "$WORK/settings.json" 2> "$WORK/settings.err" || {
        grep -qE 'Could not resolve package dependencies|failed to resolve dependencies|unable to (clone|fetch)|Could not connect' "$WORK/settings.err" \
            && fail "package resolution failed (R5): Xcode needs the network or a warm SwiftPM cache to resolve the root package's dependencies; this is not a compile failure"
        tail -n 5 "$WORK/settings.err"; fail "xcodebuild -showBuildSettings failed"; }
# Saved before the build, so that W09x.7 can find (and delete) this target's intermediates even
# when a build fails (review M4); W09x.7 also reads the target's settings from it (S6).
cp "$WORK/settings.json" "$(dirname "$DD")/build-settings-$KIND.json" || fail "cannot save the build settings"
# -skipPackagePluginValidation: a command-line build cannot answer Xcode's plugin trust prompt.
xcodebuild build -project "$PROJECT" -scheme "$TARGET" -configuration Debug -destination "platform=macOS" \
    -derivedDataPath "$DD" -skipPackagePluginValidation 2>&1 | tee "$WORK/xcodebuild.log"
status="${PIPESTATUS[0]}"
if [ "$status" -ne 0 ]; then
    if grep -qE 'Could not resolve package dependencies|failed to resolve dependencies|unable to (clone|fetch)|Could not connect' "$WORK/xcodebuild.log"; then
        fail "package resolution failed (R5): Xcode needs the network or a warm SwiftPM cache to resolve the root package's dependencies; this is not a compile failure"
    fi
    echo "build.sh: xcodebuild failed (exit $status)"
    exit "$status"
fi
PRODUCT="$(python3 -I - "$WORK/settings.json" "$TARGET" <<'PYTHON'
import json, os, sys
for entry in json.load(open(sys.argv[1], encoding="utf-8")):
    if entry.get("target") == sys.argv[2]:
        s = entry["buildSettings"]
        print(os.path.join(s["TARGET_BUILD_DIR"], s["FULL_PRODUCT_NAME"]))
        break
PYTHON
)"
[ -n "$PRODUCT" ] && [ -e "$PRODUCT" ] || fail "xcodebuild succeeded but the product does not exist: ${PRODUCT:-(no TARGET_BUILD_DIR)}"
case "$(cd "$(dirname "$PRODUCT")" && pwd -P)/" in
    "$(cd "$EX" && pwd -P)/.build/"*) ;;
    *) fail "the product is outside Examples/$APP/.build: $PRODUCT" ;;
esac
echo "$PRODUCT"
