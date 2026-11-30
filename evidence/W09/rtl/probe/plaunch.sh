#!/usr/bin/env bash
# plaunch.sh <App.app> <seconds> <shot.png> <log> [ENV=VAL ...] [-- app args...]
# Modelled on scripts/launch-app.sh: refuses when the screen is locked, launches one app with open -n,
# waits, screenshots its largest window, stops it.
set -u
fail() { echo "plaunch: $1"; exit 1; }
APP="$(cd "$1" && pwd -P)"; WAIT=$2; SHOT=$3; LOG=$4; shift 4
ENVS=(); while [ $# -gt 0 ] && [ "$1" != "--" ]; do ENVS+=(--env "$1"); shift; done
[ "${1:-}" = "--" ] && shift
[ "$(ioreg -n Root -d1 | grep -c '"CGSSessionScreenIsLocked"=Yes')" = 0 ] || fail "screen is locked"
EXE="$APP/Contents/MacOS/$(plutil -extract CFBundleExecutable raw -o - "$APP/Contents/Info.plist")"
: > "$LOG"
pids() { pgrep -f "^$EXE" ; }
[ -z "$(pids)" ] || fail "already running"
if [ -n "${PLAUNCH_DOC:-}" ]; then open -n "${ENVS[@]}" --env "PROBE_LOG=$LOG" -a "$APP" "$PLAUNCH_DOC" || fail "open failed"; else open -n "${ENVS[@]}" --env "PROBE_LOG=$LOG" "$APP" --args "$@" || fail "open failed"; fi
PID=""; for _ in $(seq 1 60); do PID="$(pids | head -1)"; [ -n "$PID" ] && break; sleep 0.25; done
[ -n "$PID" ] || fail "no process"
sleep "$WAIT"
kill -0 "$PID" 2>/dev/null || fail "app died"
WID=""; for _ in $(seq 1 10); do WID="$(/Users/yankee/.claude/jobs/7b2fa5e1/tmp/rtl-probe/winid "$PID" 2>/Users/yankee/.claude/jobs/7b2fa5e1/tmp/rtl-probe/winid.err)"; [ -n "$WID" ] && break; sleep 1; done
[ -n "$WID" ] || cat /Users/yankee/.claude/jobs/7b2fa5e1/tmp/rtl-probe/winid.err
if [ -n "$WID" ]; then screencapture -x -o -l "$WID" "$SHOT" && echo "plaunch: saved $SHOT"; else echo "plaunch: no window"; fi
[ -n "${PROBE_MENU:-}" ] && true
kill -TERM "$PID"; for _ in 1 2 3 4 5 6 7 8 9 10; do kill -0 "$PID" 2>/dev/null || break; sleep 0.5; done
kill -0 "$PID" 2>/dev/null && kill -KILL "$PID"
echo "plaunch: stopped $PID"; cat "$LOG"
