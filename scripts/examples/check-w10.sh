#!/usr/bin/env bash
# name: W10.1–W10.6: the code viewer's features (shared helper of scripts/checks/W10.<n>.sh)
# docs/w10-test-plan.md §2. Usage: check-w10.sh <1-6>. Every check runs its parts without the screen first, then (W10.1
# to W10.5) its screen part, which follows lib.sh's GUI rules: NOT RUN unless GIKH_GUI_LOCK names the GUI queue's lock,
# never with a locked screen, no build while the lock is held, only the app's own standard window read or captured,
# never a system file panel (QUESTIONS.md I6, I7, D-0095). Evidence goes to GIKH_EVIDENCE_OUT/W10 (outside the tree);
# the orchestrator looks at every PNG and copies the files into evidence/W10/.
#   W10.1  no screen: the probe's `document` section; the built .app's Info.plist declares org.gikh.source (extension
#          gikh) and claims it as Viewer, so `open -a` and the Open panel offer .gikh files.
#          screen: (a) `open -a <app> <copy of ״ליסטע.gikh>` opens a window titled with the file: 01a-open-a.png;
#          (b) the open dialog, assisted (GIKH_W10_ASSISTED=1, the user at the screen): the app is launched with no
#          document, the user picks ״זאַך.gikh in the Open panel and presses Return in the terminal; the check
#          never reads, drives or captures the panel, and then requires the app's own window titled ״זאַך:
#          01b-open-dialog.png. Without GIKH_W10_ASSISTED the check ends NOT RUN after (a).
#   W10.2  no screen: the sample מאָדעל/״ליסטע.gikh is in fmt form (fmt changes no byte, verify passes); the probe's
#          `layout` section (TextKit, no window). screen: the window with that file, one pane: 02-rtl.png.
#   W10.3  no screen: the locked classification test (Tests/Fixtures/W10/highlighter, w10_highlight.py) with its
#          negative control; the app's own harness (Harness/main.gikh) built with gikh compile and passing; the probe's `colours` section; the colours are ΔE ≥ 20 apart (w10_pixels.py distinct);
#          the built .app bundles Keywords.txt, equal to Examples/viewer/Resources/Keywords.txt.
#          screen: ״זאַך.gikh selected in the sidebar: 03-highlighting.png, in which keywords, names, strings and
#          comments each show in their colour (w10_pixels.py shot).
#   W10.4  no screen: the probe's `tree` and `workspace` sections. screen: launched with the sample's top-level
#          .gikh file, the sidebar lists the sample's folders and top-level files; a folder is expanded and a file in
#          it selected, and the pane shows it: 04-file-tree.png.
#   W10.5  no screen: the probe's `workspace` section (panes). screen: "צולײגן אַ שויב" and a second file selected:
#          two or more panes in the one window, side by side (frames from the Accessibility API, w10ax panes), each
#          titled with its own file: 05-tiling.png.
#   W10.6  every scripts/checks/W09e.*.sh (W09e.1 to W09e.12) passes, run as check.sh runs it.
export NO_COLOR=1  # task 0111, D-0076 (lib.sh sets it too)
W09_CHECK_NUMBER="w10"
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
N="${1:-}"
case "$N" in 1|2|3|4|5|6) ;; *) fail "usage: check-w10.sh <1-6>" ;; esac
w09_init viewer
CHECK_ID="W10.$N"
EVID="$(dirname "$EVID")/W10"
mkdir -p "$EVID" || fail "cannot create $EVID"
require_converted
FIX="$ROOT/Tests/Fixtures/W10"
KEYWORDS="$EX/Resources/Keywords.txt"
[ -f "$KEYWORDS" ] || fail "Examples/viewer/Resources/Keywords.txt does not exist (W09e.6)"

