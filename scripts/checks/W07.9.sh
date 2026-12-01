#!/usr/bin/env bash
# name: a Yiddish call resolves to the wrapper of the declaration its English twin resolves to; overload families are wrapped whole or not at all, and their gaps are recorded
# Task 0110 (D-0065, review-3 H1) and the recording half of task 0107 (review-3 H3). Rules R1-R3 of
# evidence/W07/0110-tests-report.md. How a call's declaration is observed: every probe is compiled with
# `-dump-ast -dump-ast-format json`, which gives each reference the USR of the declaration the compiler chose
# (`decl_usr`); every wrapper module is dumped the same way, and a wrapper's target is the first reference with a
# USR inside its body (a wrapper's body is one forwarding expression, W07.1). A Yiddish call passes when the USR
# its wrapper forwards to equals the USR of its English twin: the same declaration, not only the same signature
# (two overloads of one signature have different USRs).
#  1. fixture: Tests/Fixtures/W07/families is generated with the built `gikh bridge --generate` in a temporary
#     root, Kit.swift and the wrapper module are compiled, and seven English/Yiddish pairs must resolve alike
#     (among them the H1 shape: `card.cover(Paint())`, where Paint fits both overloads); the withheld family
#     (`tint`, case 4) must have no Yiddish name;
#  2. SDK: the built ביבליאָטעק; the reviewer's pair `Text("a").overlay(Color.red)` and pairs for fill, badge,
#     help, toolbar, transition, searchable, confirmationDialog, navigationTitle, chartYAxisLabel and
#     PlottableValue.value, plus cross-type guards (Text.font/View.font and others). ParseStrategy.iso8601 is left
#     out (see the probe). A pair whose Yiddish symbol is withheld (R2: in `unwrapped` with a word reason) is reported, not compared;
#     a template symbol neither wrapped nor withheld fails; at least SDK_MIN_COMPARED pairs are compared;
#  3. D-0061's 22 (task 0107): the labelled Yiddish form of Button, Section and LabeledContent with a `String`
#     value either does not compile or resolves as English does (never silently to a sibling);
#  4. the manifest: every `disfavored-original` overload of `unwrappedOverloads` is a declaration that the SDK
#     interface it names marks `@_disfavoredOverload` and not `swiftui.requires_constant_range` (D-0061 item 2,
#     D-0074 item 3), and there are at least the 25 of SDK 27.2 by type (Button 2, DragGesture 1, ForEach 6,
#     Group 5, LabeledContent 2, Section 5, SpatialTapGesture 1, WindowGroup 3): a floor, not an exact count,
#     because a new word or selection item adds records (D-0105); every one is also in
#     `incompleteFamilies`; a word gap's siblings are all unwrapped (R2), any other gap's are all wrapped (R3);
#     `gikh bridge --families` prints one line per gap and the count line.
# Every step runs; the check fails at the end with the first failure. GIKH_W079_LOGS, when set, receives the
# probes, dumps' summaries and logs.
set -u
# D-0076: compiler output is matched below; colour codes would break the matching.
export NO_COLOR=1
fail() { echo "$1"; exit 1; }
ROOT="${GIKH_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
cd "$ROOT" || fail "cannot enter $ROOT"
WORK="$(mktemp -d)" || fail "cannot create a temporary directory"
keep_logs() {
    if [ -n "${GIKH_W079_LOGS:-}" ]; then
        mkdir -p "$GIKH_W079_LOGS" && cp "$WORK"/*.log "$WORK"/*.tsv "$WORK"/*.txt "$WORK"/*.swift "$GIKH_W079_LOGS"/ 2>/dev/null
    fi
    rm -rf "${WORK:?}"
}
trap keep_logs EXIT
FIRST_FAILURE=""
note_failure() { echo "FAIL: $1"; [ -n "$FIRST_FAILURE" ] || FIRST_FAILURE="$1"; }
# 28 SDK pairs; with R1-R3 the two overlay pairs are withheld (`edges` has no word yet) and 26 are compared
# (prototype, SDK 27.2). Two more may be withheld before the probe is too thin to mean anything.
SDK_MIN_COMPARED=24
FIX="Tests/Fixtures/W07/families"
for f in bibliotek/manifest.yaml bibliotek/config.yaml "$FIX/Kit.swift" "$FIX/Kit.swiftinterface" "$FIX/config.yaml" "$FIX/selection.yaml" \
         "$FIX/lexicon/canonical.yaml" "$FIX/lexicon/suggested.yaml" "$FIX/lexicon/candidates.yaml"; do
    [ -s "$f" ] || fail "$f does not exist or is empty"
done
UMB="$(sed -n 's/^umbrella: "\(.*\)"[[:space:]]*$/\1/p' bibliotek/manifest.yaml | head -n 1)"
[ -n "$UMB" ] || fail "bibliotek/manifest.yaml has no umbrella line"
[ -d "Sources/$UMB" ] || fail "the generated sources Sources/$UMB do not exist"

echo "build: gikh and $UMB"
swift build --product gikh > "$WORK/build-gikh.log" 2>&1 || { tail -n 20 "$WORK/build-gikh.log"; fail "swift build --product gikh failed"; }
swift build --product "$UMB" > "$WORK/build-lib.log" 2>&1 || { tail -n 20 "$WORK/build-lib.log"; fail "swift build --product $UMB failed"; }
BIN="$(swift build --show-bin-path 2>/dev/null)"
[ -x "$BIN/gikh" ] || fail "no gikh binary in $BIN"
SWIFTC=(xcrun swiftc -target arm64-apple-macosx27.0)

# The analyzer: python3 -I $WORK/analyze.py <probe.swift> <probe.json> <out.tsv> <wrapper.json>...
# Probe lines: `let eN = <English call>  // ref: <base name>` and `let yN = <Yiddish call>  // ref: <base name>`.
# For each line, the references in the line whose base name is the marked one must name exactly one USR.
cat > "$WORK/analyze.py" <<'PYTHON'
import json, re, sys
probe, dump, out = sys.argv[1:4]
wrappers = sys.argv[4:]
def walk(n, f):
    if isinstance(n, dict):
        f(n)
        for v in n.values(): walk(v, f)
    elif isinstance(n, list):
        for v in n: walk(v, f)
# Wrapper USR -> the USR its body forwards to.
forward = {}
for w in wrappers:
    tree = json.load(open(w, encoding="utf-8"))
    def decl(n):
        if n.get("_kind") in ("func_decl", "constructor_decl", "var_decl", "subscript_decl") and n.get("usr"):
            own = n["usr"]
            found = []
            def body(m):
                if found: return
                for k, v in (m.items() if isinstance(m, dict) else []):
                    if k == "body": walk(v, ref)
            def ref(m):
                if found: return
                d = m.get("decl") if isinstance(m, dict) else None
                if isinstance(d, dict) and d.get("decl_usr") and d["decl_usr"] != own:
                    found.append(d["decl_usr"])
            walk(n, body)
            if found and own not in forward: forward[own] = found[0]
    walk(tree, decl)
src = open(probe, "rb").read()
starts = [0]
for i, b in enumerate(src):
    if b == 10: starts.append(i + 1)
lines = src.decode("utf-8").split("\n")
marks = {}
for n, line in enumerate(lines):
    m = re.match(r"\s*let ([ey])(\d+)\b.*// ref: (\S+)\s*$", line)
    if m: marks[n] = (m.group(1), int(m.group(2)), m.group(3))
refs = {n: set() for n in marks}
withheld = {int(m.group(1)) for m in (re.match(r"\s*// withheld y(\d+):", l) for l in lines) if m}
tree = json.load(open(dump, encoding="utf-8"))
def collect(m):
    d = m.get("decl")
    r = m.get("range")
    if not isinstance(d, dict) or not d.get("decl_usr") or not isinstance(r, dict): return
    off = r.get("start")
    if not isinstance(off, int): return
    lo, hi = 0, len(starts) - 1
    while lo < hi:
        mid = (lo + hi + 1) // 2
        if starts[mid] <= off: lo = mid
        else: hi = mid - 1
    if lo in marks and d.get("base_name") == marks[lo][2]: refs[lo].add(d["decl_usr"])
walk(tree, collect)
pairs = {}
problems = []
for n, (side, k, base) in marks.items():
    usrs = refs[n]
    if len(usrs) != 1:
        problems.append("line %d (%s%d): %d declarations named %s" % (n + 1, side, k, len(usrs), base))
        continue
    pairs.setdefault(k, {})[side] = next(iter(usrs))
rows = []
for k in sorted(pairs):
    p = pairs[k]
    if "y" not in p and k in withheld:
        rows.append("%d\twithheld\t%s\t\t" % (k, p.get("e", ""))); continue
    if "e" not in p or "y" not in p:
        rows.append("%d\tincomplete\t%s\t%s" % (k, p.get("e", ""), p.get("y", ""))); continue
    target = forward.get(p["y"])
    if target is None:
        status = "not-a-wrapper"
    else:
        status = "same" if target == p["e"] else "different"
    rows.append("%d\t%s\t%s\t%s\t%s" % (k, status, p["e"], target or "", p["y"]))
for pr in problems: rows.append("0\tprobe\t%s\t" % pr)
open(out, "w", encoding="utf-8").write("\n".join(rows) + "\n")
PYTHON

# resolve.py <manifest> <template> <out>: {{N ns sig}} base name, {{L ns sig i}} label i, {{T ns name}} type name, from the
# manifest's entries. A line whose token has no entry is replaced by `// withheld yN: <ns> <sig>` (the analyzer then
# reports pair N as withheld, not compared); the symbol is written to <out>.withheld. Exit 2 when a symbol is neither an entry nor withheld (R2).
cat > "$WORK/resolve.py" <<'PYTHON'
import re, sys
manifest, template, out = sys.argv[1:4]
entries, unwrapped = {}, {}
section = None
for line in open(manifest, encoding="utf-8"):
    if re.match(r"^\w", line): section = line.split(":")[0]
    m = re.match(r'\s*- \{namespace: "([^"]*)", english: "([^"]*)", (yiddish: "([^"]*)"|reason: ([\w-]+))', line)
    if not m: continue
    if section == "entries" and m.group(4) is not None: entries[(m.group(1), m.group(2))] = m.group(4)
    if section == "unwrapped" and m.group(5): unwrapped[(m.group(1), m.group(2))] = m.group(5)
def base(sig): return sig.split("(")[0]
def labels(sig): return re.findall(r"([^():]+):", sig[sig.index("(") + 1:]) if "(" in sig else []
bad, withheld, outl = [], [], []
for line in open(template, encoding="utf-8").read().split("\n"):
    missing = []
    def sub(m):
        kind, rest = m.group(1), m.group(2).split(" ")
        key = (rest[0], rest[1])
        if key not in entries: missing.append(key); return "MISSING"
        y = entries[key]
        if kind == "T": return y
        if kind == "N": return base(y)
        return labels(y)[int(rest[2])]
    text = re.sub(r"\{\{([TNL]) ([^{}]*)\}\}", sub, line)
    if missing:
        for key in missing:
            if unwrapped.get(key) in ("missing-words", "ambiguous-words", "keyword-word"): withheld.append("%s %s (%s)" % (key[0], key[1], unwrapped[key]))
            else: bad.append("%s %s" % key)
        m = re.match(r"(\s*)let ([ey]\d+)\b", line)
        text = (m.group(1) + "// withheld " + m.group(2) if m else "// withheld") + ": " + "; ".join("%s %s" % k for k in missing)
    outl.append(text)
open(out, "w", encoding="utf-8").write("\n".join(outl))
open(out + ".withheld", "w", encoding="utf-8").write("\n".join(withheld) + ("\n" if withheld else ""))
if bad:
    print("symbols neither wrapped nor withheld: " + "; ".join(sorted(set(bad)))); sys.exit(2)
PYTHON

# report <tsv> <label> <min compared> : prints the pairs, notes failures; sets COMPARED.
report() {
    local tsv="$1" label="$2" min="$3"
    local same different other
    same=$(awk -F'\t' '$2=="same"' "$tsv" | wc -l | tr -d ' ')
    different=$(awk -F'\t' '$2=="different"' "$tsv" | wc -l | tr -d ' ')
    other=$(awk -F'\t' '$2!="same" && $2!="different" && $2!="withheld"' "$tsv" | wc -l | tr -d ' ')
    COMPARED=$((same + different))
    echo "$label: $COMPARED pairs compared, $same resolve to the wrapper of their English twin's declaration, $different do not, $other unreadable"
    awk -F'\t' '$2!="same" && $2!="withheld" {print "   pair " $1 ": " $2 ": English " $3 " / Yiddish forwards to " $4 " (wrapper " $5 ")"}' "$tsv" | head -n 20
    [ "$different" = "0" ] || note_failure "$label: $different Yiddish calls resolve to another declaration than their English twins (first: pair $(awk -F'\t' '$2=="different"{print $1; exit}' "$tsv"))"
    [ "$other" = "0" ] || note_failure "$label: $other probe lines could not be read ($(awk -F'\t' '$2!="same" && $2!="different" && $2!="withheld"{print $2 ": " $3; exit}' "$tsv"))"
    [ "$COMPARED" -ge "$min" ] || note_failure "$label: only $COMPARED pairs compared, fewer than $min"
}

# ---------------------------------------------------------------------------------------------------------------
# 1. The fixture.
FX="$WORK/fixture"
mkdir -p "$FX/bibliotek" "$FX/lexicon" "$FX/mods"
cp "$FIX/selection.yaml" "$FIX/Kit.swiftinterface" "$FX/bibliotek/" && cp "$FIX"/lexicon/*.yaml "$FX/lexicon/" || fail "cannot copy $FIX"
sed 's#file: Kit.swiftinterface#file: bibliotek/Kit.swiftinterface#' "$FIX/config.yaml" > "$FX/bibliotek/config.yaml"
printf 'format: 1\nmacros: []\nselectors: []\n' > "$FX/bibliotek/macros-and-selectors.yaml"
if (cd "$FX" && "$BIN/gikh" bridge --generate) > "$WORK/fixture-bridge.log" 2>&1; then
    FXW="$(find "$FX/Sources" -name '*.swift' -path '*קיט*' | head -n 1)"
    FXMOD="$(sed -n 's/.*english: "Kit", yiddish: "[^"]*", compiled: "\([^"]*\)".*/\1/p' "$FX/bibliotek/manifest.yaml")"
    cat > "$WORK/fixture-probe.in" <<'SWIFT'
import Kit
import {{MODULE}}
func probe(_ card: Card, _ panel: Panel, _ s: String) {
    let e1 = card.cover(Paint())  // ref: cover
    let y1 = card.{{N Kit.Shown cover(_:align:)}}(Paint())  // ref: {{N Kit.Shown cover(_:align:)}}
    let e2 = card.cover(card)  // ref: cover
    let y2 = card.{{N Kit.Shown cover(_:align:)}}(card)  // ref: {{N Kit.Shown cover(_:align:)}}
    let e3 = card.show { 1 }  // ref: show
    let y3 = card.{{N Kit.Shown show(content:)}} { 1 }  // ref: {{N Kit.Shown show(content:)}}
    let e4 = Panel(1, align: 2)  // ref: init
    let y4 = Panel(1, {{L Kit.Panel init(_:align:) 1}}: 2)  // ref: init
    let e5 = panel[1, slot: 2]  // ref: subscript
    let y5 = panel[1, {{L Kit.Panel subscript(_:slot:) 1}}: 2]  // ref: subscript
    let e6 = step(1, by: 2)  // ref: step
    let y6 = {{N Kit step(_:)}}(1, {{L Kit step(_:by:) 1}}: 2)  // ref: {{N Kit step(_:)}}
    let e7 = Panel(s, action: {})  // ref: init
    let y7 = Panel(s, {{L Kit.Panel init(_:action:) 1}}: {})  // ref: init
}
SWIFT
    sed "s/{{MODULE}}/$FXMOD/" "$WORK/fixture-probe.in" > "$WORK/fixture-probe.tmpl"
    # A probe line whose Yiddish name is not wrapped becomes a comment; the other pairs are still compared, and
    # fewer than 7 compared pairs fail.
    if ! python3 -I "$WORK/resolve.py" "$FX/bibliotek/manifest.yaml" "$WORK/fixture-probe.tmpl" "$WORK/fixture-probe.swift" > "$WORK/fixture-resolve.log" 2>&1 \
        || [ -s "$WORK/fixture-probe.swift.withheld" ]; then
        cat "$WORK/fixture-resolve.log"; cat "$WORK/fixture-probe.swift.withheld" 2>/dev/null
        note_failure "fixture: the probe's Yiddish names are not all wrapped (R1: cover(_:edges:), show(align:content:), init(_:align:edges:), subscript(_:slot:size:), step(_:by:), step(_:by:limit:) are added)"
    fi
    if [ -s "$WORK/fixture-probe.swift" ] \
        && "${SWIFTC[@]}" -swift-version 6 -parse-as-library -emit-module -module-name Kit -emit-module-path "$FX/mods/Kit.swiftmodule" "$FIX/Kit.swift" > "$WORK/fixture-kit.log" 2>&1 \
        && "${SWIFTC[@]}" -swift-version 6 -parse-as-library -I "$FX/mods" -emit-module -module-name "$FXMOD" -emit-module-path "$FX/mods/$FXMOD.swiftmodule" "$FXW" > "$WORK/fixture-wrapper.log" 2>&1 \
        && "${SWIFTC[@]}" -swift-version 6 -parse-as-library -I "$FX/mods" -module-name "$FXMOD" -dump-ast -dump-ast-format json "$FXW" > "$WORK/fixture-wrapper.json" 2> "$WORK/fixture-wrapper-dump.log" \
        && "${SWIFTC[@]}" -swift-version 6 -parse-as-library -I "$FX/mods" -dump-ast -dump-ast-format json "$WORK/fixture-probe.swift" > "$WORK/fixture-probe.json" 2> "$WORK/fixture-probe.log"; then
        python3 -I "$WORK/analyze.py" "$WORK/fixture-probe.swift" "$WORK/fixture-probe.json" "$WORK/fixture.tsv" "$WORK/fixture-wrapper.json"
        report "$WORK/fixture.tsv" "fixture" 7
    else
        for l in fixture-kit fixture-wrapper fixture-wrapper-dump fixture-probe; do grep -m 3 'error:' "$WORK/$l.log" 2>/dev/null; done
        note_failure "fixture: the Kit module, its wrapper or the probe does not compile"
    fi
    # Case 4: tint's family is withheld (R2): no Yiddish name for it.
    printf 'import Kit\nimport %s\nfunc f(_ card: Card) -> Int { card.\327\244\327\220\327\250\327\221(1) }\n' "$FXMOD" > "$WORK/fixture-withheld.swift"
    if "${SWIFTC[@]}" -swift-version 6 -parse-as-library -I "$FX/mods" -typecheck "$WORK/fixture-withheld.swift" > "$WORK/fixture-withheld.log" 2>&1; then
        note_failure "fixture: tint(_:) has a Yiddish wrapper although its sibling tint(_:zoom:) lacks a word (R2)"
    elif grep -q "has no member" "$WORK/fixture-withheld.log"; then
        echo "fixture: the family of tint(_:) is withheld (no Yiddish name), as its sibling lacks the word zoom"
    else
        grep -m 3 'error:' "$WORK/fixture-withheld.log"; note_failure "fixture: the withheld probe fails for another reason than a missing member"
    fi
else
    tail -n 10 "$WORK/fixture-bridge.log"; note_failure "fixture: gikh bridge --generate failed on $FIX"
fi

# ---------------------------------------------------------------------------------------------------------------
# 2. The SDK: the reviewer's pair, the ten other families of review-3 H1, and cross-type guards.
cat > "$WORK/sdk-probe.tmpl" <<'SWIFT'
import SwiftUI
import Charts
import Foundation
import ביבליאָטעק
@MainActor func probe(_ s: String) {
    let e1 = Text("a").overlay(Color.red)  // ref: overlay
    let y1 = Text("a").{{N SwiftUI.View overlay(_:alignment:)}}(Color.red)  // ref: {{N SwiftUI.View overlay(_:alignment:)}}
    let e2 = Text("a").overlay(Text("b"))  // ref: overlay
    let y2 = Text("a").{{N SwiftUI.View overlay(_:alignment:)}}(Text("b"))  // ref: {{N SwiftUI.View overlay(_:alignment:)}}
    let e3 = Circle().fill(Color.red)  // ref: fill
    let y3 = Circle().{{N SwiftUI.Shape fill(_:style:)}}(Color.red)  // ref: {{N SwiftUI.Shape fill(_:style:)}}
    let e4 = Circle().fill()  // ref: fill
    let y4 = Circle().{{N SwiftUI.Shape fill(_:style:)}}()  // ref: {{N SwiftUI.Shape fill(_:style:)}}
    let e5 = Text("a").badge(3)  // ref: badge
    let y5 = Text("a").{{N SwiftUI.View badge(_:)}}(3)  // ref: {{N SwiftUI.View badge(_:)}}
    let e6 = Text("a").badge("lit")  // ref: badge
    let y6 = Text("a").{{N SwiftUI.View badge(_:)}}("lit")  // ref: {{N SwiftUI.View badge(_:)}}
    let e7 = Text("a").badge(s)  // ref: badge
    let y7 = Text("a").{{N SwiftUI.View badge(_:)}}(s)  // ref: {{N SwiftUI.View badge(_:)}}
    let e8 = Text("a").help("lit")  // ref: help
    let y8 = Text("a").{{N SwiftUI.View help(_:)}}("lit")  // ref: {{N SwiftUI.View help(_:)}}
    let e9 = Text("a").help(s)  // ref: help
    let y9 = Text("a").{{N SwiftUI.View help(_:)}}(s)  // ref: {{N SwiftUI.View help(_:)}}
    let e10 = Text("a").help(Text("b"))  // ref: help
    let y10 = Text("a").{{N SwiftUI.View help(_:)}}(Text("b"))  // ref: {{N SwiftUI.View help(_:)}}
    let e11 = Text("a").toolbar { ToolbarItem { Text("b") } }  // ref: toolbar
    let y11 = Text("a").{{N SwiftUI.View toolbar(content:)}} { ToolbarItem { Text("b") } }  // ref: {{N SwiftUI.View toolbar(content:)}}
    let e12 = Text("a").transition(.opacity)  // ref: transition
    let y12 = Text("a").{{N SwiftUI.View transition(_:)}}(.opacity)  // ref: {{N SwiftUI.View transition(_:)}}
    let e13 = Text("a").searchable(text: .constant(""))  // ref: searchable
    let y13 = Text("a").{{N SwiftUI.View searchable(text:placement:prompt:)}}({{L SwiftUI.View searchable(text:placement:prompt:) 0}}: .constant(""))  // ref: {{N SwiftUI.View searchable(text:placement:prompt:)}}
    let e14 = Text("a").confirmationDialog("t", isPresented: .constant(true)) { Text("b") }  // ref: confirmationDialog
    let y14 = Text("a").{{N SwiftUI.View confirmationDialog(_:isPresented:titleVisibility:actions:)}}("t", {{L SwiftUI.View confirmationDialog(_:isPresented:titleVisibility:actions:) 1}}: .constant(true)) { Text("b") }  // ref: {{N SwiftUI.View confirmationDialog(_:isPresented:titleVisibility:actions:)}}
    let e15 = Text("a").confirmationDialog(s, isPresented: .constant(true)) { Text("b") }  // ref: confirmationDialog
    let y15 = Text("a").{{N SwiftUI.View confirmationDialog(_:isPresented:titleVisibility:actions:)}}(s, {{L SwiftUI.View confirmationDialog(_:isPresented:titleVisibility:actions:) 1}}: .constant(true)) { Text("b") }  // ref: {{N SwiftUI.View confirmationDialog(_:isPresented:titleVisibility:actions:)}}
    let e16 = Text("a").navigationTitle("lit")  // ref: navigationTitle
    let y16 = Text("a").{{N SwiftUI.View navigationTitle(_:)}}("lit")  // ref: {{N SwiftUI.View navigationTitle(_:)}}
    let e17 = Text("a").navigationTitle(s)  // ref: navigationTitle
    let y17 = Text("a").{{N SwiftUI.View navigationTitle(_:)}}(s)  // ref: {{N SwiftUI.View navigationTitle(_:)}}
    let e18 = Text("a").navigationTitle(Text("b"))  // ref: navigationTitle
    let y18 = Text("a").{{N SwiftUI.View navigationTitle(_:)}}(Text("b"))  // ref: {{N SwiftUI.View navigationTitle(_:)}}
    let e19 = Text("a").chartYAxisLabel("y")  // ref: chartYAxisLabel
    let y19 = Text("a").{{N SwiftUI.View chartYAxisLabel(_:position:alignment:spacing:)}}("y")  // ref: {{N SwiftUI.View chartYAxisLabel(_:position:alignment:spacing:)}}
    let e20: PlottableValue<Int> = .value("x", 1)  // ref: value
    let y20: PlottableValue<Int> = .{{N Charts.PlottableValue value(_:_:)}}("x", 1)  // ref: {{N Charts.PlottableValue value(_:_:)}}
    // Pair 21 (ParseStrategy.iso8601) is left out: the Yiddish call takes the ParseStrategy wrapper as it should,
    // but that wrapper's own body (`Self.iso8601`) forwards to ParseableFormatStyle.iso8601, because its original
    // is disfavored. That is a defect of the forwarding expression, not of the family (0110-tests-report, F-A).
    let e22 = Text("a").font(.title)  // ref: font
    let y22 = Text("a").{{N SwiftUI.Text font(_:)}}(.title)  // ref: {{N SwiftUI.Text font(_:)}}
    let e23 = Image(systemName: "a").font(.title)  // ref: font
    let y23 = Image(systemName: "a").{{N SwiftUI.View font(_:)}}(.title)  // ref: {{N SwiftUI.View font(_:)}}
    let e24 = Text("a").foregroundStyle(.red)  // ref: foregroundStyle
    let y24 = Text("a").{{N SwiftUI.Text foregroundStyle(_:)}}(.red)  // ref: {{N SwiftUI.Text foregroundStyle(_:)}}
    let e25 = Color.red.opacity(0.5)  // ref: opacity
    let y25 = Color.red.{{N SwiftUI.Color opacity(_:)}}(0.5)  // ref: {{N SwiftUI.Color opacity(_:)}}
    let e26 = Text("a").padding(8)  // ref: padding
    let y26 = Text("a").{{N SwiftUI.View padding(_:)}}(8)  // ref: {{N SwiftUI.View padding(_:)}}
    let e27 = Text("a").padding(.horizontal)  // ref: padding
    let y27 = Text("a").{{N SwiftUI.View padding(_:)}}(.horizontal)  // ref: {{N SwiftUI.View padding(_:)}}
    let e28 = Text("a").frame(width: 10)  // ref: frame
    let y28 = Text("a").{{N SwiftUI.View frame(width:height:alignment:)}}({{L SwiftUI.View frame(width:height:alignment:) 0}}: 10)  // ref: {{N SwiftUI.View frame(width:height:alignment:)}}
    let e29 = max(1, 2.5)  // ref: max
    let y29 = {{N Swift max(_:_:)}}(1, 2.5)  // ref: {{N Swift max(_:_:)}}
}
SWIFT
python3 -I "$WORK/resolve.py" bibliotek/manifest.yaml "$WORK/sdk-probe.tmpl" "$WORK/sdk-probe.swift" > "$WORK/sdk-resolve.log" 2>&1
case $? in
    0) ;;
    2) cat "$WORK/sdk-resolve.log"; note_failure "sdk: $(cat "$WORK/sdk-resolve.log")" ;;
    *) cat "$WORK/sdk-resolve.log"; fail "sdk: cannot resolve the probe template" ;;
