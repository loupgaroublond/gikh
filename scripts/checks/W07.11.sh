#!/usr/bin/env bash
# name: the apps' last library gaps (tasks 0138 to 0140): sin(Double), NSRange(_:in:), ArgumentParser's property-wrapper initializers and the variadic ModelContainer call compile in Mode C and reach the declaration the English call reaches; the scan resolves and covers sin, NSRange.init(_:in:) and App.init()
# Tasks 0138, 0139, 0140 (evidence/W07/gen2-tests-report.md). Non-GUI. English probes in
# Tests/Fixtures/T0138/probes/Sources/Probe (each file compiles on its own) go through the built tool:
# `gikh to-yiddish`, `gikh verify`, `gikh target-facts`, `gikh to-hybrid`; no Yiddish word is written here.
#  1. every probe's Mode C type-checks on its own against the built ביבליאָטעק (Swift 6, with the implicit imports);
#  2. for each row of Tests/Fixtures/T0138/probes/expected.tsv (file, line, base name, how): the declaration the
#     English call on that line resolves to (`-dump-ast -dump-ast-format json`, `decl_usr`, as in W07.9) is the
#     one the Mode C call on the same line reaches: `wrapper` = the Mode C call names a wrapper of the library
#     whose body forwards to it; `direct` = the Mode C call names it itself (the variadic fallback: English
#     labels on the original); `any` = either;
#  3. `gikh scan --built` of the probes with a complete index store (one unit per file, D-0104) lists
#     `sin(_:)` in the Foundation group, `Foundation.NSRange init(_:in:)` and `SwiftUI.App init()` as covered,
#     has no unresolved symbol, and `--format diff` has no `+` line for them.
# Every step runs; the check fails at the end with the first failure. GIKH_W0711_LOGS, when set, receives the
# converted probes and the logs.
set -u
export NO_COLOR=1
fail() { echo "$1"; exit 1; }
ROOT="${GIKH_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
cd "$ROOT" || fail "cannot enter $ROOT"
PROBES="Tests/Fixtures/T0138/probes"
SRC="$PROBES/Sources/Probe"
for f in bibliotek/manifest.yaml "$PROBES/expected.tsv" "$SRC/Math.swift" "$SRC/Range.swift" "$SRC/AppInit.swift" \
         "$SRC/Wrappers.swift" "$SRC/Container.swift"; do
    [ -s "$f" ] || fail "$f does not exist or is empty"
