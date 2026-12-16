#!/usr/bin/env bash
# name: real calls through the built ביבליאָטעק compile and run: English calls stay unambiguous and resolve to the originals, Yiddish calls give the same values, no label-free initializer call becomes ambiguous
# Task 0105, D-0057 item 5 (evidence/W07/review.md F2, F3, F4). Copies Spikes/bibliotek-calls to a temporary directory
# (the fixture itself is never built or written), points its path dependency at the repository checked, and:
#  1. writes Sources/calls/Yiddish.swift from templates/Yiddish.swift.in, every {{T|N|L …}} token resolved from
#     bibliotek/manifest.yaml (a token whose entry is missing fails the check by name);
#  2. builds the English calls (target englishcalls) with `import ביבליאָטעק` present, then the `calls` program, both with
#     warnings as errors (the same calls with the Yiddish names: Text, Spacer, Capsule, HStack, VStack, List, Button, the six Foundation
#     initializers of F3, Dictionary's subscript(_:default:) += 1, one call per wrapper module) and runs it: it is a
#     command-line program (no window, no App) that exits non-zero unless the English and Yiddish values are equal;
#     the static members of classes (NSColor, Bundle.main, FileManager.default, ProcessInfo.processInfo,
#     URLSession.shared, NSFont) are a target of their own (D-0058), so that a compiler crash on them is reported
#     as such even when other calls fail; a crash is always a failure, named "swift-frontend crashed";
#  3. the sweep: for every initializer wrapper in Sources/<umbrella>/ that can be called without writing a Yiddish label
#     (every labelled parameter has a default; a last function-typed parameter may be a trailing closure), writes one
#     label-free English call where every unlabelled argument can be synthesised as a literal, compiles all of them
#     with `import ביבליאָטעק` (target sweep) and with the English frameworks only (target sweepcontrol, the control),
#     and fails on any call that errs with the library and not without it ("ambiguous use" or any other error).
#     The wrappers are found with and without D-0057 item 1's leading `@_disfavoredOverload `; the sweep fails when it
#     considers fewer than SWEEP_MIN_CONSIDERED wrappers or synthesises fewer than SWEEP_MIN_SYNTHESISED calls, so
#     that it can never pass by testing nothing (lock change D-0059 review §6);
#  4. D-0061 item 2 in the real library (lock change, task 0108; replaces D-0057 item 1), by its own scanner (not
#     gikh bridge --forms): every forwarding declaration line in Sources/<umbrella>/** (every non-alias member of an
#     extension and every top-level function: func, init, subscript, computed var) carries `@_disfavoredOverload `,
#     leading the line and exactly once, EXACTLY when (a) its original is disfavored (found in the configured
#     interfaces by type, name, labels, parameter types, requirements and result; for a property by type and name)
#     or (b) an English call can reach it (an init or subscript whose every parameter with a Yiddish label that
#     differs from the English one has a default or is the last parameter and a function); no wrapper exists of an
#     original that is both; no other line carries the attribute; with floors on the scanner's own counts
#     (MIRROR_MIN_*), so that it can never pass by scanning nothing;
#  5. (review-2 G1, G2) a Yiddish call accepts what its English twin accepts and ranks as it does: templates/Sendable.swift.in
#     (a View passing a non-Sendable `() -> Void` value to Button's actions and to onAppear, English and Yiddish) is
#     compiled (swiftc -c) against the built library; templates/Ranking.swift.in is compiled with -dump-ast and every
#     line marked `// first: T` must resolve to a declaration whose first parameter has type T (a literal takes the
#     localized-key overload, a String value the StringProtocol one, in English and in Yiddish alike);
#  6. (review-2 G3, D-0061 item 3) English code resolves to the same declarations with and without the library: the
#     committed samples/English/*.swift, and the five apps' Mode A sources when GIKH_MODE_A_DIR (default
#     $ROOT/.mode-a) holds them, each compiled with -dump-ast twice (once with `import ביבליאָטעק` appended to every
#     file); the sorted `decl=` lists (source locations removed) must be identical, with no error either way and at
#     least ENGLISH_MIN_DECLS references from the committed sample. The step prints which sources it compared.
# Every step runs; the check fails at the end with the first failure. GIKH_SPIKES_DIR (default $ROOT/Spikes) names the
# directory holding bibliotek-calls, as in W07.2.sh.
set -u
fail() { echo "$1"; exit 1; }
# Task 0111: the SwiftBuild backend of swift build colours compiler diagnostics whenever NO_COLOR is
# absent, even into a file, and this check matches "file:line:col: error:" lines; set here too so
# that a direct run does not depend on the caller's environment (scripts/check.sh sets it as well).
export NO_COLOR=1
ROOT="${GIKH_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
cd "$ROOT" || fail "cannot enter $ROOT"
WORK="$(mktemp -d)" || fail "cannot create a temporary directory"
# GIKH_W078_LOGS, when set, names a directory that receives the build logs and the written sources before cleanup.
keep_logs() {
    if [ -n "${GIKH_W078_LOGS:-}" ]; then
        mkdir -p "$GIKH_W078_LOGS" && cp "$WORK"/*.log "$WORK"/*.tsv "$WORK"/*.txt "$GIKH_W078_LOGS"/ 2>/dev/null
        cp "$WORK"/calls/Sources/calls/Yiddish.swift "$WORK"/calls/Sources/classstatics/ClassStatics.swift "$WORK"/calls/Sources/sweep/main.swift "$GIKH_W078_LOGS"/ 2>/dev/null
    fi
    rm -rf "${WORK:?}"
}
trap keep_logs EXIT
SPIKES="${GIKH_SPIKES_DIR:-$ROOT/Spikes}"
[ -z "${GIKH_SPIKES_DIR:-}" ] || echo "NOTE: GIKH_SPIKES_DIR override in effect: $SPIKES"
FIX="$SPIKES/bibliotek-calls"
for f in bibliotek/manifest.yaml bibliotek/config.yaml; do
    [ -s "$f" ] || fail "$f does not exist or is empty"
done
for f in Package.swift Sources/englishcalls/English.swift Sources/calls/main.swift templates/Yiddish.swift.in templates/ClassStatics.swift.in; do
    [ -f "$FIX/$f" ] || fail "Spikes/bibliotek-calls/$f does not exist"
done
UMB="$(sed -n 's/^umbrella: "\(.*\)"[[:space:]]*$/\1/p' bibliotek/manifest.yaml | head -n 1)"
[ -n "$UMB" ] || fail "bibliotek/manifest.yaml has no umbrella line"
[ -d "Sources/$UMB" ] || fail "the generated sources Sources/$UMB do not exist"

PKG="$WORK/calls"
mkdir -p "$PKG" || fail "cannot create $PKG"
(cd "$FIX" && tar -cf - --exclude=.build --exclude=.swiftpm .) | (cd "$PKG" && tar -xf -) || fail "cannot copy Spikes/bibliotek-calls"

# 1 and 3 (writing): the Yiddish file from the template, and the sweep and its control.
python3 -I - "$ROOT" "$PKG" "$UMB" "$WORK" <<'PYTHON' || exit 1
import os, re, sys, glob
root, pkg, umb, work = sys.argv[1:5]
def die(msg):
    print(msg); sys.exit(1)

# The manifest: (namespace, english) -> yiddish, from its one-line flow items.
entries = {}
item = re.compile(r'^\s*- \{namespace: "([^"]*)", english: "([^"]*)", yiddish: "([^"]*)", kind: (\w+)')
for line in open(os.path.join(root, "bibliotek/manifest.yaml"), encoding="utf-8"):
    m = item.match(line)
    if m:
        entries[(m.group(1), m.group(2))] = m.group(3)
if not entries:
    die("bibliotek/manifest.yaml has no entries")
def labels(signature):
    m = re.fullmatch(r"([^()]*)\((.*)\)", signature)
    if not m:
        return []
    return [part for part in m.group(2).split(":")[:-1]]
def base(signature):
    return signature.split("(", 1)[0]

pk = os.path.join(pkg, "Package.swift")
text = open(pk, encoding="utf-8").read()
if text.count('path: "../.."') != 1:
    die('Spikes/bibliotek-calls/Package.swift must contain path: "../.." exactly once')
open(pk, "w", encoding="utf-8").write(text.replace('path: "../.."', 'path: "%s"' % root.replace("\\", "\\\\").replace('"', '\\"')))

missing = []
def resolve(m):
    kind, rest = m.group(1), m.group(2).split(" ")
    if kind == "T" and len(rest) == 2:
        key = (rest[0], rest[1])
    elif kind in ("N", "L") and len(rest) == (2 if kind == "N" else 3):
        key = (rest[0], rest[1])
    else:
        die("malformed token {{%s}}" % m.group(0))
    if key not in entries:
        missing.append("%s %s" % key)
        return "MISSING"
    yiddish = entries[key]
    if kind == "T":
        return yiddish
    if kind == "N":
        return base(yiddish)
    index = int(rest[2])
    ls = labels(yiddish)
    if index >= len(ls) or len(labels(key[1])) != len(ls):
        die("{{%s}}: the entry %s has no label %d" % (m.group(0), yiddish, index))
    return ls[index]
for name, target in [("Yiddish.swift.in", "Sources/calls/Yiddish.swift"),
                     ("ClassStatics.swift.in", "Sources/classstatics/ClassStatics.swift"),
                     ("Sendable.swift.in", "probes/Sendable.swift"), ("Ranking.swift.in", "probes/Ranking.swift")]:
    template = open(os.path.join(pkg, "templates", name), encoding="utf-8").read()
    missing = []
    resolved = re.sub(r"\{\{([TNL]) ([^{}]*)\}\}", resolve, template)
    if missing:
        die("templates/%s uses %d symbols that bibliotek/manifest.yaml does not wrap: %s"
            % (name, len(missing), "; ".join(sorted(set(missing)))))
    if "{{" in resolved:
        die("an unresolved {{ token is left in templates/%s" % name)
    tokens = len(re.findall(r"\{\{[TNL] ", template))
    os.makedirs(os.path.dirname(os.path.join(pkg, target)), exist_ok=True)
    open(os.path.join(pkg, target), "w", encoding="utf-8").write(resolved)
    print("calls: templates/%s: %d tokens resolved from bibliotek/manifest.yaml" % (name, tokens))

# The sweep.
def split_params(s):
    out, depth, cur = [], 0, ""
    for i, ch in enumerate(s):
        if ch in "([<{": depth += 1
        if ch in ")]}" or (ch == ">" and (i == 0 or s[i - 1] != "-")): depth -= 1
        if ch == "," and depth == 0:
            out.append(cur.strip()); cur = ""
        else:
            cur += ch
    if cur.strip():
        out.append(cur.strip())
    return out
def strip_selectors(t):
    return re.sub(r"\b\w+::", "", t)
STRINGS = {"String", "Substring", "LocalizedStringKey", "LocalizedStringResource", "StaticString", "Character"}
INTS = {"Int", "Int8", "Int16", "Int32", "Int64", "UInt", "UInt8", "UInt16", "UInt32", "UInt64"}
FLOATS = {"Double", "Float", "CGFloat", "TimeInterval"}
def literal(ptype, generics):
    t = strip_selectors(ptype)
    t = re.sub(r"^(?:(?:__shared|__owned|borrowing|consuming|sending|inout)\s+)+", "", t).strip()
    t = re.sub(r"(?:Swift\.|Foundation\.|SwiftUI\.|CoreFoundation\.)", "", t)
    if t.endswith("?"):
        t = t[:-1]
    if t in STRINGS: return '"a"'
    if t in INTS: return "1"
    if t in FLOATS: return "1.0"
    if t == "Bool": return "true"
    if t in generics:
        c = generics[t]
        if "StringProtocol" in c: return '"a"'
        if "BinaryInteger" in c or "FixedWidthInteger" in c: return "1"
        if "BinaryFloatingPoint" in c: return "1.0"
    return None
calls, unsynth, considered = [], {}, 0
decl = re.compile(r"^\s*(?:@_disfavoredOverload\s+)?@_transparent public (?:(?:convenience|nonisolated(?:\([^)]*\))?)\s+)*init([?!]?)(<[^()]*?>)?\(")
for path in sorted(glob.glob(os.path.join(root, "Sources", umb, "**", "*.swift"), recursive=True)):
    ext_type = None
    for n, line in enumerate(open(path, encoding="utf-8"), 1):
        em = re.match(r"^extension (\S+)", line)
        if em:
            ext_type = em.group(1)
            continue
        m = decl.match(line)
        if not m or ext_type is None:
            continue
        s = line.strip()
        i = s.index("(", s.index("init"))
        depth = 0
        for j in range(i, len(s)):
            if s[j] == "(": depth += 1
            elif s[j] == ")":
                depth -= 1
                if depth == 0: break
        params = split_params(s[i + 1:j])
        tail = s[j + 1:]
        generics = {}
        for g in re.findall(r"(\w+)\s*:\s*([\w:. &]+)", (m.group(2) or "") + " " + (tail.split("where", 1)[1] if "where" in tail else "")):
            generics[g[0]] = generics.get(g[0], "") + " " + g[1]
        args, ok, why, required, closure = [], True, "", False, ""
        for k, p in enumerate(params):
            p2 = re.sub(r"^(@[\w.:]+(<[^>]*>)?(\([^)]*\))?\s+)*", "", p)
            label = p2.split()[0]
            has_default = re.search(r"\s=\s", p2) is not None
            ptype = p2.split(":", 1)[1].split(" = ")[0].strip() if ":" in p2 else ""
            is_fn = "->" in ptype
            last = k == len(params) - 1
            if label != "_" and not has_default and not (last and is_fn):
                required = True
                break
            if has_default:
                continue
            if last and is_fn:
                # A trailing closure: synthesised only when it takes no argument and returns nothing, or
                # is a view builder (then it returns EmptyView()).
                shape = re.sub(r"^(?:(?:@[\w.:]+(?:<[^>]*>)?(?:\([^)]*\))?|sending|__owned|__shared)\s+)*", "", strip_selectors(ptype))
                m2 = re.match(r"^\(\)\s*(?:async\s*)?(?:throws\s*)?->\s*(.*)$", shape)
                builder = re.search(r"@\w*ViewBuilder", p) is not None
                if m2 and m2.group(1).strip() in ("Void", "()", "Swift.Void"):
                    closure = " { }"
                elif m2 and builder:
                    closure = " { EmptyView() }"
                else:
                    ok, why = False, "trailing closure"
                continue
            lit = literal(ptype, generics)
            if lit is None:
                ok, why = False, "argument type %s" % strip_selectors(ptype)
                continue
            args.append(lit)
        if required:
            continue
        considered += 1
        where = "%s:%d" % (os.path.relpath(path, root), n)
        if not ok:
            unsynth.setdefault("trailing closure" if why.startswith("trailing") else "unsynthesisable argument", []).append(where)
            continue
        typename = strip_selectors(ext_type)
        call = ("%s(%s)" % (typename, ", ".join(args)) if args or not closure else typename) + closure
        prefix = "try? " if re.search(r"\bthrows\b", tail.split("{")[0]) else ""
        is_async = re.search(r"\basync\b", tail.split("{")[0]) is not None
        calls.append((where, prefix + ("await " if is_async else "") + call, is_async))
def write(target, imports):
    lines = ["// Written by scripts/checks/W07.8.sh: one label-free English initializer call per function."] + imports + [""]
    index = {}
    for k, (where, call, is_async) in enumerate(calls):
        lines.append("// %s" % where)
        lines.append("@MainActor func s%d()%s { _ = %s }" % (k, " async" if is_async else "", call))
        index[len(lines)] = (where, call)
    open(os.path.join(pkg, "Sources", target, "main.swift"), "w", encoding="utf-8").write("\n".join(lines) + "\n")
    return index
index = write("sweep", ["import %s" % umb])
groups = []
for line in open(os.path.join(root, "bibliotek/config.yaml"), encoding="utf-8"):
    m = re.match(r"^\s*- \{english: (\w+), modules:", line)
    if m: groups.append(m.group(1))
write("sweepcontrol", ["import %s" % g for g in groups])
with open(os.path.join(work, "sweep-index.tsv"), "w", encoding="utf-8") as f:
    for line, (where, call) in sorted(index.items()):
        f.write("%d\t%s\t%s\n" % (line, where, call))
reasons = ", ".join("%d %s" % (len(v), k) for k, v in sorted(unsynth.items()))
print("sweep: %d initializer wrappers can be called without a Yiddish label; %d calls synthesised; %d could not be (%s)"
      % (considered, len(calls), considered - len(calls), reasons or "none"))
with open(os.path.join(work, "sweep-counts.txt"), "w", encoding="utf-8") as f:
    f.write("%d %d\n" % (considered, len(calls)))
PYTHON

FAILURES=()
note_failure() { echo "FAIL: $1"; FAILURES+=("$1"); }

# first_error <log>: the first compiler error line of a build log, paths shortened to Sources/…
first_error() {
    local e
    e="$(grep -E '\.swift:[0-9]+:[0-9]+: error:' "$1" | sed 's#^.*/Sources/#Sources/#' | sort -u -t: -k1,1 -k2,2n | head -n 1)"
    if [ -z "$e" ] && grep -q 'Please submit a bug report' "$1"; then
        # A compiler crash: name what it was doing (the wrapper being inlined, the function it was compiling).
        e="swift-frontend crashed: $(grep -E '^[0-9]+\.[[:space:]]+While ' "$1" | sed 's/^[0-9]*\.[[:space:]]*//' | tail -n 2 | tr '\n' ' ')$(grep -E "^ for '" "$1" | head -n 2 | tr '\n' ' ')"
    fi
    printf '%s\n' "$e"
}
# 2a. The English calls alone (target englishcalls), warnings as errors.
if swift build --package-path "$PKG" --target englishcalls -Xswiftc -warnings-as-errors > "$WORK/english.log" 2>&1; then
    if grep -q 'warning:' "$WORK/english.log"; then
        grep 'warning:' "$WORK/english.log" | head -n 10
        note_failure "the English calls built with a warning"
    else
        echo "calls: the English calls compile with import $UMB (warnings as errors)"
    fi
