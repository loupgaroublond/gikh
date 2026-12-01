#!/usr/bin/env bash
# name: gikh bridge --generate --check finds the committed ביבליאטעק byte-identical to what the generator makes, also under another locale, time zone and checkout path, and writes nothing
# Plan: docs/w08-test-plan.md §5 (W08.4), docs/bibliotek-generator.md §14. Not a Swift suite: the generator's
# determinism is tested in W07's suites. A negative control (three generated files changed in the copy) shows --check can fail and names each difference.
# GIKH_ROOT (default: the repository containing this script) names the tree to check.
set -u
export NO_COLOR=1   # compiler and test output without colour codes (task 0111)
fail() { echo "$1"; exit 1; }
ROOT="${GIKH_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"

# --- preconditions ------------------------------------------------------------------------------------
[ -d "$ROOT/bibliotek" ] || fail "no bibliotek/ directory: nothing was generated yet (W07)"
for f in config.yaml manifest.yaml selection.yaml macros-and-selectors.yaml; do
    [ -s "$ROOT/bibliotek/$f" ] || fail "bibliotek/$f does not exist or is empty"
done
[ -s "$ROOT/Sources/GikhCore/Generated/CompiledBibliotek.swift" ] || fail "Sources/GikhCore/Generated/CompiledBibliotek.swift does not exist or is empty"
WRAPDIRS=()
for d in "$ROOT"/Sources/ביבליא*; do
    [ -d "$d" ] && WRAPDIRS+=("$d")
done
[ "${#WRAPDIRS[@]}" -gt 0 ] || fail "no committed wrapper library: Sources/ביבליא*/ does not exist"
[ -n "$(find "${WRAPDIRS[0]}" -name '*.swift' -print -quit)" ] || fail "the committed wrapper library ${WRAPDIRS[0]#"$ROOT"/} holds no .swift file"

WORK="$(mktemp -d)" || fail "cannot create a temporary directory"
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
    rm -rf "${WORK:?}"
}
trap cleanup EXIT

# A digest of everything --check must not write: bibliotek/, the generated sources, the wrapper library.
generated_state() {
    (cd "$1" && { find bibliotek Sources/GikhCore/Generated -type f; for d in Sources/ביבליא*; do find "$d" -type f; done; } \
        | LC_ALL=C sort | while IFS= read -r f; do shasum -a 256 "$f"; done) | shasum -a 256 | cut -d' ' -f1
}
porcelain() { # git status of the generated paths, or nothing outside a git repository
    git -C "$ROOT" rev-parse --is-inside-work-tree > /dev/null 2>&1 || { echo "not-a-git-tree"; return 0; }
    (cd "$ROOT" && git status --porcelain -- bibliotek Sources/GikhCore/Generated Sources/ביבליא* 2>&1)
}
STATE_BEFORE="$(generated_state "$ROOT")"
PORCELAIN_BEFORE="$(porcelain)"

swift build --package-path "$ROOT" --product gikh -Xswiftc -warnings-as-errors > "$WORK/gbuild.log" 2>&1 \
    || { tail -n 25 "$WORK/gbuild.log"; fail "swift build --product gikh failed in the root package"; }
GBIN="$(swift build --package-path "$ROOT" --show-bin-path 2>/dev/null)" || fail "cannot find the build products directory"
GIKH="$GBIN/gikh"
[ -x "$GIKH" ] || fail "the gikh executable was not built at $GIKH"
"$GIKH" bridge --generate --no-such-option > "$WORK/probe.out" 2> "$WORK/probe.err" < /dev/null
status=$?
if [ "$status" -ge 128 ] || grep -q -e 'unimplemented' -e 'unknown command' "$WORK/probe.err"; then
    fail "gikh bridge --generate is not implemented (exit $status: $(grep -v '^[[:space:]]*$' "$WORK/probe.err" | head -n 1))"
fi

# Runs 1 and 2 below each regenerate the whole ביבליאטעק in memory (minutes each); they read different trees and run
# at the same time. The negative control (one changed byte must be noticed) is folded into run 2: three generated
# files of the copy are changed before it, and BG §14 says --check names every file that differs, so run 2 must
# name exactly those three: that is both "the rest is byte-identical under another locale, time zone and path" and
# "--check notices a changed byte". Run 1, in place and unchanged, must exit 0.

# --- the copy at another absolute path -------------------------------------------------------------------------------
COPY="$WORK/another/place/copy"
mkdir -p "$COPY" || fail "cannot create the copy directory"
if git -C "$ROOT" rev-parse --is-inside-work-tree > /dev/null 2>&1; then
    # tracked files plus untracked, not-ignored ones, from the working tree (what a clone of this tree would hold)
    (cd "$ROOT" && git ls-files -z --cached --others --exclude-standard) > "$WORK/files.z" || fail "git ls-files failed"
    (cd "$ROOT" && while IFS= read -r -d '' f; do [ -e "$f" ] && printf '%s\0' "$f"; done < "$WORK/files.z") > "$WORK/files-existing.z"
    python3 -I - "$ROOT" "$COPY" "$WORK/files-existing.z" <<'PYTHON' || fail "cannot copy the tracked files into the temporary directory"
import os, shutil, sys
root, dest, listing = sys.argv[1:4]
names = [n for n in open(listing, "rb").read().split(b"\0") if n]
if not names:
    sys.exit(1)
