#!/usr/bin/env bash
# name: the Mode B SwiftUI hello builds with xcodebuild into a .app that launches and stays up 10s, screenshot saved
# Plan: docs/w04-test-plan.md §5.2, by analogy with W01.6. GUI check: needs an unlocked screen.
# Also (task 0018): the xcodebuild output has no 'warning:' line except Xcode's own
# appintentsmetadataprocessor 'Metadata extraction skipped' line.
# GIKH_SAVE_EVIDENCE=1 additionally copies the screenshot to evidence/W04/hello-app.png.
set -u
fail() { echo "$1"; exit 1; }
ROOT="${GIKH_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
FIX="$ROOT/Tests/Fixtures/W04/builds/hello-app"
[ -f "$FIX/project.yml" ] || fail "Tests/Fixtures/W04/builds/hello-app/project.yml does not exist"
[ -f "$FIX/build.sh" ] || fail "Tests/Fixtures/W04/builds/hello-app/build.sh does not exist"
[ -f "$FIX/Sources/main.gikh" ] || fail "Tests/Fixtures/W04/builds/hello-app/Sources/main.gikh does not exist"
[ -f "$ROOT/scripts/launch-app.sh" ] || fail "scripts/launch-app.sh does not exist"
WORK="$(mktemp -d)" || fail "cannot create a temporary directory"
FIXB="$ROOT/Tests/Fixtures/W04/builds"
# Build output left under the fixtures (.build, and Xcode's .swiftpm) must not outlive the check:
# Tests/ is a lock root. Runs on every exit path.
cleanup_fixtures() {
    [ -d "${FIXB:?}" ] || return 0
    find "${FIXB:?}" \( -name .build -o -name .swiftpm \) -type d -prune -exec rm -rf {} + 2>/dev/null
    return 0
}
trap 'cleanup_fixtures; rm -rf "${WORK:?}"' EXIT

gikh_count="$(find "$FIX/Sources" -name '*.gikh' -type f | wc -l | tr -d ' ')"
[ "$gikh_count" = "1" ] || fail "hello-app/Sources must hold exactly one .gikh file, found $gikh_count"
swift_files="$(find "$FIX/Sources" -name '*.swift')"
[ -z "$swift_files" ] || { echo "$swift_files"; fail "hello-app/Sources must hold no .swift file"; }

# A clean build, so the output contains the compiler invocations.
rm -rf "${FIX:?}/.build"
bash "$FIX/build.sh" > "$WORK/build.log" 2>&1 < /dev/null \
    || { tail -n 30 "$WORK/build.log"; fail "hello-app/build.sh failed"; }

grep -q -e '-warnings-as-errors' "$WORK/build.log" \
    || fail "the build output never shows -warnings-as-errors being passed to the Swift compiler, so warnings were not errors"

# Task 0018 / D-0031: the fixtures' project.yml exclude *.gikh (EXCLUDED_SOURCE_FILE_NAMES), so no
# 'no rule to process file' warning appears; the only 'warning:' line allowed is Xcode's own
# appintentsmetadataprocessor 'Metadata extraction skipped' line.
python3 -I - "$WORK/build.log" <<'PYTHON' || exit 1
import re, sys
text = re.sub(r"\x1b\[[0-9;]*m", "", open(sys.argv[1], encoding="utf-8", errors="replace").read())
bad = [l.strip() for l in text.splitlines()
       if "warning:" in l and not ("appintentsmetadataprocessor" in l and "warning: Metadata extraction skipped" in l)]
if bad:
    for l in bad[:5]:
        print(l[:300])
    print("the xcodebuild output contains a 'warning:' line other than the appintentsmetadataprocessor one (task 0018): " + bad[0][:200])
    sys.exit(1)
PYTHON

APP="$(grep -v '^[[:space:]]*$' "$WORK/build.log" | tail -n 1)"
case "$APP" in /*.app) ;; *) fail "the last line of build.sh output is not an absolute path to a .app: $APP" ;; esac
[ -d "$APP" ] || fail "the .app named on the last line does not exist: $APP"
FIX_REAL="$(cd "$FIX" && pwd -P)"; APP_REAL="$(cd "$APP" && pwd -P)"
case "$APP_REAL" in "$FIX_REAL"/*) ;; *) fail "the .app is not inside the fixture (expected under hello-app/.build): $APP" ;; esac
echo "built: $APP"

# B→C reached Xcode: the generated main.swift under DerivedData names the fixture's main.gikh,
# imports the renamed module and has the body fallback on lines 5 and 15.
python3 -I - "$FIX/.build/DerivedData" "$FIX/Sources/main.gikh" <<'PYTHON' || exit 1
import os, re, sys
dd, gikh = sys.argv[1:3]
want = os.path.realpath(gikh)
imp = "import " + chr(0x5F) + "פרוב" + chr(0x5F) + "בליקן"
found = []
for dp, _d, files in os.walk(dd):
    if "main.swift" not in files:
        continue
    text = open(os.path.join(dp, "main.swift"), encoding="utf-8", newline="").read()
    m = re.match(r'#sourceLocation\(file: "((?:[^"\\]|\\.)*)", line: 1\)\n', text)
    if m and os.path.realpath(re.sub(r"\\(.)", r"\1", m.group(1))) == want:
        found.append((dp, text))
if not found:
    print("no generated main.swift naming hello-app/Sources/main.gikh exists under hello-app/.build/DerivedData"); sys.exit(1)
dp, text = found[0]
lines = text.split("\n")
if imp not in lines:
    print("the generated main.swift lacks the line '%s'" % imp); sys.exit(1)
for n in (5, 15):
    if len(lines) < n or not lines[n - 1].startswith("    var body:"):
        print("the generated main.swift line %d does not start with '    var body:' (the fallback did not reach Xcode): %r" % (n, lines[n - 1] if len(lines) >= n else None)); sys.exit(1)
print("generated main.swift: import line present, 'var body:' on lines 5 and 15")
PYTHON

SHOT="$WORK/hello-app.png"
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
    mkdir -p "$ROOT/evidence/W04" && cp "$SHOT" "$ROOT/evidence/W04/hello-app.png" \
        || fail "could not save evidence/W04/hello-app.png"
    echo "evidence saved: evidence/W04/hello-app.png"
fi
echo "hello-app built with xcodebuild from one .gikh (warnings as errors, no stray warnings), stayed running 10s, screenshot taken"
