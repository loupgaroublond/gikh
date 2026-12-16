#!/usr/bin/env bash
# name: the package has a library product per wrapper module of bibliotek/manifest.yaml, named as the module, plus the GikhPlugin plugin and the gikh executable
set -u
fail() { echo "$1"; exit 1; }
ROOT="${GIKH_ROOT:?GIKH_ROOT is not set}"
WORK="$(mktemp -d)" || fail "cannot create a temporary directory"
trap 'rm -rf "$WORK"' EXIT
swift package --package-path "$ROOT" dump-package > "$WORK/package.json" 2> "$WORK/err" || { cat "$WORK/err"; fail "swift package dump-package failed"; }
python3 -I - "$WORK/package.json" "$ROOT/bibliotek/manifest.yaml" <<'PYTHON'
import json, re, sys, unicodedata
nfc = lambda s: unicodedata.normalize("NFC", s)
pkg = json.load(open(sys.argv[1], encoding="utf-8"))
modules = [nfc(m) for m in re.findall(r'^  - \{english: "[^"]+", yiddish: "([^"]+)", compiled:', open(sys.argv[2], encoding="utf-8").read(), re.M)]
if not modules:
    sys.exit("bibliotek/manifest.yaml lists no wrapper module")
products = {}
for p in pkg["products"]:
    kind = next(iter(p["type"]))
    products[nfc(p["name"])] = (kind, [nfc(t) for t in p["targets"]])
bad = []
for m in modules:
    if products.get(m) != ("library", [m]):
        bad.append("%s: %r" % (m, products.get(m)))
if products.get("GikhPlugin", ("",))[0] != "plugin":
    bad.append("GikhPlugin is not a plugin product")
if products.get("gikh", ("",))[0] != "executable":
    bad.append("gikh is not an executable product")
for line in bad:
    print(line)
if bad:
    sys.exit("%d product problem(s)" % len(bad))
print("%d wrapper products, each named as its module: %s" % (len(modules), " ".join(modules)))
PYTHON
