#!/usr/bin/env bash
# name: the generated ביבליאָטעק builds warning-free; every framework module has a Yiddish name and @_exported imports its framework; the umbrella re-exports all of them
# Plan: docs/w07-test-plan.md §4.2 (criterion W07.2). Builds the real library, checks Package.swift and the sources
# against bibliotek/manifest.yaml and bibliotek/config.yaml, then builds a client package (a copy of
# Spikes/bibliotek-client in a temporary directory, so the fixture itself is never touched) whose main.swift is
# written from the manifest: it imports only the umbrella and uses one framework symbol and one Yiddish type per module;
# one more file per declared re-export imports only the re-exporting wrapper. The client is built, never run.
# Step 4 (amendment 1, BG §16.1 item 3): Spikes/bibliotek-implicit, a plugin package whose only source is a .gikh file with no
# import line that uses the Yiddish name of String, builds and runs because the plugin writes _GikhImplicitImports.swift.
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

for f in bibliotek/config.yaml bibliotek/manifest.yaml; do
    [ -s "$f" ] || fail "$f does not exist or is empty (the W07 generator inputs and manifest are missing)"
done
# GIKH_SPIKES_DIR (default $ROOT/Spikes) names the directory holding the fixtures bibliotek-client and bibliotek-implicit,
# for running the check against a tree that does not contain them yet (same convention as W01.1.sh).
SPIKES="${GIKH_SPIKES_DIR:-$ROOT/Spikes}"
[ -z "${GIKH_SPIKES_DIR:-}" ] || echo "NOTE: GIKH_SPIKES_DIR override in effect: $SPIKES"
FIX="$SPIKES/bibliotek-client"
[ -f "$FIX/Package.swift" ] || fail "Spikes/bibliotek-client/Package.swift does not exist"
[ -d "$FIX/Sources" ] || fail "Spikes/bibliotek-client/Sources does not exist"
grep -q 'path: "../.."' "$FIX/Package.swift" || fail 'Spikes/bibliotek-client/Package.swift does not depend on the root package by path: "../.."'
UMB="$(sed -n 's/^umbrella: "\(.*\)"[[:space:]]*$/\1/p' bibliotek/manifest.yaml | head -n 1)"
[ -n "$UMB" ] || fail "bibliotek/manifest.yaml has no umbrella line"
[ -d "Sources/$UMB" ] || fail "the generated sources Sources/$UMB do not exist (run gikh bridge --generate)"
grep -qF "\"$UMB\"" "$FIX/Package.swift" || fail "Spikes/bibliotek-client/Package.swift does not name the umbrella product $UMB"

# 1. The real library, every wrapper module and the umbrella, builds warning-free.
build_gikh
echo "swift build -Xswiftc -warnings-as-errors: the root package, with every wrapper module, builds"
BIN="$GBIN"
swift package describe --type json > "$WORK/describe.json" 2> "$WORK/describe.err" \
    || { cat "$WORK/describe.err"; fail "swift package describe failed in the root package"; }
swift package dump-package > "$WORK/dump.json" 2> "$WORK/dump.err" \
    || { cat "$WORK/dump.err"; fail "swift package dump-package failed in the root package"; }

# 2. Names, targets, build products, sources.
SDK="$(xcrun --sdk macosx --show-sdk-path 2>/dev/null)" || SDK=""
python3 -I - bibliotek/manifest.yaml bibliotek/config.yaml "$WORK/describe.json" "$BIN" "$SDK" "$WORK/dump.json" <<'PYTHON' || exit 1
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
import json
manifest = load_manifest(sys.argv[1])
config = load_config(sys.argv[2])
describe = json.load(open(sys.argv[3], encoding="utf-8"))
bin_dir = sys.argv[4]
sdk = sys.argv[5]
dump = json.load(open(sys.argv[6], encoding="utf-8"))
umb = manifest["umbrella"]
if umb != config["umbrella"]:
    die("the manifest's umbrella %r differs from bibliotek/config.yaml's %r" % (umb, config["umbrella"]))
