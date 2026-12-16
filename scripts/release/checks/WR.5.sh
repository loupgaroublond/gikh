#!/usr/bin/env bash
# name: the public documents are fit to publish: install.md renders with no token left and names only wrapper products that exist; the acceptance spec has no Yiddish, no example file names and no repository paths; no WR file holds a home-directory path
set -u
fail() { echo "$1"; exit 1; }
ROOT="${GIKH_ROOT:?GIKH_ROOT is not set}"
WORK="$(mktemp -d)" || fail "cannot create a temporary directory"
trap 'rm -rf "$WORK"' EXIT
printf "VERSION='9.9.9'\nPACKAGE_URL='https://example.invalid/gikh.git'\nTAP_URL='https://example.invalid/homebrew-gikh'\n" > "$WORK/release.env"
bash "$ROOT/scripts/release/render-install.sh" "$WORK/release.env" "example/gikh" "$WORK/install.md" || fail "docs/install.md does not render"
python3 -I - "$ROOT" "$WORK/install.md" <<'PYTHON'
import os, re, sys, unicodedata
root, rendered = sys.argv[1:3]
nfc = lambda s: unicodedata.normalize("NFC", s)
problems = []
install = open(rendered, encoding="utf-8").read()
modules = {nfc(m) for m in re.findall(r'^  - \{english: "[^"]+", yiddish: "([^"]+)", compiled:', open(os.path.join(root, "bibliotek/manifest.yaml"), encoding="utf-8").read(), re.M)}
named = {nfc(m) for m in re.findall("^\\|[^|\\n]*\\| `(״[^`\\s]+)`", install, re.M)} | {nfc(m) for m in re.findall("product: (״\\S+)", install)} | {nfc(m) for m in re.findall('product\\(name: "(״[^"]+)"', install)}
for m in sorted(named - modules):
    problems.append("install.md names %s, which is not a wrapper product" % m)
for m in sorted(modules - named):
    problems.append("install.md's module table misses %s" % m)
if "ביבליאָטעק" in nfc(install):
    problems.append("install.md mentions the umbrella product")
spec = open(os.path.join(root, "docs/release-acceptance-spec.md"), encoding="utf-8").read()
if re.search("[֐-׿יִ-ﭏ]", spec):
    problems.append("the spec contains Hebrew-script characters")
if "Examples/" in spec:
    problems.append("the spec names the repository's Examples/ directory")
stems = set()
for app in os.listdir(os.path.join(root, "Examples")):
    src = os.path.join(root, "Examples", app, "Sources")
    if os.path.isdir(src):
        for a, _, bs in os.walk(src):
            stems |= {b[:-5] for b in bs if b.endswith(".gikh")}
for s in sorted(s for s in stems if sum(c.isupper() for c in s) >= 2):  # compound names, not plain words
    if re.search(r"\b%s\b" % re.escape(s), spec):
        problems.append("the spec names the example source file %s" % s)
home = re.compile(r"/(?:Users|home)/[A-Za-z0-9._-]+/")
for top in ["docs/release.md", "docs/install.md", "docs/release-acceptance-spec.md", "release", "scripts/release", "evidence/WR"]:
    path = os.path.join(root, top)
    files = [path] if os.path.isfile(path) else [os.path.join(a, b) for a, _, bs in os.walk(path) for b in bs]
    for f in files:
        try:
            t = open(f, encoding="utf-8").read()
        except (UnicodeDecodeError, OSError):
            continue
        for m in home.finditer(t):
            problems.append("%s holds a home-directory path (%s)" % (os.path.relpath(f, root), m.group(0)))
            break
for p in problems:
    print(p)
if problems:
    sys.exit("%d problem(s)" % len(problems))
print("install.md renders; it names the %d wrapper products and nothing else; the spec is clean; no home paths" % len(modules))
PYTHON
