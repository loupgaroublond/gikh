#!/usr/bin/env bash
# Generates the W08.1 goldens of the five example apps, once, at implementation time (docs/w08-test-plan.md §2.2):
# for each app it obtains the Mode A source, builds it with xcodebuild (nothing is launched), and stores in
# Tests/Fixtures/W08/apps/<a>/ copies of the then-current bibliotek/{config,manifest,macros-and-selectors,selection}.yaml and
# lexicon/{canonical,suggested,candidates}.yaml, sources.sha256, and the outputs scan.table.txt, scan.yaml, scan.diff of
# `gikh scan` run on those pinned copies. The scan outputs are then compared byte for byte by scripts/checks/W08.1.sh.
#
#   scripts/w08-goldens.sh [--out DIR] [--replace]
#
# --out DIR   where the apps/<a>/ directories go (default: Tests/Fixtures/W08/apps of the repository)
# --replace   overwrite goldens that exist (without it an existing scan.table.txt stops the script)
#
# Tests/ is a lock root: running this script is a reviewed lock change. Before locking, a reviewer compares each
# scan.table.txt with evidence/W08/experiments/<a>-scan.table.txt and evidence/W09/<a>/SYMBOLS.md (TP §2.2).
# anchors.txt files are never touched. GIKH_ROOT names the tree (default: the repository containing this script);
# GIKH_MODE_A_DIR the directory holding the apps' Mode A sources (default: $ROOT/.mode-a).
# Every scan runs in $ROOT with --selection given relative to $ROOT, as W08.1.sh does: the `--- <selection>` header of
# scan.diff is then `--- Tests/Fixtures/W08/apps/<a>/selection.yaml` wherever the tree is. With --out outside that
# place the header differs and W08.1 cannot match the goldens (the script says so).
set -u
export NO_COLOR=1   # tool output without colour codes (task 0111)
fail() { echo "$1" >&2; exit 1; }
ROOT="${GIKH_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
MODE_A="${GIKH_MODE_A_DIR:-$ROOT/.mode-a}"
OUT="$ROOT/Tests/Fixtures/W08/apps"
REPLACE=0
while [ $# -gt 0 ]; do
    case "$1" in
        --out) [ $# -ge 2 ] || fail "--out needs a directory"; OUT="$2"; shift 2 ;;
        --replace) REPLACE=1; shift ;;
        *) echo "usage: scripts/w08-goldens.sh [--out DIR] [--replace]" >&2; exit 64 ;;
    esac
done
APPS="${W08_APPS:-cli swiftui charts swiftdata viewer}"   # W08_APPS: a subset, to make the goldens in pieces
for f in config.yaml manifest.yaml macros-and-selectors.yaml selection.yaml; do
    [ -s "$ROOT/bibliotek/$f" ] || fail "bibliotek/$f does not exist or is empty"
done
for f in canonical.yaml suggested.yaml candidates.yaml; do
    [ -s "$ROOT/lexicon/$f" ] || fail "lexicon/$f does not exist or is empty"
done
if [ "$REPLACE" -eq 0 ]; then
    for a in $APPS; do
        [ ! -e "$OUT/$a/scan.table.txt" ] || fail "$OUT/$a/scan.table.txt exists: goldens are made once (use --replace for a reviewed regeneration)"
    done
fi
WORK="$(mktemp -d)" || fail "cannot create a temporary directory"
trap 'rm -rf "${WORK:?}"' EXIT
swift build --package-path "$ROOT" --product gikh -Xswiftc -warnings-as-errors > "$WORK/gbuild.log" 2>&1 \
    || { tail -n 25 "$WORK/gbuild.log"; fail "swift build --product gikh failed"; }
GBIN="$(swift build --package-path "$ROOT" --show-bin-path 2>/dev/null)" || fail "cannot find the build products directory"
GIKH="$GBIN/gikh"
[ -x "$GIKH" ] || fail "the gikh executable was not built at $GIKH"