modules = manifest["modules"]
groups = config["groups"]
if not modules:
    die("bibliotek/manifest.yaml has no module (an empty library must not pass)")
if [m["english"] for m in modules] != [g["english"] for g in groups]:
    die("the manifest's modules %s are not the configured groups %s, in config order" %
        ([m["english"] for m in modules], [g["english"] for g in groups]))
by_english = {m["english"]: m for m in modules}
HEB = re.compile("[" + chr(0x05d0) + "-" + chr(0x05ea) + "]")
LATIN = re.compile(r"[A-Za-z]")
targets = {t["name"]: t for t in describe["targets"]}
products = {p["name"]: p for p in describe.get("products", [])}
def rel(path):
    root = describe.get("path", "")
    return path[len(root) + 1:] if root and path.startswith(root + "/") else path
def have_swiftmodule(compiled):
    want = nfc(compiled + ".swiftmodule")
    for d, dirs, files in os.walk(bin_dir):
        if d[len(bin_dir):].count(os.sep) > 3:
            dirs[:] = []
            continue
        for n in dirs + files:
            if nfc(n) == want:
                return os.path.join(d, n)
    return None
def mangle(name):
    out = ""
    for ch in name:
        o = ord(ch)
        ok = (ch.isascii() and (ch.isalnum() or ch == "_")) or 0x05d0 <= o <= 0x05ea or 0x05f0 <= o <= 0x05f2 or (0x05b0 <= o <= 0x05c7 and o != 0x05be)
        out += ch if ok else "_"
    return ("_" + out) if out[:1].isdigit() else out
def public_module_names(group):
    """{module: P} for the modules of the group whose SDK interface declares -public-module-name P, P another module of the
    group (SwiftUICore: P = SwiftUI). Such a module cannot be imported under its own name ("an implementation detail of
    'SwiftUI'"), so the wrapper must not import it; P re-exports it. Only the SDK interface says so, so it is read here."""
    mods = group["modules"]
    out = {}
    if len(mods) < 2:
        return out
    if not sdk or not os.path.isdir(sdk):
        die("cannot read SDK interfaces: xcrun --sdk macosx --show-sdk-path gave %r (needed for the group %s)" % (sdk, group["english"]))
    for x in mods:
        for it in config["interfaces"]:
            if it.get("module") != x or "sdk" not in it:
                continue
            path = os.path.join(sdk, it["sdk"])
            try:
                with open(path, encoding="utf-8") as f:
                    head = []
                    for line in f:
                        if not line.startswith("//"):
                            break
                        head.append(line)
            except OSError as ex:
                die("cannot read the SDK interface %s of module %s (%s)" % (path, x, ex))
            if not head:
                die("the SDK interface %s has no header comment lines" % path)
            for line in head:
                m = re.search(r"-public-module-name (\S+)", line)
                if m and m.group(1) != x:
                    if m.group(1) not in mods:
                        die("module %s declares -public-module-name %s, which is not a module of the group %s" % (x, m.group(1), group["english"]))
                    out[x] = m.group(1)
    return out
def interface_language_mode(group):
    """The language mode of the framework a group wraps (D-0061 item 1; Tests/GikhCoreTests/W07_9_LanguageMode.swift):
    the lowest `-language-mode N` (or the older `-swift-version N`, major version) on the `// swift-module-flags:` line of
    the interfaces read for the group (config items `sdk:` and `file:` of its modules); an interface with no such line
    and a `clang:` item state none; with none stated the mode is 6, the root package's own."""
    modes = []
    for x in group["modules"]:
        for it in config["interfaces"]:
            if it.get("module") != x or "clang" in it:
                continue
            if "sdk" in it:
                if not sdk or not os.path.isdir(sdk):
                    die("cannot read SDK interfaces: xcrun --sdk macosx --show-sdk-path gave %r (needed for the group %s)" % (sdk, group["english"]))
                path = os.path.join(sdk, it["sdk"])
            elif "file" in it:
                path = it["file"]
            else:
                die("the interface item of module %s has no sdk, file or clang key" % x)
            try:
                with open(path, encoding="utf-8") as f:
                    head = []
                    for line in f:
                        if not line.startswith("//"):
                            break
                        head.append(line)
            except OSError as ex:
                die("cannot read the interface %s of module %s (%s)" % (path, x, ex))
            for line in head:
                if not line.startswith("// swift-module-flags:"):
                    continue
                m = re.search(r"(?:^|\s)-language-mode (\d+)", line) or re.search(r"(?:^|\s)-swift-version (\d+)", line)
                if m:
                    modes.append(int(m.group(1)))
    return min(modes) if modes else 6
