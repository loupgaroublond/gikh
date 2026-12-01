#!/usr/bin/env bash
# name: W09x.9: screenshots of every SCREENS.md row (cli: the transcript with every --help)
# W09x.9 (docs/w09-test-plan.md §2.2, Q17): screenshots of every main screen and feature (a: the
# transcript).
# - a (no GUI): the transcript of W09a.8 (build.sh cli mode-b, Examples/cli/transcript.sh from a
#   scratch directory) equals Examples/cli/expected-transcript.txt, is saved as transcript.txt (the
#   orchestrator commits it as evidence/W09/cli/transcript.txt), and includes `--help` of the root
#   command and of every subcommand the root's help lists under SUBCOMMANDS.
# - b–e: first, without the screen: Examples/<app>/screens.tsv has exactly one row per row of
#   Examples/<app>/SCREENS.md, matched by number (none missing, none extra), each with a slug and
#   steps in the fixed vocabulary below. Then the GUI check: needs an unlocked screen, Screen
#   Recording and Accessibility permission; without them it prints NOT RUN and fails, it never works
#   around a lock; it refuses to run unless GIKH_GUI_LOCK names the GUI queue's lock, which it takes
#   after the build and holds while it uses the screen (M8, S4). The app is
#   built (build.sh <app> mode-b), launched once (the viewer with its sample document from a copy
#   outside ~/Documents, Q18), and the rows run in order in that session: each row's steps, then a
#   screenshot of the app's window as screens/NN-<slug>.png, a PNG of at least 100×100 that differs
#   from the previous screenshot unless the row is flagged `same`. The helper refuses to take a
#   screenshot or send an event while the app shows anything but its standard windows, except, on a
#   row flagged `sheet` (D-0095), exactly one sheet of the app's own (an editor, a confirmation
#   dialog), which it then captures together with its window; a sheet that is or may be a system file
#   panel is refused on every row. Every PNG is looked at before it is committed.
# screens.tsv: one row per screen, tab-separated: number, slug ([a-z0-9-]+), steps, optional flags
# (a comma list of `same` and `sheet`; screens_rows.py validates it). The loop is lib.sh's run_screens.
# Steps are separated by " ; ", each a verb and its argument:
#   click-row <text>   right-click-row <text>   click-button <title>   key <combo>   type <text>
#   drag <x1>,<y1> <x2>,<y2>   long-press <x>,<y> <seconds>   click-at <x>,<y>   wait <seconds>
#   relaunch   manual <reason>   (points are relative to the window's top left corner)
# Lines starting with # are comments. The steps are carried out by scripts/examples/ui/ui.swift.
# Evidence: screens/, screens.log (b–e); transcript.txt (a). Usage: check-9.sh <app>
export NO_COLOR=1  # task 0111, D-0076 (lib.sh sets it too)
W09_CHECK_NUMBER=9
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
w09_init "${1:-}"
require_converted

if [ "$APP" = "cli" ]; then
    for f in transcript.sh expected-transcript.txt; do
        [ -f "$EX/$f" ] || fail "Examples/cli/$f does not exist (§1.2)"
    done
    build_gikh
    bash "$W09_EXAMPLES_DIR/build.sh" cli mode-b > "$WORK/build.log" 2>&1 < /dev/null \
        || { tail -n 20 "$WORK/build.log"; fail "build.sh cli mode-b failed (W09a.7 says more)"; }
    EXE="$(grep -v '^[[:space:]]*$' "$WORK/build.log" | tail -n 1)"
    mkdir -p "$WORK/run"
    [ -d "$EX/Samples" ] && cp -R "$EX/Samples" "$WORK/run/Samples"   # a scratch copy (§2.2)
    (cd "$WORK/run" && bash "$EX/transcript.sh" "$EXE") > "$EVID/transcript.txt" 2> "$WORK/transcript.err" \
        || { cat "$WORK/transcript.err"; fail "Examples/cli/transcript.sh failed"; }
    cmp -s "$EVID/transcript.txt" "$EX/expected-transcript.txt" \
        || fail "the transcript differs from Examples/cli/expected-transcript.txt (W09a.8 says where)"
    python3 -I - "$EVID/transcript.txt" <<'PYTHON' > "$WORK/help.out"; st=$?; cat "$WORK/help.out"; [ "$st" -eq 0 ] || exit 1
