#!/usr/bin/env bash
# name: gikh scan on the Mode A source of each of the five example apps prints the pinned table, yaml and diff goldens byte for byte, and the yaml loads as a selection
# Plan: docs/w08-test-plan.md §2.2 (W08.1), spec docs/tooling.md §3. Step 1 runs the locked W08_1_ suites; step 2 runs
# the real `gikh scan` (syntactic resolution) on the NoteTool fixture; steps 3-5 are the per-app procedure of §2.2
# (Mode A source, pinned sources, xcodebuild, SDK pin, scan in three formats, anchors, yaml-as-selection, to-hybrid smoke).
# Inputs for the apps are pinned in Tests/Fixtures/W08/apps/<a>/ (made once by scripts/w08-goldens.sh).
# Mode A source of an app: $GIKH_MODE_A_DIR/<a> (default $ROOT/.mode-a/<a>), else `gikh to-english` of the committed .gikh app found under
# $GIKH_APPS_DIR, $ROOT/Examples, $ROOT/examples, $ROOT/Apps or $ROOT/apps (<a>/Sources), else this check fails.
# GIKH_ROOT (default: the repository containing this script) names the tree to check. Nothing is launched.
# Every gikh scan runs with the working directory $ROOT and the pinned selection given as the path relative to it
# (Tests/Fixtures/W08/apps/<a>/selection.yaml), so the `--- <selection>` header of scan.diff does not depend on where
# the tree is checked out.
set -u
export NO_COLOR=1   # compiler and test output without colour codes (task 0111)
fail() { echo "$1"; exit 1; }
ROOT="${GIKH_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
MODE_A="${GIKH_MODE_A_DIR:-$ROOT/.mode-a}"
FIX="$ROOT/Tests/Fixtures/W08"
APPS="cli swiftui charts swiftdata viewer"
GOLDEN_FILES="config.yaml manifest.yaml macros-and-selectors.yaml selection.yaml lexicon/canonical.yaml lexicon/suggested.yaml lexicon/candidates.yaml sources.sha256 scan.table.txt scan.yaml scan.diff"

# --- preconditions ------------------------------------------------------------------------------------
[ -d "$FIX/apps" ] || fail "Tests/Fixtures/W08/apps does not exist (the pinned goldens of the five apps; made by scripts/w08-goldens.sh in a reviewed lock change)"
for a in $APPS; do
    [ -d "$FIX/apps/$a" ] || fail "no goldens for the app $a: Tests/Fixtures/W08/apps/$a does not exist (generate with scripts/w08-goldens.sh in a reviewed lock change)"
    for f in $GOLDEN_FILES; do
        [ -s "$FIX/apps/$a/$f" ] || fail "no golden Tests/Fixtures/W08/apps/$a/$f (generate with scripts/w08-goldens.sh in a reviewed lock change)"
    done
done
for a in cli swiftui; do
    [ -s "$FIX/apps/$a/anchors.txt" ] || fail "Tests/Fixtures/W08/apps/$a/anchors.txt does not exist or is empty"
done
for f in scan/NoteTool/Sources/NoteTool/NoteTool.swift scan/config.yaml scan/manifest.yaml scan/macros-and-selectors.yaml \
         scan/selection.yaml scan/lexicon/canonical.yaml scan/lexicon/suggested.yaml scan/lexicon/candidates.yaml \
         scan/expected-syntactic.table.txt scan/expected-syntactic.yaml; do
    [ -s "$FIX/$f" ] || fail "Tests/Fixtures/W08/$f does not exist or is empty"
done

WORK="$(mktemp -d)" || fail "cannot create a temporary directory"
list_build_dirs() {
    local d
    for d in "$ROOT/Tests" "$ROOT/scripts" "$ROOT/Spikes"; do
        [ -d "$d" ] && find "$d" \( -name .build -o -name .swiftpm \) -type d -prune
    done | sort
    return 0
}
PRE="$(list_build_dirs)"
cleanup() {
    local d
    while IFS= read -r d; do
        [ -n "$d" ] || continue
        grep -qxF -- "$d" <<<"$PRE" || rm -rf -- "$d"
    done < <(list_build_dirs)
    rm -rf "${WORK:?}"
}
trap cleanup EXIT