def package_language_mode(target_name):
    for t in dump["targets"]:
        if t["name"] == target_name:
            found = [int(s["kind"]["swiftLanguageMode"]["_0"]) for s in t.get("settings", [])
                     if s.get("tool") == "swift" and "swiftLanguageMode" in s.get("kind", {})]
            if len(found) > 1:
                die("Package.swift sets the language mode of the target %s more than once" % target_name)
            return found[0] if found else 6
    die("swift package dump-package lists no target named %r" % target_name)
def code_lines(path):
    out = []
    for raw in open(path, encoding="utf-8").read().split("\n"):
        s = raw.strip()
        if s and not s.startswith("//"):
            out.append(s)
    return out
rows = []
for m in modules:
    y, c, e = m["yiddish"], m["compiled"], m["english"]
    if not HEB.search(y) or LATIN.search(y):
        die("the module %s has no Yiddish name: manifest yiddish is %r" % (e, y))
    if c != mangle(y):
        die("the module %s: compiled name %r is not the Yiddish name %r with every scalar invalid in an identifier (״ ־ ...) replaced by _" % (e, c, y))
    t = targets.get(y)
    if t is None:
        die("Package.swift has no target named %r (module %s)" % (y, e))
    want = "Sources/%s/%s" % (umb, y)
    if nfc(rel(t["path"])) != nfc(want):
        die("the target %r has path %r, expected %r" % (y, rel(t["path"]), want))
    if not have_swiftmodule(c):
        die("the build has no %s.swiftmodule for module %s under %s" % (c, e, bin_dir))
    src = "Sources/%s/%s/%s.swift" % (umb, y, y)
    if not os.path.isfile(src):
        die("the wrapper source %s does not exist" % src)
    lines = code_lines(src)
    g = next(g for g in groups if g["english"] == e)
    hidden = public_module_names(g)
    expect = ["@_exported import " + x for x in g["modules"] if x not in hidden]
    if not expect:
        die("the group %s would import no module of its own" % e)
    for x, p in hidden.items():
        if p in hidden:
            die("the module %s is public as %s, which is itself not importable" % (x, p))
    expect += ["@_exported import " + by_english[r]["compiled"] for r in g["reexports"] if r in by_english]
    if len(g["reexports"]) != len([r for r in g["reexports"] if r in by_english]):
        die("the group %s re-exports a group that has no module in the manifest" % e)
    if lines[:len(expect)] != expect:
        die("%s: the first code lines are [%s] but config.yaml requires [%s]" % (src, "; ".join(lines[:len(expect)]), "; ".join(expect)))
    if list(m["reexports"]) != list(g["reexports"]):
        die("the manifest's re-exports of %s %s differ from config.yaml's %s" % (e, m["reexports"], g["reexports"]))
    # D-0061 item 1: the wrapper is built in the language mode of its framework; manifest, Package.swift, interfaces agree.
    mode_manifest = int(m.get("languageMode", "6"))
    mode_package = package_language_mode(y)
    mode_framework = interface_language_mode(g)
    if not (mode_manifest == mode_package == mode_framework):
        die("the target %s: language mode in bibliotek/manifest.yaml is %d, in Package.swift %d, in the interfaces of its framework %d; "
            "the three must be equal (D-0061 item 1)" % (y, mode_manifest, mode_package, mode_framework))
    rows.append((e, y, c))
# the umbrella
ut = targets.get(umb)
if ut is None:
    die("Package.swift has no target named %r (the umbrella)" % umb)
