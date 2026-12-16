#!/usr/bin/env bash
# name: self-test of privacy-scan.py: the one allowance (the copyright holder's name on the two holder lines of the root LICENSE.md) and every case that must stay refused
# docs/release.md §4.1. Builds small trees in a temporary directory and runs the scan over them with a
# MADE-UP git user name and email, injected the way the scan reads them (GIT_CONFIG_GLOBAL), so no real
# name is written here. Exit 0 when every case behaves as stated.
#   bash scripts/release/privacy-scan-selftest.sh
set -u
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -P)"
SCAN="${PRIVACY_SCAN:-$ROOT/scripts/release/privacy-scan.py}"   # PRIVACY_SCAN: another copy of the scan (to see the cases fail on the old one)
T="$(mktemp -d)" || exit 2
trap 'rm -rf "${T:?}"' EXIT
export GIT_CONFIG_GLOBAL="$T/gitconfig" GIT_CONFIG_NOSYSTEM=1
NAME="Zelda Quuxbert"
# The scan refuses these shapes in every public file, this one included: so they are assembled here.
AT="@"; HOMES="/Use""rs"; FOLDERS="/var/fol""ders"; UUID="123e4567-e89b-12d3""-a456-426614174000"
printf '[user]\n\tname = Zelda Quuxbert\n\temail = zelda.quuxbert'"$AT"'fixture.example.invalid\n' > "$GIT_CONFIG_GLOBAL"
COPY="Copyright (c) 2026 $NAME"
DEF="1.5. \"Copyright Holder\" means $NAME and any successors or assigns."
failures=0; n=0
# tree <dir> <file> <line>...   (re)creates the file with the given lines
tree() { local d="$T/$1" f="$2"; shift 2; mkdir -p "$d/$(dirname "$f")"; printf '%s\n' "$@" > "$d/$f"; }
# expect <allowed|refused> <description> <dir> [--no-root | --sub <subdir> | --root-sub <subdir>]
# --no-root scans the directory by a path relative to $T: an absolute temporary path would itself be refused.
# --sub <subdir> scans <dir>/<subdir> with --root <dir>; --root-sub <subdir> scans <dir> with --root <dir>/<subdir>
# (how WR.7 scans the unpacked tarball): the allowance follows --root, not the scanned path.
expect() {
    local want="$1" what="$2" d="$T/$3" out rc
    n=$((n + 1))
    if [ "${4:-}" = "--no-root" ]; then out="$(cd "$T" && python3 -I "$SCAN" "$3" 2>&1)"
    elif [ "${4:-}" = "--sub" ]; then out="$(python3 -I "$SCAN" --root "$d" "$d/$5" 2>&1)"
    elif [ "${4:-}" = "--root-sub" ]; then out="$(python3 -I "$SCAN" --root "$d/$5" "$d" 2>&1)"
    else out="$(python3 -I "$SCAN" --root "$d" "$d" 2>&1)"; fi
    rc=$?
    local ok=1
    if [ "$want" = allowed ]; then [ $rc -eq 0 ] || ok=0; else [ $rc -eq 1 ] || ok=0; fi
    # the log of a scan never holds the matched text (a file NAME is printed as it is: that case sets NAME_IN_OUTPUT_OK)
    if [ -z "${NAME_IN_OUTPUT_OK:-}" ] && printf '%s' "$out" | grep -qi -e "Zelda" -e "Quuxbert" -e "fixture.example"; then ok=0; what="$what (THE OUTPUT NAMES THE NAME)"; fi
    if [ $ok -eq 1 ]; then echo "ok   $n $want: $what"; else echo "FAIL $n $want: $what (exit $rc)"; printf '%s\n' "$out" | sed 's/^/       /'; failures=$((failures + 1)); fi
}
# a. the holder lines of the root LICENSE.md
tree a LICENSE.md "# License" "" "$COPY" "" "$DEF" "Some other text."
expect allowed "the copyright line and the holder definition in the root LICENSE.md" a
tree a2 LICENSE.md "Copyright 2026 $NAME" "Copyright (c) 2024-2026 $NAME" "Copyright © 2026 $NAME"
expect allowed "the copyright line in its variants (no (c), a year range, ©)" a2
# b. the same name elsewhere
tree b LICENSE.md "$COPY"; tree b README.md "Written by $NAME."
expect refused "the name in README.md next to an allowed LICENSE.md" b
tree b2 notes/license.md "$COPY"
expect refused "the copyright line in a differently named file (license.md)" b2
tree b3 LICENSE "$COPY"; tree b3 LICENSE.txt "$COPY"
expect refused "the copyright line in LICENSE and LICENSE.txt (only LICENSE.md is the allowance)" b3
tree b4 "$NAME.md" "hello"
NAME_IN_OUTPUT_OK=1 expect refused "the name in a file name" b4
tree b5 LICENSE.md "$COPY"
expect refused "the root LICENSE.md scanned without --root (nothing is allowed then)" b5 --no-root
# c. the name in LICENSE.md outside the two holder lines
tree c1 LICENSE.md "$COPY" "Contact $NAME for other terms."
expect refused "the name in a sentence of LICENSE.md" c1
tree c2 LICENSE.md "$COPY and others"
expect refused "the copyright line with anything after the name" c2
tree c3 LICENSE.md "Copyright (c) 2026 Quuxbert"
expect refused "the copyright line with a partial name" c3
tree c4 LICENSE.md "Copyright (c) 2026 $NAME ${HOMES}/someone/project"
expect refused "the copyright line with a home path" c4
tree c5 LICENSE.md "See ${HOMES}/$NAME/LICENSE"
expect refused "the name in a path in LICENSE.md" c5
tree c6 LICENSE.md "Copyright (c) 2026 Someone Else $NAME"
expect refused "the copyright line with text before the name" c6
tree c7 LICENSE.md "- $COPY" "Note: $COPY"
expect refused "the copyright line quoted inside a list item or a note" c7
tree c8 LICENSE.md "1.5. \"Copyright Holder\" means $NAME, who lives nearby."
expect refused "the holder definition with other words after the name" c8
tree c9 LICENSE.md "$COPY" "$COPY" "$DEF" "$DEF"
expect allowed "the holder lines repeated" c9
# d. email addresses in LICENSE.md
tree d1 LICENSE.md "$COPY" "Questions: someone${AT}corp.invalid-test.org"
expect refused "an email address in LICENSE.md" d1
tree d2 LICENSE.md "$COPY <zelda.quuxbert${AT}fixture.example.invalid>"
expect refused "the git email on the copyright line" d2
tree d3 LICENSE.md "$COPY" "Mail: person${AT}somewhere.net"
expect refused "an unlisted email address on its own line" d3
tree d4 LICENSE.md "$COPY" "Mail: person${AT}example.org"
expect allowed "an email address on the existing allow list is still allowed (rule unchanged)" d4
# e. a LICENSE.md that is not the root one
tree e1 sub/LICENSE.md "$COPY"
expect refused "LICENSE.md in a subdirectory" e1
tree e2 LICENSE.md "$COPY"; tree e2 sub/LICENSE.md "$COPY"
expect refused "a second LICENSE.md in a subdirectory beside the root one" e2
tree e3 gikh-1.0/LICENSE.md "$COPY"
expect refused "LICENSE.md one directory below the scan root (a tarball prefix is not the root)" e3
tree e4 gikh-1.0/LICENSE.md "$COPY"
expect refused "LICENSE.md directly under the scanned path but not under --root" e4 --sub gikh-1.0
tree e5 gikh-1.0/LICENSE.md "$COPY"
expect allowed "--root names the tarball prefix and its parent is scanned: the prefix's LICENSE.md is the root one" e5 --root-sub gikh-1.0
tree e6 gikh-1.0/LICENSE.md "$COPY"; tree e6 stray.txt "$COPY"
expect refused "a file beside the --root directory is still scanned, without the allowance" e6 --root-sub gikh-1.0
# f. no license: unchanged
tree f1 README.md "Nothing here."; tree f1 Sources/a.swift "let x = 1"
expect allowed "a tree without a license" f1
tree f2 README.md "see ${HOMES}/someone/x"
expect refused "a home path (rule unchanged)" f2
tree f3 README.md "id $UUID"
expect refused "a UUID (rule unchanged)" f3
tree f4 LICENSE.md "$COPY" "id $UUID"
expect refused "a UUID in LICENSE.md (rule unchanged)" f4
tree f5 LICENSE.md "$COPY" "tmp $FOLDERS/ab/cd"
expect refused "a per-user temporary path in LICENSE.md (rule unchanged)" f5
echo "privacy-scan self-test: $((n - failures)) of $n cases behave as stated"
[ $failures -eq 0 ]
