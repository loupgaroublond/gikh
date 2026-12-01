#!/usr/bin/env bash
# name: W09x.8: it runs (cli transcript; GUI launch for the four apps)
# W09x.8 (docs/w09-test-plan.md §2.2, Q18, Q19): it runs.
# - a (no GUI): the executable from build.sh cli mode-b (incremental: W09a.7's build) runs
#   Examples/cli/transcript.sh <executable>, run in a scratch directory that holds a fresh copy of
#   Examples/cli/Samples/ (the script prints the transcript, each command's exit status included, on
#   standard output). The output is byte-identical to Examples/cli/expected-transcript.txt. That file is not
#   taken on trust: transcript_names.py rewrites Examples/cli/mode-a/expected-transcript.txt with the
#   Yiddish form of every name ArgumentParser derives from a declaration (the app's own A→B name
#   map) and requires the result to equal the Yiddish transcript word for word.
# - b–e (GUI check): needs an unlocked screen and Screen Recording permission; without them it
#   prints NOT RUN and fails (it never works around a lock), and it refuses to run at all unless
#   GIKH_GUI_LOCK names the GUI queue's lock (M8). build.sh <app> mode-b without the lock, then with
#   the lock: launch (lib.sh start_app; the viewer with מאָדעל/״ליסטע.gikh from a copy of
#   Samples/בײַשפּיל outside ~/Documents and outside the tree, Q18), up after 10 s, the app shows a
#   standard window of its own and no dialog or panel (ui window); the viewer's window title holds
#   ״ליסטע (S5: the document opened). The app is up after 10 s, and no new crash report for its executable appears in
#   ~/Library/Logs/DiagnosticReports during the run.
# Evidence: transcript.txt and transcript-names.txt (a), launch.log (b–e), in GIKH_EVIDENCE_OUT.
# Usage: check-8.sh <app>
export NO_COLOR=1  # task 0111, D-0076 (lib.sh sets it too)
W09_CHECK_NUMBER=8
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
w09_init "${1:-}"
require_converted

if [ "$APP" = "cli" ]; then
    for f in transcript.sh expected-transcript.txt mode-a/expected-transcript.txt; do
        [ -f "$EX/$f" ] || fail "Examples/cli/$f does not exist (§1.2, Q19)"
    done
    build_gikh
    bash "$W09_EXAMPLES_DIR/build.sh" cli mode-b > "$WORK/build.log" 2>&1 < /dev/null \
        || { tail -n 20 "$WORK/build.log"; fail "build.sh cli mode-b failed (W09a.7 says more): $(grep -v '^[[:space:]]*$' "$WORK/build.log" | tail -n 1)"; }
    EXE="$(grep -v '^[[:space:]]*$' "$WORK/build.log" | tail -n 1)"
    [ -f "$EXE" ] && [ -x "$EXE" ] || fail "build.sh did not name an executable: $EXE"
    mkdir -p "$WORK/run"
    [ -d "$EX/Samples" ] && cp -R "$EX/Samples" "$WORK/run/Samples"   # a scratch copy (§2.2)
    (cd "$WORK/run" && bash "$EX/transcript.sh" "$EXE") > "$EVID/transcript.txt" 2> "$WORK/transcript.err"
    status=$?
    [ "$status" -eq 0 ] || { cat "$WORK/transcript.err"; fail "Examples/cli/transcript.sh failed (exit $status)"; }
    [ -s "$EVID/transcript.txt" ] || fail "Examples/cli/transcript.sh printed nothing"
    if ! cmp -s "$EVID/transcript.txt" "$EX/expected-transcript.txt"; then
        diff "$EX/expected-transcript.txt" "$EVID/transcript.txt" | head -n 20
        fail "the transcript of the Yiddish build differs from Examples/cli/expected-transcript.txt"
    fi
    echo "the transcript ($(wc -l < "$EVID/transcript.txt" | tr -d ' ') lines) equals Examples/cli/expected-transcript.txt byte for byte"
    mkdir -p "$WORK/a"
    regen_mode_a "$WORK/a/Sources" || { cat "$WORK/a/Sources.err"; fail "gikh to-english of Examples/cli/Sources failed"; }
    rm -f "$WORK/a/Sources.log" "$WORK/a/Sources.err"
    python3 -I "$W09_EXAMPLES_DIR/transcript_names.py" "$WORK/a/Sources" "$EX/Sources" "$EX/mode-a/expected-transcript.txt" \
        "$EX/expected-transcript.txt" "$EVID/transcript-names.txt" > "$WORK/names.out" 2>&1
    status=$?
    tail -n 12 "$WORK/names.out"
    [ "$status" -eq 0 ] || fail "Q19: $(tail -n 1 "$WORK/names.out")"
    echo "evidence: $EVID/transcript.txt, $EVID/transcript-names.txt"
    echo "W09a.8: the Yiddish texttool runs its transcript byte for byte, and it differs from the English one only by derived names"
    exit 0
