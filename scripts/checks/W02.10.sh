#!/usr/bin/env bash
# name: the real lexicon passes the lexicon check, and its keyword entries build a table with no collision and no word missing from canonical and suggested
# Follow-up to the W02 review (finding S7, task 0030). W02.9 only loads the
# real lexicon. This check also runs the two CLI commands that apply W02.8's
# machinery to it:
#   gikh lexicon --check <dir>          loads the three tier files; non-zero on
#                                        any load error or tier conflict
#   gikh lexicon --keyword-table <dir>  builds dictionary 1 from the keyword
#                                        entries; non-zero when the entries
#                                        collide (a second keyword entry for one
#                                        English word, two keywords with one
#                                        Yiddish, a non-Swift keyword) or when a
#                                        word the table uses is in neither
#                                        canonical nor suggested; prints the
#                                        Swift source of the table to stdout
# GIKH_LEXICON_DIR (default: lexicon) lets a failure be demonstrated on a copy.
set -u
fail() { echo "$1"; exit 1; }
dir="${GIKH_LEXICON_DIR:-lexicon}"
swift build -Xswiftc -warnings-as-errors >/dev/null 2>&1 || fail "swift build failed"
bin="$(swift build --show-bin-path)/gikh"
[ -x "$bin" ] || fail "gikh executable not found at $bin"
"$bin" lexicon --check "$dir" || fail "gikh lexicon --check $dir reported problems"
errors="$(mktemp)"
table="$(mktemp)"
trap 'rm -f "$errors" "$table"' EXIT
if ! "$bin" lexicon --keyword-table "$dir" >"$table" 2>"$errors"; then
    grep -v '^issue: no row for keyword' "$errors"
    fail "gikh lexicon --keyword-table $dir failed (collision, or a word missing from canonical and suggested)"
fi
[ -s "$table" ] || fail "gikh lexicon --keyword-table $dir printed no table"
echo "$dir: the keyword entries build a table with no collision and no missing word"
