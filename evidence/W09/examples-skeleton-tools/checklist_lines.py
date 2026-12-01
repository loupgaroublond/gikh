#!/usr/bin/env python3
"""Regenerates the stale line numbers of Examples/<app>/CHECKLIST.md (task 0130, F5).

    python3 -I evidence/W09/examples-skeleton-tools/checklist_lines.py <app> [--write]

Reads the app's Mode A sources from <GIKH_MODE_A_DIR or <repo>/.mode-a>/<app>/Sources (a directory made
by scripts/examples/mode-a.sh works too) and Examples/<app>/CHECKLIST.md (GIKH_ROOT, default: the
repository holding this file). It runs the rule of check W09x.1 (scripts/examples/checklist.py) first.
For every "`name` ... is on none of the row's cited lines" problem it looks in the cited file for the
lines that hold the name (as a token, the way checklist.py reads it) and moves the location the name
belongs to (the nearest one in the row's text) there: a plain line number is replaced when nothing on
the old line supports a name of that location, otherwise the new lines are added (`:L,c`, consecutive
lines become a range). Without --write it prints the proposed edits and changes nothing. The text of a
row is never changed except for these numbers. A name found on no line of the cited file is reported,
never guessed. Afterwards run W09x.1 again, and look at the diff: it is a proposal tool.
Because Mode A, Mode B and Mode C share line numbers, one set of numbers holds for all of them.
"""
import os, re, subprocess, sys
sys.dont_write_bytecode = True
repo = os.environ.get("GIKH_ROOT") or os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../.."))
sys.path.insert(0, os.path.join(repo, "scripts/examples"))
from swifttok import tokenize

app = sys.argv[1]
write = "--write" in sys.argv
mode_a = os.path.join(os.environ.get("GIKH_MODE_A_DIR") or os.path.join(repo, ".mode-a"), app)
mode_a_sources = os.path.join(mode_a, "Sources")
ex = os.path.join(repo, "Examples", app)
path = os.path.join(ex, "CHECKLIST.md")

LOC = re.compile(r"(?P<file>(?:[\w./\-]|[^\x00-\x7f])*?\.(?:gikh|yml))?:(?P<spec>\d+(?:\s*[-–]\s*\d+)?(?:,\d+(?:\s*[-–]\s*\d+)?)*)")
NAME = re.compile(r"^[@#.\\]*([A-Za-z_][A-Za-z0-9_]*(?:\.[A-Za-z_][A-Za-z0-9_]*)*)")


def run_check():
    p = subprocess.run([sys.executable, "-I", os.path.join(repo, "scripts/examples/checklist.py"), app, ex, mode_a_sources],
                       capture_output=True, text=True)
    return p.stdout


def find_file(stem):
    for base in (mode_a_sources, os.path.join(mode_a, "Harness")):
        for dp, _dn, fn in os.walk(base):
            if stem + ".swift" in fn:
                return os.path.join(dp, stem + ".swift")


def is_api_name(span):  # as scripts/examples/checklist.py
    if "/" in span or " " in span.strip():
        return bool(re.match(r"^[@#.\\]*[A-Za-z_]\w*(\.\w+)*\(", span))
    if re.search(r"\.(py|txt|json|html|yml|plist|md|gikh|swift|sh)$", span):
        return False
    if re.fullmatch(r"[a-z]+(\.[a-z][\w-]*)+", span) and ("-" in span or span.count(".") >= 2):
        return False
    return not span.startswith("-")


cache = {}


def token_lines(file_ref):
    """{line: set of word tokens} of a cited file as Mode A (project.yml: its own text)."""
    if file_ref in cache:
        return cache[file_ref]
    out = {}
    if file_ref == "project.yml":
        for i, l in enumerate(open(os.path.join(ex, "project.yml"), encoding="utf-8").read().split("\n"), 1):
            out[i] = set(re.findall(r"[A-Za-z_][A-Za-z0-9_.-]*", l)) | set(re.findall(r"[A-Za-z_][A-Za-z0-9_]*", l))
    else:
        p = find_file(file_ref[:-5])
        if p:
            for t in tokenize(open(p, encoding="utf-8", newline="").read(), "swift"):
                if t.kind in ("word", "pound"):
                    out.setdefault(t.line, set()).add(t.text.lstrip("#").strip("`"))
                elif t.kind == "str_text":
                    out.setdefault(t.line, set()).update(re.findall(r"[A-Za-z_][A-Za-z0-9_]*", t.text))
    cache[file_ref] = out
    return out