done
WORK="$(mktemp -d)" || fail "cannot create a temporary directory"
WORK="$(cd "$WORK" && pwd -P)"
keep_logs() {
    if [ -n "${GIKH_W0711_LOGS:-}" ]; then
        mkdir -p "$GIKH_W0711_LOGS" && cp -R "$WORK"/*.log "$WORK"/*.tsv "$WORK"/*.txt "$WORK/c" "$WORK/b" "$GIKH_W0711_LOGS"/ 2>/dev/null
    fi
    rm -rf "${WORK:?}"
}
trap keep_logs EXIT
FIRST_FAILURE=""
note_failure() { echo "FAIL: $1"; [ -n "$FIRST_FAILURE" ] || FIRST_FAILURE="$1"; }

UMB="$(sed -n 's/^umbrella: "\(.*\)"[[:space:]]*$/\1/p' bibliotek/manifest.yaml | head -n 1)"
[ -n "$UMB" ] || fail "bibliotek/manifest.yaml has no umbrella line"
echo "build: gikh and $UMB"
swift build --product gikh > "$WORK/build-gikh.log" 2>&1 || { tail -n 20 "$WORK/build-gikh.log"; fail "swift build --product gikh failed"; }
swift build --product "$UMB" > "$WORK/build-lib.log" 2>&1 || { tail -n 20 "$WORK/build-lib.log"; fail "swift build --product $UMB failed"; }
BIN="$(swift build --show-bin-path 2>/dev/null)"
[ -x "$BIN/gikh" ] || fail "no gikh binary in $BIN"
G="$BIN/gikh"
SDK="$(xcrun --sdk macosx --show-sdk-path)" || fail "no macOS SDK"
SWIFTC=(xcrun swiftc -sdk "$SDK" -target arm64-apple-macosx27.0 -swift-version 6 -parse-as-library -I "$BIN")

# --- A -> B -> C through the tool ---------------------------------------------------------------------------
mkdir -p "$WORK/a/Sources/Probe" "$WORK/project" && cp "$SRC"/*.swift "$WORK/a/Sources/Probe/" || fail "cannot copy the probes"
( cd "$WORK" && "$G" to-yiddish a/Sources/Probe -o b --project project --module Probe ) > "$WORK/to-yiddish.log" 2>&1 \
    || { tail -n 5 "$WORK/to-yiddish.log"; fail "gikh to-yiddish failed on the probes"; }
( cd "$WORK" && "$G" verify b ) > "$WORK/verify.log" 2>&1 || { tail -n 5 "$WORK/verify.log"; fail "gikh verify failed on the probes' Mode B"; }
( cd "$WORK" && "$G" target-facts b -o facts.txt && "$G" to-hybrid b -o c --target-facts facts.txt ) > "$WORK/to-hybrid.log" 2>&1 \
    || { tail -n 5 "$WORK/to-hybrid.log"; fail "gikh to-hybrid failed on the probes"; }
"$G" implicit-imports "$WORK/implicit.swift" > "$WORK/implicit.log" 2>&1 || fail "gikh implicit-imports failed"
# The implicit imports as frontend flags: with a second source file the JSON dump would hold two documents.
IMPLICIT=()
while read -r module; do IMPLICIT+=(-Xfrontend -import-module -Xfrontend "$module"); done \
    < <(sed -n 's/^\(@_exported \)\{0,1\}import \([^ ]*\)[[:space:]]*$/\2/p' "$WORK/implicit.swift")
[ "${#IMPLICIT[@]}" -gt 0 ] || fail "the implicit-imports file imports nothing"

# --- the wrapper modules, dumped as JSON (as W07.9) -----------------------------------------------------------
WRAPPER_JSONS=()
while IFS=$'\t' read -r target compiled mode; do
    file="Sources/$UMB/$target/$target.swift"
    [ -f "$file" ] || { note_failure "$file does not exist"; continue; }
    out="$WORK/wrapper-$compiled.json"
    if xcrun swiftc -sdk "$SDK" -target arm64-apple-macosx27.0 -swift-version "$mode" -parse-as-library -I "$BIN" -module-name "$compiled" \
        -dump-ast -dump-ast-format json "$file" > "$out" 2> "$WORK/wrapper-$compiled.log"; then
        WRAPPER_JSONS+=("$out")
    else
        grep -m 3 'error:' "$WORK/wrapper-$compiled.log"; note_failure "the wrapper module $target does not type-check on its own"
    fi
done < <(python3 -I -c '
import re
for line in open("bibliotek/manifest.yaml", encoding="utf-8"):
    m = re.match(r"\s*- \{english: \"(Swift|Foundation|ArgumentParser|SwiftData)\", yiddish: \"([^\"]*)\", compiled: \"([^\"]*)\", reexports: \[[^\]]*\](, languageMode: (\d+))?\}", line)
    if m: print("%s\t%s\t%s" % (m.group(2), m.group(3), m.group(5) or "6"))
')
[ "${#WRAPPER_JSONS[@]}" -eq 4 ] || note_failure "expected the wrapper modules of Swift, Foundation, ArgumentParser and SwiftData, dumped ${#WRAPPER_JSONS[@]}"

# --- 1 and 2: each probe, English and Mode C ---------------------------------------------------------------
for f in Math Range AppInit Wrappers Container; do
    if ! "${SWIFTC[@]}" -dump-ast -dump-ast-format json "$WORK/a/Sources/Probe/$f.swift" > "$WORK/en-$f.json" 2> "$WORK/en-$f.log"; then
        grep -m 3 'error:' "$WORK/en-$f.log"; note_failure "the English probe $f.swift does not compile"
    fi
    if ! "${SWIFTC[@]}" -module-name Probe "${IMPLICIT[@]}" -dump-ast -dump-ast-format json "$WORK/c/$f.swift" > "$WORK/c-$f.json" 2> "$WORK/c-$f.log"; then
        grep -E -m 5 'error:' "$WORK/c-$f.log" | sed 's#^.*/b/##'
        note_failure "Mode C of $f.swift does not type-check: $(grep -m 1 -E 'error:' "$WORK/c-$f.log" | sed 's#^.*/b/##')"
    fi
done
cat > "$WORK/compare.py" <<'PYTHON'
import json, sys
work, expected = sys.argv[1:3]
wrappers = sys.argv[3:]
def walk(n, f):
    if isinstance(n, dict):
        f(n)
        for v in n.values(): walk(v, f)
    elif isinstance(n, list):
        for v in n: walk(v, f)
# Wrapper USR -> the USR its body forwards to (a wrapper's body is one forwarding expression, W07.1).
forward = {}
for w in wrappers:
    tree = json.load(open(w, encoding="utf-8"))
    def decl(n):
        if n.get("_kind") in ("func_decl", "constructor_decl", "var_decl", "subscript_decl", "accessor_decl") and n.get("usr"):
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
def refs(path_json, path_source, line_shift):
    """line (1-based, of the English file) -> set of (base name, usr) referenced on it."""
    try:
        tree = json.load(open(path_json, encoding="utf-8"))
        src = open(path_source, "rb").read()
    except Exception as e:
        return None
    starts = [0] + [i + 1 for i, b in enumerate(src) if b == 10]
    out = {}
    def collect(m):
        d = m.get("decl"); r = m.get("range")
        if not isinstance(d, dict) or not d.get("decl_usr") or not isinstance(r, dict) or not isinstance(r.get("start"), int): return
        f = r.get("file")
        if isinstance(f, str) and not path_source.endswith(f.split("/")[-1]): return
        off = r["start"]
        lo, hi = 0, len(starts) - 1
        while lo < hi:
            mid = (lo + hi + 1) // 2
            if starts[mid] <= off: lo = mid
            else: hi = mid - 1
        out.setdefault(lo + 1 - line_shift, set()).add((d.get("base_name"), d["decl_usr"]))
    walk(tree, collect)
    return out
rows = []
bad = 0
cache = {}
for raw in open(expected, encoding="utf-8"):
    if raw.startswith("#") or not raw.strip(): continue
    name, line, base, how = raw.rstrip("\n").split("\t")
    line = int(line); stem = name[:-len(".swift")]
    if stem not in cache:
        # Mode C starts with one `#sourceLocation` line, so its lines are the English lines plus one.
        cache[stem] = (refs("%s/en-%s.json" % (work, stem), "%s/a/Sources/Probe/%s" % (work, name), 0),
                       refs("%s/c-%s.json" % (work, stem), "%s/c/%s" % (work, name), 1))
    en, c = cache[stem]
    if en is None or c is None:
        rows.append("%s:%d\tno-dump\t%s\t\t" % (name, line, base)); bad += 1; continue
    english = {u for (b, u) in en.get(line, set()) if b == base}
    if len(english) != 1:
        rows.append("%s:%d\tprobe\t%d English declarations named %s\t\t" % (name, line, len(english), base)); bad += 1; continue
    target = next(iter(english))
    named = {u for (_, u) in c.get(line, set())}
    through = {u for u in named if forward.get(u) == target}
    direct = target in named
    if how == "wrapper": ok = bool(through) and not direct
    elif how == "direct": ok = direct and not through
    else: ok = direct or bool(through)
    status = "same" if ok else "different"
    if not ok: bad += 1
    rows.append("%s:%d\t%s\t%s\t%s\t%s" % (name, line, status, how, "wrapper" if through else ("direct" if direct else "neither"), target))
open(work + "/pairs.tsv", "w", encoding="utf-8").write("\n".join(rows) + "\n")
print("\n".join(rows))
sys.exit(1 if bad else 0)
PYTHON
if python3 -I "$WORK/compare.py" "$WORK" "$PROBES/expected.tsv" "${WRAPPER_JSONS[@]}" > "$WORK/compare.txt" 2> "$WORK/compare.log"; then
    echo "pairs: $(grep -c "$(printf '\tsame\t')" "$WORK/compare.txt") of $(grep -c -v '^#' "$PROBES/expected.tsv") calls reach the English call's declaration"
else
    cat "$WORK/compare.txt"; tail -n 3 "$WORK/compare.log"
    note_failure "a Mode C call does not reach the declaration its English twin reaches: $(grep -m 1 -v "$(printf '\tsame\t')" "$WORK/compare.txt" | cut -f 1-4 | tr '\t' ' ')"
fi
[ "$(grep -c "$(printf '\tsame\t')" "$WORK/compare.txt" 2>/dev/null)" = "11" ] || note_failure "expected 11 compared calls"

# --- 3: the scan ------------------------------------------------------------------------------------------------
mkdir -p "$WORK/scan/Sources/Probe" && cp "$SRC"/*.swift "$WORK/scan/Sources/Probe/"
INDEXED=1
# One unit per source file (D-0103, D-0104): swiftc -c over all the files, the objects inside the work directory.
mkdir -p "$WORK/objects"
( cd "$WORK/objects" && xcrun swiftc -c -sdk "$SDK" -target arm64-apple-macosx27.0 -swift-version 6 -parse-as-library -I "$BIN" -module-name Probe \
    -index-store-path "$WORK/scan/index" "$WORK"/scan/Sources/Probe/*.swift ) > "$WORK/index.log" 2>&1 \
    || { INDEXED=0; grep -m 3 'error:' "$WORK/index.log"; note_failure "cannot index the English probes"; }
if [ "$INDEXED" = 1 ]; then
    if "$G" scan "$WORK/scan" --built "$WORK/scan/index" --format table > "$WORK/scan.table.txt" 2> "$WORK/scan-table.log" \
        && "$G" scan "$WORK/scan" --built "$WORK/scan/index" --format diff > "$WORK/scan.diff.txt" 2> "$WORK/scan-diff.log"; then
        python3 -I - "$WORK/scan.table.txt" "$WORK/scan.diff.txt" > "$WORK/scan-check.txt" <<'PYTHON'
import re, sys
table = open(sys.argv[1], encoding="utf-8").read().split("\n")
diff = open(sys.argv[2], encoding="utf-8").read().split("\n")
problems = []
def row(namespace, signature):
    for line in table:
        parts = line.split()
        if len(parts) >= 3 and parts[1] == namespace and parts[2] == signature: return parts
    return None
for namespace, signature in (("Foundation", "sin(_:)"), ("Foundation.NSRange", "init(_:in:)"), ("SwiftUI.App", "init()")):
    r = row(namespace, signature)
    if r is None: problems.append("the scan does not list %s %s" % (namespace, signature))
    elif r[0] != "covered": problems.append("%s %s is %s" % (namespace, signature, " ".join(r[:1] + r[5:])))
for line in table:
    if re.search(r"\bunresolved\b", line) and not line.startswith("gikh scan"): problems.append("unresolved: " + " ".join(line.split()[1:3]))
for line in diff:
    if line.startswith("+") and not line.startswith("+++") and re.search(r'"sin\(_:\)"|Foundation\.NSRange,|SwiftUI\.App,', line):
        problems.append("the selection diff still asks for: " + line[1:].strip())
print("\n".join(problems))
sys.exit(1 if problems else 0)
PYTHON
        if [ $? -eq 0 ]; then echo "scan: sin(_:), NSRange.init(_:in:) and App.init() are covered; nothing unresolved"
        else cat "$WORK/scan-check.txt"; note_failure "scan: $(head -n 1 "$WORK/scan-check.txt")"; fi
    else
        tail -n 5 "$WORK/scan-table.log" "$WORK/scan-diff.log" 2>/dev/null; note_failure "gikh scan failed on the probes"
    fi
fi

[ -z "$FIRST_FAILURE" ] || fail "$FIRST_FAILURE"
echo "W07.11 passed"
