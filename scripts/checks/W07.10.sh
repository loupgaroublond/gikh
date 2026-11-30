#!/usr/bin/env bash
# name: task 0106: every wrapper has its original's type (CGFloat stays CGFloat), --forms refuses a forwarding call that does not pass the wrapper's own parameters, --lexicon-check refuses a Latin letter in a name
# Task 0106 (evidence/W07/review.md F5, F6, F7). The unit tests W07_10_* pin the library functions; this check runs
# what they cannot: the real SDK, the built library and the gikh executable.
#  1. F5, named: CGPoint.x, CGSize.width and CGSize.height (their Yiddish names read from bibliotek/manifest.yaml) have
#     type CGFloat through the built library: `let _: CoreFoundation.CGFloat.Type = type(of: p.<name>)` type-checks
#     (the reviewer's probe/cg.swift), and so does the English control.
#  2. F5, general: for every forwarding wrapper in Sources/<umbrella>/ whose original can be named without generic
#     arguments (a property; a non-generic, non-mutating function or initializer without a `where` clause), a probe
#     type-checked against the SDK alone requires the wrapper's declared type to be the original's: a property's
#     metatype (`let _: (T).Type = type(of: v.e)`), a function's or initializer's type
#     (`let _: (P1, P2) -> R = v.e(a:b:)`). A probe the compiler cannot even form (a generic parameter not in scope,
#     a generic type without arguments, a protocol metatype, an opaque type) is counted as not probed; any other
#     error is a mismatch and fails the check. At least PROBES_MIN probes must type-check cleanly, so that the step
#     can never pass by probing nothing. (In Clang syntheses of CoreFoundation and Foundation, swift-synthesize-
#     interface prints C `CGFloat` as `Swift.Double`; task 0106's survey lists every such declaration.)
#  3. F6: `gikh bridge --forms <file>` on a file with the reviewer's three bodies (an argument over self, a computed
#     argument, a getter passing a closure with a loop) and one correct wrapper exits 1 and reports exactly three
#     `not-forwarding` lines, on the three wrong declarations' lines.
#  4. F7: `gikh bridge --lexicon-check` run in a copy holding bibliotek/manifest.yaml, bibliotek/macros-and-selectors.yaml
#     and lexicon/: unchanged it exits 0; with one manifest name given a Latin suffix (`־middle`, the reviewer's case)
#     it exits 1 and prints that name; with one dictionary-5 name given a Latin letter it exits 1 and prints that name.
# Every step runs; the check fails at the end with the first failure.
set -u
fail() { echo "$1"; exit 1; }
ROOT="${GIKH_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
cd "$ROOT" || fail "cannot enter $ROOT"
WORK="$(mktemp -d)" || fail "cannot create a temporary directory"
trap 'rm -rf "${WORK:?}"' EXIT
PROBES_MIN=200
FAILURES=()
note_failure() { echo "FAIL: $1"; FAILURES+=("$1"); }

for f in bibliotek/manifest.yaml bibliotek/macros-and-selectors.yaml lexicon/canonical.yaml lexicon/suggested.yaml; do
    [ -s "$f" ] || fail "$f does not exist or is empty"
done
UMB="$(sed -n 's/^umbrella: "\(.*\)"[[:space:]]*$/\1/p' bibliotek/manifest.yaml | head -n 1)"
[ -n "$UMB" ] || fail "bibliotek/manifest.yaml has no umbrella line"
[ -d "Sources/$UMB" ] || fail "the generated sources Sources/$UMB do not exist"
DT="$(sed -n 's/^deploymentTarget: "\(.*\)"[[:space:]]*$/\1/p' bibliotek/config.yaml | head -n 1)"
[ -n "$DT" ] || fail "bibliotek/config.yaml has no deploymentTarget line"
TARGET="arm64-apple-macos$DT"

swift build -Xswiftc -warnings-as-errors > "$WORK/build.log" 2>&1 \
    || { tail -n 25 "$WORK/build.log"; fail "swift build -Xswiftc -warnings-as-errors failed in the root package"; }