# ---- W10.6: the W09e checks, each as its own process, as check.sh runs it ---------------------------------------
if [ "$N" = 6 ]; then
    missing=""
    for n in 1 2 3 4 5 6 7 8 9 10 11 12; do [ -f "$ROOT/scripts/checks/W09e.$n.sh" ] || missing="$missing W09e.$n"; done
    [ -z "$missing" ] || fail "W09e checks are missing:$missing"
    failed=()
    for n in 1 2 3 4 5 6 7 8 9 10 11 12; do
        id="W09e.$n"
        (cd "$ROOT" && GIKH_ROOT="$ROOT" bash "scripts/checks/$id.sh") > "$WORK/$id.log" 2>&1 < /dev/null
        st=$?
        reason="$(grep -v '^[[:space:]]*$' "$WORK/$id.log" | tail -n 1)"
        cp "$WORK/$id.log" "$EVID/$id.log"
        if [ "$st" -eq 0 ]; then echo "PASS $id"; else echo "FAIL $id: $reason"; failed+=("$id: $reason"); fi
    done
    [ "${#failed[@]}" -eq 0 ] || fail "W10.6: ${#failed[@]} of 12 W09e checks fail; first: ${failed[0]}"
    echo "W10.6: every W09e check (W09e.1 to W09e.12) passes"
    exit 0
fi

