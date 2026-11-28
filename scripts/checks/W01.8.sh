#!/usr/bin/env bash
# name: an Xcode app whose target and product names are Yiddish (leading ״, internal ־) builds as <name>.app and launches
# GIKH_SPIKES_DIR points the check at another copy of Spikes/ (negative tests only;
# it is refused when GIKH_SAVE_EVIDENCE is set).
# GIKH_SAVE_EVIDENCE=1 additionally copies the screenshot to evidence/W01/xcode-yiddish.png.
set -u
fail() { echo "$1"; exit 1; }
ROOT="${GIKH_ROOT:?GIKH_ROOT is not set}"
SPIKES="${GIKH_SPIKES_DIR:-$ROOT/Spikes}"
if [ -n "${GIKH_SPIKES_DIR:-}" ]; then
    echo "NOTE: GIKH_SPIKES_DIR override in effect: $SPIKES"
    [ -z "${GIKH_SAVE_EVIDENCE:-}" ] || fail "GIKH_SPIKES_DIR must not be set while GIKH_SAVE_EVIDENCE is set"
fi
FIX="$SPIKES/xcode-yiddish"
[ -f "$FIX/project.yml" ] || fail "Spikes/xcode-yiddish/project.yml does not exist"
[ -f "$FIX/build.sh" ] || fail "Spikes/xcode-yiddish/build.sh does not exist"
[ -f "$ROOT/scripts/launch-app.sh" ] || fail "scripts/launch-app.sh does not exist"
WORK="$(mktemp -d)" || fail "cannot create a temporary directory"
trap 'rm -rf "$WORK"' EXIT

# Target names declared in project.yml (no YAML library in the standard library:
# read the keys one level below the top-level "targets:").
python3 -I - "$FIX/project.yml" > "$WORK/name.txt" <<'PYTHON' || { cat "$WORK/name.txt"; exit 1; }
import re, sys, unicodedata
def fail(msg):
    print(msg); sys.exit(1)
lines = open(sys.argv[1], encoding="utf-8").read().splitlines()
names, in_targets, indent = [], False, None
for line in lines:
    if not line.strip() or line.lstrip().startswith("#"):
        continue
    if re.match(r"^targets\s*:\s*$", line):
        in_targets = True
        continue
    if in_targets:
        if not line.startswith((" ", "\t")):
            break
        cur = len(line) - len(line.lstrip())
        if indent is None:
            indent = cur
        if cur == indent:
            m = re.match(r"^\s*(?:\"([^\"]*)\"|'([^']*)'|([^:#]+?))\s*:", line)
            if m:
                names.append(m.group(1) or m.group(2) or m.group(3))
if not names:
    fail("project.yml declares no targets")
good = []
for n in names:
    n = unicodedata.normalize("NFC", n)
    rest = n[1:].replace("־", "")
    if n.startswith("״") and "־" in n and rest and all("א" <= c <= "ת" for c in rest):
        good.append(n)
if not good:
    fail("no target name in project.yml starts with ״ (U+05F4), contains ־ (U+05BE) and is otherwise Hebrew letters; targets: %s" % ", ".join(ascii(n) for n in names))
print(good[0])
PYTHON
NAME="$(cat "$WORK/name.txt")"
echo "target name: $NAME"

gikh_count="$(find "$FIX/Sources" -name '*.gikh' -type f 2>/dev/null | wc -l | tr -d ' ')"
[ "$gikh_count" = "1" ] || fail "Spikes/xcode-yiddish/Sources must hold exactly one .gikh file, found $gikh_count"
swift_files="$(find "$FIX/Sources" -name '*.swift')"
[ -z "$swift_files" ] || { echo "$swift_files"; fail "Spikes/xcode-yiddish/Sources must hold no .swift file"; }

rm -rf "$FIX/.build/DerivedData"
bash "$FIX/build.sh" > "$WORK/build.log" 2>&1 < /dev/null \
    || { tail -n 30 "$WORK/build.log"; fail "Spikes/xcode-yiddish/build.sh failed"; }

APP="$(grep -v '^[[:space:]]*$' "$WORK/build.log" | tail -n 1)"
case "$APP" in /*.app) ;; *) fail "the last line of build.sh output is not an absolute path to a .app: $APP" ;; esac
[ -d "$APP" ] || fail "the .app named on the last line does not exist: $APP"
GOT="$(python3 -I -c 'import os, sys, unicodedata; print(unicodedata.normalize("NFC", os.path.basename(sys.argv[1])))' "$APP")"
[ "$GOT" = "$NAME.app" ] || fail "the built bundle is named '$GOT', expected '$NAME.app'"
echo "built: $APP"

SHOT="$WORK/xcode-yiddish.png"
bash "$ROOT/scripts/launch-app.sh" "$APP" 10 "$SHOT" > "$WORK/launch.log" 2>&1 \
    || { cat "$WORK/launch.log"; fail "$(grep -v '^[[:space:]]*$' "$WORK/launch.log" | tail -n 1)"; }
cat "$WORK/launch.log"

python3 -I - "$SHOT" <<'PYTHON' || fail "the screenshot is not a valid PNG of plausible size"
import struct, sys
data = open(sys.argv[1], "rb").read()
assert data[:8] == b"\x89PNG\r\n\x1a\n", "not a PNG"
w, h = struct.unpack(">II", data[16:24])
assert w >= 100 and h >= 100 and len(data) > 2000, "too small: %dx%d, %d bytes" % (w, h, len(data))
PYTHON

if [ "${GIKH_SAVE_EVIDENCE:-}" = "1" ]; then
    mkdir -p "$ROOT/evidence/W01" && cp "$SHOT" "$ROOT/evidence/W01/xcode-yiddish.png" \
        || fail "could not save evidence/W01/xcode-yiddish.png"
    echo "evidence saved: evidence/W01/xcode-yiddish.png"
fi
echo "xcode-yiddish built as $NAME.app, stayed running 10s, screenshot taken"