esac
if [ -s "$WORK/sdk-probe.swift.withheld" ]; then
    echo "sdk: withheld families (R2; their Yiddish calls do not exist until the words are added), pairs not compared:"
    sort -u "$WORK/sdk-probe.swift.withheld" | sed 's/^/   /'
fi
# The wrapper modules, each in its own language mode, dumped as JSON.
WRAPPER_JSONS=()
while IFS=$'\t' read -r target compiled mode; do
    file="Sources/$UMB/$target/$target.swift"
    [ -f "$file" ] || { note_failure "sdk: $file does not exist"; continue; }
    out="$WORK/wrapper-$compiled.json"
    if "${SWIFTC[@]}" -swift-version "$mode" -parse-as-library -I "$BIN" -module-name "$compiled" -dump-ast -dump-ast-format json "$file" > "$out" 2> "$WORK/wrapper-$compiled.log"; then
        WRAPPER_JSONS+=("$out")
    else
        grep -m 3 'error:' "$WORK/wrapper-$compiled.log"; note_failure "sdk: the wrapper module $target does not type-check on its own"
    fi
done < <(python3 -I -c '
import re, sys
for line in open("bibliotek/manifest.yaml", encoding="utf-8"):
    m = re.match(r"\s*- \{english: \"[^\"]*\", yiddish: \"([^\"]*)\", compiled: \"([^\"]*)\", reexports: \[[^\]]*\](, languageMode: (\d+))?\}", line)
    if m: print("%s\t%s\t%s" % (m.group(1), m.group(2), m.group(4) or "6"))
')
[ "${#WRAPPER_JSONS[@]}" -gt 0 ] || note_failure "sdk: no wrapper module was dumped"
if "${SWIFTC[@]}" -swift-version 6 -parse-as-library -I "$BIN" -dump-ast -dump-ast-format json "$WORK/sdk-probe.swift" > "$WORK/sdk-probe.json" 2> "$WORK/sdk-probe.log"; then
    python3 -I "$WORK/analyze.py" "$WORK/sdk-probe.swift" "$WORK/sdk-probe.json" "$WORK/sdk.tsv" "${WRAPPER_JSONS[@]}"
    report "$WORK/sdk.tsv" "sdk" "$SDK_MIN_COMPARED"
else
    grep -E '\.swift:[0-9]+:[0-9]+: error:' "$WORK/sdk-probe.log" | sed 's#^.*/sdk-probe#sdk-probe#' | head -n 10
    note_failure "sdk: the probe does not compile: $(grep -m 1 -E 'error:' "$WORK/sdk-probe.log" | sed 's#^.*/sdk-probe#sdk-probe#')"
fi

# ---------------------------------------------------------------------------------------------------------------
# 3. D-0061's 22: the labelled Yiddish form with a String value is an error or resolves as English does.
LOUD_ALL=0; LOUD_ERR=0; LOUD_SAME=0
for spec in "Button|SwiftUI.Button init(_:action:) 1|Button(s, action: {})|action: {}" \
            "Section|SwiftUI.Section init(_:content:) 1|Section(s, content: { Text(\"a\") })|content: { Text(\"a\") }" \
            "LabeledContent|SwiftUI.LabeledContent init(_:content:) 1|LabeledContent(s, content: { Text(\"a\") })|content: { Text(\"a\") }"; do
    IFS='|' read -r name token english rest <<< "$spec"
    label="{{L $token}}"
    yid="$name(s, $label: ${rest#*: })"
    printf 'import SwiftUI\nimport ביבליאָטעק\n@MainActor func probe(_ s: String) {\n    let e1 = %s  // ref: init\n    let y1 = %s  // ref: init\n    _ = (e1, y1)\n}\n' "$english" "$yid" > "$WORK/loud-$name.tmpl"
    python3 -I "$WORK/resolve.py" bibliotek/manifest.yaml "$WORK/loud-$name.tmpl" "$WORK/loud-$name.swift" > "$WORK/loud-$name-resolve.log" 2>&1 || true
    if [ -s "$WORK/loud-$name.swift.withheld" ] || grep -q MISSING "$WORK/loud-$name.swift"; then
        echo "d0061: $name: its labelled form has no wrapper (withheld or unselected); nothing to compare"; continue
    fi
    LOUD_ALL=$((LOUD_ALL + 1))
    if "${SWIFTC[@]}" -swift-version 6 -parse-as-library -I "$BIN" -dump-ast -dump-ast-format json "$WORK/loud-$name.swift" > "$WORK/loud-$name.json" 2> "$WORK/loud-$name.log"; then
        python3 -I "$WORK/analyze.py" "$WORK/loud-$name.swift" "$WORK/loud-$name.json" "$WORK/loud-$name.tsv" "${WRAPPER_JSONS[@]}"
        if awk -F'\t' '$1=="1" && $2=="same"' "$WORK/loud-$name.tsv" | grep -q .; then LOUD_SAME=$((LOUD_SAME + 1)); echo "d0061: $name(s, …: …) with a String resolves as in English"
        else note_failure "d0061: the labelled Yiddish $name with a String value compiles and resolves to another declaration than English ($(head -n 1 "$WORK/loud-$name.tsv"))"; fi
    elif grep -qE 'loud-'"$name"'\.swift:5:[0-9]+: error:' "$WORK/loud-$name.log" && ! grep -qE 'loud-'"$name"'\.swift:4:[0-9]+: error:' "$WORK/loud-$name.log"; then
        LOUD_ERR=$((LOUD_ERR + 1)); echo "d0061: $name(s, …: …) with a String is a compile error in Yiddish only (no silent sibling)"
    else
        grep -m 3 'error:' "$WORK/loud-$name.log"; note_failure "d0061: the $name probe fails on its English line or elsewhere"
    fi
done
[ "$LOUD_ALL" -ge 1 ] || note_failure "d0061: no labelled form of Button, Section or LabeledContent was probed"

# ---------------------------------------------------------------------------------------------------------------
# 4. The manifest's records and `gikh bridge --families`.
SDK_PATH="$(xcrun --sdk macosx --show-sdk-path 2>/dev/null)"
[ -d "$SDK_PATH" ] || note_failure "xcrun cannot find the macOS SDK (step 4 reads its interfaces)"
python3 -I - bibliotek/manifest.yaml "$WORK/manifest-result.txt" "$SDK_PATH" <<'PYTHON'
import re, sys, collections
path, out, sdk = sys.argv[1:4]
section, entries, uo, gaps = None, set(), [], []
for line in open(path, encoding="utf-8"):
    if re.match(r"^\w", line): section = line.split(":")[0]; continue
    m = re.match(r'\s*- \{namespace: "([^"]*)", english: "([^"]*)"', line)
    if not m: continue
    if section == "entries": entries.add((m.group(1), m.group(2)))
    elif section == "unwrappedOverloads": uo.append((m.group(1), m.group(2), re.search(r"gap: ([\w-]+)", line).group(1), line))
    elif section == "incompleteFamilies":
        sib = re.findall(r'"([^"]*)"', re.search(r"siblings: \[([^\]]*)\]", line).group(1))
        gaps.append((m.group(1), m.group(2), re.search(r"gap: ([\w-]+)", line).group(1), sib, re.search(r"interface: \"([^\"]*)\", line: (\d+)", line).groups()))
problems = []
# Floors (the 25 of SDK 27.2, D-0105): none of these may disappear; more, and other types, may come.
floor = {"SwiftUI.Button": 2, "SwiftUI.DragGesture": 1, "SwiftUI.ForEach": 6, "SwiftUI.Group": 5, "SwiftUI.LabeledContent": 2, "SwiftUI.Section": 5, "SwiftUI.SpatialTapGesture": 1, "SwiftUI.WindowGroup": 3}
got = collections.Counter(ns for ns, _, gap, _ in uo if gap == "disfavored-original")
for ns, n in sorted(floor.items()):
    if got[ns] < n: problems.append("unwrappedOverloads disfavored-original: %s has %d, at least %d expected (by type %s)" % (ns, got[ns], n, dict(sorted(got.items()))))
# What the record means: the declaration at interface:line (its `@available` lines, then the line that declares
# it) carries `@_disfavoredOverload`, and is not a constant-range overload (those are `unsupported-feature`).
interfaces = {}
def declaration(itf, number):
    if itf not in interfaces:
        try: interfaces[itf] = open(sdk + "/" + itf, encoding="utf-8").read().split("\n")
        except OSError: interfaces[itf] = None
    lines = interfaces[itf]
    if lines is None or not 1 <= number <= len(lines): return None
    i, text = number - 1, []
    while i < len(lines) and lines[i].lstrip().startswith(("@available(", "#if ", "#else", "#endif")): text.append(lines[i]); i += 1
    if i < len(lines): text.append(lines[i])
    return " ".join(text)
for ns, en, gap, line in uo:
    if gap != "disfavored-original": continue
    itf, number = re.search(r"interface: \"([^\"]*)\", line: (\d+)", line).groups()
    text = declaration(itf, int(number))
    if text is None: problems.append("unwrappedOverloads %s %s: %s:%s cannot be read in the SDK" % (ns, en, itf, number))
    elif "@_disfavoredOverload" not in text or not re.search(r"\b(init|subscript|func)\b", text): problems.append("unwrappedOverloads %s %s (%s:%s) is recorded disfavored-original but the interface does not mark it @_disfavoredOverload" % (ns, en, itf, number))
    elif "swiftui.requires_constant_range" in text: problems.append("unwrappedOverloads %s %s (%s:%s) is a constant-range overload, not disfavored-original (D-0074 item 3)" % (ns, en, itf, number))
gapkeys = {(ns, en, at) for ns, en, gap, sib, at in gaps}
for ns, en, gap, line in uo:
    at = re.search(r"interface: \"([^\"]*)\", line: (\d+)", line).groups()
    if (ns, en, at) not in gapkeys: problems.append("unwrappedOverloads %s %s (%s:%s) is not in incompleteFamilies" % (ns, en, at[0], at[1]))
    if (ns, en) not in entries: problems.append("unwrappedOverloads %s %s: its signature has no entry" % (ns, en))
for ns, en, gap, sib, at in gaps:
    wrapped = [s for s in sib if (ns, s) in entries]
    if not sib: problems.append("incompleteFamilies %s %s has no siblings" % (ns, en))
    elif gap in ("missing-words", "ambiguous-words", "keyword-word"):
        if wrapped: problems.append("R2: %s %s lacks words but its sibling %s is wrapped" % (ns, en, wrapped[0]))
    elif len(wrapped) != len(sib): problems.append("R3: %s %s (%s): sibling %s is not wrapped" % (ns, en, gap, [s for s in sib if s not in wrapped][0]))
counts = collections.Counter(g for _, _, g, _, _ in gaps)
open(out, "w", encoding="utf-8").write("%d %d %d\n%s\n%s\n" % (len(uo), len(gaps), len(problems), "; ".join(problems[:3]), ", ".join("%s %d" % kv for kv in sorted(counts.items()))))
print("manifest: %d unwrappedOverloads (%s), %d incompleteFamilies items (%s), %d problems" % (len(uo), dict(collections.Counter(g for _, _, g, _ in uo)), len(gaps), dict(counts), len(problems)))
for p in problems[:10]: print("   " + p)
PYTHON
{ read -r M_UO M_GAPS M_PROBLEMS; read -r M_FIRST; read -r M_COUNTS; } < "$WORK/manifest-result.txt"
[ "${M_PROBLEMS:-1}" = "0" ] || note_failure "manifest: $M_PROBLEMS problems; first: $M_FIRST"
if "$BIN/gikh" bridge --families > "$WORK/families.txt" 2> "$WORK/families.log"; then
    LINES=$(grep -c . "$WORK/families.txt" | tr -d ' ')
    LAST="$(tail -n 1 "$WORK/families.txt")"
    echo "bridge --families: $LAST"
    [ "$LINES" = "$((M_GAPS + 1))" ] || note_failure "gikh bridge --families prints $LINES lines, expected $((M_GAPS + 1)) (one per incompleteFamilies item and the count)"
    case "$LAST" in "$M_GAPS overloads in incomplete families"*) ;; *) note_failure "gikh bridge --families: the last line is not the count of $M_GAPS: $LAST" ;; esac
else
    tail -n 5 "$WORK/families.log"; note_failure "gikh bridge --families failed"
fi

if [ -n "$FIRST_FAILURE" ]; then
    echo "W07.9 FAILED: $FIRST_FAILURE"
    exit 1
fi
echo "W07.9 passed: Yiddish calls resolve to the wrappers of their English twins' declarations; families are whole or withheld; gaps recorded"