sdk_version() {
    local sdk
    sdk="$(xcrun --sdk macosx --show-sdk-path 2>/dev/null)" || return 1
    python3 -I -c 'import json,sys; print(json.load(open(sys.argv[1]+"/SDKSettings.json"))["Version"])' "$sdk"
}
# sources_hash <app dir>: `<sha256>  <path relative to the app>` for every file under Sources/, Harness/, Support/,
# sorted by path (bytewise).
sources_hash() {
    python3 -I - "$1" <<'PYTHON'
import hashlib, os, sys
root = sys.argv[1]
rows = []
for top in ("Sources", "Harness", "Support"):
    base = os.path.join(root, top)
    for dp, dirs, files in os.walk(base):
        dirs[:] = [d for d in dirs if d not in (".build", ".swiftpm")]
        for f in files:
            if f == ".DS_Store":
                continue
            p = os.path.join(dp, f)
            rel = os.path.relpath(p, root)
            rows.append((os.fsencode(rel), hashlib.sha256(open(p, "rb").read()).hexdigest()))
rows.sort()
for rel, digest in rows:
    sys.stdout.write("%s  %s\n" % (digest, os.fsdecode(rel)))
PYTHON
}
project_field() { # project_field name|target <project.yml>
    python3 -I - "$1" "$2" <<'PYTHON'
import re, sys
what, path = sys.argv[1:3]
lines = open(path, encoding="utf-8").read().split("\n")
if what == "name":
    for l in lines:
        m = re.match(r"^name:\s*(\S+)\s*$", l)
        if m:
            print(m.group(1)); sys.exit(0)
else:
    on = False
    for l in lines:
        if l.startswith("targets:"):
            on = True; continue
        if on:
            m = re.match(r"^  ([A-Za-z0-9_]+):\s*$", l)
            if m:
                print(m.group(1)); sys.exit(0)
            if l and not l.startswith(" "):
                break
sys.exit(1)
PYTHON
}
find_committed() { # the committed Gikh (Mode B) app directory of <a>, or nothing
    local base
    for base in "${GIKH_APPS_DIR:-}" "$ROOT/Examples" "$ROOT/examples" "$ROOT/Apps" "$ROOT/apps"; do
        [ -n "$base" ] && [ -d "$base/$1/Sources" ] && [ -n "$(find "$base/$1/Sources" -name '*.gikh' -print -quit)" ] && { echo "$base/$1"; return 0; }
    done
    return 1
}
copy_app() { # copy_app <from> <to>
    rsync -a --exclude .build --exclude DerivedData --exclude .git --exclude .DS_Store "$1/" "$2/"
}
acquire() { # acquire <a>: put the Mode A app at $WORK/<a>
    local a="$1" dest="$WORK/$1" committed target top en n_gikh n_swift
    if [ -d "$MODE_A/$a" ]; then
        copy_app "$MODE_A/$a" "$dest" || fail "cannot copy $MODE_A/$a"
        return 0
    fi
    committed="$(find_committed "$a")" || fail "no Mode A source for $a"
    [ -f "$committed/project.yml" ] || fail "no Mode A source for $a: the committed app $committed has no project.yml"
    target="$(project_field target "$committed/project.yml")" || fail "cannot read the first target of $committed/project.yml"
    copy_app "$committed" "$dest" || fail "cannot copy the committed app $committed"
    en="$WORK/en-$a"
    for top in Sources Harness Support; do
        [ -d "$committed/$top" ] || continue
        [ -n "$(find "$committed/$top" -name '*.gikh' -print -quit)" ] || continue
        "$GIKH" to-english "$committed/$top" -o "$en/$top" --project "$committed" --module "$target" > "$en.log" 2>&1 < /dev/null \
            || { tail -n 10 "$en.log"; fail "gikh to-english of $committed/$top failed: no Mode A source for $a"; }
        n_gikh="$(find "$committed/$top" -name '*.gikh' | wc -l | tr -d ' ')"
        n_swift="$(find "$en/$top" -name '*.swift' 2>/dev/null | wc -l | tr -d ' ')"
        [ "$n_gikh" = "$n_swift" ] || fail "gikh to-english of $a/$top wrote $n_swift .swift files for $n_gikh .gikh files: no Mode A source for $a"
        find "$dest/$top" -name '*.gikh' -delete
        rsync -a "$en/$top/" "$dest/$top/" || fail "cannot place the regenerated Mode A files of $a/$top"
    done
}

