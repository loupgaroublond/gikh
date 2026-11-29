#!/usr/bin/env bash
# name: the generator reads every configured interface; everything it generates is a typealias or a forwarding member (no struct, class, enum or actor)
# Plan: docs/w07-test-plan.md §3.2 (criterion W07.1; amendment 1 adds ObjectiveC and Symbols to the frameworks). Real inputs: bibliotek/, the SDK, the generated Sources/ביבליאָטעק/.
# Steps: build; `gikh bridge --generate --check`; every configured interface is a manifest input
# (and the ten example frameworks are among them); `gikh bridge --forms` accepts the generated sources and,
# on a sample with one struct, class, enum and actor, rejects each; an independent grep finds no
# struct/class/enum/actor declaration in the generated sources (and finds all four in the sample).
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
UMB="$(sed -n 's/^umbrella: "\(.*\)"[[:space:]]*$/\1/p' bibliotek/manifest.yaml | head -n 1)"
[ -n "$UMB" ] || fail "bibliotek/manifest.yaml has no umbrella line"
GEN="Sources/$UMB"
[ -d "$GEN" ] || fail "the generated sources Sources/$UMB do not exist (run gikh bridge --generate)"
nfiles="$(find "$GEN" -name '*.swift' -type f | wc -l | tr -d ' ')"
[ "$nfiles" -gt 0 ] || fail "no .swift file under Sources/$UMB (an empty library must not pass)"

# The independent scan of plan §3.2 step 5, extended with attributes before the keyword.
FORBIDDEN='^[[:space:]]*(@[A-Za-z_][A-Za-z0-9_]*(\([^)]*\))?[[:space:]]+)*((public|open|internal|fileprivate|private|package|final|indirect)[[:space:]]+)*(struct|class|enum|actor)[[:space:]]'
scan_forbidden() { grep -rEn --include='*.swift' -e "$FORBIDDEN" "$1" 2>/dev/null; }

# 0. The scan must be able to reject: a sample with each of the four declarations.
BAD="$WORK/bad"
mkdir -p "$BAD"
printf 'import Kit\n\npublic struct S {}\n' > "$BAD/struct.swift"
printf 'import Kit\n\npublic final class C {}\n' > "$BAD/class.swift"
printf 'import Kit\n\npublic indirect enum E { case a }\n' > "$BAD/enum.swift"
printf 'import Kit\n\n@MainActor public actor A {}\n' > "$BAD/actor.swift"
for k in struct class enum actor; do
    scan_forbidden "$BAD/$k.swift" > /dev/null || fail "self-test: the independent scan does not reject a sample $k declaration"
done
printf 'import Kit\n\npublic typealias T = Kit::Box<Int>\n\nextension Kit::Box {\n    @_transparent public func f() -> Int { self.g() }\n}\n' > "$WORK/ok.swift"
if scan_forbidden "$WORK/ok.swift" > /dev/null; then fail "self-test: the independent scan rejects a plain typealias and forwarding member"; fi

build_gikh

# 1. The committed library is what the real inputs generate (reads every configured interface).
bridge --generate --check
echo "gikh bridge --generate --check: the committed ביבליאָטעק is current"

# 2. Every configured interface, and the ten example frameworks, are inputs of the manifest.
python3 -I - bibliotek/manifest.yaml bibliotek/config.yaml <<'PYTHON' || exit 1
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
config = load_config(sys.argv[2])
labels = manifest["inputs"]
if not config["interfaces"]:
    die("bibliotek/config.yaml configures no interface")
for it in config["interfaces"]:
    if "sdk" in it:
        want = it["sdk"]
    elif "file" in it:
        want = it["file"]
    elif it.get("clang") == "true":
        want = "clang:" + it["module"]
    else:
        die("bibliotek/config.yaml: the interface item for module %s has no sdk, file or clang key" % it.get("module"))
    if want not in labels:
        die("the configured interface %r (module %s) is not an input of bibliotek/manifest.yaml: the generator did not read it" % (want, it["module"]))
if len(set(labels)) != len(labels):
    die("bibliotek/manifest.yaml lists an input twice")
NEED = ["Swift", "Foundation", "SwiftUI", "SwiftUICore", "Charts", "SwiftData", "AppKit",
        "Observation", "ArgumentParser", "UniformTypeIdentifiers", "ObjectiveC", "Symbols"]
for m in NEED:
    rx = re.compile(r"(^|[/:])" + re.escape(m) + r"(\.|$)")
    if not any(rx.search(l) for l in labels):
        die("no input label of bibliotek/manifest.yaml names the framework %s" % m)
print("%d interfaces configured and read; the %d example frameworks are all among the manifest inputs" % (len(config["interfaces"]), len(NEED)))
PYTHON

# 3. The form check: rejects the bad sample, accepts the generated sources.
bridge_expect_failure --forms "$BAD"
[ "$BRIDGE_STATUS" -ne 0 ] || fail "self-test: gikh bridge --forms accepted a sample with a struct, a class, an enum and an actor"
case "$BRIDGE_OUT" in *"unknown command"*) fail "gikh has no 'bridge' subcommand yet (gikh bridge --forms printed: unknown command)" ;; esac
for k in struct class enum actor; do
    printf '%s\n' "$BRIDGE_OUT" | grep -F "$k.swift" | grep -q 'type-declaration' \
        || fail "self-test: gikh bridge --forms did not report a type-declaration in the sample $k.swift"
done
bridge --forms "$GEN"
echo "gikh bridge --forms: no violation in $nfiles generated files"

# 4. The independent scan of the real generated sources.
found="$(scan_forbidden "$GEN")"
if [ -n "$found" ]; then
    printf '%s\n' "$found" | head -n 10
    fail "the generated sources declare a struct, class, enum or actor (first lines above)"
fi
echo "W07.1: every configured interface was read; $nfiles generated files hold only typealiases and forwarding members, and no struct, class, enum or actor"