out = run_check()
problems = re.findall(r"PROBLEM: CHECKLIST.md line (\d+): `([^`]+)` \(name (\w+)\) is on none", out)
if not problems:
    print("no stale name: nothing to do")
    sys.exit(0)
lines = open(path, encoding="utf-8").read().split("\n")
report = []
for ln in sorted({int(p[0]) for p in problems}):
    text = lines[ln - 1]
    locs, last = [], None
    for m in LOC.finditer(text):
        if m.group("file"):
            last = m.group("file")
        if last is None:
            continue
        nums = []
        for part in m.group("spec").split(","):
            ends = [int(x) for x in re.split(r"\s*[-–]\s*", part.strip())]
            nums.append((ends[0], ends[-1]))
        locs.append({"m": m, "file": last, "nums": nums, "names": [], "add": set()})
    if not locs:
        continue
    bad = {k for l, _sp, k in problems if int(l) == ln}
    # every checked name of the row belongs to the nearest location in the text
    for sm in re.finditer(r"`([^`]+)`", text):
        span = sm.group(1)
        if re.search(r"\.(gikh|swift|yml):\d", span) or not NAME.match(span) or not is_api_name(span):
            continue
        key = NAME.match(span).group(1).split(".")[-1]
        near = min(locs, key=lambda l: min(abs(sm.start() - l["m"].end()), abs(l["m"].start() - sm.end())))
        near["names"].append((span, key))
    for l in locs:
        # (the lines of a location are not extended here: a name on a continuation line is found
        # as a candidate and the line is added, which is harmless)
        have = set()
        for lo, hi in l["nums"]:
            for k in range(lo, hi + 1):
                have |= token_lines(l["file"]).get(k, set())
        for span, key in l["names"]:
            if key not in bad or key in have:
                continue
            cands = [k for k, w in token_lines(l["file"]).items() if key in w]
            if not cands:
                report.append("line %d: `%s` is on no line of %s; edit by hand" % (ln, span, l["file"]))
                continue
            l["add"].add(min(cands, key=lambda k: (min(abs(k - lo) for lo, _h in l["nums"]), k)))
    for l in reversed(locs):
        if not l["add"]:
            continue
        old_lines = {k for lo, hi in l["nums"] for k in range(lo, hi + 1)}
        supports = any(key in token_lines(l["file"]).get(k, set()) for k in old_lines for _s, key in l["names"])
        single = len(l["nums"]) == 1 and l["nums"][0][0] == l["nums"][0][1]
        if single and not supports and max(abs(c - l["nums"][0][0]) for c in l["add"]) <= 8:
            chosen = set(l["add"])
        else:
            chosen = old_lines | l["add"]
        parts, run = [], []
        for k in sorted(chosen):
            if run and k == run[-1] + 1:
                run.append(k)
            else:
                if run:
                    parts.append(run)
                run = [k]
        parts.append(run)
        spec = ",".join(str(r[0]) if len(r) == 1 else "%d-%d" % (r[0], r[-1]) for r in parts)
        m = l["m"]
        text = text[:m.start("spec")] + spec + text[m.end("spec"):]
        report.append("line %d: %s:%s -> %s:%s (for %s)" % (
            ln, l["file"], m.group("spec"), l["file"], spec,
            ", ".join("`%s`" % s for s, k in l["names"] if k in bad)))
    lines[ln - 1] = text
print("\n".join(report))
if write:
    open(path, "w", encoding="utf-8").write("\n".join(lines))
    print("written; run W09x.1 again (scripts/checks/W09%s.1.sh)" % {"cli": "a", "swiftui": "b", "charts": "c", "swiftdata": "d", "viewer": "e"}[app])