# ---- shared parts ---------------------------------------------------------------------------------------------------
# w10_probe: builds Tests/Fixtures/W10/probe/main.swift into $PROBE with gikh compile, together with every
# Examples/viewer/Sources/*.gikh except the one whose Mode C holds `@main`.
w10_probe() {
    [ -n "${PROBE:-}" ] && return 0
    build_gikh
    local f files=()
    for f in "$EX"/Sources/*.gikh; do
        "$GIKH" to-hybrid "$f" 2> /dev/null | grep -qx '@main' || files+=("$f")
    done
    [ "${#files[@]}" -ge 1 ] || fail "no .gikh file of Examples/viewer/Sources without @main"
    "$GIKH" compile "${files[@]}" -o "$WORK/probe" --bibliotek "$GBIN" -- "$FIX/probe/main.swift" > "$WORK/probe-build.log" 2>&1 \
        || { grep -m 5 'error:' "$WORK/probe-build.log"; fail "the W10 probe does not build with the app's sources ($(grep -m 1 'error:' "$WORK/probe-build.log" | sed 's/.*error: //')); a change of the app's API is a reviewed change of the locked probe, never an edit to make it pass"; }
    PROBE="$WORK/probe"
}
# probe <section> <arguments…>: runs it; its output is evidence; a FAIL line fails the check.
probe() {
    local section="$1"
    w10_probe
    "$PROBE" "$@" > "$EVID/probe-$section.txt" 2>&1
    local st=$?
    grep -E '^(PASS|FAIL)' "$EVID/probe-$section.txt"
    [ "$st" -eq 0 ] || fail "$CHECK_ID: the probe's $section section: $(grep -m 1 '^FAIL' "$EVID/probe-$section.txt" || tail -n 1 "$EVID/probe-$section.txt")"
}
# product: the Yiddish .app from build.sh viewer mode-b (incremental: W09e.7's build), never with the GUI lock held.
product() {
    [ -n "${PRODUCT:-}" ] && return 0
    bash "$W09_EXAMPLES_DIR/build.sh" viewer mode-b > "$WORK/build.log" 2>&1 < /dev/null \
        || { tail -n 20 "$WORK/build.log"; fail "build.sh viewer mode-b failed (W09e.7 says more): $(grep -v '^[[:space:]]*$' "$WORK/build.log" | tail -n 1)"; }
    PRODUCT="$(grep -v '^[[:space:]]*$' "$WORK/build.log" | tail -n 1)"
    [ -d "$PRODUCT" ] || fail "build.sh did not name a .app: $PRODUCT"
}
viewer_document   # DOC: the copy of מאָדעל/״ליסטע.gikh in $WORK/samples (outside ~/Documents and the tree)
SAMPLES="$WORK/samples"
OTHER="$SAMPLES/מאָדעל/״זאַך.gikh"
[ -f "$OTHER" ] || fail "the sample Examples/viewer/Samples/בײַשפּיל/מאָדעל/״זאַך.gikh does not exist"
TOP="$(find "$SAMPLES" -maxdepth 1 -name '*.gikh' -type f | sort | head -n 1)"
[ -n "$TOP" ] || fail "the sample project has no .gikh file at its top level (W10.4 opens one there)"

# GUI: the screen part. gui_required ends the check NOT RUN when GIKH_GUI_LOCK is not set (the last line says so).
gui_start() {
    gui_required
    gui_session_check
    product
    gui_preflight
    ui_helper
    xcrun swiftc -swift-version 6 "$W09_EXAMPLES_DIR/ui/w10ax.swift" -o "$WORK/w10ax" > "$WORK/w10ax.log" 2>&1 \
        || { cat "$WORK/w10ax.log"; fail "scripts/examples/ui/w10ax.swift does not compile"; }
    AX="$WORK/w10ax"
    app_under_test "$PRODUCT"
    SHOTS="$EVID/screens"; mkdir -p "$SHOTS"
    LOG="$EVID/screens-W10.$N.log"; : > "$LOG"
}
ui_do() {   # ui <verb> <pid> <argument>; NOT RUN (exit 2) stops the check
    "$UI" "$1" "$PID" "${@:2}" >> "$LOG" 2>&1
    local st=$?
    [ "$st" -eq 2 ] && fail "NOT RUN: $CHECK_ID stopped: $(tail -n 1 "$LOG")"
    [ "$st" -eq 0 ] || fail "$CHECK_ID: ui $1 ${*:2} failed: $(tail -n 1 "$LOG")"
}
ax() {      # w10ax <verb> → $WORK/ax-<verb>.txt
    "$AX" "$1" "$PID" > "$WORK/ax-$1.txt" 2>> "$LOG"
    local st=$?
    cat "$WORK/ax-$1.txt" >> "$LOG"
    [ "$st" -eq 2 ] && fail "NOT RUN: $CHECK_ID stopped: $(tail -n 1 "$WORK/ax-$1.txt")"
    [ "$st" -eq 0 ] || fail "$CHECK_ID: w10ax $1 failed (exit $st)"
}
shot() {    # shot <NN-slug>: the app's window only (ui shot refuses anything else)
    local png="$SHOTS/$1.png" w h
    ui_do shot "$png"
    read -r w h <<< "$(sips -g pixelWidth -g pixelHeight "$png" 2>/dev/null | awk '/pixel(Width|Height)/ {print $2}' | tr '\n' ' ')"
    [ "${w:-0}" -ge 100 ] && [ "${h:-0}" -ge 100 ] || fail "$CHECK_ID: the screenshot $png is ${w:-?}x${h:-?}, smaller than 100x100"
    echo "screenshot $png (${w}x${h}); look at it before committing it" | tee -a "$LOG"
}
wait_pid() {  # PID of the instance this check started
    local p
    PID=""
    for _ in $(seq 1 60); do
        for p in $(pids_of_exe); do case " $BEFORE " in *" $p "*) ;; *) PID="$p" ;; esac; done
        [ -n "$PID" ] && break
        sleep 0.25
    done
    [ -n "$PID" ] || fail "$CHECK_ID: the app never started a process running $EXE"
    sleep 3
}
texts_hold() {  # texts_hold <text>…: every text is among the window's texts (w10ax texts)
    ax texts
    local t
    for t in "$@"; do
        grep -qF -- "$t" "$WORK/ax-texts.txt" || fail "$CHECK_ID: the window shows no text containing '$t' (texts: $(tr '\n' '|' < "$WORK/ax-texts.txt" | cut -c 1-300))"
    done
}

case "$N" in
1)
    probe document
    product
    python3 -I - "$PRODUCT/Contents/Info.plist" <<'PYTHON' || fail "W10.1: the built app's Info.plist does not declare the .gikh document type (see above)"
import plistlib, sys
info = plistlib.load(open(sys.argv[1], "rb"))
ok = True
def say(good, what):
    global ok
    print(("PASS: " if good else "FAIL: ") + what)
    ok = ok and good
types = [d for d in info.get("CFBundleDocumentTypes", []) if "org.gikh.source" in d.get("LSItemContentTypes", [])]
say(bool(types), "CFBundleDocumentTypes has an entry for org.gikh.source")
say(any(d.get("CFBundleTypeRole") in ("Viewer", "Editor") for d in types), "the app claims org.gikh.source as Viewer (or Editor)")
exported = [d for d in info.get("UTExportedTypeDeclarations", []) if d.get("UTTypeIdentifier") == "org.gikh.source"]
say(bool(exported), "UTExportedTypeDeclarations declares org.gikh.source")
say(any("gikh" in d.get("UTTypeTagSpecification", {}).get("public.filename-extension", []) for d in exported), "org.gikh.source has the extension gikh")
say(any("public.source-code" in d.get("UTTypeConformsTo", []) or "public.plain-text" in d.get("UTTypeConformsTo", []) for d in exported), "org.gikh.source conforms to public.source-code or public.plain-text")
sys.exit(0 if ok else 1)
PYTHON
    gui_start
    # (a) open -a, exactly as a user types it: no other instance may be running (it would receive the document).
    [ -z "${BEFORE// /}" ] || fail "NOT RUN: $CHECK_ID: the viewer is already running (pid $BEFORE); open -a would hand the file to it. Quit it and rerun"
    echo "open -a $PRODUCT $DOC" | tee -a "$LOG"
    open -a "$PRODUCT" "$DOC" || fail "$CHECK_ID: open -a could not open $DOC"
    wait_pid
    ui_do window
    ui_do has-window "$(basename "$DOC" .gikh)"
    shot 01a-open-a
    stop_app
    # (b) the open dialog: the user picks the file; the check never touches the panel.
    if [ "${GIKH_W10_ASSISTED:-}" != 1 ]; then
        fail "NOT RUN: $CHECK_ID: (a) open -a passed; (b) the open dialog needs the user at the screen: rerun with GIKH_W10_ASSISTED=1 (QUESTIONS.md I6, I7: no check reads, drives or captures a system file panel)"
    fi
    BEFORE="$(pids_of_exe | tr '\n' ' ')"
    echo "open -n -a $PRODUCT (no document: DocumentGroup shows the Open panel)" | tee -a "$LOG"
    open -n -a "$PRODUCT" || fail "$CHECK_ID: open could not launch $PRODUCT"
    wait_pid
    echo
    echo "W10.1 (b): in the viewer's Open panel, choose this file, open it, then press Return here:"
    echo "    $OTHER"
    read -r -t "${GIKH_W10_PANEL_WAIT:-300}" _ < /dev/tty || fail "$CHECK_ID: no Return within ${GIKH_W10_PANEL_WAIT:-300} s (the open dialog was not used)"
    echo "the user reports the file chosen in the Open panel" >> "$LOG"
    ui_do window
    ui_do has-window "$(basename "$OTHER" .gikh)"
    shot 01b-open-dialog
    stop_app
    echo "W10.1: the viewer opens a .gikh file with open -a and from the open dialog (evidence: $SHOTS)"
    ;;
2)
    mkdir -p "$WORK/fmt"
    cp "$DOC" "$WORK/fmt/sample.gikh"
    build_gikh
    "$GIKH" fmt "$WORK/fmt/sample.gikh" > "$WORK/fmt.log" 2>&1 || { cat "$WORK/fmt.log"; fail "W10.2: gikh fmt failed on the sample"; }
    cmp -s "$DOC" "$WORK/fmt/sample.gikh" || fail "W10.2: the sample מאָדעל/״ליסטע.gikh is not in fmt form (gikh fmt changes it)"
    "$GIKH" verify "$DOC" > "$WORK/verify.log" 2>&1 || { cat "$WORK/verify.log"; fail "W10.2: gikh verify finds problems in the sample"; }
    echo "PASS: the sample מאָדעל/״ליסטע.gikh is in fmt form and gikh verify passes"
    probe layout "$DOC" "$KEYWORDS"
    gui_start
    start_app
    ui_do window
    ui_do has-window "$(basename "$DOC" .gikh)"
    ax panes
    [ "$(grep -c '^pane ' "$WORK/ax-panes.txt")" -eq 1 ] || fail "$CHECK_ID: the window shows $(grep -c '^pane ' "$WORK/ax-panes.txt") panes, not one"
    shot 02-rtl
    stop_app
    echo "W10.2: lines right-aligned and indented from the right with invisible markers (layout measured); screenshot $SHOTS/02-rtl.png"
    ;;
3)
    # The locked classification test.
    build_gikh
    HL="$WORK/hl"; mkdir -p "$HL/a"
    project_copy "$HL/proj"
    cp "$FIX/highlighter/main.swift" "$HL/a/main.swift"
    files=()
    while IFS= read -r f; do files+=("$f"); done < <(find "$EX/Sources" "$EX/Harness" "$EX/Samples" -name '*.gikh' -type f | LC_ALL=C sort)
    python3 -I "$W09_EXAMPLES_DIR/w10_highlight.py" gen "$FIX/highlighter/cases.txt" "$KEYWORDS" \
        "$ROOT/Sources/GikhCore/Generated/CompiledKeywordTable.swift" "$HL/a/Cases.swift" "$HL/cases.json" "${files[@]}" \
        || fail "W10.3: the classification cases could not be generated (see above)"
    "$GIKH" to-yiddish "$HL/a" -o "$HL/b" --project "$HL/proj" --module "$MODULE" > "$HL/to-yiddish.log" 2>&1 \
        || { cat "$HL/to-yiddish.log"; fail "W10.3: gikh to-yiddish of the highlighter driver failed"; }
    "$GIKH" compile "$EX/Sources/SyntaxHighlighter.gikh" "$EX/Sources/KeywordList.gikh" "$HL/b/main.gikh" "$HL/b/Cases.gikh" \
        -o "$HL/driver" --bibliotek "$GBIN" > "$HL/compile.log" 2>&1 \
        || { grep -m 5 'error:' "$HL/compile.log"; fail "W10.3: the highlighter driver does not build with SyntaxHighlighter.gikh and KeywordList.gikh"; }
    "$HL/driver" > "$HL/driver.txt" 2>&1 || { tail -n 5 "$HL/driver.txt"; fail "W10.3: the highlighter driver failed"; }
    python3 -I "$W09_EXAMPLES_DIR/w10_highlight.py" compare "$HL/cases.json" "$HL/driver.txt" "$FIX/highlighter/expected.txt" > "$EVID/classification.txt" 2>&1
    st=$?
    grep -v '^PASS' "$EVID/classification.txt" | grep -v '^ALL PASS' | head -n 20
    [ "$st" -eq 0 ] || fail "W10.3: $(tail -n 1 "$EVID/classification.txt")"
    tail -n 1 "$EVID/classification.txt"
    # Negative control: one class changed in a copy of expected.txt must fail the comparison.
    python3 -I -c 'import sys; s = open(sys.argv[1], encoding="utf-8").read(); open(sys.argv[2], "w", encoding="utf-8").write(s.replace("\nkeyword ", "\nname ", 1))' \
        "$FIX/highlighter/expected.txt" "$HL/mutated.txt"
    if python3 -I "$W09_EXAMPLES_DIR/w10_highlight.py" compare "$HL/cases.json" "$HL/driver.txt" "$HL/mutated.txt" > "$HL/mutated.out" 2>&1; then
        fail "W10.3: negative control: the comparison passed with a keyword written as a name in expected.txt"
    fi
    echo "PASS: negative control: a changed class in expected.txt fails the comparison"
    # The app's own highlighter self-test, Harness/main.gikh, built in Yiddish with gikh compile (W09 plan E3, Q15).
    "$GIKH" compile "$EX/Sources/SyntaxHighlighter.gikh" "$EX/Sources/KeywordList.gikh" "$EX/Harness/main.gikh" \
        -o "$HL/harness" --bibliotek "$GBIN" > "$HL/harness-compile.log" 2>&1 \
        || { grep -m 5 'error:' "$HL/harness-compile.log"; fail "W10.3: Examples/viewer/Harness/main.gikh does not build with gikh compile ($(grep -c 'error:' "$HL/harness-compile.log") errors; first: $(grep -m 1 'error:' "$HL/harness-compile.log" | sed 's/.*error: //'))"; }
    "$HL/harness" "$KEYWORDS" "$SAMPLES" > "$EVID/harness.txt" 2>&1
    st=$?
    grep -v '^PASS' "$EVID/harness.txt" | tail -n 5
    [ "$st" -eq 0 ] || fail "W10.3: the Yiddish harness fails: $(tail -n 1 "$EVID/harness.txt")"
    # Colours.
    probe colours "$OTHER" "$KEYWORDS"
    python3 -I "$W09_EXAMPLES_DIR/w10_pixels.py" distinct "$EVID/probe-colours.txt" > "$EVID/colour-distance.txt" 2>&1
    st=$?
    grep '^FAIL' "$EVID/colour-distance.txt"
    [ "$st" -eq 0 ] || fail "W10.3: $(tail -n 1 "$EVID/colour-distance.txt")"
    tail -n 1 "$EVID/colour-distance.txt"
    product
    cmp -s "$PRODUCT/Contents/Resources/Keywords.txt" "$KEYWORDS" \
        || fail "W10.3: the built app does not bundle Keywords.txt equal to Examples/viewer/Resources/Keywords.txt"
    echo "PASS: the built app bundles Keywords.txt"
    gui_start
    start_app
    ui_do window
    ui_do click-row "$(basename "$OTHER")"
    sleep 1
    texts_hold "$(basename "$OTHER")"
    shot 03-highlighting
    stop_app
    python3 -I "$W09_EXAMPLES_DIR/w10_pixels.py" shot "$SHOTS/03-highlighting.png" "$EVID/probe-colours.txt" > "$EVID/pixels.txt" 2>&1
    st=$?
    cat "$EVID/pixels.txt"
    [ "$st" -eq 0 ] || fail "W10.3: $(tail -n 1 "$EVID/pixels.txt")"
    echo "W10.3: the highlighter's classes are locked and shown in distinct colours (screenshot $SHOTS/03-highlighting.png)"
    ;;
4)
    probe tree "$WORK" "$SAMPLES"
    probe workspace "$SAMPLES"
    FOLDER="$(cd "$SAMPLES" && for d in */; do d="${d%/}"; [ -n "$(find "$d" -name '*.gikh' | head -n 1)" ] && echo "$d"; done | LC_ALL=C sort | head -n 1)"
    INNER="$(find "$SAMPLES/$FOLDER" -maxdepth 1 -name '*.gikh' -type f | LC_ALL=C sort | head -n 1)"
    [ -n "$FOLDER" ] && [ -n "$INNER" ] || fail "W10.4: the sample project has no folder with a .gikh file in it"
    gui_start
    DOC="$TOP"   # the top-level document: its folder is the project's root, so the sidebar shows the project's folders
    start_app
    ui_do window
    texts_hold "$FOLDER" "$(basename "$TOP")"
    ui_do click-row "$FOLDER"
    # The first sidebar row's disclosure triangle, in window points of the viewer's default 900x472 window
    # (no saved frame; the sidebar is at the right edge). Another window width moves it: the click then misses,
    # the folder stays collapsed and the click-row below fails. Arrow keys do not expand a folder (task 0224).
    ui_do click-at "881,68"
    sleep 1
    ui_do click-row "$(basename "$INNER")"
    sleep 1
    texts_hold "$(basename "$INNER")"
    shot 04-file-tree
    stop_app
    echo "W10.4: the sidebar shows the sample project's folders and files, and selecting $(basename "$INNER") opens it (screenshot $SHOTS/04-file-tree.png)"
    ;;