GBIN="$(swift build --show-bin-path 2>/dev/null)" || fail "cannot find the build products directory"
[ -x "$GBIN/gikh" ] || fail "the gikh executable was not built at $GBIN/gikh"
[ -d "$GBIN/$UMB.swiftmodule" ] || fail "the umbrella module $UMB.swiftmodule was not built in $GBIN"

# 1. F5, named.
python3 -I - bibliotek/manifest.yaml "$UMB" "$WORK/f5.swift" <<'PYTHON' || note_failure "F5: cannot write the named probe"
import re, sys
manifest, umbrella, out = sys.argv[1:4]
want = {("Foundation.CGPoint", "x"): "p", ("Foundation.CGSize", "width"): "s", ("Foundation.CGSize", "height"): "s"}
found = {}
for line in open(manifest, encoding="utf-8"):
    m = re.match(r'^\s*- \{namespace: "([^"]*)", english: "([^"]*)", yiddish: "([^"]*)", kind: var', line)
    if m and (m.group(1), m.group(2)) in want:
        found[(m.group(1), m.group(2))] = m.group(3)
missing = [k for k in want if k not in found]
if missing:
    print("F5: bibliotek/manifest.yaml has no wrapper of %s" % ", ".join("%s.%s" % k for k in missing)); sys.exit(1)
with open(out, "w", encoding="utf-8") as f:
    f.write("import %s\nimport CoreGraphics\n" % umbrella)
    f.write("func english(_ p: CoreFoundation.CGPoint, _ s: CoreFoundation.CGSize) {\n")
    for (ns, e), v in want.items():
        f.write("    let _: CoreFoundation.CGFloat.Type = type(of: %s.%s)\n" % (v, e))
    f.write("}\nfunc yiddish(_ p: CoreFoundation.CGPoint, _ s: CoreFoundation.CGSize) {\n")
    for (ns, e), v in want.items():
        f.write("    let _: CoreFoundation.CGFloat.Type = type(of: %s.%s)  // %s.%s\n" % (v, found[(ns, e)], ns, e))
    f.write("}\n")
PYTHON
if [ -s "$WORK/f5.swift" ]; then
    if xcrun swiftc -typecheck -swift-version 6 -target "$TARGET" -I "$GBIN" "$WORK/f5.swift" > "$WORK/f5.log" 2>&1; then
        echo "F5: CGPoint.x, CGSize.width and CGSize.height have type CGFloat through $UMB, as in English"
    else
        grep -E 'error:' "$WORK/f5.log" | grep -v '^ ' | head -n 10
        note_failure "F5: a wrapper of CGPoint.x, CGSize.width or CGSize.height does not have type CGFloat"
    fi
fi

# 2. F5, general: every probe-able wrapper's declared type is its original's.
python3 -I - "Sources/$UMB" "$WORK/sweep.swift" "$WORK/sweep.map" <<'PYTHON' || note_failure "F5 sweep: cannot write the probes"
import re, sys, os, glob
lib, out_swift, out_map = sys.argv[1:4]
def depth_walk(s):
    depth, prev = 0, ""
    for i, c in enumerate(s):
        if c in "([<{": depth += 1
        elif c in ")]}" or (c == ">" and prev != "-"): depth -= 1
        yield i, c, depth
        prev = c
def split_top(s):
    parts, cur = [], ""
    for i, c, d in depth_walk(s):
        if c == "," and d == 0:
            parts.append(cur); cur = ""
        else:
            cur += c
    if cur.strip(): parts.append(cur)
    return [p.strip() for p in parts]
def param_type(p):
    for i, c, d in depth_walk(p):
        if c == "=" and d == 0 and p[i - 1:i] == " " and p[i + 1:i + 2] == " ":
            p = p[:i].strip(); break
    while p.startswith("@"):
        p = p.split(" ", 1)[1]
    for i, c, d in depth_walk(p):
        if c == ":" and d == 0 and p[i + 1:i + 2] == " ":
            return re.sub(r"!$", "?", p[i + 1:].strip().replace("@escaping ", ""))
    return None
def call_labels(args):
    out = ""
    for a in split_top(args):
        m = re.match(r"^([A-Za-z_][A-Za-z0-9_]*|`[^`]+`):\s", a)
        out += (m.group(1).strip("`") if m else "_") + ":"
    return out