else
    grep -E '\.swift:[0-9]+:[0-9]+: error:' "$WORK/english.log" | sed 's#^.*/Sources/#Sources/#' | sort -u -t: -k1,1 -k2,2n | head -n 40
    FIRST="$(first_error "$WORK/english.log")"
    [ -n "$FIRST" ] || { tail -n 30 "$WORK/english.log"; FIRST="(no error line; see the log above)"; }
    note_failure "the English calls do not compile with import $UMB: $FIRST"
fi
# 2c. Static members of classes through their Yiddish names (target classstatics, D-0058). A compiler crash is a
# failure of its own, named as such: it is neither a pass nor an ordinary diagnostic.
if swift build --package-path "$PKG" --target classstatics -Xswiftc -warnings-as-errors > "$WORK/classstatics.log" 2>&1; then
    if grep -q 'warning:' "$WORK/classstatics.log"; then
        grep 'warning:' "$WORK/classstatics.log" | head -n 10
        note_failure "the class-static calls built with a warning"
    else
        echo "calls: the static members of classes compile through their Yiddish names"
    fi
else
    FIRST="$(first_error "$WORK/classstatics.log")"
    [ -n "$FIRST" ] || { tail -n 30 "$WORK/classstatics.log"; FIRST="(no error line; see the log above)"; }
    case "$FIRST" in
        "swift-frontend crashed"*) note_failure "the compiler crashes on calls to static members of classes through their wrappers (D-0058): $FIRST" ;;
        *) note_failure "the class-static calls do not compile: $FIRST" ;;
    esac
