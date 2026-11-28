#!/usr/bin/env bash
# Launch a macOS .app, check it keeps running, optionally screenshot its window, quit it.
#
#   scripts/launch-app.sh <path/to/App.app> <seconds> [<screenshot.png>]
#
# Exit 0 only if the app started, was still running after <seconds>, the
# screenshot (if asked for) was saved and looks like a real image of a window,
# and the app is gone again at the end. On any failure the last line printed
# is one sentence saying why. The app is stopped on every exit path
# (success, failure, Ctrl-C, SIGTERM).
#
# The process is found by the bundle's own executable path (via libproc, so
# non-ASCII names need no escaping), never by guessing at its name.
#
# Screenshots need Screen Recording permission for the process that runs this
# script (usually the terminal app). When it is missing the failure says so.

set -u

fail() { echo "launch-app: $1"; exit 1; }

[ $# -ge 2 ] && [ $# -le 3 ] || fail "usage: launch-app.sh <App.app> <seconds> [<screenshot.png>]"
APP_IN="$1"; SECONDS_WAIT="$2"; SHOT="${3:-}"
case "$SECONDS_WAIT" in ''|*[!0-9]*) fail "seconds must be a whole number, got '$SECONDS_WAIT'" ;; esac
[ -d "$APP_IN" ] || fail "no such app bundle: $APP_IN"
APP="$(cd "$APP_IN" && pwd -P)" || fail "cannot resolve $APP_IN"
PLIST="$APP/Contents/Info.plist"
[ -f "$PLIST" ] || fail "$APP has no Contents/Info.plist"
EXEC_NAME="$(plutil -extract CFBundleExecutable raw -o - "$PLIST" 2>/dev/null)" || fail "Info.plist has no CFBundleExecutable"
EXE="$APP/Contents/MacOS/$EXEC_NAME"
[ -x "$EXE" ] || fail "executable missing or not executable: $EXE"

WORK="$(mktemp -d)" || fail "cannot create a temporary directory"
PID=""
BEFORE=""
left=""

# All pids whose executable file is exactly $EXE, one per line.
pids_of_exe() {
    python3 -I - "$EXE" <<'PYTHON'
import ctypes, os, sys, unicodedata
def norm(p):
    return unicodedata.normalize("NFC", os.path.realpath(p))
want = norm(sys.argv[1])
lib = ctypes.CDLL("/usr/lib/libproc.dylib", use_errno=True)
count = lib.proc_listpids(1, 0, None, 0)   # PROC_ALL_PIDS
if count <= 0:
    sys.exit(0)
buf = (ctypes.c_int * (count // 4 + 64))()
got = lib.proc_listpids(1, 0, buf, ctypes.sizeof(buf))
path = ctypes.create_string_buffer(4096)
for pid in buf[: got // 4]:
    if pid <= 0:
        continue
    if lib.proc_pidpath(pid, path, 4096) > 0:
        if norm(os.fsdecode(path.value)) == want:
            print(pid)
PYTHON
}

alive() { kill -0 "$1" 2>/dev/null; }

stop_app() {
    local pids p i
    pids="$(pids_of_exe 2>/dev/null)"
    [ -n "$pids" ] || return 0
    # Only touch processes this run started (or that we recorded).
    for p in $pids; do
        case " $BEFORE " in *" $p "*) continue ;; esac
        kill -TERM "$p" 2>/dev/null
    done
    for i in 1 2 3 4 5 6 7 8 9 10; do
        left=""
        for p in $(pids_of_exe 2>/dev/null); do
            case " $BEFORE " in *" $p "*) continue ;; esac
            left="$left $p"
        done
        [ -z "$left" ] && return 0
        sleep 0.5
    done
    for p in $left; do kill -KILL "$p" 2>/dev/null; done
    sleep 0.5
}

cleanup() {
    stop_app
    rm -rf "$WORK"
}
trap cleanup EXIT
trap 'echo "launch-app: interrupted"; exit 130' INT TERM HUP

BEFORE="$(pids_of_exe | tr '\n' ' ')"

open -n "$APP" || fail "open could not launch $APP"

# Find the new process.
for _ in $(seq 1 60); do
    for p in $(pids_of_exe); do
        case " $BEFORE " in *" $p "*) continue ;; esac
        PID="$p"
    done
    [ -n "$PID" ] && break
    sleep 0.25
