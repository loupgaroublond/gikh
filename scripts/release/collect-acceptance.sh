#!/usr/bin/env bash
# name: collects the evidence of a finished acceptance run into evidence/WR/acceptance/: the sources, STATUS, the build log, facts derived from every session transcript and from Homebrew, and a clean rebuild of the five programs from their .gikh sources; refuses if anything private is left
# docs/release.md §4. Run by the orchestrator after the session has stopped.
#
#   scripts/release/collect-acceptance.sh <run-dir>              collect (replaces evidence/WR/acceptance/)
#   scripts/release/collect-acceptance.sh <run-dir> --cleanup    afterwards: kill the tmux session,
#                                                                brew uninstall gikh, brew untap
# Collect and run scripts/release/check.sh WR.6 BEFORE --cleanup: collecting reads the live Homebrew
# install (facts.json), so a collection WR.6 rejects can be redone only while it is there.
#
# Nothing raw is copied: no session transcript, no tmux pane log (they hold the account name, the
# user's email address, session ids and temporary paths). Writes, into a staging directory:
#   STATUS, BUILD-LOG.md    the session's own files (self-reported)
#   release.env             the run's release values
#   projects/<program>/     every file of each program but build products (no DerivedData, .build,
#                           *.xcodeproj, .swiftpm)
#   products.tsv            the products the session built (program, kind, path, bytes)
#   latin-names.tsv         Latin-letter names left in each program's .gikh files outside strings,
#                           comments and regex literals, `_` not counted
#   facts.json              derived facts: the session transcripts found (count and sha256 only),
#                           tool calls by name, the brew commands the sessions ran (from tool_use
#                           inputs), counts of reads of this repository and of the package checkout's
#                           Examples/, evidence/, Tests/, tasks/, DECISIONS.md, the Homebrew install
#                           as found now (version, tap, receipt time, the formula's url)
#   rebuild.tsv             each program rebuilt from the collected sources in a clean directory
#                           (xcodegen generate, xcodebuild build): result, product, seconds, plugin
#                           outputs, the sha256 of the collected source tree
# Home paths become ~ and the run directory's own path is kept only in that form. Then every
# staged file is scanned by privacy-scan.py; on any finding nothing is written to the repository
# and the exit status is 1. GIKH_COLLECT_NO_REBUILD=1 skips the rebuild (rebuild.tsv then says
# "skipped", which WR.6 fails).
set -euo pipefail
fail() { echo "collect-acceptance.sh: $1" >&2; exit 1; }
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -P)"
[ $# -ge 1 ] || fail "usage: scripts/release/collect-acceptance.sh <run-dir> [--cleanup]"
RUN="$(cd "$1" && pwd -P)"
[ -f "$RUN/run.env" ] || fail "$RUN/run.env does not exist (not an acceptance run directory)"
. "$RUN/run.env"
export HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_ANALYTICS=1 NO_COLOR=1
if [ "${2:-}" = "--cleanup" ]; then
    tmux kill-session -t "$SESSION" 2> /dev/null || true
    brew uninstall --formula "$TAP/gikh" 2> /dev/null || true
    brew untap "$TAP" 2> /dev/null || true
    echo "killed tmux session $SESSION; uninstalled $TAP/gikh; untapped $TAP. The run directory $RUN is left; delete it when done."
    exit 0
fi
OUT="$ROOT/evidence/WR/acceptance"
SCRATCH="$(mktemp -d)" || fail "cannot create a temporary directory"
SCRATCH="$(cd "$SCRATCH" && pwd -P)"
trap 'rm -rf "${SCRATCH:?}"' EXIT
STAGE="$SCRATCH/acceptance"
mkdir -p "$STAGE/projects"

# 1. The session's own files and the sources.
for f in STATUS BUILD-LOG.md; do [ -f "$WORK/$f" ] && cp "$WORK/$f" "$STAGE/$f"; done
cp "$RUN/release/release.env" "$STAGE/release.env"
for p in cli recipes charts library viewer; do
    [ -d "$WORK/$p" ] || continue
    (cd "$WORK" && tar -cf - --exclude=DerivedData --exclude=.build --exclude='*.xcodeproj' --exclude=.swiftpm --exclude=.DS_Store "$p") | (cd "$STAGE/projects" && tar -xf -)
done

# 2. The Homebrew install as it is now, read only.
BREW_VERSIONS="$(brew list --versions gikh 2> /dev/null || true)"
BREW_PREFIX="$(brew --prefix gikh 2> /dev/null || true)"
BREW_CELLAR="$(brew --cellar gikh 2> /dev/null || true)"
TAP_REPO="$(brew --repository "$TAP" 2> /dev/null || true)"

# 3. Products, English names, facts; home paths become ~.
python3 -I - "$WORK" "$STAGE" "$ROOT" "$HOME" "$RUN" "$SESSION_ID" "$TAP" "$STARTED" "$BREW_VERSIONS" "$BREW_PREFIX" "$BREW_CELLAR" "$TAP_REPO" <<'PYTHON'
import collections, datetime, glob, hashlib, json, os, re, sys
work, out, root, home, run, session_id, tap, started, brew_versions, brew_prefix, brew_cellar, tap_repo = sys.argv[1:13]
PROGRAMS = ["cli", "recipes", "charts", "library", "viewer"]
rows = []
for p in PROGRAMS:
    d = os.path.join(work, p, "DerivedData", "Build", "Products", "Debug")
    found = None
    if os.path.isdir(d):
        for n in sorted(os.listdir(d)):
            f = os.path.join(d, n)
            if p != "cli" and n.endswith(".app") and os.path.isdir(os.path.join(f, "Contents", "MacOS")):
                found = ("app", f); break
            if p == "cli" and os.path.isfile(f) and os.access(f, os.X_OK) and "." not in n:
                found = ("executable", f); break
    if found:
        size = sum(os.path.getsize(os.path.join(a, b)) for a, _, bs in os.walk(found[1]) for b in bs) if os.path.isdir(found[1]) else os.path.getsize(found[1])
        rows.append("%s\t%s\t%s\t%d" % (p, found[0], os.path.relpath(found[1], work), size))
    else:
        rows.append("%s\tmissing\t-\t0" % p)
open(os.path.join(out, "products.tsv"), "w", encoding="utf-8").write("program\tkind\tproduct\tbytes\n" + "\n".join(rows) + "\n")

# Latin-letter names outside strings, comments and regex literals (approximate); `_` is not a name.
latin = []
for p in PROGRAMS:
    names = set(); count = 0
    for a, _, bs in os.walk(os.path.join(out, "projects", p)):
        for b in bs:
            if not b.endswith(".gikh"):
                continue
            t = open(os.path.join(a, b), encoding="utf-8", errors="replace").read()
            t = re.sub(r"/\*.*?\*/", " ", t, flags=re.S)
            t = re.sub(r"#+/.*?/#+", " ", t, flags=re.S)
            t = re.sub(r'"""(.|\n)*?"""|"(\\.|[^"\\\n])*"', " ", t)
            t = re.sub(r"//[^\n]*", " ", t)
            for m in re.findall(r"(?<![\w#@])[A-Za-z_][A-Za-z0-9_]*", t):
                if m == "_":
                    continue
                count += 1; names.add(m)
    latin.append("%s\t%d\t%s" % (p, count, " ".join(sorted(names))))
open(os.path.join(out, "latin-names.tsv"), "w", encoding="utf-8").write("program\toccurrences\tnames\n" + "\n".join(latin) + "\n")

# The session transcripts: every JSONL under the Claude projects directory of the run's working
# directory (main session and teammates or sub-agents), read, never copied.
encoded = re.sub(r"[^A-Za-z0-9]", "-", work)
pdir = os.path.join(home, ".claude", "projects", encoded)
transcripts = sorted(glob.glob(os.path.join(pdir, "**", "*.jsonl"), recursive=True))
main_found = any(os.path.basename(t) == session_id + ".jsonl" for t in transcripts)

def tilde(s):
    return s.replace(home, "~")

# This repository: this checkout and, for a jj workspace, the main checkout it belongs to.
repo_paths = {root}
jjrepo = os.path.join(root, ".jj", "repo")
if os.path.isfile(jjrepo):
    target = open(jjrepo, encoding="utf-8").read().strip()
    target = target if os.path.isabs(target) else os.path.normpath(os.path.join(root, ".jj", target))
    repo_paths.add(os.path.dirname(os.path.dirname(target)))
repo_forms = sorted(repo_paths | {tilde(r) for r in repo_paths if r.startswith(home)})
CHECKOUT = {name: re.compile(r"checkouts/gikh/%s" % re.escape(name)) for name in ["Examples", "evidence", "Tests", "tasks", "DECISIONS.md"]}
EXAMPLE_HINTS = re.compile(r"Examples/")

tools = collections.Counter()
brew = []
counts = {"repo_path_in_tool_inputs": 0, "repo_path_anywhere": 0, "examples_dir_anywhere": 0}
for k in CHECKOUT:
    counts["checkouts_gikh_%s_in_tool_inputs" % k] = 0
    counts["checkouts_gikh_%s_anywhere" % k] = 0
reads_outside = collections.Counter()
hashes = []
for t in transcripts:
    raw = open(t, "rb").read()
    hashes.append(hashlib.sha256(raw).hexdigest())
    text = raw.decode("utf-8", errors="replace")
    counts["repo_path_anywhere"] += sum(text.count(r) for r in repo_forms)
    counts["examples_dir_anywhere"] += len(EXAMPLE_HINTS.findall(text))
    for k, rx in CHECKOUT.items():
        counts["checkouts_gikh_%s_anywhere" % k] += len(rx.findall(text))
    for line in text.split("\n"):
        try:
            e = json.loads(line)
        except ValueError:
            continue
        m = e.get("message") if isinstance(e, dict) else None
        if not isinstance(m, dict) or not isinstance(m.get("content"), list):
            continue
        for b in m["content"]:
            if not (isinstance(b, dict) and b.get("type") == "tool_use"):
                continue
            tools[b.get("name", "?")] += 1
            inp = b.get("input") or {}
            blob = json.dumps(inp, ensure_ascii=False)
            counts["repo_path_in_tool_inputs"] += sum(blob.count(r) for r in repo_forms)
            for k, rx in CHECKOUT.items():
                counts["checkouts_gikh_%s_in_tool_inputs" % k] += len(rx.findall(blob))
            if b.get("name") == "Bash":
                for seg in re.split(r"&&|\|\||;|\n|\|", inp.get("command", "")):
                    seg = seg.strip()
                    if re.match(r"^(HOMEBREW_\w+=\S+\s+)*brew\s", seg):
                        brew.append(re.sub(r"\s+", " ", tilde(seg.replace(run, "<run>"))))
            fp = inp.get("file_path") or inp.get("path")
            if isinstance(fp, str) and os.path.isabs(fp) and not (fp.startswith(work + "/") or fp.startswith(run + "/release/")):
                reads_outside[os.sep.join(tilde(fp).split(os.sep)[:3])] += 1

def receipt():
    f = os.path.join(brew_cellar, brew_versions.split()[-1], "INSTALL_RECEIPT.json") if brew_cellar and brew_versions else ""
    if not f or not os.path.exists(f):
        return {}
    d = json.load(open(f, encoding="utf-8"))
    when = datetime.datetime.fromtimestamp(d.get("time", 0), datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    return {"tap": (d.get("source") or {}).get("tap"), "time": when, "installed_after_start": when >= started}
formula_url = None
if tap_repo:
    fp = os.path.join(tap_repo, "Formula", "gikh.rb")
    if os.path.exists(fp):
        m = re.search(r'^\s*url "([^"]+)"', open(fp, encoding="utf-8").read(), re.M)
        formula_url = m.group(1) if m else None
version = dict(re.findall(r"^(\w+)='([^']*)'", open(os.path.join(run, "release", "release.env"), encoding="utf-8").read(), re.M)).get("VERSION")
brew_bin = os.path.join(brew_prefix, "bin", "gikh") if brew_prefix else ""
facts = {
    "started": started,
    "collected": datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
    "release_version": version,
    "work_dir_entries": sorted(os.listdir(work)),
    "transcripts": {"count": len(transcripts), "main_session_found": main_found, "sha256": sorted(hashes)},
    "tool_uses": dict(sorted(tools.items())),
    "brew_commands": list(dict.fromkeys(brew)),
    "brew_install_ran": any(re.match(r"^(HOMEBREW_\w+=\S+\s+)*brew (install|reinstall) (--\S+ )*\S*gikh\b", c) for c in brew),
    "reads": dict(counts, read_tool_paths_outside_work_and_release=dict(sorted(reads_outside.items()))),
    "homebrew_now": {
        "list_versions": brew_versions or None,
        "prefix_is_homebrew": bool(brew_prefix) and not brew_prefix.startswith(home),
        "receipt": receipt(),
        "formula_url_is_the_runs_tarball": formula_url == "file://%s/release/gikh-%s.tar.gz" % (run, version),
        "gikh_version": os.popen("'%s' --version 2>/dev/null" % brew_bin).read().strip() if brew_bin and os.path.exists(brew_bin) else None,
    },
}
open(os.path.join(out, "facts.json"), "w", encoding="utf-8").write(json.dumps(facts, ensure_ascii=False, indent=2) + "\n")
for a, _, bs in os.walk(out):
    for b in bs:
        f = os.path.join(a, b)
        try:
            t = open(f, encoding="utf-8").read()
        except (UnicodeDecodeError, OSError):
            continue
        if home in t:
            open(f, "w", encoding="utf-8").write(t.replace(home, "~"))
PYTHON

# 4. The rebuild: each program from the collected sources, in a clean directory, against the run's
# release (project.yml's ~ expanded again), with a clean derived-data directory.
# The sha256 of a source tree: of "<relative path>\t<sha256 of the file>\n" for every file but
# .DS_Store, sorted by path; WR.6 computes the same over the committed projects/<program>/.
tree_sha() { python3 -I -c 'import hashlib, os, sys
r = sys.argv[1]
fs = sorted(os.path.relpath(os.path.join(a, b), r) for a, _, bs in os.walk(r) for b in bs if b != ".DS_Store")
print(hashlib.sha256("".join("%s\t%s\n" % (f, hashlib.sha256(open(os.path.join(r, f), "rb").read()).hexdigest()) for f in fs).encode()).hexdigest())' "$1"; }
# A GUI program's product: the one *.app directly in the products directory $1 that has an
# executable regular file in Contents/MacOS, whatever its name; prints its name, else fails.
gui_product() {
    local a n=0 name=
    for a in "$1"/*.app; do
        [ -d "$a" ] || continue
        [ -n "$(find "$a/Contents/MacOS" -maxdepth 1 -type f -perm -u+x 2> /dev/null)" ] || continue
        n=$((n + 1)); name="${a##*/}"
    done
    [ "$n" -eq 1 ] && printf '%s' "$name"
}
printf 'program\tresult\tproduct\tseconds\tplugin_outputs\tsources_sha256\n' > "$STAGE/rebuild.tsv"
for p in cli recipes charts library viewer; do
    src="$STAGE/projects/$p"
    if [ ! -d "$src" ]; then printf '%s\tno-sources\t-\t0\t0\t-\n' "$p" >> "$STAGE/rebuild.tsv"; continue; fi
    sha="$(tree_sha "$src")"
    if [ -n "${GIKH_COLLECT_NO_REBUILD:-}" ]; then printf '%s\tskipped\t-\t0\t0\t%s\n' "$p" "$sha" >> "$STAGE/rebuild.tsv"; continue; fi
    B="$SCRATCH/rebuild/$p"; mkdir -p "$B"; cp -R "$src/." "$B/"
    sed -i '' "s|file://~/|file://$HOME/|g" "$B/project.yml"
    result=failed; product=-; plugin=0
    t0=$(date +%s)
    if [ -n "$(find "$B" -name '*.swift' ! -name Package.swift)" ]; then result=swift-sources
    elif (cd "$B" && xcodegen generate > "$SCRATCH/gen-$p.log" 2>&1 \
        && xcodebuild build -project "$p.xcodeproj" -scheme "$p" -configuration Debug -destination platform=macOS \
            -derivedDataPath "$B/DerivedData" -skipPackagePluginValidation > "$SCRATCH/build-$p.log" 2>&1) \
        && grep -q '\*\* BUILD SUCCEEDED \*\*' "$SCRATCH/build-$p.log"; then
        D="$B/DerivedData/Build/Products/Debug"
        if [ "$p" = cli ] && [ -x "$D/cli" ] && [ -f "$D/cli" ]; then product=executable:cli; result=succeeded
        elif [ "$p" != cli ] && app="$(gui_product "$D")"; then product="app:$app"; result=succeeded
        else result=no-product; fi
        plugin="$(find "$B/DerivedData" -path '*GikhPlugin*' -name '*.swift' 2> /dev/null | wc -l | tr -d ' ')"
    else
        grep -E 'error:' "$SCRATCH/build-$p.log" 2> /dev/null | head -n 10 | sed "s|$HOME|~|g" >&2 || true
    fi
    secs=$(( $(date +%s) - t0 ))
    printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$p" "$result" "$product" "$secs" "$plugin" "$sha" >> "$STAGE/rebuild.tsv"
    echo "rebuilt $p: $result ($product, ${secs}s, $plugin plugin outputs)"
    rm -rf "${B:?}"
done

# 5. Refuse anything private; only then replace evidence/WR/acceptance/.
if ! python3 -I "$ROOT/scripts/release/privacy-scan.py" --root "$STAGE" "$STAGE"; then
    fail "private data left in the collected files (listed above); evidence/WR/acceptance/ was not changed"
fi
rm -rf "$OUT"; mkdir -p "$(dirname "$OUT")"; cp -R "$STAGE" "$OUT"
echo "collected into evidence/WR/acceptance/:"
cat "$OUT/rebuild.tsv"
echo "STATUS (self-reported): $(head -n 1 "$OUT/STATUS" 2> /dev/null || echo '(none)')"