fi
# 2b. The Yiddish calls and the program (target calls, which uses englishcalls): build, then run.
if swift build --package-path "$PKG" --product calls -Xswiftc -warnings-as-errors -Xswiftc -continue-building-after-errors > "$WORK/calls.log" 2>&1; then
    if grep -q 'warning:' "$WORK/calls.log"; then
        grep 'warning:' "$WORK/calls.log" | head -n 10
        note_failure "the calls program built with a warning"
    fi
    CBIN="$(swift build --package-path "$PKG" --show-bin-path 2>/dev/null)/calls"
    if RUN_OUT="$("$CBIN" 2>&1)"; then
        echo "$RUN_OUT"
    else
        echo "$RUN_OUT"
        note_failure "the calls program ran and reported a difference or an error: $(printf '%s\n' "$RUN_OUT" | tail -n 1)"
    fi
else
    grep -E '\.swift:[0-9]+:[0-9]+: error:' "$WORK/calls.log" | sed 's#^.*/Sources/#Sources/#' | sort -u -t: -k1,1 -k2,2n | head -n 60
    FIRST="$(first_error "$WORK/calls.log")"
    [ -n "$FIRST" ] || { tail -n 30 "$WORK/calls.log"; FIRST="(no error line; see the log above)"; }
    note_failure "the Yiddish calls (or the program) do not compile: $FIRST"
