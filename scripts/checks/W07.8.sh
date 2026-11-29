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
#  4. D-0057 item 1 in the real library, by its own scanner (not gikh bridge --forms): every forwarding declaration
#     line in Sources/<umbrella>/** (every non-alias member of an extension and every top-level function: func,
#     init, subscript, var) starts, after its indentation, with `@_disfavoredOverload ` and has it exactly once; no
#     other line has the attribute; and no wrapper forwards to an original that the configured interfaces declare
#     `@_disfavoredOverload` (same type, name, labels, parameter types, requirements and result), for such a
#     wrapper must not exist.
# Every step runs; the check fails at the end with the first failure. GIKH_SPIKES_DIR (default $ROOT/Spikes) names the
# directory holding bibliotek-calls, as in W07.2.sh.
set -u
fail() { echo "$1"; exit 1; }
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
                     ("ClassStatics.swift.in", "Sources/classstatics/ClassStatics.swift")]:
    template = open(os.path.join(pkg, "templates", name), encoding="utf-8").read()
    missing = []
    resolved = re.sub(r"\{\{([TNL]) ([^{}]*)\}\}", resolve, template)
    if missing:
        die("templates/%s uses %d symbols that bibliotek/manifest.yaml does not wrap: %s"
            % (name, len(missing), "; ".join(sorted(set(missing)))))
    if "{{" in resolved:
        die("an unresolved {{ token is left in templates/%s" % name)
    tokens = len(re.findall(r"\{\{[TNL] ", template))
    open(os.path.join(pkg, target), "w", encoding="utf-8").write(resolved)
    print("calls: templates/%s: %d tokens resolved from bibliotek/manifest.yaml" % (name, tokens))

# The sweep.
def split_params(s):
    out, depth, cur = [], 0, ""
    for ch in s:
        if ch in "([<{": depth += 1
        if ch in ")]>}": depth -= 1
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

# 4. D-0057 item 1 in the real library: every forwarding declaration line carries one leading @_disfavoredOverload,
# and no wrapper of a disfavored original exists.
SDK="$(xcrun --sdk macosx --show-sdk-path 2>/dev/null)" || SDK=""
[ -n "$SDK" ] || note_failure "cannot find the macOS SDK (xcrun --sdk macosx --show-sdk-path) to read the configured interfaces"
python3 -I - "$ROOT" "$UMB" "$SDK" "$WORK" <<'PYTHON'
import os, re, sys, glob
root, umb, sdk, work = sys.argv[1:5]
def rel(p): return os.path.relpath(p, root)
# Module names of the configuration, for normalising qualified types.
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
    out, depth, cur = [], 0, ""
    for ch in s:
        if ch in "([<{": depth += 1
        if ch in ")]>}": depth -= 1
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
def param_types(params, drop_first_two_names):
    types = []
    for p in split_top(params):
        p2 = re.sub(r"^(@[\w.:]+(<[^>]*>)?(\([^)]*\))?\s+)*", "", p)
        if ":" not in p2: return None
        t = p2.split(":", 1)[1].split(" = ")[0]
        types.append(norm(t))
    return types
def requirements(text):
    """The set of normalised requirements of a `where` clause (empty for none)."""
    if not text: return frozenset()
    text = text.strip()
    if text.endswith("{"): text = text[:-1]
    return frozenset(norm(r) for r in split_top(text) if r.strip())
def where_of(line, after):
    """The member's own `where` clause after position `after` (the closing parenthesis of its parameters)."""
    rest = line[after + 1:]
    m = re.search(r"\bwhere\b(.*)$", rest)
    return m.group(1) if m else ""
def result_of(line, after):
    """The normalised result type after the parameters' closing parenthesis (empty for none)."""
    rest = line[after + 1:]
    m = re.search(r"->\s*(.*?)\s*(?:\bwhere\b.*)?(?:\{\s*)?$", rest)
    return norm(m.group(1)) if m else ""
