#!/usr/bin/env bash
# Generate the Xcode project into .build/xcode, build the command-line tool with warnings as errors
# (project.yml) into .build/DerivedData, and on success print the absolute path of the built tool as the
# last line. The first argument is the configuration (Debug by default, or Release). Exits with
# xcodebuild's status. (The contract of Tests/Fixtures/W04/builds/nested-names/xcode/build.sh.)
set -u
cd "$(dirname "$0")" || exit 1
FIXTURE="$(pwd -P)"
PROJECT="T0155Implicit"
CONFIGURATION="${1:-Debug}"

mkdir -p "$FIXTURE/.build/xcode" || exit 1
xcodegen generate --spec "$FIXTURE/project.yml" --project "$FIXTURE/.build/xcode" --project-root "$FIXTURE/.build/xcode" || exit $?

# -skipPackagePluginValidation: a command-line build cannot answer Xcode's plugin trust prompt.
xcodebuild build \
    -project "$FIXTURE/.build/xcode/$PROJECT.xcodeproj" \
    -scheme "$PROJECT" \
    -configuration "$CONFIGURATION" \
    -destination "platform=macOS" \
    -derivedDataPath "$FIXTURE/.build/DerivedData" \
    -skipPackagePluginValidation
status=$?
[ "$status" -eq 0 ] || exit "$status"

TOOL="$FIXTURE/.build/DerivedData/Build/Products/$CONFIGURATION/$PROJECT"
[ -x "$TOOL" ] || { echo "build.sh: xcodebuild succeeded but $TOOL does not exist"; exit 1; }
echo "$TOOL"