if nfc(rel(ut["path"])) != nfc("Sources/%s/%s" % (umb, umb)):
    die("the umbrella target has path %r" % rel(ut["path"]))
deps = ut.get("target_dependencies")
if deps is None:
    die("swift package describe lists no target_dependencies for the umbrella target")
for m in modules:
    if m["yiddish"] not in deps:
        die("the umbrella target does not depend on the wrapper target %r" % m["yiddish"])
if not have_swiftmodule(umb):
    die("the build has no %s.swiftmodule for the umbrella" % umb)
if umb not in products:
    die("Package.swift has no product named %r" % umb)
usrc = "Sources/%s/%s/%s.swift" % (umb, umb, umb)
if not os.path.isfile(usrc):
    die("the umbrella source %s does not exist" % usrc)
ulines = code_lines(usrc)
uexpect = ["@_exported import " + m["compiled"] for m in modules]
if ulines != uexpect:
    die("%s: its code lines are [%s] but the umbrella must be exactly [%s]" % (usrc, "; ".join(ulines), "; ".join(uexpect)))
print("%-24s %-28s %s" % ("english", "yiddish", "compiled"))
for r in rows:
    print("%-24s %-28s %s" % r)
print("umbrella: %s" % umb)
print("language modes (manifest = Package.swift = interfaces): " + ", ".join("%s %d" % (r[1], package_language_mode(r[1])) for r in rows))
print("%d wrapper modules: each has a Yiddish target, a built module, and @_exported imports of its framework modules; the umbrella re-exports all" % len(rows))
PYTHON

# 3. The client package: a copy of the fixture, main.swift and one file per declared re-export written from the manifest.
CLIENT="$WORK/client"
mkdir -p "$CLIENT" || fail "cannot create $CLIENT"
(cd "$FIX" && tar -cf - --exclude=.build --exclude=.swiftpm .) | (cd "$CLIENT" && tar -xf -) || fail "cannot copy Spikes/bibliotek-client"
python3 -I - bibliotek/manifest.yaml "$CLIENT" "$ROOT" "$BIN" "$WORK" <<'PYTHON' || exit 1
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
manifest = load_manifest(sys.argv[1])
client, root, bin_dir, work = sys.argv[2:6]
import subprocess
umb = manifest["umbrella"]
pk = os.path.join(client, "Package.swift")
text = open(pk, encoding="utf-8").read()
if text.count('path: "../.."') != 1:
    die("Spikes/bibliotek-client/Package.swift must contain path: \"../..\" exactly once")
open(pk, "w", encoding="utf-8").write(text.replace('path: "../.."', 'path: "%s"' % root.replace("\\", "\\\\").replace('"', '\\"')))
srcdir = os.path.join(client, "Sources")
targets = [d for d in os.listdir(srcdir) if os.path.isdir(os.path.join(srcdir, d))]
if len(targets) != 1:
    die("Spikes/bibliotek-client/Sources must hold exactly one target directory, found %s" % targets)
tdir = os.path.join(srcdir, targets[0])
for f in os.listdir(tdir):
    os.remove(os.path.join(tdir, f))
TABLE = {
    "Swift": "Swift.Int", "Foundation": "Foundation.Date", "SwiftUI": "SwiftUI.Text",
    "Charts": "Charts.BarMark", "SwiftData": "SwiftData.ModelContainer", "AppKit": "AppKit.NSView",
    "Observation": "Observation.ObservationRegistrar", "CoreGraphics": "CoreGraphics.CGFloat",
    "UniformTypeIdentifiers": "UniformTypeIdentifiers.UTType", "ArgumentParser": "ArgumentParser.ArgumentHelp",
    "ObjectiveC": "ObjectiveC.NSObject", "Symbols": "Symbols.BounceSymbolEffect",
}
mods = {m["english"]: m for m in manifest["modules"]}
# Candidates per module: the non-generic type entries of its top-level namespace, in manifest order (at most 40).
# `_ = Y.self` is rejected by the compiler for a wrapper of a protocol with associated types or Self requirements
# ("use of 'Y' as a type must be written 'any Y'", an error with warnings as errors), so the candidates are probed
# once with swiftc against the built modules and a candidate is skipped ONLY for that diagnostic; any other
# diagnostic fails the check, and so does a module none of whose candidates compiles.
cands = {}
for m in manifest["modules"]:
    e = m["english"]
    cands[e] = [x["yiddish"] for x in manifest["entries"]
                if x["namespace"] == e and x.get("kind") == "type" and x.get("generic") == "false"][:40]
    if not cands[e]:
        die("the module %s has no non-generic type in its top-level namespace %s in bibliotek/manifest.yaml; "
            "the client cannot prove that the umbrella re-exports it (select one)" % (e, e))