5)
    probe workspace "$SAMPLES"
    gui_start
    start_app
    ui_do window
    ui_do click-button "צולײגן אַ שויב"
    sleep 1
    ui_do click-row "$(basename "$OTHER")"
    sleep 1
    ax panes
    python3 -I - "$WORK/ax-panes.txt" <<'PYTHON' || fail "W10.5: the panes are not side by side in the window (see above)"
import sys
panes = sorted(tuple(float(v) for v in l.split()[1:5]) for l in open(sys.argv[1]) if l.startswith("pane "))
print("panes (x y width height): %s" % panes)
if len(panes) < 2:
    print("FAIL: %d pane(s), not two or more" % len(panes)); sys.exit(1)
for (x1, y1, w1, h1), (x2, y2, w2, h2) in zip(panes, panes[1:]):
    overlap = min(y1 + h1, y2 + h2) - max(y1, y2)
    if x1 + w1 > x2 + 2 or overlap < 0.8 * min(h1, h2) or min(w1, w2) < 150:
        print("FAIL: panes at x=%g and x=%g are not side by side" % (x1, x2)); sys.exit(1)
print("PASS: %d panes side by side" % len(panes))
PYTHON
    texts_hold "$(basename "$DOC")" "$(basename "$OTHER")"
    shot 05-tiling
    stop_app
    echo "W10.5: two files tiled side by side in one window (screenshot $SHOTS/05-tiling.png)"
    ;;
esac