fi

# 3. The sweep and its control: errors are compared line by line.
swift build --package-path "$PKG" --target sweepcontrol -Xswiftc -continue-building-after-errors > "$WORK/control.log" 2>&1
swift build --package-path "$PKG" --target sweep -Xswiftc -continue-building-after-errors > "$WORK/sweep.log" 2>&1
python3 -I - "$WORK" <<'PYTHON'
import re, sys, os
work = sys.argv[1]
index = {}
for line in open(os.path.join(work, "sweep-index.tsv"), encoding="utf-8"):
    n, where, call = line.rstrip("\n").split("\t")
    index[int(n)] = (where, call)
def errors(log, target):
    out = {}
    for line in open(os.path.join(work, log), encoding="utf-8", errors="replace"):
        m = re.search(r"/Sources/%s/main\.swift:(\d+):\d+: error: (.*)" % target, line)
        if m:
            out.setdefault(int(m.group(1)), m.group(2))
    return out
control = errors("control.log", "sweepcontrol")
sweep = errors("sweep.log", "sweep")
# Lines of a function in the control file are the same as in the sweep file except for the import block.
offset = sum(1 for _ in open(os.path.join(work, "calls/Sources/sweepcontrol/main.swift"), encoding="utf-8")) - \
         sum(1 for _ in open(os.path.join(work, "calls/Sources/sweep/main.swift"), encoding="utf-8"))
control_lines = {n - offset for n in control}
new = sorted((n, msg) for n, msg in sweep.items() if n not in control_lines)
ambiguous = [x for x in new if "ambiguous" in x[1]]
print("sweep: %d calls; %d fail without the library too (synthesis, excluded); %d fail only with the library, %d of them ambiguous"
      % (len(index), len(control_lines & set(index)), len(new), len(ambiguous)))
for n, msg in new[:60]:
    where, call = index.get(n, ("?", "?"))
    print("  %s: %s -> %s" % (where, call, msg))
with open(os.path.join(work, "sweep-result.txt"), "w", encoding="utf-8") as f:
    f.write("%d\n" % len(new))
    if new:
        n, msg = new[0]
        f.write("%s: %s -> %s\n" % (index.get(n, ("?", "?"))[0], index.get(n, ("?", "?"))[1], msg))
PYTHON
if ! grep -q '/Sources/sweepcontrol/main.swift' "$WORK/control.log" && ! grep -q 'Build complete' "$WORK/control.log"; then
    tail -n 20 "$WORK/control.log"
    note_failure "the sweep control did not build or report diagnostics"
fi
if [ -s "$WORK/sweep-result.txt" ] && [ "$(head -n 1 "$WORK/sweep-result.txt")" != "0" ]; then
    note_failure "$(head -n 1 "$WORK/sweep-result.txt") label-free initializer calls fail only with import $UMB; first: $(sed -n 2p "$WORK/sweep-result.txt")"
fi
# The sweep's floors. Recorded at the W07.8 lock change (task 0105): today 87 wrappers considered and 11 calls
# synthesised; with D-0057 implemented (no wrapper of a disfavored original, no doubled declaration) 65 and 9.
# The floors leave room for selection and lexicon changes (about a fifth fewer wrappers, a third fewer calls)
# and fail a sweep that finds nothing.
SWEEP_MIN_CONSIDERED=50
SWEEP_MIN_SYNTHESISED=6
read -r SWEPT SYNTHESISED < "$WORK/sweep-counts.txt" 2>/dev/null || { SWEPT=0; SYNTHESISED=0; }
echo "sweep: floors: $SWEPT wrappers considered (at least $SWEEP_MIN_CONSIDERED), $SYNTHESISED calls synthesised (at least $SWEEP_MIN_SYNTHESISED)"
if [ "${SWEPT:-0}" -lt "$SWEEP_MIN_CONSIDERED" ]; then
    note_failure "the sweep considered $SWEPT initializer wrappers, fewer than its floor $SWEEP_MIN_CONSIDERED"
fi
if [ "${SYNTHESISED:-0}" -lt "$SWEEP_MIN_SYNTHESISED" ]; then
    note_failure "the sweep synthesised $SYNTHESISED calls, fewer than its floor $SWEEP_MIN_SYNTHESISED"
fi