probe = ["import " + umb, ""]
owner = {}
for e, lst in cands.items():
    for k, y in enumerate(lst):
        probe.append("func probe_%s_%d() { _ = %s.self }" % (re.sub(r"\W", "_", e), k, y))
        owner[len(probe)] = (e, k)
pfile = os.path.join(work, "probe.swift")
open(pfile, "w", encoding="utf-8").write("\n".join(probe) + "\n")
mdir = os.path.join(bin_dir, "Modules")
r = subprocess.run(["xcrun", "swiftc", "-typecheck", "-swift-version", "6", "-warnings-as-errors", "-I",
                    mdir if os.path.isdir(mdir) else bin_dir, pfile], capture_output=True, text=True)
bad = {}
for line in r.stderr.split("\n"):
    mm = re.match(r"^.*probe\.swift:(\d+):\d+: (error|warning): (.*)$", line)
    if mm:
        key = owner.get(int(mm.group(1)))
        if key is None:
            die("probe compile: a diagnostic outside the candidate lines: %s" % line)
        if "must be written 'any" not in mm.group(3):
            die("the wrapper type %s of module %s does not compile as a client: %s" % (cands[key[0]][key[1]], key[0], mm.group(3)))
        bad.setdefault(key, 1)
if r.returncode != 0 and not bad:
    print("\n".join(r.stderr.split("\n")[-15:]))
    die("the probe compile of the Yiddish types failed without a diagnostic on a candidate line (swiftc exit %d)" % r.returncode)
chosen = {}
for e, lst in cands.items():
    for k, y in enumerate(lst):
        if (e, k) not in bad:
            chosen[e] = y
            break
    else:
        die("every candidate type of the module %s is a protocol that cannot be used as `_ = Y.self`; select a struct, class or enum of that group" % e)
def first_type(english):
    return chosen[english]
main = ["// Written by scripts/checks/W07.2.sh from bibliotek/manifest.yaml. Never committed.", "import " + umb, ""]
for m in manifest["modules"]:
    e = m["english"]
    if e not in TABLE:
        die("scripts/checks/W07.2.sh has no framework symbol for the module %s (its fixed table: %s)" % (e, ", ".join(sorted(TABLE))))
    main.append("_ = %s.self" % TABLE[e])
    main.append("_ = %s.self" % first_type(e))
open(os.path.join(tdir, "main.swift"), "w", encoding="utf-8").write("\n".join(main) + "\n")
n = 0
for m in manifest["modules"]:
    for r in m["reexports"]:
        if r not in mods:
            die("the module %s declares the re-export %s, which is no module of the manifest" % (m["english"], r))
        n += 1
        body = ["import " + m["compiled"], "", "func reexport%d() {" % n, "    _ = %s.self" % first_type(r), "}", ""]
        open(os.path.join(tdir, "reexport%d.swift" % n), "w", encoding="utf-8").write("\n".join(body))
print("client: %d frameworks and %d Yiddish types through the umbrella, %d declared re-exports through their wrappers (%d protocol candidates skipped)" % (len(mods), len(mods), n, len(bad)))
PYTHON
swift build --package-path "$CLIENT" -Xswiftc -warnings-as-errors > "$WORK/client.log" 2>&1 \
    || { tail -n 40 "$WORK/client.log"; fail "the client package (import of the umbrella only) does not build with warnings as errors"; }
