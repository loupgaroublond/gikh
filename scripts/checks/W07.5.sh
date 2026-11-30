#!/usr/bin/env bash
# name: every symbol the examples use is wrapped or has a fallback task
# Plan: docs/w07-test-plan.md §7.2 (criterion W07.5). (1) the selection is not empty and covers every example framework group;
# (2) PROVISIONAL, until W08: every type name in backticks in .mode-a/*/SYMBOLS.md is a selected English name (skipped with
# a notice when .mode-a/ is absent); (3) `gikh bridge --coverage` exits 0, and an independent check of the manifest: every
# selected symbol is an entry, or unwrapped as no-rename-needed, or unwrapped with a fallback class whose task file
# tasks/<id>-*.md has kind = "fallback"; every class used by an entry has such a task.
# AT W08 (docs/tooling.md §3.8) step 2 is replaced, see the block between "W08-REPLACE-BEGIN" and "W08-REPLACE-END".
set -u
fail() { echo "$1"; exit 1; }
ROOT="${GIKH_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
cd "$ROOT" || fail "cannot enter $ROOT"
WORK="$(mktemp -d)" || fail "cannot create a temporary directory"
trap 'rm -rf "${WORK:?}"' EXIT
# Builds the root package with warnings as errors and finds the gikh executable.
build_gikh() {
    swift build -Xswiftc -warnings-as-errors > "$WORK/build.log" 2>&1 \
        || { tail -n 25 "$WORK/build.log"; fail "swift build -Xswiftc -warnings-as-errors failed in the root package"; }
    GBIN="$(swift build --show-bin-path 2>/dev/null)" || fail "cannot find the build products directory"
    [ -x "$GBIN/gikh" ] || fail "the gikh executable was not built at $GBIN/gikh"
}
# bridge <args...>: runs `gikh bridge <args...>` in the current directory. The
# output is in BRIDGE_OUT and printed; a non-zero exit fails the check.
bridge() {
    BRIDGE_OUT="$("$GBIN/gikh" bridge "$@" 2>&1)"
    local status=$?
    printf '%s\n' "$BRIDGE_OUT" | tail -n 40
    if [ "$status" -ne 0 ]; then
        case "$BRIDGE_OUT" in
            *"unknown command"*) fail "gikh has no 'bridge' subcommand yet (gikh bridge $* printed: unknown command)" ;;
        esac
        fail "gikh bridge $* failed (exit $status)"
    fi
}
# bridge_expect_failure <args...>: the same command must exit non-zero (not 64, usage).
bridge_expect_failure() {
    BRIDGE_OUT="$("$GBIN/gikh" bridge "$@" 2>&1)"
    BRIDGE_STATUS=$?
}
# run_suite <N>: the locked suite W07_<N>_ ran at least one test and all passed.
run_suite() {
    local n="$1" output status count
    output="$(swift test --filter "\\.W07_${n}_" -Xswiftc -warnings-as-errors 2>&1)"
    status=$?
    echo "$output" | tail -n 60
    [ "$status" -eq 0 ] || fail "the W07_${n}_ tests failed or crashed (swift test exit $status)"
    count="$(echo "$output" | sed -n 's/.*Test run with \([0-9][0-9]*\) tests\{0,1\} .*passed.*/\1/p' | tail -n 1)"
    [ -n "$count" ] || fail "could not read the test count from swift test output"
    [ "$count" -gt 0 ] || fail "no W07_${n}_ test ran"
    echo "$count W07_${n}_ tests ran and passed"
}

for f in bibliotek/config.yaml bibliotek/selection.yaml bibliotek/manifest.yaml; do
    [ -s "$f" ] || fail "$f does not exist or is empty (the W07 generator inputs and manifest are missing)"
done
[ -d tasks ] || fail "tasks/ does not exist"
MODE_A="${GIKH_MODE_A_DIR:-$ROOT/.mode-a}"

# 1. The selection is not empty and holds symbols of every example framework group.
python3 -I - bibliotek/selection.yaml <<'PYTHON' || exit 1
import re, sys, os, glob, unicodedata
def die(msg):
    print(msg); sys.exit(1)
def split_top(s):
    parts, depth, q, cur, i = [], 0, False, "", 0
    while i < len(s):
        c = s[i]
        if q:
            cur += c
            if c == "\\" and i + 1 < len(s):
                cur += s[i + 1]; i += 1
            elif c == '"':
                q = False
        elif c == '"':
            q = True; cur += c
        elif c in "[{":
            depth += 1; cur += c
        elif c in "]}":
            depth -= 1; cur += c
        elif c == "," and depth == 0:
            parts.append(cur.strip()); cur = ""
        else:
            cur += c
        i += 1
    if cur.strip():
        parts.append(cur.strip())
    return parts
