#!/usr/bin/env bash
# name: a deliberate error in a .gikh file is reported as <file>.gikh:N in both swift build and xcodebuild output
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
# NO_COLOR is deliberately not set: it switches swift to a multi-line diagnostic
# layout without the one-line "file:line:col: error:" form. Colour escapes are
# stripped before matching instead.
WORK="$(mktemp -d)" || fail "cannot create a temporary directory"
trap 'rm -rf "$WORK"' EXIT

# check_log <label> <gikh-file> <log>: the line N marked DELIBERATE-ERROR is named as "<file>.gikh:N:" on an error: line.
check_log() {
    python3 -I - "$1" "$2" "$3" <<'PYTHON' || exit 1
import os, re, sys
label, gikh, log = sys.argv[1:4]
def fail(msg):
    print(msg); sys.exit(1)
marked = [i + 1 for i, l in enumerate(open(gikh, encoding="utf-8").read().splitlines())
          if l.rstrip().endswith("// DELIBERATE-ERROR")]
if len(marked) != 1:
    fail("%s: %s must have exactly one line ending in '// DELIBERATE-ERROR', found %d" % (label, os.path.basename(gikh), len(marked)))
n = marked[0]
if n <= 1:
    fail("%s: the deliberate error is on line %d; it must not be line 1" % (label, n))
name = os.path.basename(gikh)
pattern = re.compile(r"(?:^|[/\s'\"(])" + re.escape(name) + ":" + str(n) + r":.*\berror:")
text = re.sub(r"\x1b\[[0-9;]*m", "", open(log, encoding="utf-8", errors="replace").read())
for line in text.splitlines():
    if pattern.search(line):
        print("%s: error is reported at %s:%d: %s" % (label, name, n, line.strip()[:200]))
        sys.exit(0)
near = [l.strip() for l in text.splitlines() if name in l and "error" in l][:3]
fail("%s: the output has no 'error:' line naming %s:%d: (lines mentioning the file: %s)" % (label, name, n, near or "none"))
PYTHON
}

one_gikh() {   # one_gikh <dir> -> prints the path of the single .gikh file below dir (outside .build)
    local files count
    files="$(find "$1" -path "$1/.build" -prune -o -name '*.gikh' -type f -print)"
    count="$(printf '%s\n' "$files" | grep -c . || true)"
    [ "$count" = "1" ] || { echo "$1 must hold exactly one .gikh file, found $count" >&2; exit 1; }
    printf '%s\n' "$files"
}

# 1. swift build through the plugin
PE="$SPIKES/plugin-error"
[ -f "$PE/Package.swift" ] || fail "Spikes/plugin-error/Package.swift does not exist"
PE_GIKH="$(one_gikh "$PE")" || exit 1
rm -rf "$PE/.build"
if swift build --package-path "$PE" > "$WORK/swift.log" 2>&1; then
    tail -n 15 "$WORK/swift.log"
    fail "swift build in Spikes/plugin-error succeeded; it must fail because of the deliberate error"
fi
check_log "swift build" "$PE_GIKH" "$WORK/swift.log" || exit 1

# 2. xcodebuild through build.sh
XE="$SPIKES/xcode-error"
[ -f "$XE/build.sh" ] || fail "Spikes/xcode-error/build.sh does not exist"
[ -d "$XE/Sources" ] || fail "Spikes/xcode-error/Sources does not exist"
XE_GIKH="$(one_gikh "$XE/Sources")" || exit 1
swift_files="$(find "$XE/Sources" -name '*.swift')"
[ -z "$swift_files" ] || { echo "$swift_files"; fail "Spikes/xcode-error/Sources must hold no .swift file"; }
rm -rf "$XE/.build/DerivedData"
if bash "$XE/build.sh" > "$WORK/xcode.log" 2>&1 < /dev/null; then
    tail -n 15 "$WORK/xcode.log"
    fail "Spikes/xcode-error/build.sh succeeded; it must fail because of the deliberate error"
fi
check_log "xcodebuild" "$XE_GIKH" "$WORK/xcode.log" || exit 1
echo "both builds failed and named the .gikh file and line of the deliberate error"