def last_component(name):
    name = re.sub(r"<.*$", "", name)
    name = re.sub(r"\b\w+::", "", name)
    return name.split(".")[-1]

# 4a. Every forwarding declaration line of the generated library: exactly one leading @_disfavoredOverload.
decl_re = re.compile(r"^( {0}| {4})((?:@[^\s(]+(?:\([^)]*\))? )*)(?:public|open)\s+((?:[\w()]+\s+)*?)(func |init[?!]?[<(]|subscript[<(]|var )")
offenders, declarations, stray, wrappers = [], 0, [], []
for path in sorted(glob.glob(os.path.join(root, "Sources", umb, "**", "*.swift"), recursive=True)):
    lines = open(path, encoding="utf-8").read().split("\n")
    ext_type, ext_where = None, ""
    for n, line in enumerate(lines, 1):
        em = re.match(r"^extension (\S+)(?: where (.*) \{)?", line)
        if em: ext_type = em.group(1); ext_where = em.group(2) or ""; continue
        if line == "}": ext_type, ext_where = None, ""; continue
        if "_disfavoredOverload" in line and not decl_re.match(line):
            stray.append("%s:%d" % (rel(path), n))
        m = decl_re.match(line)
        if not m or "typealias" in line: continue
        if m.group(1) == "" and ext_type is not None: continue
        declarations += 1
        count = line.count("@_disfavoredOverload")
        if count != 1 or not line.lstrip(" ").startswith("@_disfavoredOverload "):
            offenders.append("%s:%d (%d)" % (rel(path), n, count))
        # For 4b: the English member it forwards to, its labels and parameter types.
        kind = m.group(4).strip()
        if kind.startswith("var"): continue
        body = next((l.strip() for l in lines[n:n + 3] if l.strip() and not l.strip().startswith("@_transparent get")), "")
        if kind.startswith("subscript"):
            body = next((l.strip() for l in lines[n:n + 4] if l.strip().startswith(("self[", "Self[", "try self[", "try await self["))), body)
        i = line.index("(", m.end(4) - 1 if kind.startswith(("init", "subscript")) else line.index(kind) + len(kind))
        params, close = paren(line, i)
        if params is None: continue
        types = param_types(params, True)
        reqs = requirements(ext_where) | requirements(where_of(line, close))
        result = result_of(line, close)
        if kind.startswith("subscript"):
            cm = re.search(r"\[(.*)\]$", body); name = "subscript"; args = cm.group(1) if cm else None
        else:
            cm = re.search(r"(?:\.|::)(\w+)\((.*)\)$", body); name = cm.group(1) if cm else None; args = cm.group(2) if cm else None
        if args is None or name is None or types is None: continue
        labels = [a.split(":", 1)[0].strip() if re.match(r"^\w+\s*:", a) else "_" for a in split_top(args)]
        wrappers.append(((last_component(ext_type) if ext_type else ""), name, tuple(labels), tuple(types), reqs, result, "%s:%d" % (rel(path), n)))