def scalar(v):
    v = v.strip()
    if len(v) >= 2 and v[0] == '"' and v[-1] == '"':
        return v[1:-1].replace('\\"', '"').replace("\\\\", "\\")
    return v
def value(v):
    v = v.strip()
    if v.startswith("["):
        return [scalar(x) for x in split_top(v[1:-1])]
    return scalar(v)
def item(line):
    """One flow-style list item `  - {k: v, ...}` as a dict, or None."""
    m = re.match(r"^\s*- \{(.*)\}\s*$", line)
    if not m:
        return None
    d = {}
    for p in split_top(m.group(1)):
        k, sep, v = p.partition(": ")
        if not sep:
            die("cannot parse the item %r" % line)
        d[k.strip()] = value(v)
    return d
def sections(path):
    """A file of top-level `key:` lines: {key: (inline value, [list-item lines])}."""
    out, cur = {}, None
    for raw in open(path, encoding="utf-8").read().split("\n"):
        if raw.startswith("#") or raw.strip() == "":
            continue
        m = re.match(r"^([A-Za-z][A-Za-z0-9]*):[ ]?(.*)$", raw)
        if m and not raw.startswith(" "):
            cur = m.group(1)
            out[cur] = (m.group(2).strip(), [])
        elif cur is not None:
            out[cur][1].append(raw)
    return out
def items(sec, key):
    if key not in sec:
        return []
    r = []
    for line in sec[key][1]:
        d = item(line)
        if d is not None:
            r.append(d)
    return r
def load_manifest(path):
    s = sections(path)
    for k in ("format", "inputs", "modules", "umbrella", "entries"):
        if k not in s:
            die("%s has no top-level key %s" % (path, k))
    inputs = []
    for line in s["inputs"][1]:
        m = re.match(r'^\s*- "(.*)"\s*$', line)
        if m:
            inputs.append(m.group(1))
    return {
        "inputs": inputs,
        "modules": items(s, "modules"),
        "umbrella": scalar(s["umbrella"][0]),
        "fallbackTasks": items(s, "fallbackTasks"),
        "entries": items(s, "entries"),
        "unwrapped": items(s, "unwrapped"),
    }
def load_config(path):
    s = sections(path)
    for k in ("groups", "interfaces", "umbrella", "fallbackTasks"):
        if k not in s:
            die("%s has no top-level key %s" % (path, k))
    return {
        "umbrella": scalar(s["umbrella"][0]),
        "groups": items(s, "groups"),
        "interfaces": items(s, "interfaces"),
        "fallbackTasks": items(s, "fallbackTasks"),
    }
def load_selection(path):
    s = sections(path)
    if "symbols" not in s:
        die("%s has no top-level key symbols" % path)
    return items(s, "symbols")
def nfc(s):
    return unicodedata.normalize("NFC", s)
def fallback_task_ok(task_id):
    """tasks/<id>-*.md exists and its front matter has kind = "fallback"."""
    files = sorted(glob.glob("tasks/%s-*.md" % task_id))
    if not files:
        return "no tasks/%s-*.md file" % task_id
    text = open(files[0], encoding="utf-8").read()
    m = re.match(r"^\+\+\+\n(.*?)\n\+\+\+\n", text, re.S)
    if not m or not re.search(r'^kind\s*=\s*"fallback"\s*$', m.group(1), re.M):
        return '%s does not have kind = "fallback"' % files[0]
    return None
sel = load_selection(sys.argv[1])
if not sel:
    die("bibliotek/selection.yaml selects no symbol")
need = ["Swift", "Foundation", "SwiftUI", "Charts", "SwiftData", "AppKit", "Observation", "ArgumentParser"]
have = set(s["namespace"].split(".")[0] for s in sel)
for g in need:
    if g not in have:
        die("bibliotek/selection.yaml selects no symbol of the framework group %s" % g)
# Amendment 1: ObjectiveC and Symbols are groups now; CG geometry lives in the Foundation group. Advisory only.
for g in ("ObjectiveC", "Symbols"):
    if g not in have:
        print("NOTE: bibliotek/selection.yaml has no symbol of the group %s (not required)" % g)
print("selection: %d symbols; every example framework group (%s) is represented" % (len(sel), ", ".join(need)))
PYTHON