fi

# b–e: GUI. No lock and no screen during the build (S4).
gui_required
gui_session_check
[ "$APP" = "viewer" ] && viewer_document   # a copy outside ~/Documents (lib.sh)
bash "$W09_EXAMPLES_DIR/build.sh" "$APP" mode-b > "$WORK/build.log" 2>&1 < /dev/null \
    || { tail -n 20 "$WORK/build.log"; fail "build.sh $APP mode-b failed (W09$LETTER.7 says more): $(grep -v '^[[:space:]]*$' "$WORK/build.log" | tail -n 1)"; }
PRODUCT="$(grep -v '^[[:space:]]*$' "$WORK/build.log" | tail -n 1)"
[ -d "$PRODUCT" ] || fail "build.sh did not name a .app: $PRODUCT"
gui_preflight
ui_helper
app_under_test "$PRODUCT"
REPORTS="$HOME/Library/Logs/DiagnosticReports"
crash_reports() {  # the crash reports that name the executable, one path per line
    [ -d "$REPORTS" ] || return 0
    find "$REPORTS" -maxdepth 2 -type f \( -name '*.ips' -o -name '*.crash' \) -print0 2>/dev/null \
        | xargs -0 grep -l -F -- "$EXEC_NAME" 2>/dev/null | sort
}
crash_reports > "$WORK/crash-before.txt"
LOG="$EVID/launch.log"
start_app
echo "started pid $PID ($EXE)" | tee "$LOG"
sleep 7   # start_app waited 3 s: 10 s in all
kill -0 "$PID" 2> /dev/null || { sleep 3; crash_reports > "$WORK/crash-after.txt"; echo "the app exited before 10 s" >> "$LOG"; fail "the app exited before 10 s had passed$(comm -13 "$WORK/crash-before.txt" "$WORK/crash-after.txt" | head -n 1 | sed 's/^/; crash report: /')"; }
echo "still running after 10s" | tee -a "$LOG"
"$UI" window "$PID" >> "$LOG" 2>&1
st=$?
[ "$st" -eq 2 ] && fail "NOT RUN: $CHECK_ID: $(tail -n 1 "$LOG") (a dialog or file panel instead of the app's window?)"
[ "$st" -eq 0 ] || fail "the app shows no window of its own: $(tail -n 1 "$LOG")"
if [ "$APP" = "viewer" ]; then
    # S5: the sample really opened; the open panel alone would fail `ui window` above already.
    "$UI" has-window "$PID" "״ליסטע" >> "$LOG" 2>&1 \
        || fail "the viewer has no window titled with the sample ״ליסטע: $(tail -n 1 "$LOG")"
    echo "the viewer shows the sample document" | tee -a "$LOG"
fi
stop_app
sleep 3   # a crash report written just after the app stops is still counted (N5)
crash_reports > "$WORK/crash-after.txt"
new_reports="$(comm -13 "$WORK/crash-before.txt" "$WORK/crash-after.txt")"
if [ -n "$new_reports" ]; then
    echo "new crash reports:" | tee -a "$LOG"; echo "$new_reports" | tee -a "$LOG"
    fail "a crash report for $EXEC_NAME appeared during the launch: $(echo "$new_reports" | head -n 1)"
fi
echo "no new crash report for $EXEC_NAME" | tee -a "$LOG"
echo "evidence: $LOG"
echo "W09$LETTER.8: $(basename "$PRODUCT") launched$([ "$APP" = viewer ] && echo " with a sample document, which it shows,") and stayed up 10 s without a crash report"
