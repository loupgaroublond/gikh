#!/usr/bin/env bash
# name: a local release installs with Homebrew from a local tap: gikh on PATH prints its version, converts a file outside the repository to Yiddish and back, passes brew test; the released package builds both proof projects by its file:// URL; everything is uninstalled and untapped afterwards
# docs/release.md §5. Changes the machine while it runs: taps gikh-wrcheck/gikh and installs its
# gikh formula, then uninstalls and untaps (GIKH_WR4_KEEP=1 leaves them, and the release
# directory, and says so). Refuses to run when a formula named gikh is already installed.
set -u
fail() { echo "$1"; exit 1; }
ROOT="${GIKH_ROOT:?GIKH_ROOT is not set}"
export HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_ANALYTICS=1 HOMEBREW_NO_INSTALL_CLEANUP=1 HOMEBREW_NO_ENV_HINTS=1 HOMEBREW_NO_INSTALLED_DEPENDENTS_CHECK=1 NO_COLOR=1
TAP="gikh-wrcheck/gikh"
command -v brew > /dev/null || fail "brew is not installed"
brew list --formula gikh > /dev/null 2>&1 && fail "a formula named gikh is already installed (brew list gikh); uninstall it first"
brew tap | grep -qx "$TAP" && fail "the tap $TAP already exists; run brew untap $TAP first"
WORK="$(mktemp -d)" || fail "cannot create a temporary directory"
WORK="$(cd "$WORK" && pwd -P)"
INSTALLED=0
cleanup() {
    if [ -n "${GIKH_WR4_KEEP:-}" ]; then echo "GIKH_WR4_KEEP: left installed: $TAP/gikh; release directory $WORK/release"; return; fi
    [ "$INSTALLED" -eq 1 ] && brew uninstall --formula "$TAP/gikh" > /dev/null 2>&1
    brew untap "$TAP" > /dev/null 2>&1
    rm -rf "${WORK:?}"
}
trap cleanup EXIT

bash "$ROOT/scripts/release/local-release.sh" "$WORK/release" || fail "local-release.sh failed"
. "$WORK/release/release.env"
brew tap "$TAP" "$TAP_URL" || fail "brew tap failed"
echo "+ brew install $TAP/gikh"
brew install "$TAP/gikh" > "$WORK/install.log" 2>&1 || { tail -n 30 "$WORK/install.log"; fail "brew install failed"; }
INSTALLED=1
grep -E '^(🍺|==> (Installing|Fetching))' "$WORK/install.log" | sed 's/^/  /'
BIN="$(brew --prefix)/bin/gikh"
[ "$(command -v gikh)" = "$BIN" ] || fail "gikh on PATH is $(command -v gikh), not $BIN"
echo "+ gikh --version"; gikh --version
[ "$(gikh --version)" = "gikh $VERSION" ] || fail "gikh --version is not 'gikh $VERSION'"

D="$WORK/roundtrip"; mkdir -p "$D"
printf 'let text = "hello"\nlet count = text.count\nprint(text, count)\n' > "$D/hello.swift"
(cd "$D" && echo "+ gikh to-yiddish hello.swift -o yi" && gikh to-yiddish hello.swift -o yi && cat yi/hello.gikh \
    && echo "+ gikh to-english yi/hello.gikh -o en" && gikh to-english yi/hello.gikh -o en) || fail "the conversion failed"
grep -q '[A-Za-z]' <(sed 's/"[^"]*"//g' "$D/yi/hello.gikh") && fail "yi/hello.gikh has Latin letters outside strings"
cmp -s "$D/hello.swift" "$D/en/hello.swift" || fail "to-english did not give hello.swift back"
echo "to-yiddish then to-english gives the file back, byte for byte"
echo "+ brew test $TAP/gikh"
brew test "$TAP/gikh" > "$WORK/test.log" 2>&1 || { tail -n 20 "$WORK/test.log"; fail "brew test failed"; }
echo "brew test: passed"

bash "$ROOT/scripts/release/render-install.sh" "$WORK/release/release.env" "$TAP" "$WORK/install.md" || fail "render-install.sh failed"
echo "docs/install.md renders with no token left"
bash "$ROOT/scripts/release/proof-build.sh" swiftpm url "$PACKAGE_URL" "$VERSION" || fail "the SwiftPM proof does not build from the released package"
bash "$ROOT/scripts/release/proof-build.sh" xcode url "$PACKAGE_URL" "$VERSION" || fail "the Xcode proof does not build from the released package"
echo "installed by brew from a local tap; the released package builds both proofs by URL"