# W08-REPLACE-BEGIN (step 2: the provisional cross-check against the examples' hand-written symbol lists)
if [ -d "$MODE_A" ]; then
    ls "$MODE_A"/*/SYMBOLS.md > /dev/null 2>&1 || fail "$MODE_A exists but holds no */SYMBOLS.md"
    SDK="$(xcrun --sdk macosx --show-sdk-path 2>/dev/null)" || SDK=""
    python3 -I - bibliotek/selection.yaml bibliotek/config.yaml "$MODE_A" "$SDK" <<'PYTHON' || exit 1
import re, sys, os, glob, unicodedata
def die(msg):
    print(msg); sys.exit(1)
def split_top(s):
    parts, depth, q, cur, i = [], 0, False, "", 0
    while i < len(s):
        c = s[i]
        if q:
            cur += c
            if c == "\\" and i + 1 < len(s):
                cur += s[i + 1]; i += 1
            elif c == '"':
                q = False
        elif c == '"':
            q = True; cur += c
        elif c in "[{":
            depth += 1; cur += c
        elif c in "]}":
            depth -= 1; cur += c
        elif c == "," and depth == 0:
            parts.append(cur.strip()); cur = ""
        else:
            cur += c
        i += 1
    if cur.strip():
        parts.append(cur.strip())
    return parts
def scalar(v):
    v = v.strip()
    if len(v) >= 2 and v[0] == '"' and v[-1] == '"':
        return v[1:-1].replace('\\"', '"').replace("\\\\", "\\")
    return v
def value(v):
    v = v.strip()
    if v.startswith("["):
        return [scalar(x) for x in split_top(v[1:-1])]
    return scalar(v)
def item(line):
    """One flow-style list item `  - {k: v, ...}` as a dict, or None."""
    m = re.match(r"^\s*- \{(.*)\}\s*$", line)
    if not m:
        return None
    d = {}
    for p in split_top(m.group(1)):
        k, sep, v = p.partition(": ")
        if not sep:
            die("cannot parse the item %r" % line)
        d[k.strip()] = value(v)
    return d
def sections(path):
    """A file of top-level `key:` lines: {key: (inline value, [list-item lines])}."""
    out, cur = {}, None
    for raw in open(path, encoding="utf-8").read().split("\n"):
        if raw.startswith("#") or raw.strip() == "":
            continue
        m = re.match(r"^([A-Za-z][A-Za-z0-9]*):[ ]?(.*)$", raw)
        if m and not raw.startswith(" "):
            cur = m.group(1)
            out[cur] = (m.group(2).strip(), [])
        elif cur is not None:
            out[cur][1].append(raw)
    return out
def items(sec, key):
    if key not in sec:
        return []
    r = []
    for line in sec[key][1]:
        d = item(line)
        if d is not None:
            r.append(d)
    return r
def load_manifest(path):
    s = sections(path)
    for k in ("format", "inputs", "modules", "umbrella", "entries"):
        if k not in s:
            die("%s has no top-level key %s" % (path, k))
    inputs = []
    for line in s["inputs"][1]:
        m = re.match(r'^\s*- "(.*)"\s*$', line)
        if m:
            inputs.append(m.group(1))
    return {
        "inputs": inputs,
        "modules": items(s, "modules"),
        "umbrella": scalar(s["umbrella"][0]),
        "fallbackTasks": items(s, "fallbackTasks"),
        "entries": items(s, "entries"),
        "unwrapped": items(s, "unwrapped"),
    }
def load_config(path):
    s = sections(path)
    for k in ("groups", "interfaces", "umbrella", "fallbackTasks"):
        if k not in s:
            die("%s has no top-level key %s" % (path, k))
    return {
        "umbrella": scalar(s["umbrella"][0]),
        "groups": items(s, "groups"),
        "interfaces": items(s, "interfaces"),
        "fallbackTasks": items(s, "fallbackTasks"),
    }
def load_selection(path):
    s = sections(path)
    if "symbols" not in s:
        die("%s has no top-level key symbols" % path)
    return items(s, "symbols")
def nfc(s):
    return unicodedata.normalize("NFC", s)
def fallback_task_ok(task_id):
    """tasks/<id>-*.md exists and its front matter has kind = "fallback"."""
    files = sorted(glob.glob("tasks/%s-*.md" % task_id))
    if not files:
        return "no tasks/%s-*.md file" % task_id
    text = open(files[0], encoding="utf-8").read()
    m = re.match(r"^\+\+\+\n(.*?)\n\+\+\+\n", text, re.S)
    if not m or not re.search(r'^kind\s*=\s*"fallback"\s*$', m.group(1), re.M):
        return '%s does not have kind = "fallback"' % files[0]
    return None
