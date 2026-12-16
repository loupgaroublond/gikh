#!/usr/bin/env bash
# name: makes a local release of Gikh in a directory outside the repository: a separate, trimmed release repository holding only the tool (package, plugin, wrapper library), its tagged source tarball, and a Homebrew tap
# docs/release.md §1.3, §7. Publishes nothing.
#
#   scripts/release/local-release.sh <out-dir>
#
# Writes, under <out-dir> (created; must not exist or be empty):
#   gikh.git/              a one-commit git repository, tagged with GikhCore.version, holding ONLY
#                          the release tree: Package.swift without its test target, Package.resolved,
#                          Sources/, Plugins/, LICENSE when the repository has one, a README.md
#                          written here and docs/install.md rendered with the public values below.
#                          No Examples/, Tests/, Spikes/, evidence/, tasks/, scripts/, tools/,
#                          bibliotek/, lexicon/, decision log or agent files: SwiftPM clones the
#                          whole repository at the tag, so the release must be its own repository.
#                          The commit message names the source commit.
#   gikh-<version>.tar.gz  `git archive` of that tag: what the formula downloads for a local tap
#   homebrew-gikh/         a git repository holding Formula/gikh.rb, filled from
#                          release/homebrew/gikh.rb.in: the tap, for `brew tap <name> <path>`
#   release.env            VERSION, PACKAGE_URL, TARBALL_URL, TAP_URL, SHA256 as shell assignments
# Before tagging, the release tree is scanned with privacy-scan.py; any finding stops the release.
#
# At a real release (docs/release.md §7) gikh.git is pushed as the public release repository and
#   GIKH_TARBALL_URL   the tarball the formula downloads (e.g. the host's tag archive). The sha256 is
#                      then computed from THAT file, downloaded with curl: a host's generated
#                      archive is not byte-identical to the local `git archive`. GIKH_TARBALL_SHA256
#                      instead gives the sha256 directly (e.g. of a release asset uploaded by hand).
#   GIKH_HOMEPAGE      the formula's homepage
#   GIKH_PACKAGE_URL, GIKH_TAP, GIKH_TAP_URL
#                      the values rendered into the release's docs/install.md (default: example.invalid
#                      placeholders, so no local path ever enters the release tree)
set -euo pipefail
fail() { echo "local-release.sh: $1" >&2; exit 1; }
[ $# -eq 1 ] || fail "usage: scripts/release/local-release.sh <out-dir>"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -P)"
OUT="$1"
if [ -e "$OUT" ] && [ -n "$(ls -A "$OUT")" ]; then fail "$OUT exists and is not empty"; fi
mkdir -p "$OUT"
OUT="$(cd "$OUT" && pwd -P)"
case "$OUT/" in "$ROOT/"*) fail "the out directory must be outside the repository" ;; esac

