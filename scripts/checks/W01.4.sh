#!/usr/bin/env bash
# name: a package whose only source is one .gikh file builds through the plugin, runs, and leaves no new files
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
PKG="$SPIKES/plugin-hello"
[ -f "$PKG/Package.swift" ] || fail "Spikes/plugin-hello/Package.swift does not exist"
[ -s "$PKG/expected-output.txt" ] || fail "Spikes/plugin-hello/expected-output.txt is missing or empty"
WORK="$(mktemp -d)" || fail "cannot create a temporary directory"
trap 'rm -rf "$WORK"' EXIT

# Source files outside .build/: the one .gikh, and no .swift but Package.swift.
sources_ok() {
    local when="$1" gikh swift
    gikh="$(find "$PKG" -path "$PKG/.build" -prune -o -name '*.gikh' -type f -print | wc -l | tr -d ' ')"
    [ "$gikh" = "1" ] || fail "$when: Spikes/plugin-hello must hold exactly one .gikh file, found $gikh"
    swift="$(find "$PKG" -path "$PKG/.build" -prune -o -name '*.swift' -type f -print | grep -v -x "$PKG/Package.swift" || true)"
    [ -z "$swift" ] || { echo "$swift"; fail "$when: a .swift file other than Package.swift exists outside .build/"; }
}
# Content of every file outside .build/, so any new or changed file shows.
snapshot() {
    find "$PKG" -path "$PKG/.build" -prune -o -type f -print0 | sort -z | xargs -0 shasum 2>/dev/null
    if git -C "$PKG" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
        git -C "$PKG" status --porcelain --untracked-files=all -- . 2>&1
    fi
}

sources_ok "before the build"
GIKH_FILE="$(find "$PKG" -path "$PKG/.build" -prune -o -name '*.gikh' -type f -print)"
snapshot > "$WORK/before.txt"

# Start from nothing so the generated file must come from the plugin run.
rm -rf "$PKG/.build"
swift build --package-path "$PKG" > "$WORK/build.log" 2>&1 \
    || { tail -n 25 "$WORK/build.log"; fail "swift build failed in Spikes/plugin-hello"; }

sources_ok "after the build"
snapshot > "$WORK/after.txt"
if ! cmp -s "$WORK/before.txt" "$WORK/after.txt"; then
    diff "$WORK/before.txt" "$WORK/after.txt" | head -n 20
    fail "the build changed files outside .build/ in Spikes/plugin-hello (git status or file contents differ)"
fi

# A .swift file produced from the .gikh file exists under .build/.
GEN=""
while IFS= read -r f; do
    if grep -q '#sourceLocation' "$f" && grep -qF "$(basename "$GIKH_FILE")" "$f"; then GEN="$f"; break; fi
done < <(find "$PKG/.build" -name '*.swift' -type f 2>/dev/null)
[ -n "$GEN" ] || fail "no generated .swift file with a #sourceLocation for $(basename "$GIKH_FILE") exists under Spikes/plugin-hello/.build/ (the plugin did not produce one)"
echo "generated: ${GEN#"$PKG"/}"

BIN="$(swift build --package-path "$PKG" --show-bin-path 2>/dev/null)" || fail "cannot find the build products directory"
[ -x "$BIN/hello" ] || fail "the executable hello was not built at $BIN/hello"
"$BIN/hello" > "$WORK/out.txt" 2> "$WORK/err.txt" < /dev/null || { cat "$WORK/err.txt"; fail "hello exited with an error"; }
if ! cmp -s "$WORK/out.txt" "$PKG/expected-output.txt"; then
    diff "$PKG/expected-output.txt" "$WORK/out.txt" | head -n 20
    fail "the output of hello differs from Spikes/plugin-hello/expected-output.txt"
fi
echo "plugin-hello built from one .gikh, printed exactly expected-output.txt, and left the tree unchanged"
