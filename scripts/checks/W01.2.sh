#!/usr/bin/env bash
# name: a Yiddish-named module holding only "@_exported import Foundation" gives an importer Foundation's Date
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

swift package --package-path "$PKG" describe --type json > "$WORK/describe.json" 2> "$WORK/describe.err" \
    || { cat "$WORK/describe.err"; fail "swift package describe failed in Spikes/names"; }

python3 -I - "$WORK/describe.json" "$PKG" <<'PYTHON' || exit 1
import json, os, re, sys
describe, pkg = sys.argv[1], sys.argv[2]
def fail(msg):
    print(msg); sys.exit(1)
data = json.load(open(describe, encoding="utf-8"))
targets = {t["name"]: t for t in data["targets"]}
YESOD = "״יסוד"      # ״יסוד
PROV = "פרוב"              # פרוב
for n in (YESOD, PROV):
    if n not in targets:
        fail("Spikes/names has no target named exactly %s (found: %s)" % (ascii(n), ", ".join(ascii(k) for k in targets)))

def sources_of(t):
    base = t["path"]
    if not os.path.isabs(base):
        base = os.path.join(pkg, base)
    return [os.path.join(base, s) for s in t.get("sources", [])]

def code_only(text):
    """Source text without comments and string literals."""
    text = re.sub(r"/\*.*?\*/", "", text, flags=re.S)
    text = re.sub(r'"(\\.|[^"\\\n])*"', '""', text)
    text = re.sub(r"//[^\n]*", "", text)
    return text

# the foundation module: its only code is @_exported import Foundation
lines = []
for p in sources_of(targets[YESOD]):
    for line in code_only(open(p, encoding="utf-8").read()).splitlines():
        if line.strip():
            lines.append(re.sub(r"\s+", " ", line.strip()))
if lines != ["@_exported import Foundation"]:
    fail("the ״יסוד target's code must be exactly '@_exported import Foundation', found: %r" % lines)

# the importing module never imports Foundation itself, and does use Date
prov_text = ""
for p in sources_of(targets[PROV]):
    code = code_only(open(p, encoding="utf-8").read())
    prov_text += code + "\n"
    if re.search(r"\bimport\s+(?:\w+\s+)?Foundation\b", code) or "import Foundation" in open(p, encoding="utf-8").read():
        fail("%s contains 'import Foundation'; the module must get Foundation only through ״יסוד" % os.path.basename(p))
if not re.search(r"\bDate\b", prov_text):
    fail("no source of the פרוב target uses Date")
if not re.search(r"^\s*(?:@_exported\s+)?import\s+" + re.escape(YESOD) + r"\s*$", prov_text, re.M):
    fail("the פרוב target does not import ״יסוד")
print("״יסוד holds only @_exported import Foundation; פרוב uses Date with no Foundation import")
PYTHON

swift build --package-path "$PKG" -Xswiftc -warnings-as-errors > "$WORK/build.log" 2>&1 \
    || { tail -n 25 "$WORK/build.log"; fail "Spikes/names does not build, so Foundation is not reaching פרוב through ״יסוד"; }
echo "Spikes/names builds: Date is available to פרוב through ״יסוד alone"