if grep -q 'warning:' "$WORK/client.log"; then
    grep 'warning:' "$WORK/client.log" | head -n 10
    fail "the client build printed a warning"
fi
# 4. Implicit import of the standard-library wrapper (plan §4.2 step 4; BG §16.1 item 3).
IMP="$SPIKES/bibliotek-implicit"
[ -f "$IMP/Package.swift" ] || fail "Spikes/bibliotek-implicit/Package.swift does not exist"
[ -s "$IMP/Sources/hello/main.gikh" ] || fail "Spikes/bibliotek-implicit/Sources/hello/main.gikh does not exist"
[ -s "$IMP/expected-output.txt" ] || fail "Spikes/bibliotek-implicit/expected-output.txt does not exist"
grep -q 'path: "../.."' "$IMP/Package.swift" || fail 'Spikes/bibliotek-implicit/Package.swift does not depend on the root package by path: "../.."'
grep -qF "\"$UMB\"" "$IMP/Package.swift" || fail "Spikes/bibliotek-implicit/Package.swift does not name the umbrella product $UMB"
# the fixture is in gikh fmt form and has no import line
cp "$IMP/Sources/hello/main.gikh" "$WORK/fmtcheck.gikh"
"$GBIN/gikh" fmt "$WORK/fmtcheck.gikh" > "$WORK/fmt.log" 2>&1 || { tail -n 5 "$WORK/fmt.log"; fail "gikh fmt failed on Spikes/bibliotek-implicit/Sources/hello/main.gikh"; }
cmp -s "$WORK/fmtcheck.gikh" "$IMP/Sources/hello/main.gikh" || fail "Spikes/bibliotek-implicit/Sources/hello/main.gikh is not in gikh fmt form"
if grep -Eq '(^|[^[:alnum:]_])(import|אימפארט)([^[:alnum:]_]|$)' "$IMP/Sources/hello/main.gikh"; then fail "Spikes/bibliotek-implicit/Sources/hello/main.gikh contains an import line"; fi
SWIFTY="$(python3 -I - bibliotek/manifest.yaml <<'PYTHON'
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
m = load_manifest(sys.argv[1])
mod = [x for x in m["modules"] if x["english"] == "Swift"]
if not mod:
    die("bibliotek/manifest.yaml has no Swift module (the implicit import has nothing to import)")
ent = [e for e in m["entries"] if e["namespace"] == "Swift" and e["english"] == "String"]
if not ent:
    die("bibliotek/manifest.yaml has no entry Swift String (the fixture of step 4 needs the Yiddish name of String)")
print(mod[0]["compiled"] + "\t" + ent[0]["yiddish"])
PYTHON
)" || { echo "$SWIFTY"; exit 1; }
SWIFT_COMPILED="${SWIFTY%%$'\t'*}"
STRING_YIDDISH="${SWIFTY#*$'\t'}"
grep -qF -- "$STRING_YIDDISH" "$IMP/Sources/hello/main.gikh" || fail "Spikes/bibliotek-implicit/Sources/hello/main.gikh does not use the manifest's Yiddish name $STRING_YIDDISH for String"
CP="$WORK/implicit"
mkdir -p "$CP" || fail "cannot create $CP"
(cd "$IMP" && tar -cf - --exclude=.build --exclude=.swiftpm .) | (cd "$CP" && tar -xf -) || fail "cannot copy Spikes/bibliotek-implicit"
python3 -I - "$CP/Package.swift" "$ROOT" <<'PYTHON' || exit 1
import sys
p, root = sys.argv[1:3]
t = open(p, encoding="utf-8").read()
if t.count('path: "../.."') != 1:
    print('Spikes/bibliotek-implicit/Package.swift must contain path: "../.." exactly once'); sys.exit(1)