# --- 1. the locked Swift suites -------------------------------------------------------------------------------
output="$(swift test --package-path "$ROOT" --filter '\.W08_1_' -Xswiftc -warnings-as-errors 2>&1)"
status=$?
echo "$output" | tail -n 40
[ "$status" -eq 0 ] || fail "the W08_1_ tests failed or crashed (swift test exit $status)"
count="$(echo "$output" | sed -n 's/.*Test run with \([0-9][0-9]*\) tests\{0,1\} .*passed.*/\1/p' | tail -n 1)"
[ -n "$count" ] || fail "could not read the test count from swift test output"
[ "$count" -gt 0 ] || fail "no W08_1_ test ran"
echo "$count W08_1_ tests ran and passed"

# --- the real tool -------------------------------------------------------------------------------------------------
swift build --package-path "$ROOT" --product gikh -Xswiftc -warnings-as-errors > "$WORK/gbuild.log" 2>&1 \
    || { tail -n 25 "$WORK/gbuild.log"; fail "swift build --product gikh failed in the root package"; }
GBIN="$(swift build --package-path "$ROOT" --show-bin-path 2>/dev/null)" || fail "cannot find the build products directory"
GIKH="$GBIN/gikh"
[ -x "$GIKH" ] || fail "the gikh executable was not built at $GIKH"
"$GIKH" scan > "$WORK/probe.out" 2> "$WORK/probe.err" < /dev/null
status=$?
if [ "$status" -ge 128 ] || grep -q -e 'unimplemented' -e 'unknown command' "$WORK/probe.err"; then
    fail "gikh scan is not implemented (exit $status: $(grep -v '^[[:space:]]*$' "$WORK/probe.err" | head -n 1))"
fi

# --- 2. the NoteTool fixture, syntactic resolution (no compiler involved) -----------------------------------------------
mkdir -p "$WORK/fx" || fail "cannot create a directory"
cp -R "$FIX/scan/NoteTool" "$WORK/fx/NoteTool" || fail "cannot copy the NoteTool fixture"
rm -rf "$WORK/fx/NoteTool/.build"
for pair in "table:expected-syntactic.table.txt" "yaml:expected-syntactic.yaml"; do
    fmt="${pair%%:*}"; want="${pair#*:}"
    "$GIKH" scan "$WORK/fx/NoteTool" --config "$FIX/scan/config.yaml" --manifest "$FIX/scan/manifest.yaml" \
        --macros "$FIX/scan/macros-and-selectors.yaml" --selection "$FIX/scan/selection.yaml" --lexicon "$FIX/scan/lexicon" \
        --cache "$WORK/cache-fx" --format "$fmt" > "$WORK/fx-$fmt.out" 2> "$WORK/fx-$fmt.err" < /dev/null
    status=$?
    [ "$status" -eq 0 ] || { head -n 5 "$WORK/fx-$fmt.err"; fail "gikh scan NoteTool (syntactic) --format $fmt exited $status, expected 0"; }
    if ! cmp -s "$WORK/fx-$fmt.out" "$FIX/scan/$want"; then
        diff "$FIX/scan/$want" "$WORK/fx-$fmt.out" | head -n 20
        fail "gikh scan NoteTool (syntactic) --format $fmt differs from scan/$want (byte comparison)"
    fi
done
echo "NoteTool fixture: syntactic table and yaml equal their goldens"

# --- helpers for the five apps ---------------------------------------------------------------------------------------------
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

# --- SDK pin (once) ---------------------------------------------------------------------------------------------------------------
SDKV="$(sdk_version)" || fail "cannot read the SDK version (xcrun --sdk macosx --show-sdk-path, SDKSettings.json)"
[ -n "$SDKV" ] || fail "the SDK version is empty"

