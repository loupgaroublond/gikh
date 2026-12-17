#!/usr/bin/env bash
# name: the acceptance run succeeded: the five programs, collected as .gikh sources with XcodeGen projects that take the Gikh package by its release URL, were rebuilt from exactly those sources in a clean directory with the plugin; gikh was installed from the run's tap and the sessions ran brew install; no session transcript reads this repository or the package checkout's Examples, evidence, Tests, tasks or decision log
# Reads only committed files in evidence/WR/acceptance/, written by scripts/release/collect-acceptance.sh
# after the orchestrator's run (scripts/release/acceptance.sh): projects/, release.env, rebuild.tsv,
# facts.json, STATUS. Nothing raw from the run is committed, so nothing raw is read. STATUS is the
# session's own claim and is checked, but the rebuild is the evidence. English names left in the
# .gikh files are reported (latin-names.tsv), not asserted (docs/release.md choice C8).
set -u
fail() { echo "$1"; exit 1; }
ROOT="${GIKH_ROOT:?GIKH_ROOT is not set}"
A="$ROOT/evidence/WR/acceptance"
[ -d "$A" ] || fail "evidence/WR/acceptance does not exist: the acceptance run has not been collected"
python3 -I - "$A" <<'PYTHON'
import hashlib, json, os, re, sys
a = sys.argv[1]
PROGRAMS = ["cli", "recipes", "charts", "library", "viewer"]
problems = []
def read(name):
    p = os.path.join(a, name)
    return open(p, encoding="utf-8", errors="replace").read() if os.path.exists(p) else None
def tree_sha(r):
    fs = sorted(os.path.relpath(os.path.join(x, b), r) for x, _, bs in os.walk(r) for b in bs if b != ".DS_Store")
    return hashlib.sha256("".join("%s\t%s\n" % (f, hashlib.sha256(open(os.path.join(r, f), "rb").read()).hexdigest()) for f in fs).encode()).hexdigest()

status = read("STATUS")
if status is None or status.split("\n", 1)[0].strip() != "DONE":
    problems.append("STATUS is not DONE: %r" % (status.split("\n", 1)[0] if status else None))
env = dict(re.findall(r"^(\w+)='([^']*)'", read("release.env") or "", re.M))
url, version = env.get("PACKAGE_URL", ""), env.get("VERSION", "")
if not url or not version:
    problems.append("release.env has no PACKAGE_URL or VERSION")

# The sources.
gikh_count, shas = {}, {}
for p in PROGRAMS:
    d = os.path.join(a, "projects", p)
    if not os.path.isdir(d):
        problems.append("%s: no project directory" % p); continue
    files = [os.path.relpath(os.path.join(x, b), d) for x, _, bs in os.walk(d) for b in bs]
    gikh = [f for f in files if f.endswith(".gikh")]
    swift = [f for f in files if f.endswith(".swift") and os.path.basename(f) != "Package.swift"]
    gikh_count[p] = len(gikh)
    shas[p] = tree_sha(d)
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

# The rebuild ties the products to these sources.
rows = [l.split("\t") for l in (read("rebuild.tsv") or "").strip().split("\n")[1:] if l]
seen = {r[0]: r for r in rows if len(r) == 6}
built = {r[0]: r[2] for r in (l.split("\t") for l in (read("products.tsv") or "").strip().split("\n")[1:] if l) if len(r) == 4}
for p in PROGRAMS:
    r = seen.get(p)
    if not r:
        problems.append("%s: not in rebuild.tsv" % p); continue
    _, result, product, secs, plugin, sha = r
    if result != "succeeded":
        problems.append("%s: the clean rebuild did not succeed (%s)" % (p, result))
    if p == "cli":
        if product != "executable:cli":
            problems.append("%s: the rebuild's product is %s, not executable:cli" % (p, product))
    else:
        mine = os.path.basename(built.get(p, ""))
        if not (product.startswith("app:") and product.endswith(".app") and len(product) > len("app:.app")):
            problems.append("%s: the rebuild's product is %s, not app:<name>.app" % (p, product))
        elif product != "app:" + mine:
            problems.append("%s: the rebuild's product is %s, not the session's own product %s" % (p, product, mine or "(none in products.tsv)"))
    if not plugin.isdigit() or int(plugin) < gikh_count.get(p, 1):
        problems.append("%s: the rebuild has %s plugin outputs for %d .gikh files" % (p, plugin, gikh_count.get(p, 0)))
    if p in shas and sha != shas[p]:
        problems.append("%s: the committed sources are not the ones that were rebuilt (sha256 differs)" % p)

# Facts derived from every session transcript and from Homebrew at collection time.
try:
    facts = json.loads(read("facts.json") or "")
except ValueError:
    facts = None
if not isinstance(facts, dict):
    problems.append("no facts.json")
    facts = {}
tr = facts.get("transcripts") or {}
if not tr.get("count") or not tr.get("main_session_found"):
    problems.append("the session transcripts were not found when collecting (%r)" % tr)
if not facts.get("brew_install_ran"):
    problems.append("no session ran brew install of gikh (from tool_use inputs)")
hb = facts.get("homebrew_now") or {}
rc = hb.get("receipt") or {}
if hb.get("list_versions") != "gikh %s" % version:
    problems.append("brew list --versions gikh was %r, not 'gikh %s'" % (hb.get("list_versions"), version))
if not hb.get("prefix_is_homebrew"):
    problems.append("gikh is not installed under Homebrew's prefix")
if rc.get("tap") != "gikh-local/gikh":
    problems.append("the install receipt's tap is %r, not gikh-local/gikh" % rc.get("tap"))
if not rc.get("installed_after_start"):
    problems.append("the install receipt is older than the run's start")
if not hb.get("formula_url_is_the_runs_tarball"):
    problems.append("the tap's formula does not download the run's release tarball")
if hb.get("gikh_version") != "gikh %s" % version:
    problems.append("the installed gikh --version is %r" % hb.get("gikh_version"))
reads = facts.get("reads") or {}
for k in sorted(reads):
    if k != "read_tool_paths_outside_work_and_release" and reads[k] != 0:
        problems.append("the transcripts show %s = %r" % (k, reads[k]))
if not any(k.startswith("checkouts_gikh_Examples") for k in reads):
    problems.append("facts.json does not count reads of the package checkout's Examples/")

for p in problems:
    print(p)
if problems:
    sys.exit("%d problem(s)" % len(problems))
print(read("latin-names.tsv") or "")
print("rebuilt from the committed .gikh sources: %s" % ", ".join("%s (%s plugin outputs)" % (p, seen[p][4]) for p in PROGRAMS))
print("brew: %s from %s, installed %s; %d transcript(s), no reads of the repository or the checkout's Examples" % (hb.get("list_versions"), rc.get("tap"), rc.get("time"), tr.get("count")))
print("the acceptance run built the five programs from .gikh sources with the released toolchain")
PYTHON