# 4. D-0061 item 2 in the real library: @_disfavoredOverload exactly on the wrappers of disfavored originals and on the
# wrappers an English call can reach; no wrapper of an original that is both. Floors recorded at the task-0108 lock change:
# today 629 declarations (243 computed properties), 848 disfavored originals in 17 interfaces, 63 reachable wrappers;
# with D-0061 (the prototype) 691 (245), 848, 63, and 62 wrappers of disfavored originals. The last floor is the recorded
# count itself (review 15): D-0061 restores those 62, and a single one going missing fails; a larger selection may add
# more.
MIRROR_MIN_DECLARATIONS=550
MIRROR_MIN_PROPERTIES=200
MIRROR_MIN_ORIGINALS=700
MIRROR_MIN_REACHABLE=40
MIRROR_MIN_OF_DISFAVORED=62
SDK="$(xcrun --sdk macosx --show-sdk-path 2>/dev/null)" || SDK=""
[ -n "$SDK" ] || note_failure "cannot find the macOS SDK (xcrun --sdk macosx --show-sdk-path) to read the configured interfaces"
python3 -I - "$ROOT" "$UMB" "$SDK" "$WORK" <<'PYTHON'
import os, re, sys, glob
root, umb, sdk, work = sys.argv[1:5]
def rel(p): return os.path.relpath(p, root)
modules, interfaces = set(), []
for line in open(os.path.join(root, "bibliotek/config.yaml"), encoding="utf-8"):
    m = re.match(r"^\s*- \{english: (\w+), modules: \[([^\]]*)\]", line)
    if m:
        modules.add(m.group(1)); modules.update(x.strip() for x in m.group(2).split(",") if x.strip())
    m = re.match(r"^\s*- \{module: (\w+), (sdk|file): ([^}]+)\}", line)
    if m:
        interfaces.append(os.path.join(sdk, m.group(3).strip()) if m.group(2) == "sdk" else os.path.join(root, m.group(3).strip()))
modules.update(["Swift", "_Concurrency", "Foundation", "CoreFoundation", "ObjectiveC"])
def split_top(s):
    """Top-level comma-separated parts; the `>` of `->` closes nothing (review 15)."""
    out, depth, cur = [], 0, ""
    for i, ch in enumerate(s):
        if ch in "([<{": depth += 1
        if ch in ")]}" or (ch == ">" and (i == 0 or s[i - 1] != "-")): depth -= 1
        if ch == "," and depth == 0:
            out.append(cur.strip()); cur = ""
        else:
            cur += ch
    if cur.strip(): out.append(cur.strip())
    return out
def paren(s, i):
    depth = 0
    for j in range(i, len(s)):
        if s[j] == "(": depth += 1
        elif s[j] == ")":
            depth -= 1
            if depth == 0: return s[i + 1:j], j
    return None, None
def norm(t):
    t = re.sub(r"\b\w+::", "", t)
    t = re.sub(r"\b(?:%s)\." % "|".join(sorted(map(re.escape, modules))), "", t)
    t = re.sub(r"\b(?:__shared|__owned|borrowing|consuming|sending)\s+", "", t)
    return re.sub(r"\s+", "", t)
def strip_attrs(p):
    return re.sub(r"^(@[\w.:]+(<[^>]*>)?(\([^)]*\))?\s+)*", "", p)
def param_types(params):
    types = []
    for p in split_top(params):
        p2 = strip_attrs(p)
        if ":" not in p2: return None
        types.append(norm(p2.split(":", 1)[1].split(" = ")[0]))
    return types
def requirements(text):
    if not text: return frozenset()
    text = text.strip()
    if text.endswith("{"): text = text[:-1]
    return frozenset(norm(r) for r in split_top(text) if r.strip())
def where_of(line, after):
    m = re.search(r"\bwhere\b(.*)$", line[after + 1:])
    return m.group(1) if m else ""
def result_of(line, after):
    m = re.search(r"->\s*(.*?)\s*(?:\bwhere\b.*)?(?:\{\s*)?$", line[after + 1:])
    return norm(m.group(1)) if m else ""
def last_component(name):
    name = re.sub(r"<.*$", "", name)
    name = re.sub(r"\b\w+::", "", name)
    return name.split(".")[-1]
def is_function(t):
    t = re.sub(r"^(?:@\S+(?:\([^)]*\))?\s+|sending\s+|__owned\s+|__shared\s+)*", "", t.strip())
    if t.startswith("(") and t.endswith(")?"): t = t[1:-2]
    if not t.startswith("("): return False
    depth = 0
    for i, c in enumerate(t):
        if c in "(<[": depth += 1
        if c in ")]" or (c == ">" and (i == 0 or t[i - 1] != "-")): depth -= 1
        if depth == 0 and c == ")": return "->" in t[i + 1:]
    return False
def reachable_params(ps, english):
    """D-0061 item 2 (b): every parameter whose wrapper label differs from the English one has a default or is the
    last parameter and has a function type that is not an @autoclosure (task 0106, H2: an autoclosure takes no
    trailing closure). `ps` are parameter texts; `english` the English labels; the wrapper
    labels are the first word of each parameter text, without the colon of a parameter written with one name
    (`wrappedValue: Value`, D-0112)."""
    return all(
        e == "_" or strip_attrs(p).split()[0].rstrip(":") == e or re.search(r"\s=\s", strip_attrs(p)) is not None
        or (k == len(ps) - 1 and ":" in strip_attrs(p) and is_function(strip_attrs(p).split(":", 1)[1].split(" = ")[0])
            and "@autoclosure" not in strip_attrs(p).split(":", 1)[1])
        for k, (p, e) in enumerate(zip(ps, english)))

# The configured interfaces: every declaration marked @_disfavoredOverload (func, init, subscript, var).
disfavored, read = set(), 0
overloads = {}  # (context, name, labels) -> [(disfavored, reachable)] for every func, init and subscript read
for path in interfaces:
    if not os.path.isfile(path): continue
    read += 1
    pending, context, context_where = [], "", ""
    for line in open(path, encoding="utf-8", errors="replace"):
        s = line.rstrip("\n")
        cm = re.match(r"^(?:@\S+\s+|(?:public|open|final|indirect|nonisolated|package)\s+)*(struct|class|enum|protocol|actor|extension) ([\w.:]+)(.*)$", s)
        if cm:
            context = last_component(cm.group(2))
            wm = re.search(r"\bwhere\b(.*)$", cm.group(3)) if cm.group(1) == "extension" else None
            context_where = wm.group(1) if wm else ""
            pending = []; continue
        if s == "}": context, context_where = "", ""
        t = s.strip()
        if re.fullmatch(r"(@[^\s(]+(\([^)]*\))?\s*)+", t):
            pending.append(t); continue
        attrs_and = " ".join(pending) + " " + t
        vm = re.search(r"\bvar\s+(\w+)\s*:", t)
        dm = re.search(r"\b(func\s+(\w+)\s*(?:<[^()]*>)?\(|init[?!]?\s*(?:<[^()]*>)?\(|subscript\s*(?:<[^()]*>)?\()", t)
        if vm and not dm and "@_disfavoredOverload" in " ".join(pending) + " " + t[:vm.start()]:
            disfavored.add(("var", context, vm.group(1)))
        elif dm and re.search(r"\b(?:public|open)\b", t[:dm.start()] + " ".join(pending)) is not None or (dm and context):
            is_disfavored = "@_disfavoredOverload" in " ".join(pending) + " " + t[:dm.start()]
            params, close = paren(t, dm.end() - 1)
            if params is not None:
                name = dm.group(2) if dm.group(2) else ("init" if t[dm.start():].startswith("init") else "subscript")
                names = []
                for p in split_top(params):
                    words = strip_attrs(p).split(":")[0].split()
                    names.append(words[0] if words and (name != "subscript" or len(words) > 1) else "_")
                # An original's own reachability: its labels are English, so every labelled parameter counts
                # (`wrappedValue` stays English in the wrapper).
                ps = split_top(params)
                own = name in ("init", "subscript") and reachable_params(
                    ps, ["wrappedValue" if n == "wrappedValue" else ("_" if n == "_" else "\u0000")
                         for n in names])
                overloads.setdefault((context, name, tuple(names)), []).append((is_disfavored, own))
                types = param_types(params)
                if types is not None and is_disfavored:
                    disfavored.add((context, name, tuple(names), tuple(types),
                                    requirements(context_where) | requirements(where_of(t, close)), result_of(t, close)))
        pending = []

