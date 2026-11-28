#!/usr/bin/env bash
# name: a SwiftPM target named with Hebrew letters, leading ״ and internal ־ builds, and another target imports it
# GIKH_SPIKES_DIR points the check at another copy of Spikes/ (negative tests only;
# it is refused when GIKH_SAVE_EVIDENCE is set).
set -u
fail() { echo "$1"; exit 1; }
ROOT="${GIKH_ROOT:?GIKH_ROOT is not set}"
SPIKES="${GIKH_SPIKES_DIR:-$ROOT/Spikes}"
if [ -n "${GIKH_SPIKES_DIR:-}" ]; then
    echo "NOTE: GIKH_SPIKES_DIR override in effect: $SPIKES"
    [ -z "${GIKH_SAVE_EVIDENCE:-}" ] || fail "GIKH_SPIKES_DIR must not be set while GIKH_SAVE_EVIDENCE is set"
fi
PKG="$SPIKES/names"
[ -f "$PKG/Package.swift" ] || fail "Spikes/names/Package.swift does not exist"
WORK="$(mktemp -d)" || fail "cannot create a temporary directory"
trap 'rm -rf "$WORK"' EXIT

swift build --package-path "$PKG" -Xswiftc -warnings-as-errors > "$WORK/build.log" 2>&1 \
    || { tail -n 25 "$WORK/build.log"; fail "swift build -Xswiftc -warnings-as-errors failed in Spikes/names"; }

swift package --package-path "$PKG" describe --type json > "$WORK/describe.json" 2> "$WORK/describe.err" \
    || { cat "$WORK/describe.err"; fail "swift package describe failed in Spikes/names"; }

python3 -I - "$WORK/describe.json" "$PKG" <<'PYTHON' || exit 1
import json, os, sys
describe, pkg = sys.argv[1], sys.argv[2]
def fail(msg):
    print(msg); sys.exit(1)
data = json.load(open(describe, encoding="utf-8"))
targets = data["targets"]
names = [t["name"] for t in targets]
# U+05F4, then Hebrew letters פרוב, U+05BE, then Hebrew letters מאדול
EXPECTED = "״פרוב־מאדול"
if EXPECTED not in names:
    fail("no target is named exactly ״פרוב־מאדול (targets found: %s)" % ", ".join(ascii(n) for n in names))
if len(names) != 3:
    fail("Spikes/names must have exactly three targets, found %d: %s" % (len(names), ", ".join(names)))
name = EXPECTED
if name[0] != "״":
    fail("the target name does not start with U+05F4")
if "־" not in name:
    fail("the target name does not contain U+05BE")
rest = name[1:].replace("־", "")
if not rest or any(not ("א" <= c <= "ת") for c in rest):
    fail("the target name has characters that are not Hebrew letters besides U+05F4 and U+05BE")
target = next(t for t in targets if t["name"] == name)
if target.get("type") != "library":
    fail("the target ״פרוב־מאדול is not a library (type %s)" % target.get("type"))

def sources_of(t):
    base = t["path"]
    if not os.path.isabs(base):
        base = os.path.join(pkg, base)
    return [os.path.join(base, s) for s in t.get("sources", [])]

# the library declares at least one public function
text = "\n".join(open(p, encoding="utf-8").read() for p in sources_of(target))
if "public func " not in text:
    fail("the target ״פרוב־מאדול declares no public func")

# an executable target imports it by that name
importers = []
for t in targets:
    if t["name"] == name:
        continue
    for p in sources_of(t):
        for line in open(p, encoding="utf-8").read().splitlines():
            if line.strip() == "import " + name:
                importers.append(t["name"])
if not importers:
    fail("no other target's sources contain the line 'import ״פרוב־מאדול'")
exes = [t for t in targets if t.get("type") == "executable"]
if not any(t["name"] in importers for t in exes):
    fail("the importing target is not the executable target")
print("target %s is a library, imported by %s" % (ascii(name), ", ".join(importers)))
print("EVIDENCE (not asserted): module name SwiftPM uses (c99name) = %s" % ascii(target.get("c99name", "<not reported>")))
PYTHON
if grep -q -e '-module-alias' "$PKG/Package.swift"; then alias=yes; else alias=no; fi
if grep -q 'unsafeFlags' "$PKG/Package.swift"; then unsafe=yes; else unsafe=no; fi
echo "EVIDENCE (not asserted): Package.swift contains -module-alias: $alias; unsafeFlags: $unsafe"
echo "Spikes/names builds with warnings as errors; target ״פרוב־מאדול exists and is imported by name"
