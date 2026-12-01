#!/usr/bin/env bash
# name: regenerates the Mode A originals of the converted example apps from the committed .gikh files
# Regenerates the Mode A originals of the example apps from the committed .gikh files
# (docs/w09-test-plan.md §1.2, §2.1, R9).
#
#   scripts/examples/mode-a.sh <out-dir> [<app>...]        (default: all five)
#
# For each converted app writes <out>/<app>/Sources (gikh to-english with --project and --module),
# checks every file against Examples/<app>/mode-a.sha256, and copies beside it what a Mode A build
# and the locked checks W07.5/W07.8 read: CHECKLIST.md SCREENS.md SYMBOLS.md WORDS.md, the project
# dictionary, mode-a/project.yml as project.yml, and the app's other committed files (cli: Samples,
# mode-a/run-transcript.sh and expected-transcript.txt; viewer: Resources, Support, Harness as
# Mode A). Then GIKH_MODE_A_DIR=<out> works like the main checkout's .mode-a/.
# Uses the gikh built from the tree (swift build). Writes nothing in the tree.
# Exit 0 when every converted app regenerated exactly; an app not converted yet is reported and
# skipped; exit 1 if none is converted or any regeneration differs.
export NO_COLOR=1  # task 0111, D-0076 (lib.sh sets it too)
W09_CHECK_NUMBER="mode-a"
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
[ $# -ge 1 ] || fail "usage: scripts/examples/mode-a.sh <out-dir> [<app>...]"
OUT="$1"; shift
APPS="${*:-$W09_APPS}"
# Refused before anything is created: the tree is never written.
OUT_ABS="$(python3 -I -c 'import os, sys; print(os.path.realpath(sys.argv[1]))' "$OUT")"
case "$OUT_ABS/" in "$(cd "$ROOT" && pwd -P)"/*) fail "the output directory must be outside the tree: $OUT_ABS" ;; esac
mkdir -p "$OUT" || fail "cannot create $OUT"
OUT="$(cd "$OUT" && pwd -P)"
w09_init cli
build_gikh

done_apps=0
bad=0
for app in $APPS; do
    set -- $(app_info "$app")
    [ $# -eq 3 ] || fail "unknown app '$app'"
    APP="$1"; MODULE="$3"; EX="$ROOT/Examples/$APP"
    if [ ! -d "$EX/Sources" ] || [ -z "$(find "$EX/Sources" -name '*.gikh' -type f | head -n 1)" ]; then
        echo "$APP: NOT CONVERTED (no Examples/$APP/Sources/*.gikh); skipped"
        continue
    fi
    dest="$OUT/$APP"
    # Review S7: an existing $OUT/<app> is replaced only if this script made it (its marker file).
    if [ -e "$dest" ]; then
        [ -f "$dest/.made-by-mode-a.sh" ] || fail "$dest exists and was not written by mode-a.sh (no .made-by-mode-a.sh in it); not replacing it"
        rm -rf "${dest:?}"
    fi
    mkdir -p "$dest" || fail "cannot create $dest"
    echo "written by scripts/examples/mode-a.sh; replaced on its next run" > "$dest/.made-by-mode-a.sh"
    if ! regen_mode_a "$dest/Sources"; then
        cat "$dest/Sources.err"; echo "$APP: gikh to-english failed"; bad=$((bad + 1)); continue
    fi
    mv "$dest/Sources.log" "$dest/Sources.err" "$WORK/" 2>/dev/null
    if [ -f "$EX/mode-a.sha256" ]; then
        if sha_check "$dest/Sources" > "$WORK/sha.out" 2>&1; then
            echo "$APP: $(grep -c ': OK$' "$WORK/sha.out") files regenerated, every SHA-256 matches mode-a.sha256"
        else
            grep -v ': OK$' "$WORK/sha.out" | head -n 5
            echo "$APP: the regenerated sources do not match Examples/$APP/mode-a.sha256"; bad=$((bad + 1))
        fi
    else
        echo "$APP: regenerated, but Examples/$APP/mode-a.sha256 is missing, so nothing was compared"; bad=$((bad + 1))
    fi
    for f in CHECKLIST.md SCREENS.md SYMBOLS.md WORDS.md לעקסיקאן.yaml; do
        [ -f "$EX/$f" ] && cp "$EX/$f" "$dest/"
    done
    [ -f "$EX/mode-a/project.yml" ] && cp "$EX/mode-a/project.yml" "$dest/project.yml"
    case "$APP" in
        cli)
            [ -d "$EX/Samples" ] && cp -R "$EX/Samples" "$dest/"
            for f in run-transcript.sh expected-transcript.txt; do [ -f "$EX/mode-a/$f" ] && cp "$EX/mode-a/$f" "$dest/"; done ;;
        viewer)
            for d in Resources Support; do [ -d "$EX/$d" ] && cp -R "$EX/$d" "$dest/"; done
            if [ -f "$EX/Harness/main.gikh" ]; then
                project_copy "$WORK/proj-harness"
                if "$GIKH" to-english "$EX/Harness" -o "$dest/Harness" --project "$WORK/proj-harness" --module "$MODULE" > /dev/null 2> "$WORK/harness.err"; then
                    sha_check "$dest/Harness" Harness > "$WORK/sha.out" 2>&1 \
                        || { grep -v ': OK$' "$WORK/sha.out" | head -n 5; echo "viewer: the regenerated Harness/ does not match mode-a.sha256's Harness/ lines"; bad=$((bad + 1)); }
                else
                    cat "$WORK/harness.err"; echo "viewer: to-english of Harness/ failed"; bad=$((bad + 1))
                fi
            fi ;;
    esac
    done_apps=$((done_apps + 1))
done
[ "$done_apps" -gt 0 ] || fail "no app is converted yet (no Examples/<app>/Sources/*.gikh); nothing regenerated"
[ "$bad" -eq 0 ] || fail "mode-a.sh: $bad app(s) did not regenerate exactly"
echo "Mode A of $done_apps app(s) regenerated into $OUT (use GIKH_MODE_A_DIR=$OUT)"