VERSION="$(sed -n 's/^ *public static let version = "\([^"]*\)".*/\1/p' "$ROOT/Sources/GikhCore/GikhCore.swift")"
[ -n "$VERSION" ] || fail "cannot read GikhCore.version"
command -v jj > /dev/null || fail "jj is not installed"
SOURCE_COMMIT="$(cd "$ROOT" && jj log -r @ --no-graph -T 'commit_id')" || fail "cannot read the source commit"

# 1. The release tree: an allow-list of tracked files.
REPO="$OUT/gikh.git"
mkdir -p "$REPO"
(cd "$ROOT" && jj file list) | grep -E '^(Package\.swift|Package\.resolved|LICENSE(\.[A-Za-z]+)?|Sources/.*|Plugins/.*)$' > "$OUT/files.txt" || true
grep -qx 'Package.swift' "$OUT/files.txt" || fail "jj file list has no Package.swift"
grep -q '^Sources/' "$OUT/files.txt" || fail "jj file list has no Sources/"
(cd "$ROOT" && tar -cf - -T "$OUT/files.txt") | (cd "$REPO" && tar -xf -)
rm -f "$OUT/files.txt"
# Package.swift without the test target: its directory Tests/ is not released, and SwiftPM refuses a
# root package whose target directory is missing (with a misleading "mixed language" error).
python3 -I - "$REPO/Package.swift" <<'PYTHON'
import re, sys
f = sys.argv[1]
t = open(f, encoding="utf-8").read()
t, n = re.subn(r'^[ \t]*\.testTarget\([^\n]*\)\s*,?[ \t]*\n', "", t, flags=re.M)
if n != 1:
    sys.exit("local-release.sh: Package.swift must have exactly one one-line .testTarget (found %d)" % n)
if re.search(r"testTarget|Tests/|Examples|Spikes", t):
    sys.exit("local-release.sh: the release Package.swift still names tests, examples or spikes")
open(f, "w", encoding="utf-8").write(t)
PYTHON
mkdir -p "$REPO/docs"
cat > "$OUT/public.env" <<EOF
VERSION='$VERSION'
PACKAGE_URL='${GIKH_PACKAGE_URL:-https://example.invalid/gikh.git}'
TAP_URL='${GIKH_TAP_URL:-https://example.invalid/homebrew-gikh}'
EOF
bash "$ROOT/scripts/release/render-install.sh" "$OUT/public.env" "${GIKH_TAP:-example/gikh}" "$REPO/docs/install.md"
rm -f "$OUT/public.env"
LICENSE_NOTE="See LICENSE."
ls "$REPO"/LICENSE* > /dev/null 2>&1 || LICENSE_NOTE="No license has been chosen yet."
cat > "$REPO/README.md" <<EOF
# Gikh (גיך)

Write Swift in Yiddish. Gikh is a bidirectional transpiler between Swift and Yiddish Swift
(\`.gikh\` files), with a SwiftPM build plugin that compiles \`.gikh\` sources and a Yiddish wrapper
library over Apple's frameworks.

This repository is the release of Gikh $VERSION: the \`gikh\` command, the plugin and the wrapper
library. Install and use it as \`docs/install.md\` says.

$LICENSE_NOTE
EOF
GIT=(git -C "$REPO" -c user.name="Gikh release" -c user.email="release@example.invalid" -c commit.gpgsign=false -c tag.gpgsign=false)
"${GIT[@]}" init -q -b main
"${GIT[@]}" add -A
python3 -I "$ROOT/scripts/release/privacy-scan.py" --root "$REPO" "$REPO" > "$OUT/privacy-scan.log" || { cat "$OUT/privacy-scan.log" >&2; fail "the release tree holds private data"; }
rm -f "$OUT/privacy-scan.log"
"${GIT[@]}" commit -q -m "Gikh $VERSION" -m "Built from commit $SOURCE_COMMIT of the development repository by scripts/release/local-release.sh."
"${GIT[@]}" tag "$VERSION"

# 2. The source tarball, from the same tag, and its sha256: of the file the formula will download.
TARBALL="$OUT/gikh-$VERSION.tar.gz"
"${GIT[@]}" archive --format=tar.gz --prefix="gikh-$VERSION/" -o "$TARBALL" "$VERSION"
TARBALL_URL="${GIKH_TARBALL_URL:-file://$TARBALL}"
if [ -n "${GIKH_TARBALL_SHA256:-}" ]; then
    SHA="$GIKH_TARBALL_SHA256"
elif [ -n "${GIKH_TARBALL_URL:-}" ]; then
    curl -fsSL -o "$OUT/downloaded.tar.gz" "$GIKH_TARBALL_URL" || fail "cannot download $GIKH_TARBALL_URL to compute its sha256 (publish it first, or give GIKH_TARBALL_SHA256)"
    SHA="$(shasum -a 256 "$OUT/downloaded.tar.gz" | cut -d ' ' -f 1)"
    rm -f "$OUT/downloaded.tar.gz"
else
    SHA="$(shasum -a 256 "$TARBALL" | cut -d ' ' -f 1)"
fi
[[ "$SHA" =~ ^[0-9a-f]{64}$ ]] || fail "not a sha256: $SHA"

# 3. The tap.
TAP="$OUT/homebrew-gikh"
mkdir -p "$TAP/Formula"
HOMEPAGE="${GIKH_HOMEPAGE:-https://example.invalid/gikh}"
python3 -I - "$ROOT/release/homebrew/gikh.rb.in" "$TAP/Formula/gikh.rb" "$TARBALL_URL" "$SHA" "$HOMEPAGE" <<'PYTHON'
import sys
src, dst, url, sha, home = sys.argv[1:6]
t = open(src, encoding="utf-8").read()
for token, value in (("@URL@", url), ("@SHA256@", sha), ("@HOMEPAGE@", home)):
    if t.count(token) != 1:
        sys.exit("%s must contain %s exactly once" % (src, token))
    t = t.replace(token, value)
open(dst, "w", encoding="utf-8").write(t)
PYTHON
TGIT=(git -C "$TAP" -c user.name="Gikh release" -c user.email="release@example.invalid" -c commit.gpgsign=false)
"${TGIT[@]}" init -q -b main
"${TGIT[@]}" add -A
"${TGIT[@]}" commit -q -m "gikh $VERSION"

cat > "$OUT/release.env" <<EOF
VERSION='$VERSION'
PACKAGE_URL='file://$REPO'
TARBALL_URL='$TARBALL_URL'
TAP_URL='$TAP'
SHA256='$SHA'
EOF
echo "local release $VERSION in $OUT ($(git -C "$REPO" ls-files | wc -l | tr -d ' ') files, from commit $SOURCE_COMMIT)"
cat "$OUT/release.env"