# The generated library: every forwarding declaration line.
decl_re = re.compile(r"^( {0}| {4})((?:@[^\s(]+(?:\([^)]*\))? )*)(?:public|open)\s+((?:[\w()]+\s+)*?)(func |init[?!]?[<(]|subscript[<(]|var )")
counts = {"declarations": 0, "var": 0, "with": 0, "reachable": 0, "of-disfavored": 0}
offenders = {"cannot read the parameters": [], "attribute misplaced or doubled": [], "attribute missing": [], "attribute without reason": [],
             "wrapper of a disfavored original reachable without a Yiddish label": []}
stray = []
for path in sorted(glob.glob(os.path.join(root, "Sources", umb, "**", "*.swift"), recursive=True)):
    lines = open(path, encoding="utf-8").read().split("\n")
    ext_type, ext_where = None, ""
    for n, line in enumerate(lines, 1):
        em = re.match(r"^extension (\S+)(?: where (.*) \{)?", line)
        if em: ext_type = em.group(1); ext_where = em.group(2) or ""; continue
        if line == "}": ext_type, ext_where = None, ""; continue
        m = decl_re.match(line)
        if "_disfavoredOverload" in line and not m: stray.append("%s:%d" % (rel(path), n))
        if not m or "typealias" in line: continue
        if m.group(1) == "" and ext_type is not None: continue
        where = "%s:%d" % (rel(path), n)
        counts["declarations"] += 1
        occurrences = line.count("@_disfavoredOverload")
        has = line.lstrip(" ").startswith("@_disfavoredOverload ") and occurrences == 1
        if occurrences and not has: offenders["attribute misplaced or doubled"].append(where)
        kind = m.group(4).strip()
        context = last_component(ext_type) if ext_type else ""
        body = [l.strip() for l in lines[n:n + 4]]
        reachable, original_disfavored = False, False
        if kind.startswith("var"):
            counts["var"] += 1
            name = None
            for b in body:
                bm = re.match(r"^(?:try )?(?:await )?(?:self|Self|[\w.:]+)?\.(\w+)$", b)
                # Task 0157 (D-0132 item 1): a static of `extension P where Self == T` forwards through
                # `let member = viaProtocol(.E)`.
                bm = bm or re.match(r"^let member = (?:try )?(?:await )?viaProtocol\(\.(\w+)\)$", b)
                if bm: name = bm.group(1); break
            if name is None: offenders["cannot read the parameters"].append(where + " (no forwarded property)")
            original_disfavored = name is not None and ("var", context, name) in disfavored
        else:
            i = line.index("(", m.end(4) - 1) if kind.startswith(("init", "subscript")) else line.index("(", line.index(kind) + len(kind))
            params, close = paren(line, i)
            call = next((b for b in body if b and not b.startswith("@_transparent get")), "")
            if kind.startswith("subscript"):
                call = next((b for b in body if re.match(r"^(?:try )?(?:await )?(?:self|Self|[\w.:]+)\[", b)), call)
                cm = re.search(r"\[(.*)\]$", call); name = "subscript"; args = cm.group(1) if cm else None
            else:
                cm = re.search(r"(?:\.|::)(\w+)\((.*)\)$", call); name = cm.group(1) if cm else None; args = cm.group(2) if cm else None
            types = param_types(params) if params is not None else None
            english = [a.split(":", 1)[0].strip() if re.match(r"^\w+\s*:", a) else "_" for a in split_top(args)] if args is not None else None
            ps = split_top(params) if params is not None else None
            if args is None or name is None or types is None or len(english) != len(ps):
                offenders["cannot read the parameters"].append(where)
            else:
                if kind.startswith(("init", "subscript")):
                    reachable = reachable_params(ps, english)
                key = (context, name, tuple(english), tuple(types),
                       requirements(ext_where) | requirements(where_of(line, close)), result_of(line, close))
                original_disfavored = key in disfavored
        counts["reachable"] += reachable
        counts["of-disfavored"] += original_disfavored
        counts["with"] += has
        if original_disfavored and reachable:
            offenders["wrapper of a disfavored original reachable without a Yiddish label"].append(where)
        elif (original_disfavored or reachable) and not has and not occurrences:
            offenders["attribute missing"].append(where + (" (original disfavored)" if original_disfavored else " (reachable without a Yiddish label)"))
        elif has and not (original_disfavored or reachable):
            offenders["attribute without reason"].append(where)
# The manifest (review 15): an `unsupported-feature` symbol whose interface overloads are all disfavored must have only
# overloads reachable without a Yiddish label (the 22-class); a selected symbol whose overloads are all disfavored and
# reachable must be `unsupported-feature`, not wrapped. Only Swift and file interfaces are read (Clang parts are not), so
# a symbol is judged only when every overload read is disfavored.
item = re.compile(r'^\s*- \{namespace: "([^"]*)", english: "([^"]*)"(?:, yiddish: "[^"]*")?, (?:kind: (\w+)|reason: ([\w-]+))')
groups_seen = set()
for line in open(os.path.join(root, "bibliotek/config.yaml"), encoding="utf-8"):
    gm = re.match(r"^\s*- \{english: (\w+), modules:", line)
    if gm: groups_seen.add(gm.group(1))
def manifest_key(namespace, english):
    parts = namespace.split(".")
    context = parts[-1] if len(parts) > 1 else ""
    sm = re.fullmatch(r"([^()]*)\((.*)\)", english)
    if not sm: return None
    return (context, sm.group(1), tuple(x for x in sm.group(2).split(":")[:-1]))