skip_lines = ("@available", "@discardableResult", "@preconcurrency", "@MainActor", "@_unavailableFromAsync", "@warn_unqualified")
probes, rows, skipped = [], [], 0
for path in sorted(glob.glob(os.path.join(lib, "*", "*.swift"))):
    text = open(path, encoding="utf-8").read()
    if "@_exported import ArgumentParser" in text: continue  # not in the SDK
    for block in text.split("\n\n"):
        lines = block.split("\n")
        if not lines or lines[0].startswith("//") or "import " in lines[0]: continue
        m = re.match(r"^extension (\S+?)( where .*)? \{$", lines[0])
        ext, ewhere, body = (m.group(1), m.group(2), lines[1:-1]) if m else (None, None, lines)
        decl = [l for l in body if not l.strip().startswith(skip_lines)]
        if not decl: continue
        head = decl[0].strip().replace("@_disfavoredOverload ", "")
        if head.startswith("public typealias"): continue
        where = os.path.basename(path) + ": " + head
        if ewhere or (ext and "<" in ext):
            skipped += 1; continue
        vm = re.match(r"^public (static )?(?:nonisolated )?var (\S+): (.*) \{$", head)
        if vm:
            static, ytype = vm.group(1), re.sub(r"!$", "?", vm.group(3))
            getter = re.sub(r"^(try |await )+", "", decl[2].strip())
            ename = re.split(r"\.|::", getter)[-1]
            if "Self" in ytype or "some " in ytype:
                skipped += 1; continue
            if ext is None:
                probes.append("let _: (%s).Type = type(of: %s)" % (ytype, getter)); fn = "()"
            elif static:
                probes.append("let _: (%s).Type = type(of: %s.%s)" % (ytype, ext, ename)); fn = "()"
            else:
                probes.append("let _: (%s).Type = type(of: v.%s)" % (ytype, ename)); fn = "(_ v: %s)" % ext
            probes[-1] = "func p%d%s { %s }" % (len(probes) - 1, fn, probes[-1])
            rows.append(where); continue
        fm = re.match(r"^@_transparent public ((?:static |nonisolated |mutating |consuming |borrowing |nonmutating |convenience )*)(func (\S+?)|init[?!]?)(<[^(]*>)?\((.*)\)(.*) \{$", head)
        if not fm:
            skipped += 1; continue
        mods, kind, generic, params, tail = fm.group(1), fm.group(2), fm.group(4), fm.group(5), fm.group(6)
        if generic or "mutating" in mods or "consuming" in mods or " where " in tail or "rethrows" in tail \
                or "Self" in params or "Self" in tail or "some " in params or "some " in tail:
            skipped += 1; continue
        call = re.sub(r"^(try |await )+", "", decl[1].strip())
        cm = re.match(r"^(.*?)\((.*)\)$", call)
        types = [param_type(p) for p in split_top(params)] if params.strip() else []
        rm = re.match(r"^\s*((?:async )?(?:throws(?:\([^)]*\))? )?)?(?:-> (.*))?$", tail)
        if not cm or None in types or not rm:
            skipped += 1; continue
        callee, args = cm.group(1), cm.group(2)
        labels = call_labels(args) if args.strip() else ""
        effects, result = (rm.group(1) or "").strip(), rm.group(2)
        if kind.startswith("init"):
            if ext is None:
                skipped += 1; continue
            ftype = "(%s)%s -> %s" % (", ".join(types), " " + effects if effects else "", ext + ("?" if kind == "init?" else ""))
            probes.append("func p%d() { let _: %s = %s.init(%s) }" % (len(probes), ftype, ext, labels))
        else:
            ftype = "(%s)%s -> %s" % (", ".join(types), " " + effects if effects else "", re.sub(r"!$", "?", result or "Swift::Void"))
            ename = re.split(r"\.|::", callee)[-1]
            name = "%s(%s)" % (ename, labels) if labels else ename
            if ext is None:
                probes.append("func p%d() { let _: %s = %s }" % (len(probes), ftype, callee + ("(%s)" % labels if labels else "")))
            elif "static" in mods:
                probes.append("func p%d() { let _: %s = %s.%s }" % (len(probes), ftype, ext, name))
            else:
                probes.append("func p%d(_ v: %s) { let _: %s = v.%s }" % (len(probes), ext, ftype, name))
        rows.append(where)