# 4b. Disfavored originals in the configured interfaces (the Clang parts are synthesised by gikh, not read here).
disfavored, read = set(), 0
for path in interfaces:
    if not os.path.isfile(path): continue
    read += 1
    pending, context, context_where = [], "", ""
    for line in open(path, encoding="utf-8", errors="replace"):
        s = line.rstrip("\n")
        cm = re.match(r"^(?:@\S+\s+)*(?:public |open |final |indirect )*(struct|class|enum|protocol|actor|extension) ([\w.:]+)(.*)$", s)
        if cm:
            context = last_component(cm.group(2))
            wm = re.search(r"\bwhere\b(.*)$", cm.group(3)) if cm.group(1) == "extension" else None
            context_where = wm.group(1) if wm else ""
            pending = []; continue
        if s == "}": context, context_where = "", ""
        t = s.strip()
        if re.fullmatch(r"(@[^\s(]+(\([^)]*\))?\s*)+", t):
            pending.append(t); continue
        dm = re.search(r"\b(func\s+(\w+)\s*(?:<[^()]*>)?\(|init[?!]?\s*(?:<[^()]*>)?\(|subscript\s*(?:<[^()]*>)?\()", t)
        if dm:
            attrs = " ".join(pending) + " " + t[:dm.start()]
            if "@_disfavoredOverload" in attrs:
                params, close = paren(t, dm.end() - 1)
                if params is not None:
                    names = []
                    for p in split_top(params):
                        p2 = re.sub(r"^(@[\w.:]+(<[^>]*>)?(\([^)]*\))?\s+)*", "", p)
                        names.append(p2.split()[0].rstrip(":") if p2 else "_")
                    name = dm.group(2) if dm.group(2) else ("init" if t[dm.start():].startswith("init") else "subscript")
                    labels = tuple(names) if name != "subscript" else tuple(x if len(re.sub(r"^(@\S+\s+)*", "", p).split(":")[0].split()) > 1 else "_" for x, p in zip(names, split_top(params)))
                    types = param_types(params, False)
                    if types is not None:
                        disfavored.add((context, name, labels, tuple(types),
                                        requirements(context_where) | requirements(where_of(t, close)), result_of(t, close)))
        pending = []
wrapped_disfavored = [w[6] for w in wrappers if w[:6] in disfavored]
with open(os.path.join(work, "attribute-result.txt"), "w", encoding="utf-8") as f:
    f.write("%d\n%d\n%d\n" % (len(offenders), len(stray), len(wrapped_disfavored)))
    f.write("; ".join(offenders[:5]) + "\n" + "; ".join(stray[:5]) + "\n" + "; ".join(wrapped_disfavored[:5]) + "\n")
print("attribute: %d forwarding declarations in Sources/%s; %d without exactly one leading @_disfavoredOverload; %d stray attribute lines"
      % (declarations, umb, len(offenders), len(stray)))
print("attribute: %d disfavored originals in %d interface files read; %d wrappers forward to one of them (D-0057 item 1: none may exist)"
      % (len(disfavored), read, len(wrapped_disfavored)))
for o in offenders[:10]: print("  no leading @_disfavoredOverload: %s" % o)
for o in stray[:10]: print("  @_disfavoredOverload not on a declaration line: %s" % o)
for o in wrapped_disfavored[:10]: print("  wrapper of a disfavored original: %s" % o)
PYTHON
if [ -s "$WORK/attribute-result.txt" ]; then
    { read -r NOATTR; read -r STRAY; read -r WRAPDIS; read -r NOATTR1; read -r STRAY1; read -r WRAPDIS1; } < "$WORK/attribute-result.txt"
    [ "$NOATTR" = "0" ] || note_failure "$NOATTR forwarding declarations in Sources/$UMB lack exactly one leading @_disfavoredOverload (D-0057 item 1); first: $NOATTR1"
    [ "$STRAY" = "0" ] || note_failure "$STRAY lines in Sources/$UMB carry @_disfavoredOverload elsewhere than at the start of a declaration line; first: $STRAY1"
    [ "$WRAPDIS" = "0" ] || note_failure "$WRAPDIS wrappers in Sources/$UMB forward to an original that is itself @_disfavoredOverload (D-0057 item 1: no such wrapper); first: $WRAPDIS1"
else
    note_failure "the D-0057 item 1 scan of Sources/$UMB did not run"
fi

if [ "${#FAILURES[@]}" -gt 0 ]; then
    fail "W07.8 failed (${#FAILURES[@]} failures); first failure: ${FAILURES[0]}"
fi
echo "W07.8: English calls compile and resolve to the originals with $UMB imported, the Yiddish calls compile and give the same values, no label-free initializer call becomes ambiguous ($SWEPT wrappers, $SYNTHESISED calls), and every forwarding declaration is @_disfavoredOverload"
