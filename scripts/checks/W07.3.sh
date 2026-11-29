#!/usr/bin/env bash
# name: dictionary 2 derived from the generated sources equals the manifest, with no duplicates per namespace or signature
# Plan: docs/w07-test-plan.md §5.2 (criterion W07.3). `gikh bridge --verify-dictionary` on the real tree; the manifest
# must hold at least one entry and (independently) no duplicate English or Yiddish signature per namespace; and, on a
# scratch copy of bibliotek/ and the sources, the command passes unchanged and fails when an entry is removed or two
# entries swap their Yiddish names (it must be able to reject).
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
UMB="$(sed -n 's/^umbrella: "\(.*\)"[[:space:]]*$/\1/p' bibliotek/manifest.yaml | head -n 1)"
[ -n "$UMB" ] || fail "bibliotek/manifest.yaml has no umbrella line"
[ -d "Sources/$UMB" ] || fail "the generated sources Sources/$UMB do not exist (run gikh bridge --generate)"
[ -d lexicon ] || fail "lexicon/ does not exist"

# The manifest is not empty, and has no duplicate per namespace (independent of the tool).
python3 -I - bibliotek/manifest.yaml <<'PYTHON' || exit 1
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
entries = manifest["entries"]
if not entries:
    die("bibliotek/manifest.yaml has no entry (an empty library must not pass)")
if not manifest["modules"]:
    die("bibliotek/manifest.yaml has no module")
seen_e, seen_y = {}, {}
for e in entries:
    for what, seen, key in (("English", seen_e, (e["namespace"], e["english"])), ("Yiddish", seen_y, (e["namespace"], e["yiddish"]))):
        if key in seen:
            die("the manifest has two entries with the same %s signature in one namespace: %s %s" % (what, key[0], key[1]))
        seen[key] = 1
ms = set()
for m in manifest["modules"]:
    for k in ("english", "yiddish"):
        if (k, m[k]) in ms:
            die("the manifest has two modules with the same %s name %s" % (k, m[k]))
        ms.add((k, m[k]))
print("manifest: %d modules, %d entries, no duplicate English or Yiddish signature in any namespace" % (len(manifest["modules"]), len(entries)))
PYTHON

build_gikh

# 1. The real tree.
bridge --verify-dictionary
echo "gikh bridge --verify-dictionary: the dictionary derived from Sources/$UMB equals bibliotek/manifest.yaml"

# 2. The command must be able to reject: a scratch copy of what it reads.
N="$WORK/neg"
mkdir -p "$N/Sources" || fail "cannot create $N"
cp -R bibliotek "$N/bibliotek" && cp -R "Sources/$UMB" "$N/Sources/$UMB" && cp -R lexicon "$N/lexicon" || fail "cannot copy the inputs to a scratch tree"
verify_in_scratch() { (cd "$N" && "$GBIN/gikh" bridge --verify-dictionary) > "$WORK/neg.out" 2>&1; }
verify_in_scratch || { tail -n 15 "$WORK/neg.out"; fail "self-test: gikh bridge --verify-dictionary fails on an unchanged scratch copy of the tree (it needs more files than bibliotek/, Sources/$UMB and lexicon/?)"; }
cp "$N/bibliotek/manifest.yaml" "$WORK/manifest.orig"
mutate() { python3 -I - "$1" "$N/bibliotek/manifest.yaml" <<'PYTHON'
import re, sys
kind, path = sys.argv[1:3]
lines = open(path, encoding="utf-8").read().split("\n")
idx = [i for i, l in enumerate(lines) if l.startswith("  - {namespace:")]
start = lines.index("entries:")
idx = [i for i in idx if i > start][:2]
if len(idx) < 2:
    print("the manifest has fewer than two entries; cannot build the self-test"); sys.exit(1)
a, b = idx
if kind == "remove":
    del lines[a]
else:
    ya = re.search(r'yiddish: ("[^"]*")', lines[a]).group(1)
    yb = re.search(r'yiddish: ("[^"]*")', lines[b]).group(1)
    if ya == yb:
        print("the first two entries have the same Yiddish name"); sys.exit(1)
    lines[a] = lines[a].replace("yiddish: " + ya, "yiddish: " + yb, 1)
    lines[b] = lines[b].replace("yiddish: " + yb, "yiddish: " + ya, 1)
open(path, "w", encoding="utf-8").write("\n".join(lines))
PYTHON
}
for kind in remove swap; do
    cp "$WORK/manifest.orig" "$N/bibliotek/manifest.yaml"
    mutate "$kind" || fail "self-test: cannot mutate the manifest copy ($kind)"
    if verify_in_scratch; then
        fail "self-test: gikh bridge --verify-dictionary accepted a manifest with an entry changed ($kind)"
    fi
done
echo "W07.3: dictionary 2 derived from Sources/$UMB equals the manifest, with no duplicates; the command rejects a manifest with an entry removed or two Yiddish names swapped"