import re, sys
lines = open(sys.argv[1], encoding="utf-8").read().split("\n")
cmds = [l[2:].split() for l in lines if l.startswith("$ ")]
if not cmds:
    print("the transcript has no '$ ' command lines"); sys.exit(1)
tool = cmds[0][0]
root_help = None
for i, l in enumerate(lines):
    if l.startswith("$ ") and l[2:].split() == [tool, "--help"]:
        root_help = i
if root_help is None:
    print("the transcript has no '$ %s --help' (the root command's help)" % tool); sys.exit(1)
subs, in_subs = [], False
for l in lines[root_help + 1:]:
    if l.startswith("$ "):
        break
    if l.strip() == "SUBCOMMANDS:":
        in_subs = True
        continue
    if in_subs:
        if not l.strip():
            break
        m = re.match(r"^\s+(\S+)", l)
        if m and l.startswith("  ") and not l.startswith(" " * 8):
            subs.append(m.group(1))
if not subs:
    print("the root command's help in the transcript lists no SUBCOMMANDS"); sys.exit(1)
missing = [s for s in subs if [tool, s, "--help"] not in cmds]
for s in subs:
    print("%s %s --help: %s" % (tool, s, "missing" if s in missing else "in the transcript"))
if missing:
    print("the transcript lacks --help of %d subcommands; first: '$ %s %s --help'" % (len(missing), tool, missing[0])); sys.exit(1)
print("the transcript includes --help of the root command and of its %d subcommands" % len(subs))
PYTHON
    echo "evidence: $EVID/transcript.txt (commit as evidence/W09/cli/transcript.txt)"
    echo "W09a.9: the transcript is saved and includes --help of the root command and of every subcommand"
    exit 0
fi

# b–e: a GUI check refuses to run at all unless GIKH_GUI_LOCK names the GUI queue's lock (M8).
gui_required
# The coverage of SCREENS.md, without the screen.
[ -f "$EX/SCREENS.md" ] || fail "Examples/$APP/SCREENS.md does not exist (§1.2)"
[ -f "$EX/screens.tsv" ] || fail "Examples/$APP/screens.tsv does not exist (§2.1, Q17: one row per SCREENS.md row)"
python3 -I "$W09_EXAMPLES_DIR/screens_rows.py" "$EX/SCREENS.md" "$EX/screens.tsv" > "$WORK/rows.txt" 2> "$WORK/rows.err" || { cat "$WORK/rows.err"; fail "$(tail -n 1 "$WORK/rows.err")"; }
echo "screens.tsv covers the $(wc -l < "$WORK/rows.txt" | tr -d ' ') rows of SCREENS.md, none missing, none extra"

# The GUI part. No lock, no screen during the build (S4); the lock from launch to the end.
gui_required
gui_session_check
[ "$APP" = "viewer" ] && viewer_document   # a copy outside ~/Documents (lib.sh)
bash "$W09_EXAMPLES_DIR/build.sh" "$APP" mode-b > "$WORK/build.log" 2>&1 < /dev/null \
    || { tail -n 20 "$WORK/build.log"; fail "build.sh $APP mode-b failed (W09$LETTER.7 says more)"; }
PRODUCT="$(grep -v '^[[:space:]]*$' "$WORK/build.log" | tail -n 1)"
[ -d "$PRODUCT" ] || fail "build.sh did not name a .app: $PRODUCT"
gui_preflight
ui_helper
app_under_test "$PRODUCT"

run_screens "$WORK/rows.txt"
stop_app
echo "evidence: $SHOTS, $LOG (look at every PNG before copying it into evidence/W09/$APP/)"
if [ "${#FAILED[@]}" -gt 0 ]; then
    printf '%s\n' "${FAILED[@]}" | tee -a "$LOG"
    fail "W09$LETTER.9: ${#FAILED[@]} of $(wc -l < "$WORK/rows.txt" | tr -d ' ') screens are missing; first: ${FAILED[0]}"
fi
echo "W09$LETTER.9: a screenshot of every SCREENS.md row of $APP; look at every PNG (the plan's reviewer note)"