sel = load_selection(sys.argv[1])
config = load_config(sys.argv[2])
mode_a, sdk = sys.argv[3], sys.argv[4]
import subprocess
# Task 0106 (reviews W07 F1 and G4). A backticked upper-case token of a SYMBOLS.md counts only when
#  (a) one of the configured interfaces (bibliotek/config.yaml) declares it as a type, protocol, type alias or associated
#      type, at any nesting, and
#  (b) the app's own Mode A sources do not declare it (struct|class|enum|protocol|actor|typealias|associatedtype X, or a
#      generic parameter);
# Only the type part of a span is read (see type_chain: `AxisMarkValues.stride(by:)` is `AxisMarkValues`).
# such a token must be the `english` of a selection symbol, whose namespace must fit the declaration's parent path when
# the interface gives one (the namespace ends in the parent path; a top-level declaration needs the declaring group).
# A token written qualified (`A.B`) must be declared inside a type named A (a declaration of B whose parent path ends in A), and
# every (token, qualifier) pair is checked on its own (`Axis.Set`, `Edge.Set` and a plain `Set` are three requirements); a
# qualifier that is the app's own type counts as no qualifier (the member may be inherited, as `Pane.ID` is). A token written
# plain, when an interface also declares it at top level, is satisfied by any fitting declaration other than those it is also
# written qualified for, so a plain `Set` is not satisfied by the `Axis.Set` or `Edge.Set` item; a nested-only name written
# plain and qualified (`Context`) is satisfied by any of its declarations.
# A token that neither a configured interface nor the app declares is a failure naming the file and the token: SYMBOLS.md
# names a type that does not exist (a wrong name in SYMBOLS.md, or a framework missing from bibliotek/config.yaml). There is no
# list of tolerated names.
if not sdk or not os.path.isdir(sdk):
    die("cannot read SDK interfaces: xcrun --sdk macosx --show-sdk-path gave %r" % sdk)
group_of = {}
for g in config["groups"]:
    for mname in g["modules"]:
        group_of[mname] = g["english"]
KW = {"func", "var", "let", "init", "subscript", "deinit", "case", "static", "class", "struct", "enum", "protocol", "actor",
      "typealias", "associatedtype", "extension", "where", "some", "any", "of", "import", "operator", "macro"}
DECL = re.compile(r"(?<![\w.])(struct|class|enum|protocol|actor|typealias|associatedtype)\s+([A-Za-z_][A-Za-z0-9_]*)")
EXT = re.compile(r"(?<![\w.])extension\s+([A-Za-z_][\w.]*(?:::[A-Za-z_][\w.]*)*)")
def clean(line):
    line = re.sub(r'"(?:[^"\\]|\\.)*"', '""', line)
    return re.sub(r"//.*$", "", line)
def interface_text(it):
    mname = it["module"]
    if "sdk" in it:
        path = os.path.join(sdk, it["sdk"])
    elif "file" in it:
        path = it["file"]
    elif "clang" in it:
        dt = scalar(sections(sys.argv[2])["deploymentTarget"][0])
        r = subprocess.run(["xcrun", "swift-synthesize-interface", "-module-name", mname, "-sdk", sdk, "-target",
                            "arm64-apple-macos" + dt, "-include-submodules", "-print-fully-qualified-types"],
                           capture_output=True, text=True)
        if r.returncode != 0 or not r.stdout:
            die("swift-synthesize-interface failed for the module %s: %s" % (mname, r.stderr.strip()[-300:]))
        return r.stdout
    else:
        die("the interface item of module %s has no sdk, file or clang key" % mname)
    try:
        return open(path, encoding="utf-8").read()
    except OSError as ex:
        die("cannot read the interface %s of module %s (%s)" % (path, mname, ex))
def balanced(s, i):
    """text of the <...> starting at s[i] == '<' and the index after it."""
    depth, j = 0, i
    while j < len(s):
        if s[j] == "<": depth += 1
        elif s[j] == ">" and s[j - 1] != "-":
            depth -= 1
            if depth == 0:
                return s[i + 1:j], j + 1
        j += 1
    return "", i + 1
def split_commas(inner):
    depth, cur, parts = 0, "", []
    for ch in inner:
        if ch in "<([": depth += 1
        elif ch in ">)]": depth -= 1
        if ch == "," and depth == 0:
            parts.append(cur); cur = ""
        else:
            cur += ch
    parts.append(cur)
    return parts
