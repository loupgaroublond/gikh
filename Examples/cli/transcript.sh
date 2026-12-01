#!/usr/bin/env bash
# The Yiddish build's transcript script (W09a.8, W09a.9): the same steps as mode-a/run-transcript.sh with the Yiddish names.
#
#   run-transcript.sh <executable>
#
# Runs a fixed set of commands against the built tool and prints the transcript on standard output: each
# command as `$ טעקסט־געצײַג <arguments>`, its output (standard output and standard error), and `[exit N]`.
# The caller runs it in a scratch directory that holds a fresh copy of Samples/ (scripts/checks/W09a.*:
# `cd $WORK/run && bash run-transcript.sh <executable>`); the script writes only into that directory and
# never builds anything. The directory's own path is printed as <run>, so the transcript does not depend on
# where it ran. The tool is shown under its Yiddish name whatever the file name of the executable (Q3).
set -u
TOOL="${1:?usage: run-transcript.sh <executable>}"
case "$TOOL" in /*) ;; *) TOOL="$PWD/$TOOL" ;; esac
NAME="טעקסט־געצײַג"
HERE="$(pwd -P)"
[ -d Samples ] || { echo "run-transcript.sh: no Samples/ in $HERE" >&2; exit 1; }
rm -rf folder edit.txt reports.json .step.out
mkdir -p folder
cp Samples/fox.txt Samples/swift.txt folder/
cp Samples/fox.txt edit.txt

step() {
    {
        echo "\$ $NAME $*"
        "$TOOL" "$@" > .step.out 2>&1
        status=$?
        cat .step.out
        echo "[exit $status]"
    } | sed "s#$HERE#<run>#g"
}

step --help
step צאָל --help
step פֿאַרבײַטן --help
step ברענגען --help
step פֿאַרוואַנדלען --help
step באַריכט --help
step טאָטאַל --help
step צאָל Samples/fox.txt Samples/swift.txt --שפּיץ 2
step צאָל Samples/fox.txt Samples/swift.txt --דזשסאָן
"$TOOL" צאָל Samples/fox.txt Samples/swift.txt --דזשסאָן > reports.json 2> /dev/null
step טאָטאַל reports.json
step פֿאַרבײַטן fox cat edit.txt
step פֿאַרבײַטן "T(he)" "Our" edit.txt --אויסדרוק
step פֿאַרבײַטן "the" "a" edit.txt --איגנאָרירן־פֿאַל --שרײַבן
step פֿאַרוואַנדלען זאַץ edit.txt
step פֿאַרוואַנדלען טיטל Samples/swift.txt
step ברענגען "file://$HERE/Samples/page.html"
step ברענגען "file://$HERE/Samples/page.html" --אויסצוג־לענג 20
step ברענגען "ערגעץ"
step באַריכט folder --דאַטע 2026-03-14T09:30:00Z
step צאָל missing.txt
step פֿאַרבײַטן "(" x edit.txt --אויסדרוק
step באַריכט folder --דאַטע נעכטן
rm -f .step.out
