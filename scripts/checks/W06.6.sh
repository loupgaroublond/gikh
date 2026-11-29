#!/usr/bin/env bash
# name: the compiled lexicon is generated from the current lexicon
# Not a handover criterion (proposed W06.6, docs/w06-test-plan.md §8). `gikh lexicon --compiled-lexicon lexicon`
# prints the generated Swift source; it must equal the checked-in file byte for byte (the W03.7 / W05.8 pattern).
set -u
fail() { echo "$1"; exit 1; }
ROOT="${GIKH_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
ROOT="$(cd "$ROOT" 2>/dev/null && pwd)" || fail "GIKH_ROOT is not a directory"
FIX="$ROOT/Tests/Fixtures/W06"
WORK=""
# Build output must not outlive the check under a lock root (Tests/, scripts/, Spikes/): remove
# only .build and .swiftpm directories that this run created.
list_build_dirs() {
    local d
    for d in "$ROOT/Tests" "$ROOT/scripts" "$ROOT/Spikes"; do
        [ -d "$d" ] && find "$d" \( -name .build -o -name .swiftpm \) -type d -prune
    done | sort
    return 0
}
PRE="$(list_build_dirs)"
cleanup() {
    local d
    while IFS= read -r d; do
        [ -n "$d" ] || continue
        grep -qxF -- "$d" <<<"$PRE" || rm -rf -- "$d"
    done < <(list_build_dirs)
    [ -n "$WORK" ] && rm -rf "${WORK:?}"
    return 0
}
trap cleanup EXIT

# The real tool.
build_gikh() {
    swift build --package-path "$ROOT" --product gikh -Xswiftc -warnings-as-errors > "$WORK/gbuild.log" 2>&1 \
        || { tail -n 25 "$WORK/gbuild.log"; fail "swift build --product gikh failed in the root package"; }
    GBIN="$(swift build --package-path "$ROOT" --show-bin-path 2>/dev/null)" || fail "cannot find the build products directory"
    [ -x "$GBIN/gikh" ] || fail "the gikh executable was not built at $GBIN/gikh"
}

generated="$ROOT/Sources/GikhCore/Generated/CompiledLexiconText.swift"
[ -s "$generated" ] || fail "Sources/GikhCore/Generated/CompiledLexiconText.swift is missing or empty"
[ -d "$ROOT/lexicon" ] || fail "the lexicon/ directory does not exist"
WORK="$(mktemp -d)" || fail "cannot create a temporary directory"
build_gikh
"$GBIN/gikh" lexicon --compiled-lexicon "$ROOT/lexicon" > "$WORK/lexicon.swift" 2> "$WORK/lexicon.err" < /dev/null
status=$?
if [ "$status" -ne 0 ]; then
    head -n 10 "$WORK/lexicon.err"
    fail "gikh lexicon --compiled-lexicon lexicon exited $status: $(grep -v '^[[:space:]]*$' "$WORK/lexicon.err" | tail -n 1)"
fi
[ -s "$WORK/lexicon.swift" ] || fail "gikh lexicon --compiled-lexicon lexicon printed nothing"
cmp -s "$WORK/lexicon.swift" "$generated" \
    || fail "Sources/GikhCore/Generated/CompiledLexiconText.swift is out of date: regenerate it with gikh lexicon --compiled-lexicon lexicon"
echo "compiled lexicon is current ($(wc -l < "$generated" | tr -d ' ') lines)"