def declarations(text, mods):
    """[(name, parent path)] of every type, protocol, type alias and associated type declared in an interface text."""
    out, frames, depth = [], [], 0   # frames: (path components, depth inside the body)
    for raw in text.split("\n"):
        line = clean(raw)
        st = line.strip()
        parent = []
        for fr in frames:
            parent = fr[0]
        opened, closed = line.count("{"), line.count("}")
        pushed = None
        m = EXT.search(st) if re.match(r"^(?:@\w+(?:\([^)]*\))?\s+)*(?:public\s+|open\s+|internal\s+|package\s+)*extension\s", st) else None
        if m:
            path = [c for c in re.split(r"[.]|::", m.group(1)) if c]
            path = [c for c in path if c not in mods] or path[-1:]   # drop module qualifiers anywhere: Swift::Unicode.Swift::Scalar
            if path and opened > closed:
                pushed = (path, None)
        else:
            d = DECL.search(st)
            if d and d.group(2) not in KW and not re.match(r"^(?:@\w+(?:\([^)]*\))?\s+)*(?:private|fileprivate|internal)\b", st) \
                    and not re.search(r"\b(?:private|fileprivate)\b", st.split(d.group(1))[0]) and not d.group(2).startswith("_"):
                gen = []
                if d.group(1) not in ("typealias", "associatedtype"):
                    after = st[st.index(d.group(2), st.index(d.group(1))) + len(d.group(2)):]
                    if after.startswith("<"):
                        inner, _ = balanced(after, 0)
                        gen = [mm.group(1) for mm in (re.match(r"\s*(?:each\s+)?([A-Za-z_]\w*)", x) for x in split_commas(inner)) if mm]
                out.append((d.group(2), tuple(parent), tuple(gen)))
                if d.group(1) not in ("typealias", "associatedtype") and opened > closed:
                    pushed = (parent + [d.group(2)], None)
        depth_before = depth
        depth += opened - closed
        if pushed:
            frames.append((pushed[0], depth_before + 1))
        while frames and depth < frames[-1][1]:
            frames.pop()
    return out
mods_all = set(group_of)
declared = {}   # token -> set of (group, parent path)
generics = {}   # type name -> names of its generic parameters (placeholders in SYMBOLS.md such as KeyPath<Root, Value>)
for it in config["interfaces"]:
    g = group_of.get(it["module"])
    if g is None:
        die("the interface item of module %s is in no group" % it["module"])
    for name, parent, gen in declarations(interface_text(it), mods_all):
        declared.setdefault(name, set()).add((g, parent))
        if gen:
            generics.setdefault(name, set()).update(gen)
if not declared:
    die("no declaration found in any configured interface")
def app_declared(app_dir):
    names = set()
    n_files = 0
    for d, dirs, files in os.walk(app_dir):
        dirs[:] = [x for x in dirs if not x.startswith(".") and not x.endswith(".xcodeproj")]
        for fn in files:
            if not fn.endswith(".swift"):
                continue
            n_files += 1
            text = open(os.path.join(d, fn), encoding="utf-8", errors="replace").read()
            for m in re.finditer(r"(?<![\w.])(?:struct|class|enum|protocol|actor|typealias|associatedtype)\s+([A-Za-z_]\w*)", text):
                names.add(m.group(1))
            for m in re.finditer(r"(?<![\w.])(?:struct|class|enum|actor|typealias|func|protocol)\s+[A-Za-z_]\w*\s*<|(?<![\w.])init\s*[?!]?\s*<", text):
                inner, _ = balanced(text, m.end() - 1)
                for p in split_commas(inner):
                    mm = re.match(r"\s*(?:each\s+)?([A-Za-z_]\w*)", p)
                    if mm:
                        names.add(mm.group(1))
    return names, n_files
def fits(ns, group, parent):
    path = ".".join(parent)
    if not parent:
        return ns == group
    return ns.endswith("." + path)   # the declaring module of the parent type is not in the interface text of an extension