imports = ["Foundation", "CoreFoundation", "CoreGraphics", "AppKit", "SwiftUI", "Charts", "SwiftData",
           "UniformTypeIdentifiers", "Symbols", "Observation", "ObjectiveC"]
with open(out_swift, "w", encoding="utf-8") as f:
    f.write("".join("import %s\n" % i for i in imports) + "\n".join(probes) + "\n")
with open(out_map, "w", encoding="utf-8") as f:
    for i, r in enumerate(rows): f.write("%d\t%s\n" % (len(imports) + 1 + i, r))
print("F5 sweep: %d probes written, %d wrappers not probe-able by name (generic, constrained, mutating or Self-typed)" % (len(probes), skipped))
PYTHON
if [ -s "$WORK/sweep.swift" ]; then
    # ArgumentParser is not in the SDK; its wrapper file is skipped above.
    xcrun swiftc -typecheck -swift-version 5 -target "$TARGET" "$WORK/sweep.swift" > "$WORK/sweep.log" 2>&1
    python3 -I - "$WORK/sweep.log" "$WORK/sweep.map" "$PROBES_MIN" <<'PYTHON' || note_failure "F5 sweep: a wrapper's declared type differs from its original's (or too few probes type-checked)"
import re, sys
log, mp, minimum = sys.argv[1], sys.argv[2], int(sys.argv[3])
rows = dict(l.rstrip("\n").split("\t", 1) for l in open(mp, encoding="utf-8"))
errors = {}
for l in open(log, encoding="utf-8", errors="replace"):
    m = re.match(r"^\S*sweep\.swift:(\d+):\d+: error: (.*)$", l.rstrip("\n"))
    if m: errors.setdefault(m.group(1), []).append(m.group(2))
artifact = re.compile(r"cannot find type '|requires arguments in <|cannot be used on protocol metatype|'some' type|only applies to function types|is not allowed here|cannot find '\w+' in scope")
mismatch, unprobed = [], 0
for line, msgs in errors.items():
    if line not in rows:
        print("F5 sweep: an error outside the probes: %s" % msgs[0]); sys.exit(1)
    if any(artifact.search(m) for m in msgs): unprobed += 1
    else: mismatch.append((rows[line], msgs[0]))
clean = len(rows) - len(errors)
for where, msg in mismatch: print("mismatch: %s :: %s" % (where, msg))
print("F5 sweep: %d probes, %d type-check cleanly, %d could not be formed, %d mismatches" % (len(rows), clean, unprobed, len(mismatch)))
if mismatch: sys.exit(1)
if clean < minimum:
    print("F5 sweep: fewer than %d probes type-checked cleanly" % minimum); sys.exit(1)
PYTHON
fi

# 3. F6: gikh bridge --forms refuses arguments that are not the wrapper's own parameters.
cat > "$WORK/forms-t.swift" <<'SWIFT'
import Kit
extension Kit::Box { @_transparent public mutating func א(_ x: Swift::Int) { self.append(self[0]) } }
extension Kit::Box { @_transparent public func ב(ג x: Swift::Int) -> Swift::Int { self.advanced(by: x > 0 ? x * 2 : x) } }
extension Kit::Box { public var ד: Swift::Int { @_transparent get { self.reduce(0, { r, e in for _ in 0..<1 {}; return r }) } } }
extension Kit::Box { @_transparent public func ה(ג x: Swift::Int) -> Swift::Int { self.advanced(by: x) } }
SWIFT
FORMS_OUT="$("$GBIN/gikh" bridge --forms "$WORK/forms-t.swift" 2>&1)"
FORMS_STATUS=$?
printf '%s\n' "$FORMS_OUT" | tail -n 10
FORMS_LINES="$(printf '%s\n' "$FORMS_OUT" | grep -E ':[0-9]+: not-forwarding: ' | sed -E 's/^.*:([0-9]+): not-forwarding: .*$/\1/' | tr '\n' ' ')"
if [ "$FORMS_STATUS" -eq 1 ] && [ "$FORMS_LINES" = "2 3 4 " ] && [ "$(printf '%s\n' "$FORMS_OUT" | grep -c ': not-forwarding: ')" -eq 3 ]; then
    echo "F6: gikh bridge --forms refuses the reviewer's three bodies (lines 2, 3, 4) and accepts the forwarding one"