done
[ -n "$PID" ] || fail "the app never started a process running $EXE"
echo "launch-app: started pid $PID ($EXE)"

# Waiting via "wait" lets a signal run the trap at once instead of after the sleep.
sleep "$SECONDS_WAIT" &
wait $!

alive "$PID" || fail "the app exited before ${SECONDS_WAIT}s had passed (pid $PID is gone)"
state="$(ps -o stat= -p "$PID" 2>/dev/null | tr -d ' ')"
case "$state" in Z*|"") fail "the app is no longer running (state '${state:-gone}')" ;; esac
echo "launch-app: still running after ${SECONDS_WAIT}s"

if [ -n "$SHOT" ]; then
    cat > "$WORK/winid.swift" <<'SWIFT'
import CoreGraphics
import Foundation
let pid = Int32(CommandLine.arguments[1])!
let opts: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
guard let list = CGWindowListCopyWindowInfo(opts, kCGNullWindowID) as? [[String: Any]] else { exit(3) }
var best: (Int, Double)? = nil
for w in list {
    guard (w[kCGWindowOwnerPID as String] as? Int32) == pid,
          (w[kCGWindowLayer as String] as? Int) == 0,
          let b = w[kCGWindowBounds as String] as? [String: Double],
          let width = b["Width"], let height = b["Height"],
          width >= 50, height >= 50,
          let id = w[kCGWindowNumber as String] as? Int else { continue }
    if best == nil || width * height > best!.1 { best = (id, width * height) }
}
guard let found = best else { exit(2) }
print(found.0)
SWIFT
    WID=""
    # The window may take a moment to appear; try for up to 15 more seconds.
    for _ in $(seq 1 15); do
        WID="$(swift "$WORK/winid.swift" "$PID" 2>"$WORK/winid.err")" && [ -n "$WID" ] && break
        WID=""
        alive "$PID" || fail "the app exited while waiting for its window"
        sleep 1
    done
    [ -n "$WID" ] || fail "the app has no on-screen window (is there a logged-in GUI session, and does the app open a window?)"
    echo "launch-app: window id $WID"

    mkdir -p "$(dirname "$SHOT")" || fail "cannot create the directory for $SHOT"
    rm -f "$SHOT"
    cat > "$WORK/session.swift" <<'SWIFT'
import CoreGraphics
import Foundation
let d = CGSessionCopyCurrentDictionary() as? [String: Any] ?? [:]
if (d["CGSSessionScreenIsLocked"] as? Int) == 1 { print("the screen is locked; unlock the Mac (and keep the display awake) so windows can be captured"); exit(1) }
if CGDisplayIsAsleep(CGMainDisplayID()) != 0 { print("the display is asleep; wake it (and keep it awake) so windows can be captured"); exit(1) }
if !CGPreflightScreenCaptureAccess() { print("Screen Recording permission is missing for the app running this script (System Settings > Privacy & Security > Screen & System Audio Recording)"); exit(1) }
print("session looks capturable")
SWIFT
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
print("\(w)x\(h) distinct=\(seen.count)")
if w < 100 || h < 100 { exit(2) }
if seen.count < 8 { exit(3) }
SWIFT
    why_not() {
        swift "$WORK/session.swift" 2>/dev/null | tail -n 1
    }
    if ! screencapture -x -o -l "$WID" "$SHOT" 2>"$WORK/cap.err" || [ ! -s "$SHOT" ]; then
        rm -f "$SHOT"
        fail "screenshot failed: $(why_not) [screencapture said: $(tr '\n' ' ' < "$WORK/cap.err")]"
    fi
    if ! info="$(swift "$WORK/image.swift" "$SHOT" 2>&1)"; then
        rm -f "$SHOT"
        fail "the screenshot is blank or unusable ($info): $(why_not)"
    fi
    echo "launch-app: screenshot $info"
    echo "launch-app: saved screenshot $SHOT"
    alive "$PID" || fail "the app exited while the screenshot was taken"
fi

stop_app
for p in $(pids_of_exe); do
    case " $BEFORE " in *" $p "*) continue ;; esac
    fail "the app could not be stopped (pid $p still running)"
done
echo "launch-app: app ran ${SECONDS_WAIT}s and was stopped"
exit 0
