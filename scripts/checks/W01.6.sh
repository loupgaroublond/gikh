#!/usr/bin/env bash
# name: xcodegen SwiftUI app whose only source is one .gikh builds with warnings as errors, launches, stays up 10s, screenshot saved
# GIKH_SPIKES_DIR points the check at another copy of Spikes/ (negative tests only;
# it is refused when GIKH_SAVE_EVIDENCE is set).
# GIKH_SAVE_EVIDENCE=1 additionally copies the screenshot to evidence/W01/xcode-hello.png.
set -u
fail() { echo "$1"; exit 1; }
ROOT="${GIKH_ROOT:?GIKH_ROOT is not set}"
SPIKES="${GIKH_SPIKES_DIR:-$ROOT/Spikes}"
if [ -n "${GIKH_SPIKES_DIR:-}" ]; then
    echo "NOTE: GIKH_SPIKES_DIR override in effect: $SPIKES"
    [ -z "${GIKH_SAVE_EVIDENCE:-}" ] || fail "GIKH_SPIKES_DIR must not be set while GIKH_SAVE_EVIDENCE is set"
fi
FIX="$SPIKES/xcode-hello"
[ -f "$FIX/project.yml" ] || fail "Spikes/xcode-hello/project.yml does not exist"
[ -f "$FIX/build.sh" ] || fail "Spikes/xcode-hello/build.sh does not exist"
[ -d "$FIX/Sources" ] || fail "Spikes/xcode-hello/Sources does not exist"
[ -f "$ROOT/scripts/launch-app.sh" ] || fail "scripts/launch-app.sh does not exist"
WORK="$(mktemp -d)" || fail "cannot create a temporary directory"
trap 'rm -rf "$WORK"' EXIT

gikh_count="$(find "$FIX/Sources" -name '*.gikh' -type f | wc -l | tr -d ' ')"
[ "$gikh_count" = "1" ] || fail "Spikes/xcode-hello/Sources must hold exactly one .gikh file, found $gikh_count"
swift_files="$(find "$FIX/Sources" -name '*.swift')"
[ -z "$swift_files" ] || { echo "$swift_files"; fail "Spikes/xcode-hello/Sources must hold no .swift file"; }

# A clean build, so the output contains the compiler invocations.
rm -rf "$FIX/.build/DerivedData"
bash "$FIX/build.sh" > "$WORK/build.log" 2>&1 < /dev/null \
    || { tail -n 30 "$WORK/build.log"; fail "Spikes/xcode-hello/build.sh failed"; }

grep -q -e '-warnings-as-errors' "$WORK/build.log" \
    || fail "the build output never shows -warnings-as-errors being passed to the Swift compiler, so warnings were not errors"

APP="$(grep -v '^[[:space:]]*$' "$WORK/build.log" | tail -n 1)"
case "$APP" in /*.app) ;; *) fail "the last line of build.sh output is not an absolute path to a .app: $APP" ;; esac
[ -d "$APP" ] || fail "the .app named on the last line does not exist: $APP"
FIX_REAL="$(cd "$FIX" && pwd -P)"; APP_REAL="$(cd "$APP" && pwd -P)"
case "$APP_REAL" in "$FIX_REAL"/*) ;; *) fail "the .app is not inside the fixture (expected under Spikes/xcode-hello/.build): $APP" ;; esac
echo "built: $APP"

SHOT="$WORK/xcode-hello.png"
bash "$ROOT/scripts/launch-app.sh" "$APP" 10 "$SHOT" > "$WORK/launch.log" 2>&1 \
    || { cat "$WORK/launch.log"; fail "$(grep -v '^[[:space:]]*$' "$WORK/launch.log" | tail -n 1)"; }
cat "$WORK/launch.log"

python3 -I - "$SHOT" <<'PYTHON' || fail "the screenshot is not a valid PNG of plausible size"
import os, struct, sys
data = open(sys.argv[1], "rb").read()
assert data[:8] == b"\x89PNG\r\n\x1a\n", "not a PNG"
w, h = struct.unpack(">II", data[16:24])
assert w >= 100 and h >= 100 and len(data) > 2000, "too small: %dx%d, %d bytes" % (w, h, len(data))
PYTHON

if [ "${GIKH_SAVE_EVIDENCE:-}" = "1" ]; then
    mkdir -p "$ROOT/evidence/W01" && cp "$SHOT" "$ROOT/evidence/W01/xcode-hello.png" \
        || fail "could not save evidence/W01/xcode-hello.png"
    echo "evidence saved: evidence/W01/xcode-hello.png"
fi
echo "xcode-hello built with warnings as errors, stayed running 10s, screenshot taken"
