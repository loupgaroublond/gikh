#!/usr/bin/env bash
# name: builds one of the WR proof projects (evidence/WR/proof/) in a temporary directory outside the repository, against the Gikh package by path or by URL
# docs/release.md §5 (WR.2, WR.3, WR.4).
#
#   scripts/release/proof-build.sh swiftpm|xcode path <package-dir>
#   scripts/release/proof-build.sh swiftpm|xcode url <package-url> <version>
#
# swiftpm: `swift build`, then `swift run hello` must print expected-output.txt, and the plugin's
# work directory must hold the implicit-imports file (the target depends on a single wrapper
# product, not the umbrella). xcode: `xcodegen generate`, `xcodebuild build`, the .app must exist;
# no launch. The temporary directory is deleted at the end (GIKH_PROOF_KEEP=1 keeps it).
set -u
fail() { echo "proof-build.sh: $1"; exit 1; }
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -P)"
KIND="${1:-}"; MODE="${2:-}"; WHERE="${3:-}"; VERSION="${4:-}"
case "$KIND" in swiftpm|xcode) ;; *) fail "the first argument must be swiftpm or xcode" ;; esac
case "$MODE" in path) [ -d "$WHERE" ] || fail "no package directory $WHERE" ;; url) [ -n "$VERSION" ] || fail "url needs a version" ;; *) fail "the second argument must be path or url" ;; esac
export NO_COLOR=1
WORK="$(mktemp -d)" || fail "cannot create a temporary directory"
WORK="$(cd "$WORK" && pwd -P)"
[ -n "${GIKH_PROOF_KEEP:-}" ] || trap 'rm -rf "${WORK:?}"' EXIT
P="$WORK/$KIND"
cp -R "$ROOT/evidence/WR/proof/$KIND" "$P" || fail "cannot copy evidence/WR/proof/$KIND"
python3 -I - "$KIND" "$P" "$MODE" "$WHERE" "$VERSION" <<'PYTHON' || exit 1
import sys
kind, p, mode, where, version = sys.argv[1:6]
if kind == "swiftpm":
    f, old = p + "/Package.swift", '.package(name: "gikh", path: "GIKH_PACKAGE")'
    new = ('.package(name: "gikh", path: "%s")' % where) if mode == "path" else ('.package(url: "%s", from: "%s")' % (where, version))
else:
    f, old = p + "/project.yml", "    path: GIKH_PACKAGE\n"
    new = ('    path: "%s"\n' % where) if mode == "path" else ('    url: "%s"\n    from: "%s"\n' % (where, version))
t = open(f, encoding="utf-8").read()
if t.count(old) != 1:
    sys.exit("proof-build.sh: %s must contain %r exactly once" % (f, old))
open(f, "w", encoding="utf-8").write(t.replace(old, new))
PYTHON
echo "proof-build.sh: $KIND, package by $MODE: $WHERE ${VERSION:+(from $VERSION)}"
cd "$P" || exit 1
if [ "$KIND" = swiftpm ]; then
    grep -q 'ביבליאָטעק' Package.swift && fail "the proof must not depend on the umbrella product"
    swift build > "$WORK/build.log" 2>&1 || { tail -n 30 "$WORK/build.log"; fail "swift build failed"; }
    grep -E 'error:|warning:' "$WORK/build.log" | grep -v "warning: no rule to process file '.*\.gikh'" && fail "swift build printed a diagnostic other than the expected no-rule warning"
    swift run hello > "$WORK/out.txt" 2> "$WORK/run.err" || { cat "$WORK/run.err"; fail "swift run hello failed"; }
    cat "$WORK/out.txt"
    cmp -s "$WORK/out.txt" expected-output.txt || { diff "$WORK/out.txt" expected-output.txt; fail "the output is not expected-output.txt"; }
    found="$(find .build/plugins/outputs -name _GikhImplicitImports.swift | head -n 1)"
    [ -n "$found" ] || fail "the plugin wrote no implicit-imports file for a target that depends on one wrapper product"
    echo "swift build: ok; swift run hello: the expected output; implicit imports: ${found#.build/}"
else
    command -v xcodegen > /dev/null || fail "xcodegen is not installed"
    xcodegen generate > "$WORK/gen.log" 2>&1 || { cat "$WORK/gen.log"; fail "xcodegen generate failed"; }
    PROJECT="$(ls -d ./*.xcodeproj | head -n 1)"; NAME="$(basename "$PROJECT" .xcodeproj)"
    xcodebuild build -project "$PROJECT" -scheme "$NAME" -configuration Debug -destination platform=macOS \
        -derivedDataPath DerivedData -skipPackagePluginValidation > "$WORK/build.log" 2>&1 \
        || { grep -E 'error:' "$WORK/build.log" | head -n 20; fail "xcodebuild build failed"; }
    grep -q '\*\* BUILD SUCCEEDED \*\*' "$WORK/build.log" || fail "xcodebuild did not report BUILD SUCCEEDED"
    APP="DerivedData/Build/Products/Debug/$NAME.app"
    [ -x "$APP/Contents/MacOS/$NAME" ] || fail "no executable in $APP"
    echo "xcodegen generate: ok; xcodebuild build: BUILD SUCCEEDED; product: $NAME.app ($(du -sh "$APP" | cut -f 1))"
fi