apps_done=0
formats_done=0
for a in $APPS; do
    G="$FIX/apps/$a"
    GSEL="Tests/Fixtures/W08/apps/$a/selection.yaml"   # relative to $ROOT, the working directory of every scan
    pinned_sdk="$(sed -n 's/^sdkVersion: *"\{0,1\}\([^"]*\)"\{0,1\} *$/\1/p' "$G/manifest.yaml" | head -n 1)"
    [ -n "$pinned_sdk" ] || fail "apps/$a/manifest.yaml has no sdkVersion"
    [ "$SDKV" = "$pinned_sdk" ] || fail "SDK changed: regenerate the W08.1 goldens (the SDK is $SDKV, apps/$a/manifest.yaml pins $pinned_sdk)"

    # 1. Mode A source
    acquire "$a"
    APP="$WORK/$a"
    # 2. pinned sources
    sources_hash "$APP" > "$WORK/$a.sources.sha256" || fail "cannot hash the sources of $a"
    [ -s "$WORK/$a.sources.sha256" ] || fail "no files under Sources/ of the Mode A app $a"
    cmp -s "$WORK/$a.sources.sha256" "$G/sources.sha256" \
        || fail "Mode A sources of $a changed since the goldens were made: regenerate them (scripts/w08-goldens.sh) in a reviewed lock change"
    # 3. build
    [ -f "$APP/project.yml" ] || fail "the Mode A app $a has no project.yml"
    if [ -z "$(find "$APP" -maxdepth 1 -name '*.xcodeproj' -print -quit)" ]; then
        (cd "$APP" && xcodegen generate) > "$WORK/$a.xcodegen.log" 2>&1 \
            || { tail -n 10 "$WORK/$a.xcodegen.log"; fail "xcodegen generate failed for $a"; }
    fi
    pname="$(project_field name "$APP/project.yml")" || fail "cannot read the name of $a/project.yml"
    scheme="$(project_field target "$APP/project.yml")" || fail "cannot read the first target of $a/project.yml"
    xcodebuild -project "$APP/$pname.xcodeproj" -scheme "$scheme" -configuration Debug \
        -derivedDataPath "$WORK/dd-$a" build CODE_SIGNING_ALLOWED=NO > "$WORK/$a.xcodebuild.log" 2>&1 < /dev/null \
        || { tail -n 25 "$WORK/$a.xcodebuild.log"; fail "xcodebuild of the Mode A app $a failed"; }
    # 5. scan in three formats with the pinned inputs
    for pair in "table:scan.table.txt" "yaml:scan.yaml" "diff:scan.diff"; do
        fmt="${pair%%:*}"; want="${pair#*:}"
        (cd "$ROOT" && "$GIKH" scan "$APP" --built "$WORK/dd-$a" --config "$G/config.yaml" --manifest "$G/manifest.yaml" \
            --macros "$G/macros-and-selectors.yaml" --selection "$GSEL" --lexicon "$G/lexicon" \
            --cache "$WORK/cache" --format "$fmt") > "$WORK/$a.$fmt.out" 2> "$WORK/$a.$fmt.err" < /dev/null
        status=$?
        [ "$status" -eq 0 ] || { head -n 8 "$WORK/$a.$fmt.err"; fail "gikh scan of $a --format $fmt exited $status, expected 0"; }
        if ! cmp -s "$WORK/$a.$fmt.out" "$G/$want"; then
            diff "$G/$want" "$WORK/$a.$fmt.out" | head -n 20
            fail "gikh scan of $a --format $fmt differs from apps/$a/$want (byte comparison)"
        fi
        formats_done=$((formats_done + 1))
    done
    # 6. anchors (cli and swiftui)
    if [ -s "$G/anchors.txt" ]; then
        python3 -I - "$G/anchors.txt" "$WORK/$a.table.out" "$a" <<'PYTHON' || exit 1
import re, sys
anchors, table, app = sys.argv[1:4]
rows = set()
for line in open(table, encoding="utf-8").read().split("\n"):
    cols = re.split(r" {2,}", line, maxsplit=5)
    if len(cols) >= 5 and cols[0] in ("covered", "untranslated"):
        rows.add((cols[1], cols[2]))
anchor_lines = [l for l in open(anchors, encoding="utf-8").read().split("\n") if l.strip()]
if not anchor_lines:
    print("apps/%s/anchors.txt has no anchor" % app); sys.exit(1)
for l in anchor_lines:
    ns, sig = l.split(" ", 1)
    if (ns, sig) not in rows:
        print("anchor '%s' of apps/%s/anchors.txt is not a row of the scan table" % (l, app)); sys.exit(1)
PYTHON
    fi
    # 7. the yaml is a selection: diff against itself prints only its two header lines
    cp "$WORK/$a.yaml.out" "$WORK/sel-$a.yaml"
    (cd "$ROOT" && "$GIKH" scan "$APP" --built "$WORK/dd-$a" --config "$G/config.yaml" --manifest "$G/manifest.yaml" \
        --macros "$G/macros-and-selectors.yaml" --selection "$WORK/sel-$a.yaml" --lexicon "$G/lexicon" \
        --cache "$WORK/cache" --format diff) > "$WORK/$a.self.out" 2> "$WORK/$a.self.err" < /dev/null
    status=$?
    [ "$status" -eq 0 ] || { head -n 8 "$WORK/$a.self.err"; fail "gikh scan of $a --format diff --selection <its own yaml> exited $status, expected 0"; }
    printf '%s\n%s\n' "--- $WORK/sel-$a.yaml" "+++ gikh scan: $a" > "$WORK/$a.self.want"
    if ! cmp -s "$WORK/$a.self.out" "$WORK/$a.self.want"; then
        diff "$WORK/$a.self.want" "$WORK/$a.self.out" | head -n 10
        fail "the yaml output of gikh scan for $a is not a selection that lists exactly its selectable symbols (diff against it is not only the two header lines)"
    fi
    apps_done=$((apps_done + 1))
    echo "$a: scan table, yaml and diff equal the goldens; anchors and yaml-as-selection hold"
    rm -rf "$WORK/dd-$a" "$APP"
done
[ "$apps_done" -eq 5 ] || fail "only $apps_done of the five example apps were scanned"
[ "$formats_done" -eq 15 ] || fail "only $formats_done of the 15 app/format outputs were compared"

# --- to-hybrid smoke (TL §6) ------------------------------------------------------------------------------------------------------------------
smoke=""
for a in $APPS; do
    c="$(find_committed "$a")" || continue
    smoke="$(find "$c" -name '*.gikh' | LC_ALL=C sort | head -n 1)"
    [ -n "$smoke" ] && break
done
# Until W09 commits the apps in Mode B there is none: then the committed Mode B fixture of W08.3 is used.
smoke_from="example app"
if [ -z "$smoke" ]; then
    smoke="$FIX/audit-build/Sources/קליענט/main.gikh"
    smoke_from="fixture (no example app is committed in Mode B yet)"
fi
[ -s "$smoke" ] || fail "no committed .gikh file for the gikh to-hybrid smoke check ($smoke)"
"$GIKH" to-hybrid "$smoke" > "$WORK/hybrid.out" 2> "$WORK/hybrid.err" < /dev/null
status=$?
[ "$status" -eq 0 ] || { head -n 5 "$WORK/hybrid.err"; fail "gikh to-hybrid of ${smoke#"$ROOT"/} exited $status, expected 0"; }
[ -s "$WORK/hybrid.out" ] || fail "gikh to-hybrid of ${smoke#"$ROOT"/} printed nothing"
# TL §6: a reader's copy, line L = .gikh line L, without the #sourceLocation header; B→C changed the text.
[ "$(wc -l < "$WORK/hybrid.out")" -eq "$(wc -l < "$smoke")" ] \
    || fail "gikh to-hybrid of ${smoke#"$ROOT"/} printed $(wc -l < "$WORK/hybrid.out" | tr -d ' ') lines for $(wc -l < "$smoke" | tr -d ' ') .gikh lines (TL §6: line L = .gikh line L)"
! head -n 1 "$WORK/hybrid.out" | grep -q '^#sourceLocation' || fail "gikh to-hybrid printed the #sourceLocation header line (TL §6: without it)"
! cmp -s "$WORK/hybrid.out" "$smoke" || fail "gikh to-hybrid printed the .gikh file unchanged"
echo "to-hybrid smoke: ${smoke#"$ROOT"/} ($smoke_from): exit 0, one line per .gikh line, no #sourceLocation header"

echo "gikh scan matched the pinned table, yaml and diff goldens of all 5 example apps (15 outputs); anchors, yaml-as-selection and to-hybrid smoke hold"
