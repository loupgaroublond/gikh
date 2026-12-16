#!/usr/bin/env bash
# name: W09x.2: the Mode A original built and ran; its evidence and hashes
# W09x.2 (docs/w09-test-plan.md §2.2, §1.4): the Mode A version builds and launches; log and
# screenshot from before the conversion.
#
# By default it checks the committed evidence in evidence/W09/<app>/ and builds nothing:
# - mode-a-build.log: a full xcodebuild log of the original with `** BUILD SUCCEEDED **`, no line
#   matching `\.swift:N:N: (warning|error)`, and no `warning:` line other than Xcode's
#   appintentsmetadataprocessor "Metadata extraction skipped" note (W04.4b's allow-list);
# - a: mode-a-transcript.txt is byte-identical to Examples/cli/mode-a/expected-transcript.txt;
#   b–e: mode-a-launch.log says the app was still running after 10 s (launch-app.sh's line), and
#   mode-a-main.png is a PNG of at least 100×100 with some variety of colour (W04.4b's test);
# - mode-a-sources.sha256 is byte-identical to Examples/<app>/mode-a.sha256.
#
# GIKH_REBUILD=1: also rebuilds the Mode A regenerated from the committed .gikh with
# Examples/<app>/mode-a/project.yml (build.sh <app> mode-a, under Examples/<app>/.build) and reruns
# it, writing fresh evidence to GIKH_EVIDENCE_OUT (never into the tree, Q24):
# - a (no GUI): Examples/cli/mode-a/run-transcript.sh <executable> prints the transcript, which must
#   equal mode-a/expected-transcript.txt;
# - b–e (GUI check): needs an unlocked screen and Screen Recording permission; without them it
#   prints NOT RUN and fails, it never works around a lock, and it refuses to run unless
#   GIKH_GUI_LOCK names the GUI queue's lock (M8), which it takes after the build (S4). The app is
#   launched as check-9 launches it (the viewer with a sample from a copy outside ~/Documents, never
#   the open panel), and the screenshot is `ui shot` of the app's checked standard window only (M5,
#   M6). Look at the PNG before committing it.
# Usage: check-2.sh <app>
export NO_COLOR=1  # task 0111, D-0076 (lib.sh sets it too)
W09_CHECK_NUMBER=2
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
w09_init "${1:-}"
require_converted
EV="$ROOT/evidence/W09/$APP"
# GIKH_REBUILD=1 makes b–e a GUI check: it refuses to run at all unless GIKH_GUI_LOCK is set (M8).
[ "${GIKH_REBUILD:-0}" = "1" ] && [ "$APP" != "cli" ] && gui_required

# check_build_log <log>: the rules for a Mode A xcodebuild log.
check_build_log() {
    python3 -I - "$1" <<'PYTHON'
import re, sys
text = re.sub(r"\x1b\[[0-9;]*m", "", open(sys.argv[1], encoding="utf-8", errors="replace").read())
lines = text.splitlines()
if not any(l.strip() == "** BUILD SUCCEEDED **" for l in lines):
    print("the Mode A build log has no '** BUILD SUCCEEDED **' line"); sys.exit(1)
diag = [l for l in lines if re.search(r"\.swift:[0-9]+:[0-9]+: (warning|error)", l)]
if diag:
    print("the Mode A build log has %d compiler diagnostics on .swift files; first: %s" % (len(diag), diag[0].strip()[:200])); sys.exit(1)
if not any(re.search(r"(swift-frontend|swiftc|SwiftCompile|CompileSwift)", l) for l in lines):
    print("the Mode A build log shows no Swift compile step: it is not a full xcodebuild log (a tail?)"); sys.exit(1)
bad = [l.strip() for l in lines if "warning:" in l
       and not ("appintentsmetadataprocessor" in l and "warning: Metadata extraction skipped" in l)]
if bad:
    print("the Mode A build log has %d 'warning:' lines other than the allowed Xcode note; first: %s" % (len(bad), bad[0][:200])); sys.exit(1)
print("build log: BUILD SUCCEEDED, no diagnostic on a .swift file, no warning but the allowed Xcode note")
PYTHON
}

