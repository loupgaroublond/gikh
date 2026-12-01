# Sourced by the W09 helpers; not executable on its own.
# name: the shared shell code of the W09 checks (sourced, never run)
# Shared shell code of the W09 checks (docs/w09-test-plan.md §2.0, §2.1). Sourced, never run.
#
#   . "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
#   w09_init <app>          # cli | swiftui | charts | swiftdata | viewer, or a | b | c | d | e
#
# After w09_init: ROOT (GIKH_ROOT or the repository holding this file), APP, LETTER, MODULE (the
# Mode A module name), EX (Examples/<app>), MODE_A (GIKH_MODE_A_DIR or $ROOT/.mode-a), WORK (a
# temporary directory removed on every exit path), EVID (where evidence goes: GIKH_EVIDENCE_OUT/<app>
# or $WORK/evidence/<app>; never inside the tree, Q24). NO_COLOR=1 is exported (task 0111).
#
# Every failure goes through fail(), so the last line printed says why.

export NO_COLOR=1
set -u -o pipefail

fail() { echo "$1"; exit 1; }

W09_EXAMPLES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="${GIKH_ROOT:-$(cd "$W09_EXAMPLES_DIR/../.." && pwd)}"
ROOT="$(cd "$ROOT" && pwd)" || fail "GIKH_ROOT does not exist: ${GIKH_ROOT:-}"
MODE_A="${GIKH_MODE_A_DIR:-$ROOT/.mode-a}"
W09_APPS="cli swiftui charts swiftdata viewer"

# app_info <app or letter>: prints "<app> <letter> <Mode A module>", or nothing for an unknown app.
app_info() {
    case "$1" in
        cli|a) echo "cli a TextTool" ;;
        swiftui|b) echo "swiftui b RecipeBook" ;;
        charts|c) echo "charts c WeatherCharts" ;;
        swiftdata|d) echo "swiftdata d Library" ;;
        viewer|e) echo "viewer e GikhViewer" ;;
    esac
}

w09_cleanup() {
    [ -n "${W09_CLEANUP_EXTRA:-}" ] && eval "$W09_CLEANUP_EXTRA"
    [ -n "${WORK:-}" ] && [ -d "$WORK" ] && rm -rf "${WORK:?}"
    return 0
}