SDKV="$(sdk_version)" || fail "cannot read the SDK version"
echo "SDK $SDKV"
mkdir -p "$OUT" || fail "cannot create $OUT"
OUT="$(cd "$OUT" && pwd -P)"
[ "$OUT" = "$(cd "$ROOT" && pwd -P)/Tests/Fixtures/W08/apps" ] \
    || echo "note: --out is not \$ROOT/Tests/Fixtures/W08/apps: the scan.diff headers name the selection relative to \$ROOT and will not match W08.1" >&2
for a in $APPS; do
    acquire "$a"
    APP="$WORK/$a"
    G="$OUT/$a"
    mkdir -p "$G/lexicon" || fail "cannot create $G"
    for f in config.yaml manifest.yaml macros-and-selectors.yaml selection.yaml; do cp "$ROOT/bibliotek/$f" "$G/$f"; done
    for f in canonical.yaml suggested.yaml candidates.yaml; do cp "$ROOT/lexicon/$f" "$G/lexicon/$f"; done
    sources_hash "$APP" > "$G/sources.sha256" || fail "cannot hash the sources of $a"
    [ -s "$G/sources.sha256" ] || fail "no files under Sources/ of the Mode A app $a"
    if [ -z "$(find "$APP" -maxdepth 1 -name '*.xcodeproj' -print -quit)" ]; then
        (cd "$APP" && xcodegen generate) > "$WORK/$a.xcodegen.log" 2>&1 || { tail -n 10 "$WORK/$a.xcodegen.log"; fail "xcodegen generate failed for $a"; }
    fi
    pname="$(project_field name "$APP/project.yml")" || fail "cannot read the name of $a/project.yml"
    scheme="$(project_field target "$APP/project.yml")" || fail "cannot read the first target of $a/project.yml"
    xcodebuild -project "$APP/$pname.xcodeproj" -scheme "$scheme" -configuration Debug \
        -derivedDataPath "$WORK/dd-$a" build CODE_SIGNING_ALLOWED=NO > "$WORK/$a.xcodebuild.log" 2>&1 < /dev/null \
        || { tail -n 25 "$WORK/$a.xcodebuild.log"; fail "xcodebuild of the Mode A app $a failed"; }
    GSEL="$(python3 -I -c 'import os,sys; print(os.path.relpath(sys.argv[1], sys.argv[2]))' "$G/selection.yaml" "$(cd "$ROOT" && pwd -P)")" \
        || fail "cannot make the selection path relative to $ROOT"
    for pair in "table:scan.table.txt" "yaml:scan.yaml" "diff:scan.diff"; do
        fmt="${pair%%:*}"; name="${pair#*:}"
        (cd "$ROOT" && "$GIKH" scan "$APP" --built "$WORK/dd-$a" --config "$G/config.yaml" --manifest "$G/manifest.yaml" \
            --macros "$G/macros-and-selectors.yaml" --selection "$GSEL" --lexicon "$G/lexicon" \
            --cache "$WORK/cache" --format "$fmt") > "$G/$name" 2> "$WORK/$a.$fmt.err" < /dev/null \
            || { head -n 8 "$WORK/$a.$fmt.err"; fail "gikh scan of $a --format $fmt failed"; }
    done
    echo "$a: wrote $G (sources.sha256, inputs, scan.table.txt, scan.yaml, scan.diff)"
    rm -rf "$WORK/dd-$a" "$APP"
done
echo "done: review each scan.table.txt against evidence/W08/experiments and evidence/W09/<app>/SYMBOLS.md before locking"