def type_chain(span):
    """The type part of a backticked span: `Type`, `Type<Args>`, `Outer.Inner<Args>` read from the start while each component
    starts with an upper-case letter, whatever follows (`.member`, `.member(label:)`, `(args)`, `: text`) being left out:
    `AxisMarkValues.stride(by:)` gives `AxisMarkValues`, `OverflowResolution.Strategy.fit(to:)` gives `OverflowResolution.Strategy`.
    Only a type part followed by nothing, a member (`.`), a call (`(`) or `?`/`!` counts; anything else after it (`:`, `/`, a space) makes the span prose or a path (`USAGE:`, `Sources/`, `AllCases.Index == Int`) and it is not read. A span that does not start with an upper-case letter (`.member`, `member(_:)`, `\\.keyPath`, `@Attr`, `#macro`, an operator) has
    no type part and is not read."""
    if not re.match(r"[A-Z]", span):
        return None
    i = 0
    while True:
        m = re.match(r"[A-Z][A-Za-z0-9_]*", span[i:])
        if not m:
            break
        i += m.end()
        if span[i:i + 1] == "<":
            inner, k = balanced(span, i)
            if k <= len(span) and span[k - 1:k] == ">" and re.fullmatch(r"[A-Za-z0-9_.<>, ?]*", inner):
                i = k
            else:
                break
        if span[i:i + 1] == "." and re.match(r"[A-Z]", span[i + 1:i + 2]):
            i += 1
            continue
        break
    if not i or (span[i:i + 1] and span[i:i + 1] not in ".(?!"):
        return None   # prose or a path, not a reference: `USAGE:`, `Sources/`, `AllCases.Index == Int`
    return span[:i]
files = sorted(glob.glob(os.path.join(mode_a, "*", "SYMBOLS.md")))
required, own, unknown = {}, {}, {}
quals = {}   # token -> {qualifier or None}: how SYMBOLS.md writes it (`FileDocument.ReadConfiguration` gives FileDocument)
for f in files:
    app_dir = os.path.dirname(f)
    app_names, n_files = app_declared(app_dir)
    if n_files == 0:
        die("%s holds no .swift file: the app's own declarations cannot be read" % app_dir)
    for span in re.findall(r"`([^`\n]+)`", open(f, encoding="utf-8").read()):
        span = type_chain(span)
        if span is None:
            continue
        base = re.match(r"([A-Za-z_]\w*)<(.*)>\??$", span)
        placeholders = set()
        if base and base.group(1) in generics:
            placeholders = set(x.strip() for x in split_commas(base.group(2))) & generics[base.group(1)]
        plain = span
        while re.search(r"<[^<>]*>", plain):
            plain = re.sub(r"<[^<>]*>", "", plain)
        comps = [c for c in plain.replace("?", "").split(".") if c]
        qual_of = {}
        for ci, c in enumerate(comps):
            q = comps[ci - 1] if ci > 0 and comps[ci - 1][:1].isupper() and comps[ci - 1] not in mods_all and comps[ci - 1] not in group_of and comps[ci - 1] not in app_names else None
            qual_of.setdefault(c, set()).add(q)
        for tok in re.findall(r"[A-Za-z_][A-Za-z0-9_]*", span):
            if not tok[0].isupper():
                continue
            if tok in placeholders or re.fullmatch(r"[A-Z][0-9]?", tok) or tok in group_of or tok in mods_all:
                continue   # a generic placeholder (KeyPath<Root, Value>, T?) or a module name, not a type reference
            quals.setdefault(tok, set()).update(qual_of.get(tok, {None}))
            if tok in app_names:
                own.setdefault(tok, f)
            elif tok in declared:
                required.setdefault(tok, f)
            else:
                unknown.setdefault(tok, f)
if not required:
    die("no framework type name found in the SYMBOLS.md files under %s (the cross-check would be vacuous)" % mode_a)
missing, badqual = {}, {}
for tok, f in sorted(required.items()):
    # every (token, qualifier) pair on its own: `Axis.Set`, `Edge.Set` and a plain `Set` each need their own selection item
    for q in sorted(quals[tok], key=lambda x: (x is not None, x or "")):
        if q is None:
            # written plain: any declaration, except those the same token is written qualified for when others exist (a plain
            # `Set` is not satisfied by the `Axis.Set` item that `Axis.Set` already needs)
            qualified = set(x for x in quals[tok] if x)
            toplevel = any(not parent for (g, parent) in declared[tok])
            cands = (set((g, parent) for (g, parent) in declared[tok] if not (parent and parent[-1] in qualified)) or declared[tok]) \
                if toplevel else declared[tok]
        else:
            cands = set((g, parent) for (g, parent) in declared[tok] if parent and parent[-1] == q)
        if not cands:
            badqual[(q, tok)] = f
            continue
        if not any(s["english"] == tok and any(fits(s["namespace"], g, parent) for (g, parent) in cands) for s in sel):
            missing["%s.%s" % (q, tok) if q else tok] = f
