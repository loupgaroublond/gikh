#!/usr/bin/env bash
# name: type ״דאטן and local דאטן coexist in one scope, and the Yiddish-named program runs with the expected output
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
[ -s "$PKG/expected-output.txt" ] || fail "Spikes/names/expected-output.txt is missing or empty"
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
PROV = "פרוב"              # פרוב
TYPE = "״דאטן"        # ״דאטן
LOCAL = "דאטן"             # דאטן
B = "ב"                                   # ב
if PROV not in targets:
    fail("Spikes/names has no target named exactly פרוב")
if targets[PROV].get("type") != "executable":
    fail("the פרוב target is not an executable")
base = targets[PROV]["path"]
if not os.path.isabs(base):
    base = os.path.join(pkg, base)
found = False
for s in targets[PROV].get("sources", []):
    text = open(os.path.join(base, s), encoding="utf-8").read()
    lines = text.splitlines()
    first = [i for i, l in enumerate(lines) if l.strip() == "let %s = %s()" % (LOCAL, TYPE)]
    for i in first:
        indent = len(lines[i]) - len(lines[i].lstrip())
        for j in range(i + 1, len(lines)):
            if lines[j].strip() == "let %s = %s()" % (B, TYPE):
                if len(lines[j]) - len(lines[j].lstrip()) != indent:
                    continue
                # no closing of the scope between the two lines
                depth = 0
                ok = True
                for k in range(i, j):
                    depth += lines[k].count("{") - lines[k].count("}")
                    if depth < 0:
                        ok = False
                if ok:
                    found = (s, i + 1, j + 1, text)
                    break
        if found:
            break
    if found:
        break
if not found:
    fail("no פרוב source has the line 'let דאטן = ״דאטן()' followed later, in the same scope, by 'let ב = ״דאטן()'")
s, i, j, text = found
if not re.search(r"\b(struct|class|enum|actor)\s+" + re.escape(TYPE) + r"\b", "\n".join(
        open(os.path.join(os.path.join(pkg, targets[t]["path"]) if not os.path.isabs(targets[t]["path"]) else targets[t]["path"], f), encoding="utf-8").read()
        for t in targets for f in targets[t].get("sources", []))):
    fail("no type named ״דאטן is declared in the package")
body = "\n".join(text.splitlines()[j:])
if not re.search(r"(?<![\wא-ת־״])" + LOCAL + r"(?![\wא-ת־״])", body) or not re.search(r"(?<![\wא-ת־״])" + B + r"(?![\wא-ת־״])", body):
    fail("the output code after line %d does not use both דאטן and ב" % j)
print("%s lines %d and %d: let דאטן and let ב are declared in one scope" % (s, i, j))
PYTHON

swift build --package-path "$PKG" -Xswiftc -warnings-as-errors > "$WORK/build.log" 2>&1 \
    || { tail -n 25 "$WORK/build.log"; fail "Spikes/names does not build with warnings as errors"; }
BIN="$(swift build --package-path "$PKG" --show-bin-path 2>/dev/null)" || fail "cannot find the build products directory"
EXE="$BIN/$(python3 -I -c 'print("פרוב")')"
[ -x "$EXE" ] || fail "the built executable פרוב does not exist at $EXE"
"$EXE" > "$WORK/out.txt" 2> "$WORK/err.txt" < /dev/null || { cat "$WORK/err.txt"; fail "the פרוב executable exited with an error"; }
if ! cmp -s "$WORK/out.txt" "$PKG/expected-output.txt"; then
    diff "$PKG/expected-output.txt" "$WORK/out.txt" | head -n 20
    fail "the output of פרוב differs from Spikes/names/expected-output.txt"
fi
echo "פרוב ran and printed exactly expected-output.txt"