open(p, "w", encoding="utf-8").write(t.replace('path: "../.."', 'path: "%s"' % root.replace("\\", "\\\\").replace('"', '\\"')))
PYTHON
swift build --package-path "$CP" -Xswiftc -warnings-as-errors > "$WORK/implicit.log" 2>&1 \
    || { tail -n 30 "$WORK/implicit.log"; echo "SKIP: step 4 (implicit import of the standard-library wrapper) cannot run: the build of Spikes/bibliotek-implicit failed"; fail "Spikes/bibliotek-implicit (a .gikh with no import line using the Yiddish String) does not build; the plugin must write _GikhImplicitImports.swift (BG section 16.1 item 3)"; }
# (No scan for "warning:" here: SwiftPM itself reports "no rule to process file ... main.gikh" for a .gikh listed in sources; -warnings-as-errors covers the compiler.)
IMPFILE="$(find "$CP/.build" -name '_GikhImplicitImports.swift' -type f 2>/dev/null | head -n 1)"
[ -n "$IMPFILE" ] || fail "the plugin wrote no _GikhImplicitImports.swift under the build directory of Spikes/bibliotek-implicit (BG section 16.1 item 3)"
printf '// GENERATED by gikh. Do not edit.\n@_exported import %s\n' "$SWIFT_COMPILED" > "$WORK/implicit-expected.swift"
cmp -s "$IMPFILE" "$WORK/implicit-expected.swift" || { echo "--- got"; cat "$IMPFILE"; echo "--- expected"; cat "$WORK/implicit-expected.swift"; fail "_GikhImplicitImports.swift is not exactly the two lines of BG section 16.1 item 3"; }
MAINC="$(dirname "$IMPFILE")/main.swift"
[ -f "$MAINC" ] || fail "the Mode C file main.swift is not next to _GikhImplicitImports.swift in the plugin output directory"
python3 -I - "$MAINC" "$IMP/Sources/hello/main.gikh" <<'PYTHON' || exit 1
import sys
c = open(sys.argv[1], encoding="utf-8").read().split("\n")
g = open(sys.argv[2], encoding="utf-8").read().split("\n")
if not c[0].startswith("#sourceLocation(file:"):
    print("the Mode C file does not start with a #sourceLocation line"); sys.exit(1)
if any(l.strip().startswith(("import ", "@_exported import ", "@preconcurrency import ")) or " import " in l for l in c):
    print("the Mode C file has an import line (the implicit import must be in its own file)"); sys.exit(1)
if len(c) != len(g) + 1:
    print("the Mode C file has %d lines but main.gikh has %d: Mode B line L must be Mode C line L+1" % (len(c) - 1, len(g) - 1)); sys.exit(1)
strip = lambda s: "".join(ch for ch in s if ch not in "\u200f\u2066\u2067\u2068\u2069")
first = strip(g[0]).split(" ")[0]
if first not in c[1]:
    print("line 2 of the Mode C file is not the translation of line 1 of main.gikh (%r not in it)" % first); sys.exit(1)
PYTHON
BIN2="$(swift build --package-path "$CP" --show-bin-path 2>/dev/null)" || fail "cannot find the build products directory of the implicit-import package"
"$BIN2/hello" > "$WORK/implicit.out" 2> "$WORK/implicit.err" || { cat "$WORK/implicit.err"; fail "the implicit-import program exited non-zero"; }
cmp -s "$WORK/implicit.out" "$IMP/expected-output.txt" || { diff "$IMP/expected-output.txt" "$WORK/implicit.out" | head -n 10; fail "the implicit-import program prints something other than expected-output.txt"; }
echo "implicit import: Spikes/bibliotek-implicit builds with warnings as errors through the plugin and prints its expected output; _GikhImplicitImports.swift has the two lines of BG 16.1 (@_exported import $SWIFT_COMPILED)"

# 5. The client is only built: it has no App and no @main.
if grep -rqE '@main|NSApplication|: App\b' "$CLIENT/Sources"; then fail "the client sources contain an App or @main; the client must only be built"; fi
echo "W07.2: the library builds warning-free, every module has a Yiddish name and @_exported imports its frameworks, a client importing only the umbrella builds, and a .gikh with no import line can use the Yiddish stdlib names"
