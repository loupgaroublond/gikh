#!/usr/bin/env bash
# name: the acceptance run succeeded: STATUS is DONE; five program directories with .gikh sources only and an XcodeGen project.yml that takes the Gikh package by its release URL; five built products; gikh installed with brew; the transcript never names this repository
# Reads evidence/WR/acceptance/, written by scripts/release/collect-acceptance.sh after the
# orchestrator's run (scripts/release/acceptance.sh). English names left in the .gikh files are
# reported (latin-names.tsv), not asserted (docs/release.md choice C8).
set -u
fail() { echo "$1"; exit 1; }
ROOT="${GIKH_ROOT:?GIKH_ROOT is not set}"
A="$ROOT/evidence/WR/acceptance"
[ -d "$A" ] || fail "evidence/WR/acceptance does not exist: the acceptance run has not been collected"
python3 -I - "$A" <<'PYTHON'
import os, re, sys
a = sys.argv[1]
problems = []
def read(name):
    p = os.path.join(a, name)
    return open(p, encoding="utf-8", errors="replace").read() if os.path.exists(p) else None
status = read("STATUS")
if status is None or status.split("\n", 1)[0].strip() != "DONE":
    problems.append("STATUS is not DONE: %r" % (status.split("\n", 1)[0] if status else None))
env = dict(re.findall(r"^(\w+)='([^']*)'", read("release.env") or "", re.M))
url = env.get("PACKAGE_URL", "")
if not url:
    problems.append("release.env has no PACKAGE_URL")
for p in ["cli", "recipes", "charts", "library", "viewer"]:
    d = os.path.join(a, "projects", p)
    if not os.path.isdir(d):
        problems.append("%s: no project directory" % p); continue
    files = [os.path.relpath(os.path.join(x, b), d) for x, _, bs in os.walk(d) for b in bs]
    gikh = [f for f in files if f.endswith(".gikh")]
    swift = [f for f in files if f.endswith(".swift") and os.path.basename(f) != "Package.swift"]
    if not gikh:
        problems.append("%s: no .gikh file" % p)
    if swift:
        problems.append("%s: .swift sources: %s" % (p, ", ".join(swift[:5])))
    yml = os.path.join(d, "project.yml")
    if not os.path.exists(yml):
        problems.append("%s: no project.yml" % p)
    else:
        t = open(yml, encoding="utf-8").read()
        if url and url not in t:
            problems.append("%s: project.yml does not take the package by its release URL" % p)
        if re.search(r"^\s+path:\s*\S*(gikh|Gikh)", t, re.M):
            problems.append("%s: project.yml takes a package by path" % p)
products = read("products.tsv") or ""
for line in products.strip().split("\n")[1:]:
    cols = line.split("\t")
    if len(cols) < 2 or cols[1] == "missing":
        problems.append("%s: no built product" % cols[0])
if len(products.strip().split("\n")) != 6:
    problems.append("products.tsv does not list five programs")
transcript = (read("transcript.jsonl") or "") + (read("tmux.log") or "")
if not transcript:
    problems.append("no transcript")
if not re.search(r"brew (install|reinstall) [\w/-]*gikh", transcript):
    problems.append("the transcript shows no brew install of gikh")
if (read("repo-mentions.txt") or "x").strip() != "0":
    problems.append("the transcript names this repository's path %s time(s)" % (read("repo-mentions.txt") or "?").strip())
for p in problems:
    print(p)
if problems:
    sys.exit("%d problem(s)" % len(problems))
print(read("latin-names.tsv") or "")
print("the acceptance run built the five programs from .gikh sources with the released toolchain")
PYTHON