class22, unsupported_disfavored = 0, 0
for line in open(os.path.join(root, "bibliotek/manifest.yaml"), encoding="utf-8"):
    mm = item.match(line)
    if not mm: continue
    key = manifest_key(mm.group(1), mm.group(2))
    if key is None or key not in overloads: continue
    found = overloads[key]
    if not all(d for d, _ in found): continue
    all_reachable = all(r for _, r in found)
    where = "%s %s" % (mm.group(1), mm.group(2))
    if mm.group(4) == "unsupported-feature":
        unsupported_disfavored += 1
        if not all_reachable:
            offenders.setdefault("a disfavored original that needs a Yiddish label is listed unsupported-feature", []).append(where)
        else:
            class22 += 1
    elif mm.group(3) is not None and all_reachable:
        offenders.setdefault("wrapped although every original read is disfavored and reachable without a Yiddish label", []).append(where)
offenders.setdefault("a disfavored original that needs a Yiddish label is listed unsupported-feature", [])
offenders.setdefault("wrapped although every original read is disfavored and reachable without a Yiddish label", [])
print("mirror: manifest: %d unsupported-feature symbols whose every original read is disfavored, %d of them reachable without a Yiddish label (the 22-class, D-0061 item 2)"
      % (unsupported_disfavored, class22))
with open(os.path.join(work, "mirror-result.txt"), "w", encoding="utf-8") as f:
    f.write("%d %d %d %d %d %d %d\n" % (counts["declarations"], counts["var"], counts["with"], counts["reachable"],
                                        counts["of-disfavored"], len(disfavored), read))
    for k, v in offenders.items():
        f.write("%s\t%d\t%s\n" % (k, len(v), "; ".join(v[:5])))
    f.write("attribute on a line that declares nothing\t%d\t%s\n" % (len(stray), "; ".join(stray[:5])))
print("mirror: %d forwarding declarations in Sources/%s (%d computed properties); %d carry @_disfavoredOverload; %d reachable without a Yiddish label; %d wrap a disfavored original"
      % (counts["declarations"], umb, counts["var"], counts["with"], counts["reachable"], counts["of-disfavored"]))
print("mirror: %d disfavored originals in %d interface files read" % (len(disfavored), read))
for k, v in list(offenders.items()) + [("attribute on a line that declares nothing", stray)]:
    print("mirror: %d %s%s" % (len(v), k, (": " + "; ".join(v[:8])) if v else ""))
PYTHON
if [ -s "$WORK/mirror-result.txt" ]; then
    read -r M_DECL M_VAR M_WITH M_REACH M_OFDIS M_ORIG M_READ < "$WORK/mirror-result.txt"
    echo "mirror: floors: $M_DECL declarations (at least $MIRROR_MIN_DECLARATIONS), $M_VAR computed properties (at least $MIRROR_MIN_PROPERTIES), $M_ORIG disfavored originals in $M_READ interfaces (at least $MIRROR_MIN_ORIGINALS), $M_REACH reachable wrappers (at least $MIRROR_MIN_REACHABLE), $M_OFDIS wrappers of disfavored originals (at least $MIRROR_MIN_OF_DISFAVORED)"
    [ "$M_DECL" -ge "$MIRROR_MIN_DECLARATIONS" ] || note_failure "the D-0061 scan found $M_DECL forwarding declarations, fewer than its floor $MIRROR_MIN_DECLARATIONS"
    [ "$M_VAR" -ge "$MIRROR_MIN_PROPERTIES" ] || note_failure "the D-0061 scan found $M_VAR computed properties, fewer than its floor $MIRROR_MIN_PROPERTIES"
    [ "$M_ORIG" -ge "$MIRROR_MIN_ORIGINALS" ] || note_failure "the D-0061 scan read $M_ORIG disfavored originals, fewer than its floor $MIRROR_MIN_ORIGINALS"
    [ "$M_REACH" -ge "$MIRROR_MIN_REACHABLE" ] || note_failure "the D-0061 scan found $M_REACH wrappers an English call can reach, fewer than its floor $MIRROR_MIN_REACHABLE"
    [ "$M_OFDIS" -ge "$MIRROR_MIN_OF_DISFAVORED" ] || note_failure "only $M_OFDIS wrappers of disfavored originals exist, fewer than $MIRROR_MIN_OF_DISFAVORED (D-0061 item 2: a disfavored original that needs a Yiddish label is wrapped)"
    while IFS=$'\t' read -r WHAT COUNT FIRST; do
        [ "$COUNT" = "0" ] || note_failure "D-0061 item 2 in Sources/$UMB and the manifest: $WHAT: $COUNT; first: $FIRST"
    done < <(tail -n +2 "$WORK/mirror-result.txt")
else
    note_failure "the D-0061 scan of Sources/$UMB did not run"
fi

# 5. A Yiddish call accepts what its English twin accepts (G1) and ranks as it does (G2), compiled against the library
# the steps above built.
BINP="$(swift build --package-path "$PKG" --show-bin-path 2>/dev/null)"
SWIFTC=(xcrun swiftc -swift-version 6 -target arm64-apple-macosx27.0 -I "$BINP")
if "${SWIFTC[@]}" -parse-as-library -c "$PKG/probes/Sendable.swift" -o "$WORK/Sendable.o" > "$WORK/sendable.log" 2>&1; then
    echo "calls: a non-Sendable closure value is accepted by the Yiddish Button actions as by the English ones"
else
    grep -E '\.swift:[0-9]+:[0-9]+: error:' "$WORK/sendable.log" | sed 's#^.*/probes/#probes/#' | head -n 10
    FIRST="$(first_error "$WORK/sendable.log")"
    [ -n "$FIRST" ] || { tail -n 20 "$WORK/sendable.log"; FIRST="(no error line; see the log above)"; }
    note_failure "a Yiddish call refuses an argument its English twin accepts (D-0061 item 1, language mode): ${FIRST//$PKG\//}"
fi
if "${SWIFTC[@]}" -parse-as-library -dump-ast "$PKG/probes/Ranking.swift" > "$WORK/ranking.ast" 2> "$WORK/ranking.log"; then
    python3 -I - "$PKG/probes/Ranking.swift" "$WORK/ranking.ast" "$WORK" <<'PYTHON'
import re, sys, os
src, ast, work = sys.argv[1:4]
expected = {}
for n, line in enumerate(open(src, encoding="utf-8"), 1):
    m = re.search(r"// first: (\w+)\s*$", line)
    if m: expected[n] = m.group(1)
found = {}
for line in open(ast, encoding="utf-8", errors="replace"):
    m = re.search(r'type="([^"]*)" location=[^ ]*Ranking\.swift:(\d+):', line)
    if not m or "decl=" not in line: continue
    t, n = m.group(1), int(m.group(2))
    fm = re.search(r"\) -> \((LocalizedStringKey|LocalizedStringResource|String|Substring)[,)]", t)
    if n in expected and fm and n not in found: found[n] = fm.group(1)