else
    note_failure "F6: gikh bridge --forms exited $FORMS_STATUS with not-forwarding lines '$FORMS_LINES' (expected exit 1, lines 2 3 4)"
fi

# 4. F7: gikh bridge --lexicon-check refuses a Latin letter in a name of dictionary 2 or 5.
lexicon_copy() {  # lexicon_copy <dir>: the three inputs of --lexicon-check, unchanged
    mkdir -p "$1/bibliotek" "$1/lexicon" && cp bibliotek/manifest.yaml bibliotek/macros-and-selectors.yaml "$1/bibliotek/" \
        && cp lexicon/*.yaml "$1/lexicon/"
}
lexicon_copy "$WORK/lc0" && lexicon_copy "$WORK/lc2" && lexicon_copy "$WORK/lc5" || fail "cannot copy the lexicon-check inputs"
python3 -I - "$WORK/lc2/bibliotek/manifest.yaml" "$WORK/lc5/bibliotek/macros-and-selectors.yaml" "$WORK/tampered.txt" <<'PYTHON' || note_failure "F7: cannot write the tampered copies"
import re, sys
manifest, d5, out = sys.argv[1:4]
names = []
text = open(manifest, encoding="utf-8").read()
m = re.search(r'(- \{namespace: "Foundation\.CGPoint", english: "x", yiddish: ")([^"]*)(")', text)
if not m: print("F7: no manifest entry for Foundation.CGPoint x"); sys.exit(1)
names.append(m.group(2) + "־middle")
open(manifest, "w", encoding="utf-8").write(text[:m.start()] + m.group(1) + names[0] + m.group(3) + text[m.end():])
text = open(d5, encoding="utf-8").read()
m = re.search(r"(- \{english: Model, yiddish: )([^,]*)(,)", text)
if not m: print("F7: no dictionary-5 entry for Model"); sys.exit(1)
names.append(m.group(2) + "X")
open(d5, "w", encoding="utf-8").write(text[:m.start()] + m.group(1) + names[1] + m.group(3) + text[m.end():])
open(out, "w", encoding="utf-8").write("\n".join(names) + "\n")
PYTHON
if [ -s "$WORK/tampered.txt" ]; then
    T2="$(sed -n 1p "$WORK/tampered.txt")"; T5="$(sed -n 2p "$WORK/tampered.txt")"
    OUT0="$(cd "$WORK/lc0" && "$GBIN/gikh" bridge --lexicon-check 2>&1)"; S0=$?
    OUT2="$(cd "$WORK/lc2" && "$GBIN/gikh" bridge --lexicon-check 2>&1)"; S2=$?
    OUT5="$(cd "$WORK/lc5" && "$GBIN/gikh" bridge --lexicon-check 2>&1)"; S5=$?
    printf '%s\n' "$OUT2" | tail -n 3; printf '%s\n' "$OUT5" | tail -n 3
    if [ "$S0" -ne 0 ]; then
        printf '%s\n' "$OUT0" | tail -n 5
        note_failure "F7: gikh bridge --lexicon-check fails on the unchanged copy (exit $S0)"
    elif [ "$S2" -ne 1 ] || ! printf '%s\n' "$OUT2" | grep -qF "$T2"; then
        note_failure "F7: a manifest name with a Latin suffix passes gikh bridge --lexicon-check (exit $S2) or is not named"
    elif [ "$S5" -ne 1 ] || ! printf '%s\n' "$OUT5" | grep -qF "$T5"; then
        note_failure "F7: a dictionary-5 name with a Latin letter passes gikh bridge --lexicon-check (exit $S5) or is not named"
    else
        echo "F7: gikh bridge --lexicon-check passes the real inputs and refuses a Latin letter in dictionary 2 and in dictionary 5"
    fi
fi

[ "${#FAILURES[@]}" -eq 0 ] || fail "W07.10: ${FAILURES[0]}"
echo "W07.10: wrappers keep their originals' types; --forms checks forwarding arguments; --lexicon-check refuses Latin letters"