w09_init() {
    local info
    info="$(app_info "${1:-}")"
    [ -n "$info" ] || fail "unknown app '${1:-}' (expected one of: $W09_APPS)"
    set -- $info
    APP="$1"; LETTER="$2"; MODULE="$3"
    CHECK_ID="W09$LETTER.${W09_CHECK_NUMBER:-?}"
    EX="$ROOT/Examples/$APP"
    WORK="$(mktemp -d "${TMPDIR:-/tmp}/gikh-w09.XXXXXX")" || fail "cannot create a temporary directory"
    WORK="$(cd "$WORK" && pwd -P)"
    trap 'w09_cleanup' EXIT
    trap 'echo "$CHECK_ID: interrupted"; exit 130' INT TERM HUP
    if [ -n "${GIKH_EVIDENCE_OUT:-}" ]; then
        local out
        # Refused before anything is created, so the tree is never written.
        out="$(python3 -I -c 'import os, sys; print(os.path.realpath(sys.argv[1]))' "$GIKH_EVIDENCE_OUT")"
        case "$out/" in
            "$(cd "$ROOT" && pwd -P)"/*) fail "GIKH_EVIDENCE_OUT must be outside the tree ($out is inside $ROOT); the orchestrator copies evidence in (Q24)" ;;
        esac
        mkdir -p "$out" || fail "cannot create GIKH_EVIDENCE_OUT=$GIKH_EVIDENCE_OUT"
        EVID="$out/$APP"
    else
        EVID="$WORK/evidence/$APP"
    fi
    mkdir -p "$EVID" || fail "cannot create $EVID"
}

# The app has been converted: Examples/<app>/Sources holds .gikh files, and the committed
# companions exist. Otherwise one clear line and exit 1.
require_converted() {
    if [ ! -d "$EX" ]; then
        fail "NOT CONVERTED: Examples/$APP does not exist yet; the app has not been converted (docs/w09-test-plan.md §1.3 step 2, order d, e, b, c, a)"
    fi
    if [ -z "$(find "$EX/Sources" -name '*.gikh' -type f 2>/dev/null | head -n 1)" ]; then
        fail "NOT CONVERTED: Examples/$APP/Sources holds no .gikh file; the app has not been converted"
    fi
    [ -f "$EX/mode-a.sha256" ] || fail "Examples/$APP/mode-a.sha256 does not exist (§1.2: the SHA-256 of every Mode A source, written at conversion)"
    [ -f "$EX/project.yml" ] || fail "Examples/$APP/project.yml (the Mode B xcodegen spec) does not exist"
}

# build_gikh: the root package built from the tree being checked (never a stale binary: plan §2.3,
# "what a wrong implementation could still pass"). Sets GBIN (products) and GIKH.
build_gikh() {
    (cd "$ROOT" && swift build -Xswiftc -warnings-as-errors) > "$WORK/swift-build.log" 2>&1 \
        || { tail -n 25 "$WORK/swift-build.log"; fail "swift build -Xswiftc -warnings-as-errors failed in $ROOT"; }
    GBIN="$(cd "$ROOT" && swift build --show-bin-path 2>/dev/null)" || fail "cannot find the build products directory"
    GIKH="$GBIN/gikh"
    [ -x "$GIKH" ] || fail "the gikh executable was not built at $GIKH"
    UMB="$(sed -n 's/^umbrella: "\(.*\)"[[:space:]]*$/\1/p' "$ROOT/bibliotek/manifest.yaml" | head -n 1)"
    [ -n "$UMB" ] || fail "bibliotek/manifest.yaml has no umbrella line"
}

# project_copy <dir>: a copy of Examples/<app>'s project dictionary (and nothing else) in <dir>,
# so that a command given --project never writes into the tree.
project_copy() {
    mkdir -p "$1" || fail "cannot create $1"
    if [ -f "$EX/לעקסיקאן.yaml" ]; then cp "$EX/לעקסיקאן.yaml" "$1/" || fail "cannot copy the project dictionary"; fi
}

# regen_mode_a <out>: Mode A regenerated from the committed .gikh (to-english with --project and
# --module). Output in <out>; stdout/stderr in <out>.log / <out>.err.
regen_mode_a() {
    local out="$1"
    project_copy "$WORK/proj-regen"
    "$GIKH" to-english "$EX/Sources" -o "$out" --project "$WORK/proj-regen" --module "$MODULE" > "$out.log" 2> "$out.err"
}

# sha_check <dir>: the files of <dir> match Examples/<app>/mode-a.sha256 (shasum -c). The listing's
# paths may be relative to Sources/ (`X.swift`, the plan's §1.2) or to the app (`Sources/X.swift`,
# as the evidence runs write evidence/W09/<app>/mode-a-sources.sha256); both are read.
# Lines for Harness/ (the viewer, review S8) are checked by `sha_check <dir> Harness` instead.
sha_check() {
    local part="${2:-Sources}"
    sed -e 's#  \./#  #' "$EX/mode-a.sha256" | if [ "$part" = Sources ]; then
        grep -v '  Harness/' | sed -e 's#  Sources/#  #'
    else
        grep "  $part/" | sed -e "s#  $part/#  #"
    fi > "$WORK/mode-a.sha256.$part"
    [ -s "$WORK/mode-a.sha256.$part" ] || { echo "mode-a.sha256 lists no file of $part/"; return 1; }
    (cd "$1" && shasum -a 256 -c "$WORK/mode-a.sha256.$part")
}

# check_disk: refuse to start a heavy build with less than 10 GB free (rules, R6).
check_disk() {
    local avail
    avail="$(df -k "$ROOT" | awk 'NR==2 {print $4}')"
    [ -n "$avail" ] || return 0
    [ "$avail" -ge 10485760 ] || fail "less than 10 GB free on the volume of $ROOT ($((avail / 1048576)) GB); not starting a build (R6)"
}

# swift_flags: the flags every per-file compile uses (SDK, target, language mode, the root
# package's products for ביבליאָטעק, its wrapper modules and ArgumentParser).
swift_flags() {
    SDK="$(xcrun --sdk macosx --show-sdk-path)" || fail "xcrun cannot find the macOS SDK"
    SWIFT_FLAGS=(-sdk "$SDK" -target arm64-apple-macosx27.0 -swift-version 6 -I "$GBIN")
}

# The GUI part of a GUI check, in this order (S4: the lock is not held during a build):
#   gui_required      at the start: NOT RUN unless GIKH_GUI_LOCK names the GUI queue's lock (M8),
#                     so a plain full check.sh run never touches the screen;
#   … build …
#   gui_preflight     the session can be used (not locked, awake, Screen Recording), then the lock
#                     is taken (gui_lock), held until the check exits;
#   ui_helper         compiles ui/ui.swift into $WORK and requires Accessibility;
#   start_app / stop_app / pids_of_exe   launch and stop the app under test (EXE, PRODUCT, DOC).
# Nothing here works around a lock or a missing permission: it reports NOT RUN and fails.
gui_required() {
    [ -n "${GIKH_GUI_LOCK:-}" ] || fail "NOT RUN: $CHECK_ID is a GUI check; set GIKH_GUI_LOCK (the GUI queue's lock directory; a user's own run sets it to any directory) to run it"
}

gui_session_check() {
    cat > "$WORK/session.swift" <<'SWIFT'
import CoreGraphics
import Foundation
let d = CGSessionCopyCurrentDictionary() as? [String: Any] ?? [:]
if d.isEmpty { print("there is no logged-in GUI session"); exit(1) }
if (d["CGSSessionScreenIsLocked"] as? Int) == 1 { print("the screen is locked"); exit(1) }
if CGDisplayIsAsleep(CGMainDisplayID()) != 0 { print("the display is asleep"); exit(1) }
if !CGPreflightScreenCaptureAccess() { print("Screen Recording permission is missing for the process running this check"); exit(1) }
print("ok")
SWIFT
    local why locked
    locked="$(ioreg -n Root -d1 2>/dev/null | grep -c CGSSessionScreenIsLocked)"
    [ "$locked" = "0" ] || fail "NOT RUN: $CHECK_ID is a GUI check and the screen is locked (ioreg shows CGSSessionScreenIsLocked); run it from the GUI queue (task 0056) with the screen unlocked"
    why="$(swift "$WORK/session.swift" 2>&1 | tail -n 1)"
    [ "$why" = "ok" ] || fail "NOT RUN: $CHECK_ID is a GUI check and $why; run it from the GUI queue (task 0056) with the screen unlocked"
}

gui_preflight() {
    gui_required
    gui_session_check
    gui_lock
}

# gui_lock: mkdir the lock directory (with this check's pid and the time in it, N8), rmdir it on
# every exit path. Held by someone else: NOT RUN, never wait or steal.
gui_lock() {
    gui_required
    mkdir "$GIKH_GUI_LOCK" 2> /dev/null || fail "NOT RUN: $CHECK_ID is a GUI check and the GUI lock $GIKH_GUI_LOCK is held by another step ($(cat "$GIKH_GUI_LOCK/owner" 2> /dev/null || echo "owner unknown"))"
    echo "$CHECK_ID pid $$ since $(date -u +%Y-%m-%dT%H:%M:%SZ)" > "$GIKH_GUI_LOCK/owner"
    W09_CLEANUP_EXTRA="${W09_CLEANUP_EXTRA:+$W09_CLEANUP_EXTRA; }rm -f \"\$GIKH_GUI_LOCK/owner\"; rmdir \"\$GIKH_GUI_LOCK\" 2> /dev/null"
}

# ui_helper: UI=<compiled helper>; fails NOT RUN without the Accessibility permission (Q17).
ui_helper() {
    [ -f "$W09_EXAMPLES_DIR/ui/ui.swift" ] || fail "scripts/examples/ui/ui.swift does not exist"
    xcrun swiftc -swift-version 6 "$W09_EXAMPLES_DIR/ui/ui.swift" -o "$WORK/ui" > "$WORK/ui.log" 2>&1 || { cat "$WORK/ui.log"; fail "the UI helper does not compile"; }
    UI="$WORK/ui"
    "$UI" trusted || fail "NOT RUN: $CHECK_ID is a GUI check and the Accessibility permission is missing for the process running it (Q17: the user grants it once)"
}

# app_under_test <PRODUCT>: sets EXE (the bundle's executable, resolved) for pids_of_exe.
app_under_test() {
    PRODUCT="$1"
    [ -d "$PRODUCT" ] || fail "not a .app: $PRODUCT"
    local name
    name="$(plutil -extract CFBundleExecutable raw -o - "$PRODUCT/Contents/Info.plist" 2>/dev/null)" || fail "$PRODUCT has no CFBundleExecutable"
    EXEC_NAME="$name"
    EXE="$(cd "$PRODUCT" && pwd -P)/Contents/MacOS/$name"
    BEFORE="$(pids_of_exe | tr '\n' ' ')"
    PID=""
    W09_CLEANUP_EXTRA="stop_app${W09_CLEANUP_EXTRA:+; $W09_CLEANUP_EXTRA}"
}

pids_of_exe() {  # as scripts/launch-app.sh: every pid whose executable is exactly $EXE
    python3 -I - "$EXE" <<'PYTHON'
import ctypes, os, sys, unicodedata
norm = lambda p: unicodedata.normalize("NFC", os.path.realpath(p))
want = norm(sys.argv[1])
lib = ctypes.CDLL("/usr/lib/libproc.dylib", use_errno=True)
count = lib.proc_listpids(1, 0, None, 0)
buf = (ctypes.c_int * (max(count, 0) // 4 + 64))()
got = lib.proc_listpids(1, 0, buf, ctypes.sizeof(buf))
path = ctypes.create_string_buffer(4096)
for pid in buf[: max(got, 0) // 4]:
    if pid > 0 and lib.proc_pidpath(pid, path, 4096) > 0 and norm(os.fsdecode(path.value)) == want:
        print(pid)
PYTHON
}

stop_app() {  # stops only processes this check started
    local p
    [ -n "${EXE:-}" ] || return 0
    for p in $(pids_of_exe 2>/dev/null); do
        case " ${BEFORE:-} " in *" $p "*) continue ;; esac
        kill -TERM "$p" 2>/dev/null; sleep 1; kill -KILL "$p" 2>/dev/null
    done
    return 0
}

# start_app: open the app (the viewer always with DOC, a copy outside ~/Documents; swiftdata with
# --in-memory) and wait for its window. Sets PID.
start_app() {
    stop_app
    PID=""
    if [ "$APP" = "viewer" ]; then
        [ -n "${DOC:-}" ] || fail "the viewer is never launched without a document (Q18): call viewer_document first"
        open -n -a "$PRODUCT" "$DOC" || fail "open could not launch $PRODUCT"
    elif [ "$APP" = "swiftdata" ]; then
        # The plan (§1.3) and SCREENS.md: an in-memory store seeded the same way on every launch, so a
        # store saved by an earlier (English) run never shows.
        open -n "$PRODUCT" --args --in-memory || fail "open could not launch $PRODUCT"
    else
        open -n "$PRODUCT" || fail "open could not launch $PRODUCT"
    fi
    local _p
    for _ in $(seq 1 60); do
        for _p in $(pids_of_exe); do case " $BEFORE " in *" $_p "*) ;; *) PID="$_p" ;; esac; done
        [ -n "$PID" ] && break
        sleep 0.25
    done
    [ -n "$PID" ] || fail "the app never started a process running $EXE"
    sleep 3
}

# viewer_document: a copy of Examples/viewer/Samples/בײַשפּיל in $WORK (outside ~/Documents and outside
# the tree), and in DOC the path of its מאָדעל/״ליסטע.gikh (Q18). The viewer is never launched with a
# file of the repository: the repository lives under ~/Documents, and a viewer that cannot open the
# file shows the system open panel, which lists the user's own folders (evidence/W09/rtl-report.md).
viewer_document() {
    local src="$EX/Samples/בײַשפּיל"
    [ -f "$src/מאָדעל/״ליסטע.gikh" ] || fail "the sample document Examples/viewer/Samples/בײַשפּיל/מאָדעל/״ליסטע.gikh does not exist (Q18)"
    case "$WORK/" in "$HOME/Documents/"*) fail "the temporary directory $WORK is under ~/Documents; set TMPDIR elsewhere" ;; esac
    cp -R "$src" "$WORK/samples" || fail "cannot copy the samples"
    DOC="$WORK/samples/מאָדעל/״ליסטע.gikh"
}

# run_screens <rows file from screens_rows.py>: W09x.9's step loop (check-9.sh; kept here so that the
# same code can be run on its own against an app). Needs UI, PID, EXE, PRODUCT (app_under_test,
# start_app), EVID, ROOT, APP, CHECK_ID. Sets FAILED. On a row flagged `sheet` every ui call gets
# --sheet (D-0095); exit 2 from ui (NOT RUN) stops the whole run.
ui_step() {
    "$UI" "$@" >> "$LOG" 2>&1
    local st=$?
    if [ "$st" -eq 2 ]; then
        stop_app
        fail "NOT RUN: $CHECK_ID stopped: $(tail -n 1 "$LOG")"
    fi
    return "$st"
}
launch() {
    start_app
    ui_step window "$PID" > /dev/null || fail "the app has no on-screen window"
}
run_screens() {
    SHOTS="$EVID/screens"
    mkdir -p "$SHOTS"
    LOG="$EVID/screens.log"
    : > "$LOG"
    launch
    echo "launched $PRODUCT (pid $PID)" | tee -a "$LOG"
    PREV=""
    FAILED=()
    while IFS=$'\t' read -r num slug steps flags; do
        png="$SHOTS/$num-$slug.png"
        SHEET=()
        case ",$flags," in *,sheet,*) SHEET=(--sheet) ;; esac
        case "$steps" in
            manual*)
                for cand in "$ROOT/evidence/W09/$APP/screens/$num-$slug.png" "$png"; do
                    if [ -f "$cand" ]; then echo "$num $slug: manual, the user's screenshot is $cand" | tee -a "$LOG"; continue 2; fi
                done
                echo "$num $slug: manual (${steps#manual }), no screenshot yet" | tee -a "$LOG"
                FAILED+=("row $num ($slug) is manual and its screenshot is not in evidence/W09/$APP/screens/$num-$slug.png yet")
                continue ;;
        esac
        ok=1
        IFS=$'\n' read -r -d '' -a parts < <(python3 -I -c 'import sys; print("\n".join(s.strip() for s in sys.argv[1].split(" ; ") if s.strip()))' "$steps"; printf '\0')
        for step in "${parts[@]}"; do
            verb="${step%% *}"; arg="${step#* }"
            case "$verb" in
                wait) sleep "$arg" ;;
                relaunch) launch ;;
                drag|long-press) read -r a1 a2 <<< "$arg"; ui_step ${SHEET[@]+"${SHEET[@]}"} "$verb" "$PID" "$a1" "$a2" || ok=0 ;;
                *) ui_step ${SHEET[@]+"${SHEET[@]}"} "$verb" "$PID" "$arg" || ok=0 ;;
            esac
            [ "$ok" -eq 1 ] || { FAILED+=("row $num ($slug): the step '$step' failed: $(tail -n 1 "$LOG")"); break; }
        done
        [ "$ok" -eq 1 ] || continue
        sleep 1
        kill -0 "$PID" 2>/dev/null || { FAILED+=("row $num ($slug): the app is gone"); echo "$num $slug: the app is gone" | tee -a "$LOG"; launch; continue; }
        ui_step ${SHEET[@]+"${SHEET[@]}"} shot "$PID" "$png" || { FAILED+=("row $num ($slug): no screenshot: $(tail -n 1 "$LOG")"); continue; }
        size="$(sips -g pixelWidth -g pixelHeight "$png" 2>/dev/null | awk '/pixel(Width|Height)/ {print $2}' | tr '\n' ' ')"
        read -r w h <<< "$size"
        if [ "${w:-0}" -lt 100 ] || [ "${h:-0}" -lt 100 ]; then FAILED+=("row $num ($slug): the screenshot is ${w:-?}x${h:-?}, smaller than 100x100"); continue; fi
        if [ -n "$PREV" ] && case ",$flags," in *,same,*) false ;; *) true ;; esac && cmp -s "$PREV" "$png"; then
            FAILED+=("row $num ($slug): the screenshot equals the previous one (the steps changed nothing)"); continue
        fi
        echo "$num $slug: ${w}x${h} $png" | tee -a "$LOG"
        PREV="$png"
    done < "$1"
}