# check_png <file>: a PNG of at least 100x100 with at least 8 colours among its sampled pixels.
check_png() {
    [ "$(head -c 8 "$1" | od -An -tx1 | tr -d ' \n')" = "89504e470d0a1a0a" ] || { echo "$1 is not a PNG file"; return 1; }
    cat > "$WORK/image.swift" <<'SWIFT'
import CoreGraphics
import ImageIO
import Foundation
let url = URL(fileURLWithPath: CommandLine.arguments[1]) as CFURL
guard let src = CGImageSourceCreateWithURL(url, nil), let img = CGImageSourceCreateImageAtIndex(src, 0, nil) else { print("unreadable image"); exit(1) }
let w = img.width, h = img.height
var px = [UInt8](repeating: 0, count: w * h * 4)
let ctx = CGContext(data: &px, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                    space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
ctx.draw(img, in: CGRect(x: 0, y: 0, width: w, height: h))
var seen = Set<UInt32>()
var i = 0
while i < px.count && seen.count < 64 {
    seen.insert(UInt32(px[i]) << 16 | UInt32(px[i+1]) << 8 | UInt32(px[i+2]))
    i += 4 * 7
}
print("\(w)x\(h), \(seen.count) colours sampled")
if w < 100 || h < 100 { exit(2) }
if seen.count < 8 { exit(3) }
SWIFT
    local info
    info="$(swift "$WORK/image.swift" "$1" 2>&1 | tail -n 1)" || { echo "$1 is smaller than 100x100 or blank ($info)"; return 1; }
    echo "$(basename "$1"): $info"
}

if [ "${GIKH_REBUILD:-0}" = "1" ]; then
    if [ "$APP" != "cli" ]; then
        gui_required        # M8: no lock named, no GUI; the lock itself is taken after the build (S4)
        gui_session_check
    fi
    bash "$W09_EXAMPLES_DIR/build.sh" "$APP" mode-a > "$EVID/mode-a-build.log" 2>&1 < /dev/null
    status=$?
    [ "$status" -eq 0 ] || { tail -n 20 "$EVID/mode-a-build.log"; fail "build.sh $APP mode-a failed: $(grep -v '^[[:space:]]*$' "$EVID/mode-a-build.log" | tail -n 1)"; }
    PRODUCT="$(grep -v '^[[:space:]]*$' "$EVID/mode-a-build.log" | tail -n 1)"
    # Public repository: the log names no home directory (the account name); the rules of
    # check_build_log do not depend on paths.
    python3 -I - "$EVID/mode-a-build.log" "$ROOT" "$HOME" <<'PYTHON' || fail "cannot scrub the build log"
import sys
p, root, home = sys.argv[1:4]
text = open(p, encoding="utf-8", errors="replace").read().replace(root, "<root>").replace(home, "~")
open(p, "w", encoding="utf-8").write(text)
PYTHON
    grep -q "$HOME" "$EVID/mode-a-build.log" && fail "the scrubbed build log still names the home directory"
    check_build_log "$EVID/mode-a-build.log" || fail "the rebuilt Mode A: $(check_build_log "$EVID/mode-a-build.log" | tail -n 1)"
    # The sources just built are exactly mode-a.sha256's (build.sh checked the hashes; here also the
    # count), so that file is this run's mode-a-sources.sha256.
    built="$(find "$EX/.build/mode-a/Sources" -name '*.swift' -type f | wc -l | tr -d ' ')"
    listed="$(grep -v '  Harness/' "$EX/mode-a.sha256" | grep -c .)"
    [ "$built" = "$listed" ] || fail "the rebuilt Mode A has $built .swift files, mode-a.sha256 lists $listed"
    sha_check "$EX/.build/mode-a/Sources" > /dev/null 2>&1 || fail "the rebuilt sources' hashes differ from Examples/$APP/mode-a.sha256"
    cp "$EX/mode-a.sha256" "$EVID/mode-a-sources.sha256"
    if [ "$APP" = "cli" ]; then
        [ -f "$EX/mode-a/run-transcript.sh" ] || fail "Examples/cli/mode-a/run-transcript.sh does not exist"
        rm -rf "$WORK/run" && mkdir -p "$WORK/run" && cp -R "$EX/Samples" "$WORK/run/" || fail "cannot copy Examples/cli/Samples"
        (cd "$WORK/run" && bash "$EX/mode-a/run-transcript.sh" "$PRODUCT") > "$EVID/mode-a-transcript.txt" 2> "$WORK/rt.err" \
            || { cat "$WORK/rt.err"; fail "Examples/cli/mode-a/run-transcript.sh failed"; }
        cmp -s "$EVID/mode-a-transcript.txt" "$EX/mode-a/expected-transcript.txt" \
            || { diff "$EX/mode-a/expected-transcript.txt" "$EVID/mode-a-transcript.txt" | head -n 10; fail "the rebuilt Mode A's transcript differs from Examples/cli/mode-a/expected-transcript.txt"; }
        echo "rebuilt: the transcript equals mode-a/expected-transcript.txt"
    else
        # M5: no PNG goes through launch-app.sh or launch-with-document.sh (no panel guard there):
        # launched as check-9 launches, screenshot by the guarded `ui shot` of the checked window only.
        [ "$APP" = "viewer" ] && viewer_document   # never the open panel (Q18)
        gui_preflight
        ui_helper
        app_under_test "$PRODUCT"
        start_app
        echo "launch: started pid $PID ($EXE)" > "$EVID/mode-a-launch.log"
        sleep 7
        kill -0 "$PID" 2> /dev/null || fail "the rebuilt Mode A exited before 10 s had passed"
        echo "launch-app: still running after 10s" >> "$EVID/mode-a-launch.log"
        "$UI" shot "$PID" "$EVID/mode-a-main.png" >> "$EVID/mode-a-launch.log" 2>&1
        st=$?
        [ "$st" -eq 2 ] && fail "NOT RUN: $CHECK_ID: $(tail -n 1 "$EVID/mode-a-launch.log")"
        [ "$st" -eq 0 ] || fail "no screenshot of the rebuilt Mode A: $(tail -n 1 "$EVID/mode-a-launch.log")"
        stop_app
        check_png "$EVID/mode-a-main.png" || fail "the new screenshot: $(check_png "$EVID/mode-a-main.png" | tail -n 1)"
        echo "rebuilt: launched, stayed up 10 s, screenshot $EVID/mode-a-main.png"
    fi
    echo "evidence: $EVID (copy into evidence/W09/$APP/)"
fi

# The committed evidence is checked in both modes, after the rebuild (lane w09-evidence, review
# 2026-12-15): GIKH_REBUILD=1 writes fresh evidence to GIKH_EVIDENCE_OUT even when the committed
# set is stale, but the check passes only on a committed set that passes.
[ -d "$EV" ] || fail "evidence/W09/$APP/ does not exist: the Mode A evidence run (W09$LETTER.2, the GUI queue) has not been recorded"
[ -f "$EV/mode-a-build.log" ] || fail "evidence/W09/$APP/mode-a-build.log does not exist (a full xcodebuild log of the original; the -tail.log files are not enough)"
check_build_log "$EV/mode-a-build.log" || fail "evidence/W09/$APP/mode-a-build.log: $(check_build_log "$EV/mode-a-build.log" | tail -n 1)"
if [ "$APP" = "cli" ]; then
    [ -f "$EX/mode-a/expected-transcript.txt" ] || fail "Examples/cli/mode-a/expected-transcript.txt does not exist"
    [ -f "$EV/mode-a-transcript.txt" ] || fail "evidence/W09/cli/mode-a-transcript.txt does not exist"
    cmp -s "$EV/mode-a-transcript.txt" "$EX/mode-a/expected-transcript.txt" \
        || { diff "$EX/mode-a/expected-transcript.txt" "$EV/mode-a-transcript.txt" | head -n 10; fail "evidence/W09/cli/mode-a-transcript.txt differs from Examples/cli/mode-a/expected-transcript.txt"; }
    echo "mode-a-transcript.txt equals Examples/cli/mode-a/expected-transcript.txt"
else
    [ -f "$EV/mode-a-launch.log" ] || fail "evidence/W09/$APP/mode-a-launch.log does not exist"
    grep -q 'still running after 10s' "$EV/mode-a-launch.log" || fail "evidence/W09/$APP/mode-a-launch.log does not say the app was still running after 10s"
    [ -f "$EV/mode-a-main.png" ] || fail "evidence/W09/$APP/mode-a-main.png does not exist (the screenshot is GUI evidence)"
    check_png "$EV/mode-a-main.png" || fail "evidence/W09/$APP/mode-a-main.png: $(check_png "$EV/mode-a-main.png" | tail -n 1)"
    echo "mode-a-launch.log: the app stayed up 10 s"
fi
[ -f "$EV/mode-a-sources.sha256" ] || fail "evidence/W09/$APP/mode-a-sources.sha256 does not exist (the hashes of the sources that were built and launched, §1.4)"
cmp -s "$EV/mode-a-sources.sha256" "$EX/mode-a.sha256" \
    || fail "evidence/W09/$APP/mode-a-sources.sha256 differs from Examples/$APP/mode-a.sha256: the evidence is of another original (§1.4: redo the evidence)"
echo "mode-a-sources.sha256 equals Examples/$APP/mode-a.sha256"
echo "W09$LETTER.2: the Mode A original built without warnings and $([ "$APP" = cli ] && echo "ran its transcript" || echo "launched (log, screenshot)"), and its hashes are Examples/$APP/mode-a.sha256"
