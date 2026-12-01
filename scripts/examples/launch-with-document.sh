#!/usr/bin/env bash
# name: launches a .app with a document (the locked launch-app.sh with its open line changed)
# Launch a macOS .app with a document, check it keeps running, quit it; no screenshot
# (docs/w09-test-plan.md §2.1, Q18; for the viewer, whose DocumentGroup shows only an open panel when
# launched with no document). No W09 check calls it any more (they use lib.sh's start_app); it is
# kept for a person's own runs, and like a GUI check it needs GIKH_GUI_LOCK (review M8).
#
#   scripts/examples/launch-with-document.sh <App.app> <document> <seconds>
#
# Exactly scripts/launch-app.sh (locked), except that the app is opened with `open -n -a <App.app>
# <document>`. That script is not copied by hand: this one makes a copy of it in a temporary
# directory with its single `open -n "$APP"` line replaced, checks that the replacement happened
# once, and runs the copy. So the process lookup, the wait and the stop on every exit path stay
# the locked ones. GUI: needs a logged-in, unlocked session.
set -u
export NO_COLOR=1
fail() { echo "launch-with-document: $1"; exit 1; }
[ $# -eq 3 ] || fail "usage: launch-with-document.sh <App.app> <document> <seconds> (no screenshot: launch-app.sh's capture has no guard against a file panel; W09 checks take screenshots with ui/ui.swift's guarded 'shot' only, review M5)"
[ -n "${GIKH_GUI_LOCK:-}" ] || fail "NOT RUN: set GIKH_GUI_LOCK (the GUI queue's lock directory) to launch an app"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LAUNCH="$HERE/../launch-app.sh"
[ -f "$LAUNCH" ] || fail "scripts/launch-app.sh does not exist"
APP_IN="$1"; DOC_IN="$2"; shift 2
[ -f "$DOC_IN" ] || fail "no such document: $DOC_IN"
DOC="$(cd "$(dirname "$DOC_IN")" && pwd -P)/$(basename "$DOC_IN")"
mkdir "$GIKH_GUI_LOCK" 2> /dev/null || fail "NOT RUN: the GUI lock $GIKH_GUI_LOCK is held by another step"
WORK="$(mktemp -d)" || { rmdir "$GIKH_GUI_LOCK"; fail "cannot create a temporary directory"; }
trap 'rm -rf "${WORK:?}"; rmdir "$GIKH_GUI_LOCK" 2> /dev/null' EXIT
python3 -I - "$LAUNCH" "$WORK/launch.sh" <<'PYTHON' || fail "scripts/launch-app.sh no longer has exactly one 'open -n \"\$APP\"' line to replace"
import sys
src = open(sys.argv[1], encoding="utf-8").read()
old = 'open -n "$APP" ||'
if src.count(old) != 1:
    sys.exit(1)
open(sys.argv[2], "w", encoding="utf-8").write(src.replace(old, 'open -n -a "$APP" "$GIKH_LAUNCH_DOCUMENT" ||'))
PYTHON
GIKH_LAUNCH_DOCUMENT="$DOC" bash "$WORK/launch.sh" "$APP_IN" "$@"
