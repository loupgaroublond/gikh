#!/usr/bin/env bash
# name: writes docs/install.md with the release's values (version, package URL, tap name, tap URL) in place of its tokens
# docs/release.md §3, choice C6.
#
#   scripts/release/render-install.sh <release.env> <tap-name> <out-file>
#
# <release.env> is the file local-release.sh writes (VERSION, PACKAGE_URL, TAP_URL); at a real
# release it holds the public values. Fails if a token is left or a value is empty.
set -euo pipefail
fail() { echo "render-install.sh: $1" >&2; exit 1; }
[ $# -eq 3 ] || fail "usage: scripts/release/render-install.sh <release.env> <tap-name> <out-file>"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -P)"
# shellcheck disable=SC1090
. "$1"
python3 -I - "$ROOT/docs/install.md" "$3" "${VERSION:-}" "${PACKAGE_URL:-}" "$2" "${TAP_URL:-}" <<'PYTHON'
import re, sys
src, dst, version, package, tap, tap_url = sys.argv[1:7]
t = open(src, encoding="utf-8").read()
for token, value in (("@GIKH_VERSION@", version), ("@GIKH_PACKAGE_URL@", package), ("@GIKH_TAP@", tap), ("@GIKH_TAP_URL@", tap_url)):
    if not value:
        sys.exit("render-install.sh: no value for %s" % token)
    if token not in t:
        sys.exit("render-install.sh: docs/install.md has no %s" % token)
    t = t.replace(token, value)
left = re.findall(r"@GIKH_[A-Z_]+@", t)
if left:
    sys.exit("render-install.sh: tokens left: %s" % ", ".join(sorted(set(left))))
open(dst, "w", encoding="utf-8").write(t)
PYTHON
