#!/usr/bin/env bash
# Generate the Xcode project, build it with warnings as errors into .build/DerivedData, and on
# success print the absolute path of the built .app as the last line. Exits with xcodebuild's status.
set -u
cd "$(dirname "$0")" || exit 1
FIXTURE="$(pwd -P)"
PROJECT="XcodeError"
PRODUCT="XcodeError"

xcodegen generate --spec "$FIXTURE/project.yml" --project "$FIXTURE" || exit $?

# -skipPackagePluginValidation: a command-line build cannot answer Xcode's "trust this plugin"
# prompt; GikhPlugin comes from this repository.
xcodebuild build \
    -project "$FIXTURE/$PROJECT.xcodeproj" \
    -scheme "$PROJECT" \
    -configuration Debug \
    -destination "platform=macOS" \
    -derivedDataPath "$FIXTURE/.build/DerivedData" \
    -skipPackagePluginValidation \
    SWIFT_TREAT_WARNINGS_AS_ERRORS=YES \
    GCC_TREAT_WARNINGS_AS_ERRORS=YES
status=$?
[ "$status" -eq 0 ] || exit "$status"

APP="$FIXTURE/.build/DerivedData/Build/Products/Debug/$PRODUCT.app"
[ -d "$APP" ] || { echo "build.sh: xcodebuild succeeded but $APP does not exist"; exit 1; }
echo "$APP"