wrong = ["line %d: %s, expected %s" % (n, found.get(n, "nothing found"), e) for n, e in sorted(expected.items()) if found.get(n) != e]
open(os.path.join(work, "ranking-result.txt"), "w", encoding="utf-8").write("%d %d\n%s\n" % (len(expected), len(wrong), "; ".join(wrong[:4])))
print("ranking: %d calls, %d resolve as their English twins do%s" % (len(expected), len(expected) - len(wrong), ("; differ: " + "; ".join(wrong)) if wrong else ""))
PYTHON
    { read -r R_ALL R_WRONG; read -r R_FIRST; } < "$WORK/ranking-result.txt"
    [ "${R_ALL:-0}" -ge 14 ] || note_failure "the ranking probe has $R_ALL marked calls, fewer than its 14"
    [ "${R_WRONG:-1}" = "0" ] || note_failure "$R_WRONG Yiddish or English calls rank differently than expected (D-0061 item 2); first: $R_FIRST"
else
    grep -E '\.swift:[0-9]+:[0-9]+: error:' "$WORK/ranking.log" | sed 's#^.*/probes/#probes/#' | head -n 10
    FIRST="$(first_error "$WORK/ranking.log")"
    [ -n "$FIRST" ] || { tail -n 20 "$WORK/ranking.log"; FIRST="(no error line; see the log above)"; }
    note_failure "the ranking probe does not compile (D-0061 item 2: a disfavored original that needs a Yiddish label is wrapped): ${FIRST//$PKG\//}"
fi

# 6. English code resolves to the same declarations with and without the library (D-0061 item 3).
ENGLISH_MIN_DECLS=2000
# Per app (review 15): today cli 2128, viewer 2666, charts 7253, swiftdata 7389, swiftui 11071 references; a crash that
# prints no error line gives two empty lists, which would compare equal.
ENGLISH_MIN_APP_DECLS=1000
ENGLISH_APPS="charts cli swiftdata swiftui viewer"
MODE_A="${GIKH_MODE_A_DIR:-$ROOT/.mode-a}"
compare_english() {  # <name> <directory of .swift files>: -dump-ast without and with the library, decl= lists compared
    local name="$1" dir="$2" w="$WORK/english-$1" lib
    mkdir -p "$w/without" "$w/with"
    (cd "$dir" && find . -name '*.swift' -not -path '*/.build/*' -print0 | sort -z | xargs -0 -I{} sh -c 'mkdir -p "$1/$(dirname "$2")" && cp "$2" "$1/$2"' _ "$w/without" {}) \
        || { note_failure "cannot copy the English sources of $name"; return; }
    (cd "$w/without" && find . -name '*.swift' -print0 | xargs -0 -I{} sh -c 'mkdir -p "$1/$(dirname "$2")" && { cat "$2"; printf "\nimport %s\n" "$3"; } > "$1/$2"' _ "$w/with" {} "$UMB")
    lib="-parse-as-library"; [ -n "$(find "$w/without" -name main.swift)" ] && lib=""
    for v in without with; do
        # With several files swiftc writes the dumps to standard error, with one to standard output: both are kept.
        (cd "$w/$v" && find . -name '*.swift' -print0 | sort -z | xargs -0 "${SWIFTC[@]}" $lib -dump-ast -module-name App > "$w/$v.ast" 2>&1)
        grep -E '\.swift:[0-9]+:[0-9]+: error:' "$w/$v.ast" > "$w/$v.err"
        grep -o 'decl="[^"]*"' "$w/$v.ast" | sed -E 's/@[^ "]*:[0-9]+:[0-9]+//g' | sort > "$w/$v.decls"
    done
    local errors decls
    errors=$(( $(wc -l < "$w/without.err") + $(wc -l < "$w/with.err") ))
    decls=$(wc -l < "$w/without.decls" | tr -d ' ')
    if [ "$errors" -ne 0 ]; then
        cat "$w/with.err" "$w/without.err" | head -n 5
        note_failure "the English sources of $name do not compile with -dump-ast ($errors errors)"
    elif ! cmp -s "$w/without.decls" "$w/with.decls"; then
        diff "$w/without.decls" "$w/with.decls" | head -n 10
        note_failure "the English sources of $name resolve to other declarations with import $UMB ($(diff "$w/without.decls" "$w/with.decls" | grep -c '^[<>]') differing references)"
    fi
    echo "english: $name: $decls resolved references compared with and without import $UMB"
    ENGLISH_LAST=$decls
}
ENGLISH_LAST=0
compare_english sample "$PKG/samples/English"
[ "$ENGLISH_LAST" -ge "$ENGLISH_MIN_DECLS" ] || note_failure "the committed English sample gave $ENGLISH_LAST references, fewer than its floor $ENGLISH_MIN_DECLS"
APPS_FOUND=0
for app in $ENGLISH_APPS; do
    if [ -d "$MODE_A/$app/Sources" ]; then
        APPS_FOUND=$((APPS_FOUND + 1))
        compare_english "$app" "$MODE_A/$app/Sources"
        [ "$ENGLISH_LAST" -ge "$ENGLISH_MIN_APP_DECLS" ] \
            || note_failure "the English sources of $app gave $ENGLISH_LAST references, fewer than the per-app floor $ENGLISH_MIN_APP_DECLS"
    elif [ -d "$MODE_A" ]; then
        note_failure "$MODE_A exists but has no $app/Sources: the five apps' English sources are incomplete"
    fi
done
if [ "$APPS_FOUND" -eq 0 ]; then
    if [ -n "${GIKH_SAVE_EVIDENCE:-}" ]; then
        note_failure "GIKH_SAVE_EVIDENCE is set but the five apps' English sources are missing ($MODE_A): an evidence run must compare them"
    else
        echo "english: the five apps' Mode A sources were NOT compared ($MODE_A does not exist; set GIKH_MODE_A_DIR); only the committed sample was"
    fi
fi

if [ "${#FAILURES[@]}" -gt 0 ]; then
    fail "W07.8 failed (${#FAILURES[@]} failures); first failure: ${FAILURES[0]}"
fi
echo "W07.8: English calls compile and resolve to the originals with $UMB imported, the Yiddish calls compile, give the same values and rank as their English twins, no label-free initializer call becomes ambiguous ($SWEPT wrappers, $SYNTHESISED calls), @_disfavoredOverload is exactly where D-0061 puts it, and English code resolves to the same declarations with and without the library"
