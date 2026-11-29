#!/usr/bin/env bash
# name: dictionary 5 (macros and selectors) is documented, loads, and is applied by B→C in the fixtures
# Plan: docs/w07-test-plan.md §8.2 (criterion W07.6). The locked suite W07_6_ (which runs B→C on the fixtures), the
# documentation section, and the real bibliotek/macros-and-selectors.yaml: it loads (`gikh bridge --lexicon-check`
# loads it), has at least one macro, every `module` is a configured group and every `task` is a fallback task.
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

run_suite 6

grep -Eq '^#{1,6} .*Dictionary 5: macros and selectors' docs/bibliotek-generator.md \
    || fail "docs/bibliotek-generator.md has no section titled 'Dictionary 5: macros and selectors'"
echo "docs/bibliotek-generator.md documents dictionary 5"

for f in bibliotek/config.yaml bibliotek/macros-and-selectors.yaml; do
    [ -s "$f" ] || fail "$f does not exist or is empty"
done
[ -d tasks ] || fail "tasks/ does not exist"
python3 -I - bibliotek/macros-and-selectors.yaml bibliotek/config.yaml <<'PYTHON' || exit 1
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
s = sections(sys.argv[1])
macros, selectors = items(s, "macros"), items(s, "selectors")
config = load_config(sys.argv[2])
if not macros:
    die("bibliotek/macros-and-selectors.yaml has no macro (the examples use @State, @Model, @Query ...)")
groups = set(g["english"] for g in config["groups"])
bad = []
for kind, lst in (("macro", macros), ("selector", selectors)):
    for d in lst:
        if "task" not in d:
            bad.append("%s %s has no task" % (kind, d.get("english"))); continue
        r = fallback_task_ok(d["task"])
        if r:
            bad.append("%s %s: task %s: %s" % (kind, d["english"], d["task"], r))
for d in macros:
    if d.get("module") not in groups:
        bad.append("macro %s: module %r is not a group of bibliotek/config.yaml" % (d.get("english"), d.get("module")))
for d in selectors:
    t = d.get("type", "")
    if t.split(".")[0] not in groups:
        bad.append("selector %s: type %r does not start with a group of bibliotek/config.yaml" % (d.get("english"), t))
if bad:
    for b in bad[:40]:
        print(b)
    die("%d problems in bibliotek/macros-and-selectors.yaml" % len(bad))
print("dictionary 5: %d macros and %d selectors; every task is a fallback task, every module a configured group" % (len(macros), len(selectors)))
PYTHON
build_gikh
bridge --lexicon-check
echo "W07.6: dictionary 5 is documented, loads, and its fallback tasks exist; the locked W07_6_ suite applies it in B→C"