if unknown:
    for tok, f in sorted(unknown.items()):
        print("%s: SYMBOLS.md names a type that does not exist: `%s` (no configured interface declares it as a type, protocol, type alias or associated type, and the app does not declare it)" %
              (os.path.relpath(f, mode_a), tok))
if badqual:
    for (q, tok), f in sorted(badqual.items()):
        print("%s: SYMBOLS.md writes `%s.%s`, but no configured interface declares %s inside a type %s (declared in: %s)" %
              (os.path.relpath(f, mode_a), q, tok, tok, q,
               ", ".join(sorted("%s%s" % (g, "." + ".".join(p) if p else "") for g, p in declared[tok]))[:160]))
if missing:
    for tok, f in list(missing.items())[:40]:
        print("not selected: %s  (named in %s; declared as %s)" % (tok, os.path.relpath(f, mode_a),
              ", ".join(sorted("%s%s" % (g, "." + ".".join(p) if p else "") for g, p in declared[tok.split(".")[-1]]))[:200]))
    die("%d framework type names that the examples' SYMBOLS.md files list are not in bibliotek/selection.yaml (with a fitting namespace)" % len(missing))
if unknown or badqual:
    die("SYMBOLS.md names a type that does not exist: %s" % ", ".join(sorted(set(unknown) | set("%s.%s" % k for k in badqual))))
print("%d SYMBOLS.md files: all %d framework type names are selected (%d are the apps' own and ignored)" %
      (len(files), len(required), len(own)))
PYTHON
else
    echo "NOT RUN: step 2 (the comparison with the examples' SYMBOLS.md) did NOT run: $MODE_A does not exist (set GIKH_MODE_A_DIR to the apps' English originals)"
    if [ -n "${GIKH_SAVE_EVIDENCE:-}" ]; then
        fail "GIKH_SAVE_EVIDENCE is set but the apps' English originals are missing ($MODE_A): an evidence run must compare them"
    fi
fi
# W08-REPLACE-END

# 3a. Independent coverage over the manifest (BG §15.2).
python3 -I - bibliotek/selection.yaml bibliotek/manifest.yaml bibliotek/config.yaml <<'PYTHON' || exit 1
import re, sys, os, glob, unicodedata
def die(msg):
    print(msg); sys.exit(1)
def split_top(s):
    parts, depth, q, cur, i = [], 0, False, "", 0
    while i < len(s):
        c = s[i]
        if q:
            cur += c
            if c == "\\" and i + 1 < len(s):
                cur += s[i + 1]; i += 1
            elif c == '"':
                q = False
        elif c == '"':
            q = True; cur += c
        elif c in "[{":
            depth += 1; cur += c
        elif c in "]}":
            depth -= 1; cur += c
        elif c == "," and depth == 0:
            parts.append(cur.strip()); cur = ""
        else:
            cur += c
        i += 1
    if cur.strip():
        parts.append(cur.strip())
    return parts
def scalar(v):
    v = v.strip()
    if len(v) >= 2 and v[0] == '"' and v[-1] == '"':
        return v[1:-1].replace('\\"', '"').replace("\\\\", "\\")
    return v
def value(v):
    v = v.strip()
    if v.startswith("["):
        return [scalar(x) for x in split_top(v[1:-1])]
    return scalar(v)
def item(line):
    """One flow-style list item `  - {k: v, ...}` as a dict, or None."""
    m = re.match(r"^\s*- \{(.*)\}\s*$", line)
    if not m:
        return None
    d = {}
    for p in split_top(m.group(1)):
        k, sep, v = p.partition(": ")
        if not sep:
            die("cannot parse the item %r" % line)
        d[k.strip()] = value(v)
    return d
def sections(path):
    """A file of top-level `key:` lines: {key: (inline value, [list-item lines])}."""
    out, cur = {}, None
    for raw in open(path, encoding="utf-8").read().split("\n"):
        if raw.startswith("#") or raw.strip() == "":
            continue
        m = re.match(r"^([A-Za-z][A-Za-z0-9]*):[ ]?(.*)$", raw)
        if m and not raw.startswith(" "):
            cur = m.group(1)
            out[cur] = (m.group(2).strip(), [])
        elif cur is not None:
            out[cur][1].append(raw)
    return out
def items(sec, key):
    if key not in sec:
        return []
    r = []
    for line in sec[key][1]:
        d = item(line)
        if d is not None:
            r.append(d)
    return r