for n in names:
    s, d = os.path.join(os.fsencode(root), n), os.path.join(os.fsencode(dest), n)
    os.makedirs(os.path.dirname(d), exist_ok=True)
    if os.path.islink(s):
        os.symlink(os.readlink(s), d)
    else:
        shutil.copy2(s, d)
PYTHON
else
    (cd "$ROOT" && tar --exclude=.build --exclude=.git --exclude=.jj --exclude=.worktrees --exclude=.mode-a --exclude=DerivedData -cf - .) | (cd "$COPY" && tar -xf -) \
        || fail "cannot copy the tree into the temporary directory"
fi
[ -s "$COPY/bibliotek/manifest.yaml" ] || fail "the copy of the tree has no bibliotek/manifest.yaml"
[ "$(generated_state "$COPY")" = "$STATE_BEFORE" ] || fail "the copy of the tree does not hold the same generated files as the original (cannot compare)"

# --- the negative control's changes, in the copy only ------------------------------------------------------------------
# manifest.yaml: one byte appended; CompiledBibliotek.swift and the last wrapper file (by path): one letter in the
# middle changes case (same size, so a comparison of sizes, prefixes or suffixes alone cannot notice it).
last_wrapper="$(cd "$COPY" && for d in Sources/ביבליא*; do find "$d" -type f -name '*.swift'; done | LC_ALL=C sort | tail -n 1)"
[ -n "$last_wrapper" ] || fail "the copy holds no wrapper .swift file"
SEEDED=("bibliotek/manifest.yaml" "Sources/GikhCore/Generated/CompiledBibliotek.swift" "$last_wrapper")
printf ' ' >> "$COPY/bibliotek/manifest.yaml" || fail "cannot change the control copy"
python3 -I - "$COPY/${SEEDED[1]}" "$COPY/${SEEDED[2]}" <<'PYTHON' || fail "cannot change the control copy"
import sys
for path in sys.argv[1:]:
    data = bytearray(open(path, "rb").read())
    mid = len(data) // 2
    at = next((i for i in list(range(mid, len(data))) + list(range(0, mid)) if chr(data[i]).isascii() and chr(data[i]).isalpha()), None)
    if at is None:
        sys.exit("no ASCII letter in " + path)
    data[at] ^= 0x20
    open(path, "wb").write(bytes(data))
PYTHON
COPY_BEFORE="$(generated_state "$COPY")"

# --- 1. in place (exit 0) and 2. in the changed copy under another locale and time zone, at the same time ------------------
(cd "$ROOT" && "$GIKH" bridge --generate --check) > "$WORK/c1.out" 2> "$WORK/c1.err" < /dev/null &
pid1=$!
(cd "$COPY" && LC_ALL=he_IL.UTF-8 LANG=he_IL.UTF-8 TZ=Pacific/Kiritimati "$GIKH" bridge --generate --check) > "$WORK/c2.out" 2> "$WORK/c2.err" < /dev/null &
pid2=$!
wait "$pid1"; status1=$?
wait "$pid2"; status2=$?

[ "$status1" -eq 0 ] || { head -n 10 "$WORK/c1.out"; head -n 10 "$WORK/c1.err"; fail "gikh bridge --generate --check exited $status1: the committed ביבליאטעק differs from what the generator makes ($(cat "$WORK/c1.out" "$WORK/c1.err" | grep -v '^[[:space:]]*$' | tail -n 1))"; }

CTX="gikh bridge --generate --check under LC_ALL=he_IL.UTF-8 TZ=Pacific/Kiritimati in a copy at another path, with three generated files changed"
[ "$status2" -ne 0 ] || fail "$CTX, exited 0: the check is vacuous"
cat "$WORK/c2.out" "$WORK/c2.err" > "$WORK/c2.all"
for f in "${SEEDED[@]}"; do
    grep -qF -- "$f" "$WORK/c2.all" || { head -n 10 "$WORK/c2.all"; fail "$CTX, did not name the changed file $f"; }
done
others="$(grep -vF -e "${SEEDED[0]}" -e "${SEEDED[1]}" -e "${SEEDED[2]}" "$WORK/c2.all" | grep -e 'Sources/' -e 'bibliotek/' || true)"
[ -z "$others" ] || { echo "$others" | head -n 10; fail "$CTX, also named files that were not changed: the output differs there under another locale, time zone or path"; }
[ "$(generated_state "$COPY")" = "$COPY_BEFORE" ] || fail "gikh bridge --generate --check wrote into the copy"

# --- 4. the original tree is untouched -----------------------------------------------------------------------------------------
[ "$(generated_state "$ROOT")" = "$STATE_BEFORE" ] || fail "gikh bridge --generate --check changed the generated files of the tree"
[ "$(porcelain)" = "$PORCELAIN_BEFORE" ] || fail "git status of bibliotek/, Sources/GikhCore/Generated and the wrapper library changed while the check ran"
[ -z "$PORCELAIN_BEFORE" ] || [ "$PORCELAIN_BEFORE" = "not-a-git-tree" ] || echo "note: the generated paths had uncommitted changes before the check; they are unchanged by it"
echo "gikh bridge --generate --check: the committed ביבליאטעק is byte-identical in place ($(grep -v '^[[:space:]]*$' "$WORK/c1.out" | tail -n 1 | sed 's/^gikh bridge --generate --check: //')) and, under he_IL.UTF-8 / Pacific/Kiritimati, in a copy at another path (only the 3 changed files named); nothing was written"
