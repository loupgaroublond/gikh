#!/usr/bin/env bash
# name: no key-path literal of an example app's Mode C names a library wrapper's property where the text alone tells the original (task 0156), and every app's .gikh comes back byte for byte from that Mode C
# For each converted app Examples/<app>/Sources: `gikh target-facts`, `gikh to-hybrid --fallback-report`, `gikh to-yiddish` of the Mode C.
# A property component `\.W` or `\T.W` fails the check when W is the Yiddish name of a dictionary-2 `var` (bibliotek/manifest.yaml),
# every such `var` has the same English name, W is no tuple label of dictionary 5 and no file of the target declares W.
# Also fails when the three apps of the diagnosis (swiftdata, cli, viewer) report fewer than 8 `key-path` fallbacks together.
# No screen, no compiler: text only. GIKH_BIN names the tool (default: .build/debug/gikh under GIKH_ROOT, built if missing).
export NO_COLOR=1
set -u
root="${GIKH_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
gikh="${GIKH_BIN:-$root/.build/debug/gikh}"
if [ ! -x "$gikh" ]; then (cd "$root" && swift build --product gikh >/dev/null) || { echo "W09.13: cannot build gikh"; exit 1; }; fi
work="$(mktemp -d "${TMPDIR:-/tmp}/w09-13.XXXXXX")" || exit 1
status=0
total=0
for app in swiftdata cli viewer swiftui charts; do
    sources="$root/Examples/$app/Sources"
    [ -d "$sources" ] || { echo "W09.13: $app: no Sources"; status=1; continue; }
    "$gikh" target-facts "$sources" -o "$work/$app.facts" >/dev/null || { echo "W09.13: $app: target-facts failed"; status=1; continue; }
    "$gikh" to-hybrid "$sources" -o "$work/$app" --fallback-report "$work/$app.tsv" >/dev/null || { echo "W09.13: $app: to-hybrid failed"; status=1; continue; }
    python3 -I - "$root/bibliotek/manifest.yaml" "$root/bibliotek/macros-and-selectors.yaml" "$work/$app.facts" "$work/$app" "$app" <<'PY' || status=1
import re, sys, pathlib
manifest, macros, facts, directory, app = sys.argv[1:6]
english = {}
for line in open(manifest, encoding="utf-8"):
    m = re.search(r'english: "([^"]*)", yiddish: "([^"]*)", kind: var\b', line)
    if m: english.setdefault(m[2], set()).add(m[1])
labels, section = set(), ""
for line in open(macros, encoding="utf-8"):
    if re.match(r"^[a-z-]+:", line): section = line.split(":")[0]
    m = re.search(r"yiddish: ([^,}]+)", line)
    if m and section == "tuple-labels": labels.add(m[1].strip().strip('"'))
declared = {l.rstrip("\n").split("\t")[1] for l in open(facts, encoding="utf-8") if l.startswith("declared\t")}
bad = 0
for path in sorted(pathlib.Path(directory).glob("**/*.swift")):
    for number, line in enumerate(path.read_text(encoding="utf-8").split("\n"), 1):
        for m in re.finditer(r'\\(?!\()[^\s.,()\[\]"]*((?:[.?!]+[^\s.,()\[\]?!"]+|\[[^\]]*\])+)', line):
            for word in re.findall(r"[.?!]+([^\s.,()\[\]?!]+)", m[1]):
                if word in english and len(english[word]) == 1 and word not in declared and word not in labels:
                    print(f"W09.13: {app}: {path.name}:{number}: key-path component {word} names the wrapper of {next(iter(english[word]))}")
                    bad = 1
sys.exit(bad)
PY
    count=$(grep -c $'\tkey-path\t' "$work/$app.tsv")
    case "$app" in swiftdata|cli|viewer) total=$((total + count));; esac
    files=$(cd "$work/$app" && ls ./*.swift | grep -v _Gikh)
    (cd "$work/$app" && "$gikh" to-yiddish $files -o "$work/back-$app" >/dev/null) || { echo "W09.13: $app: C→B failed"; status=1; continue; }
    for original in "$sources"/*.gikh; do
        cmp -s "$original" "$work/back-$app/$(basename "$original")" || { echo "W09.13: $app: $(basename "$original") does not come back byte for byte"; status=1; }
    done
done
[ "$total" -ge 8 ] || { echo "W09.13: swiftdata, cli and viewer report $total key-path fallbacks, expected at least 8"; status=1; }
rm -r "${work:?}"
[ "$status" -eq 0 ] && echo "W09.13: ok ($total key-path fallbacks in the three apps)"
exit "$status"
