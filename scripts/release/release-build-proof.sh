#!/usr/bin/env bash
# name: proves a trimmed local release without Homebrew: the formula's own build steps on the unpacked tarball build a gikh that prints its version and converts a file to Yiddish and back; both proof projects build against the release repository by file:// URL
# docs/release.md §5. Installs nothing: the steps are those of release/homebrew/gikh.rb.in's
# `install` and `test` blocks, run by hand in a temporary directory (WR.4 runs them through brew).
#
#   scripts/release/release-build-proof.sh [<release-dir>]
#
# <release-dir> is a directory local-release.sh wrote; without it a new local release is made in
# the temporary directory. Everything temporary is deleted at the end.
set -u
fail() { echo "release-build-proof.sh: $1"; exit 1; }
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -P)"
WORK="$(mktemp -d)" || fail "cannot create a temporary directory"
WORK="$(cd "$WORK" && pwd -P)"
trap 'rm -rf "${WORK:?}"' EXIT
REL="${1:-}"
if [ -z "$REL" ]; then
    REL="$WORK/release"
    bash "$ROOT/scripts/release/local-release.sh" "$REL" > "$WORK/release.log" 2>&1 || { cat "$WORK/release.log"; fail "local-release.sh failed"; }
fi
. "$REL/release.env"
TARBALL="$REL/gikh-$VERSION.tar.gz"
[ -f "$TARBALL" ] || fail "no $TARBALL"
[ "$(shasum -a 256 "$TARBALL" | cut -d ' ' -f 1)" = "$SHA256" ] || fail "the tarball's sha256 is not the formula's"
mkdir -p "$WORK/unpacked" && tar -xzf "$TARBALL" -C "$WORK/unpacked" || fail "cannot unpack the tarball"
SRC="$WORK/unpacked/gikh-$VERSION"
echo "tarball: $(tar -tzf "$TARBALL" | grep -vc '/$') files; sha256 matches the formula"

# The formula's install block.
(
    cd "$SRC" || exit 1
    unset CC CXX
    args=(--disable-sandbox -c release --product gikh)
    echo "+ swift build ${args[*]}"
    swift build "${args[@]}" > "$WORK/build.log" 2>&1 || { tail -n 30 "$WORK/build.log"; exit 1; }
    bin_path="$(swift build "${args[@]}" --show-bin-path)" || exit 1
    mkdir -p "$WORK/prefix/bin" && cp "$bin_path/gikh" "$WORK/prefix/bin/gikh"
) || fail "the formula's build steps fail on the trimmed tarball"
G="$WORK/prefix/bin/gikh"
rm -rf "$SRC/.build"

# The formula's test block.
echo "+ gikh --version"; "$G" --version
[ "$("$G" --version)" = "gikh $VERSION" ] || fail "gikh --version is not 'gikh $VERSION'"
T="$WORK/test"; mkdir -p "$T"
printf 'let text = "hello"\nprint(text)\n' > "$T/hello.swift"
(cd "$T" && "$G" to-yiddish hello.swift -o yi && "$G" to-english yi/hello.gikh -o en) > /dev/null || fail "the conversion failed"
cmp -s "$T/hello.swift" "$T/en/hello.swift" || fail "to-english did not give hello.swift back"
echo "the formula's test steps pass"

# The package by URL.
bash "$ROOT/scripts/release/proof-build.sh" swiftpm url "$PACKAGE_URL" "$VERSION" || fail "the SwiftPM proof does not build from the trimmed release"
bash "$ROOT/scripts/release/proof-build.sh" xcode url "$PACKAGE_URL" "$VERSION" || fail "the Xcode proof does not build from the trimmed release"
echo "the trimmed release builds gikh with the formula's steps and both proofs by file:// URL"