def load_manifest(path):
    s = sections(path)
    for k in ("format", "inputs", "modules", "umbrella", "entries"):
        if k not in s:
            die("%s has no top-level key %s" % (path, k))
    inputs = []
    for line in s["inputs"][1]:
        m = re.match(r'^\s*- "(.*)"\s*$', line)
        if m:
            inputs.append(m.group(1))
    return {
        "inputs": inputs,
        "modules": items(s, "modules"),
        "umbrella": scalar(s["umbrella"][0]),
        "fallbackTasks": items(s, "fallbackTasks"),
        "entries": items(s, "entries"),
        "unwrapped": items(s, "unwrapped"),
    }
def load_config(path):
    s = sections(path)
    for k in ("groups", "interfaces", "umbrella", "fallbackTasks"):
        if k not in s:
            die("%s has no top-level key %s" % (path, k))
    return {
        "umbrella": scalar(s["umbrella"][0]),
        "groups": items(s, "groups"),
        "interfaces": items(s, "interfaces"),
        "fallbackTasks": items(s, "fallbackTasks"),
    }
def load_selection(path):
    s = sections(path)
    if "symbols" not in s:
        die("%s has no top-level key symbols" % path)
    return items(s, "symbols")
def nfc(s):
    return unicodedata.normalize("NFC", s)
def fallback_task_ok(task_id):
    """tasks/<id>-*.md exists and its front matter has kind = "fallback"."""
    files = sorted(glob.glob("tasks/%s-*.md" % task_id))
    if not files:
        return "no tasks/%s-*.md file" % task_id
    text = open(files[0], encoding="utf-8").read()
    m = re.match(r"^\+\+\+\n(.*?)\n\+\+\+\n", text, re.S)
    if not m or not re.search(r'^kind\s*=\s*"fallback"\s*$', m.group(1), re.M):
        return '%s does not have kind = "fallback"' % files[0]
    return None
sel = load_selection(sys.argv[1])
manifest = load_manifest(sys.argv[2])
config = load_config(sys.argv[3])
if not manifest["entries"]:
    die("bibliotek/manifest.yaml has no entry (an empty library must not pass)")
task_of = {t["class"]: t["task"] for t in config["fallbackTasks"]}
entries = {(e["namespace"], e["english"]): e for e in manifest["entries"]}
unwrapped = {(u["namespace"], u["english"]): u for u in manifest["unwrapped"]}
task_cache, bad = {}, []
def need_task(cls, who):
    if cls not in task_of:
        bad.append("%s: the fallback class %s has no task in bibliotek/config.yaml" % (who, cls)); return
    if cls not in task_cache:
        task_cache[cls] = fallback_task_ok(task_of[cls])
    if task_cache[cls]:
        bad.append("%s: class %s, task %s: %s" % (who, cls, task_of[cls], task_cache[cls]))
by_reason, by_class = {}, {}
for s in sel:
    key = (s["namespace"], s["english"])
    who = "%s %s" % key
    if key in entries:
        by_reason["wrapped"] = by_reason.get("wrapped", 0) + 1
        for c in entries[key].get("fallback", []):
            by_class[c] = by_class.get(c, 0) + 1
            need_task(c, who)
    elif key in unwrapped:
        u = unwrapped[key]
        r = u.get("reason", "")
        by_reason[r] = by_reason.get(r, 0) + 1
        if r == "no-rename-needed":
            continue
        if r in ("deprecated", "unavailable"):
            bad.append("%s: unwrapped because it is %s; an example must not use it" % (who, r)); continue
        c = u.get("fallback")
        if not c:
            bad.append("%s: unwrapped (%s) with no fallback class" % (who, r)); continue
        by_class[c] = by_class.get(c, 0) + 1
        need_task(c, who)
    else:
        bad.append("%s: selected but neither an entry nor unwrapped in the manifest" % who)
for e in manifest["entries"]:
    for c in e.get("fallback", []):
        need_task(c, "%s %s" % (e["namespace"], e["english"]))
if bad:
    for b in bad[:40]:
        print("uncovered: " + b)
    die("%d selected symbols or fallback classes are not covered" % len(bad))
print("coverage: %d selected symbols covered; by reason %s; by fallback class %s" % (len(sel), by_reason, by_class))
PYTHON

# 3b. The tool's own coverage report.
build_gikh
bridge --coverage
echo "W07.5: every selected symbol is wrapped, needs no rename, or has a fallback task; gikh bridge --coverage agrees"
