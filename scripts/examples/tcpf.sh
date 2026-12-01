#!/usr/bin/env bash
# name: the per-file type check of an app's Mode C against the library built from the tree
# The per-file type check of an app's Mode C (docs/w09-test-plan.md §2.1; the W07 reviews' method,
# evidence/handoffs/reviewer-w07.md): every Mode C file is type-checked as the primary file of its
# own frontend job, the app's other files as secondaries, against the library built at the tree.
# The frontend jobs are the ones the driver plans with batch mode off (swiftc -###), so the macro
# plugin paths of the active toolchain are the driver's own, never hard-coded.
#
#   scripts/examples/tcpf.sh <app> [<Mode C dir>]
#
# Without a directory, Mode C is made from Examples/<app>/Sources with `gikh to-hybrid`. The
# directory may hold _GikhImplicitImports.swift; if it does not, `gikh implicit-imports` writes it.
# Prints every distinct error (tcpf_errors.py: located errors, errors with no location, and every
# frontend job that crashed or exited non-zero without an error line), then "<app>: N distinct
# errors". Exit 0 with no error, 1 otherwise.
export NO_COLOR=1  # task 0111, D-0076 (lib.sh sets it too)
W09_CHECK_NUMBER="tcpf"
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
[ $# -ge 1 ] && [ $# -le 2 ] || fail "usage: scripts/examples/tcpf.sh <app> [<Mode C dir>]"
w09_init "$1"
[ -n "${GIKH:-}" ] || build_gikh
swift_flags
TC="$WORK/tc"
mkdir -p "$TC" || fail "cannot create $TC"
if [ $# -eq 2 ]; then
    [ -d "$2" ] || fail "no such directory: $2"
    (cd "$2" && find . -name '*.swift' -type f -print0 | xargs -0 -I{} cp {} "$TC/") || fail "cannot copy $2"
else
    require_converted
    "$GIKH" to-hybrid "$EX/Sources" -o "$TC" > "$WORK/hybrid.log" 2>&1 || { cat "$WORK/hybrid.log"; fail "gikh to-hybrid of Examples/$APP/Sources failed"; }
fi
[ -f "$TC/_GikhImplicitImports.swift" ] || "$GIKH" implicit-imports "$TC/_GikhImplicitImports.swift" > /dev/null 2>&1 \
    || fail "gikh implicit-imports failed"
FILES=()
while IFS= read -r -d '' f; do FILES+=("$f"); done < <(cd "$TC" && find . -maxdepth 1 -name '*.swift' -type f -print0 | sort -z)
[ "${#FILES[@]}" -gt 1 ] || fail "no Mode C files to type-check in ${2:-Examples/$APP}"
LIB=(-parse-as-library)
[ "$APP" = "cli" ] && LIB=()   # the cli's @main file is type-checked as the W07 reviews did
(cd "$TC" && xcrun swiftc -typecheck -disable-batch-mode "${LIB[@]}" "${SWIFT_FLAGS[@]}" -module-name App "${FILES[@]}" -###) \
    > "$WORK/jobs.txt" 2> "$WORK/jobs.err" || { cat "$WORK/jobs.err"; fail "swiftc -### could not plan the type check"; }
jobs="$(grep -c -- '-primary-file' "$WORK/jobs.txt")"
[ "$jobs" -eq "${#FILES[@]}" ] || fail "the driver planned $jobs frontend jobs for ${#FILES[@]} files (expected one per file)"
: > "$WORK/tcpf.log"
: > "$WORK/jobs.tsv"
n=0
while IFS= read -r job; do
    case "$job" in *-primary-file*) ;; *) continue ;; esac
    n=$((n + 1))
    primary="$(python3 -I -c 'import shlex, sys; a = shlex.split(sys.argv[1]); print(a[a.index("-primary-file") + 1])' "$job")"
    (cd "$TC" && bash -c "$job") > "$WORK/job-$n.log" 2>&1
    printf '%s\t%s\t%s\n' "$?" "$primary" "$WORK/job-$n.log" >> "$WORK/jobs.tsv"
    cat "$WORK/job-$n.log" >> "$WORK/tcpf.log"
done < "$WORK/jobs.txt"
# M1: every job's exit status counts, and so do errors without a location (tcpf_errors.py).
python3 -I "$W09_EXAMPLES_DIR/tcpf_errors.py" "$WORK/jobs.tsv" > "$WORK/errors.txt" || fail "tcpf_errors.py failed"
cat "$WORK/errors.txt"
count="$(wc -l < "$WORK/errors.txt" | tr -d ' ')"
if [ -n "${GIKH_TCPF_LOG:-}" ]; then cp "$WORK/tcpf.log" "$GIKH_TCPF_LOG"; fi
if [ "$count" -eq 0 ]; then echo "$APP: 0 distinct errors"; exit 0; fi
echo "$APP: $count distinct errors"
exit 1
