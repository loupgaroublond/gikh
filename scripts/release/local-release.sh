#!/usr/bin/env bash
# name: makes a local release of Gikh (a tagged git repository, its source tarball, a Homebrew tap) in a directory outside the repository
# docs/release.md §1.3, §7. Publishes nothing.
#
#   scripts/release/local-release.sh <out-dir>
#
# Writes, under <out-dir> (created; must not exist or be empty):
#   gikh.git/              a one-commit git repository of the files `jj file list` reports for this
#                          tree, tagged with GikhCore.version: the Swift package, for SwiftPM by
#                          file:// URL
#   gikh-<version>.tar.gz  `git archive` of that tag: what the formula downloads
#   homebrew-gikh/         a git repository holding Formula/gikh.rb, filled from
#                          release/homebrew/gikh.rb.in: the tap, for `brew tap <name> <path>`
#   release.env            VERSION, PACKAGE_URL, TARBALL_URL, TAP_URL as shell assignments
# At a real release the same tree is tagged in the public repository and the formula gets the
# public tarball URL (GIKH_TARBALL_URL, GIKH_HOMEPAGE override the local values).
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

# 1. The package repository.
REPO="$OUT/gikh.git"
mkdir -p "$REPO"
(cd "$ROOT" && jj file list) > "$OUT/files.txt" || fail "jj file list failed"
[ -s "$OUT/files.txt" ] || fail "jj file list printed nothing"
(cd "$ROOT" && tar -cf - -T "$OUT/files.txt") | (cd "$REPO" && tar -xf -)
rm -f "$OUT/files.txt"
GIT=(git -C "$REPO" -c user.name="Gikh release" -c user.email="release@example.invalid" -c commit.gpgsign=false -c tag.gpgsign=false)
"${GIT[@]}" init -q -b main
"${GIT[@]}" add -A
"${GIT[@]}" commit -q -m "Gikh $VERSION"
"${GIT[@]}" tag "$VERSION"

# 2. The source tarball.
TARBALL="$OUT/gikh-$VERSION.tar.gz"
"${GIT[@]}" archive --format=tar.gz --prefix="gikh-$VERSION/" -o "$TARBALL" "$VERSION"
SHA="$(shasum -a 256 "$TARBALL" | cut -d ' ' -f 1)"

# 3. The tap.
TAP="$OUT/homebrew-gikh"
mkdir -p "$TAP/Formula"
TARBALL_URL="${GIKH_TARBALL_URL:-file://$TARBALL}"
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
EOF
echo "local release $VERSION in $OUT"
cat "$OUT/release.env"
