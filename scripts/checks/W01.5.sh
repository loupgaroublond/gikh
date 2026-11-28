#!/usr/bin/env bash
# name: gikh compile hello.gikh -o <path> produces an executable that prints the expected output, leaving nothing next to the source
# GIKH_SPIKES_DIR points the check at another copy of Spikes/ (negative tests only;
# it is refused when GIKH_SAVE_EVIDENCE is set).
set -u
fail() { echo "$1"; exit 1; }
ROOT="${GIKH_ROOT:?GIKH_ROOT is not set}"
SPIKES="${GIKH_SPIKES_DIR:-$ROOT/Spikes}"
if [ -n "${GIKH_SPIKES_DIR:-}" ]; then
    echo "NOTE: GIKH_SPIKES_DIR override in effect: $SPIKES"
    [ -z "${GIKH_SAVE_EVIDENCE:-}" ] || fail "GIKH_SPIKES_DIR must not be set while GIKH_SAVE_EVIDENCE is set"
fi
DIR="$SPIKES/compile-hello"
[ -f "$DIR/hello.gikh" ] || fail "Spikes/compile-hello/hello.gikh does not exist"
[ -s "$DIR/expected-output.txt" ] || fail "Spikes/compile-hello/expected-output.txt is missing or empty"
WORK="$(mktemp -d)" || fail "cannot create a temporary directory"
trap 'rm -rf "$WORK"' EXIT

swift build --package-path "$ROOT" --product gikh > "$WORK/build.log" 2>&1 \
    || { tail -n 25 "$WORK/build.log"; fail "swift build --product gikh failed in the root package"; }
BIN="$(swift build --package-path "$ROOT" --show-bin-path 2>/dev/null)" || fail "cannot find the build products directory"
[ -x "$BIN/gikh" ] || fail "the gikh executable was not built at $BIN/gikh"

snapshot() { find "$DIR" -print0 | sort -z | xargs -0 shasum 2>&1; find "$DIR" | sort; }
snapshot > "$WORK/before.txt"

OUT="$WORK/out/hello"
mkdir -p "$WORK/out"
"$BIN/gikh" compile "$DIR/hello.gikh" -o "$OUT" > "$WORK/compile.log" 2>&1 < /dev/null \
    || { tail -n 25 "$WORK/compile.log"; fail "gikh compile exited with an error"; }
[ -x "$OUT" ] || fail "gikh compile did not produce an executable at the -o path"

snapshot > "$WORK/after.txt"
if ! cmp -s "$WORK/before.txt" "$WORK/after.txt"; then
    diff "$WORK/before.txt" "$WORK/after.txt" | head -n 20
    fail "gikh compile left new or changed files next to hello.gikh"
fi

"$OUT" > "$WORK/run.txt" 2> "$WORK/err.txt" < /dev/null || { cat "$WORK/err.txt"; fail "the compiled hello exited with an error"; }
if ! cmp -s "$WORK/run.txt" "$DIR/expected-output.txt"; then
    diff "$DIR/expected-output.txt" "$WORK/run.txt" | head -n 20
    fail "the compiled program's output differs from Spikes/compile-hello/expected-output.txt"
fi
echo "gikh compile produced an executable that printed exactly expected-output.txt; nothing left beside the source"
