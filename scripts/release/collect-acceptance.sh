#!/usr/bin/env bash
# name: copies the evidence of a finished acceptance run into evidence/WR/acceptance/ (sources, status, build log, transcripts, product list, English names left), with home-directory paths replaced by ~
# docs/release.md §4. Run by the orchestrator after the session has stopped.
#
#   scripts/release/collect-acceptance.sh <run-dir>              collect (replaces evidence/WR/acceptance/)
#   scripts/release/collect-acceptance.sh <run-dir> --cleanup    afterwards: kill the tmux session,
#                                                                brew uninstall gikh, brew untap
#
# Writes evidence/WR/acceptance/: STATUS, BUILD-LOG.md, release.env, projects/<program>/ (every file
# but build products: no DerivedData, .build, *.xcodeproj, .swiftpm), transcript.jsonl (the
# session's JSONL), tmux.log (the pane, escape sequences removed), products.tsv (program, kind,
# product path relative to the work directory, size; "missing" when there is none),
# latin-names.tsv (program, count and list of Latin-letter names left in its .gikh files outside
# strings and comments), repo-mentions.txt (how often the transcript names this repository's path).
set -euo pipefail
fail() { echo "collect-acceptance.sh: $1" >&2; exit 1; }
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -P)"
[ $# -ge 1 ] || fail "usage: scripts/release/collect-acceptance.sh <run-dir> [--cleanup]"
RUN="$(cd "$1" && pwd -P)"
[ -f "$RUN/run.env" ] || fail "$RUN/run.env does not exist (not an acceptance run directory)"
. "$RUN/run.env"
if [ "${2:-}" = "--cleanup" ]; then
    export HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_ANALYTICS=1
    tmux kill-session -t "$SESSION" 2> /dev/null || true
    brew uninstall --formula "$TAP/gikh" 2> /dev/null || true
    brew untap "$TAP" 2> /dev/null || true
    echo "killed tmux session $SESSION; uninstalled $TAP/gikh; untapped $TAP. The run directory $RUN is left; delete it when done."
    exit 0
fi
OUT="$ROOT/evidence/WR/acceptance"
rm -rf "$OUT"; mkdir -p "$OUT/projects"
for f in STATUS BUILD-LOG.md; do [ -f "$WORK/$f" ] && cp "$WORK/$f" "$OUT/$f"; done
cp "$RUN/release/release.env" "$OUT/release.env"
for p in cli recipes charts library viewer; do
    [ -d "$WORK/$p" ] || continue
    (cd "$WORK" && tar -cf - --exclude=DerivedData --exclude=.build --exclude='*.xcodeproj' --exclude=.swiftpm --exclude=.DS_Store "$p") | (cd "$OUT/projects" && tar -xf -)
done
JSONL="$(find "$HOME/.claude/projects" -name "$SESSION_ID.jsonl" 2> /dev/null | head -n 1)"
[ -n "$JSONL" ] && cp "$JSONL" "$OUT/transcript.jsonl"
[ -f "$RUN/tmux.log" ] && python3 -I -c '
import re, sys
t = open(sys.argv[1], encoding="utf-8", errors="replace").read()
t = re.sub(r"\x1b\[[0-?]*[ -/]*[@-~]|\x1b\][^\x07\x1b]*(\x07|\x1b\\)|\x1b[()][A-Z0-9]|\x1b[=>]|\r", "", t)
open(sys.argv[2], "w", encoding="utf-8").write(t)' "$RUN/tmux.log" "$OUT/tmux.log"
python3 -I - "$WORK" "$OUT" "$ROOT" "$HOME" <<'PYTHON'
import os, re, sys
work, out, root, home = sys.argv[1:5]
rows = []
for p in ["cli", "recipes", "charts", "library", "viewer"]:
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
# Latin-letter names outside strings and comments (approximate: "…" strings, // and /* */ comments).
latin = []
for p in ["cli", "recipes", "charts", "library", "viewer"]:
    names = set(); count = 0
    for a, _, bs in os.walk(os.path.join(work, p)):
        if "DerivedData" in a or ".build" in a:
            continue
        for b in bs:
            if not b.endswith(".gikh"):
                continue
            t = open(os.path.join(a, b), encoding="utf-8", errors="replace").read()
            t = re.sub(r"/\*.*?\*/", " ", t, flags=re.S)
            t = re.sub(r'"""(.|\n)*?"""|"(\\.|[^"\\\n])*"', " ", t)
            t = re.sub(r"//[^\n]*", " ", t)
            for m in re.findall(r"(?<![\w#@])[A-Za-z_][A-Za-z0-9_]*", t):
                count += 1; names.add(m)
    latin.append("%s\t%d\t%s" % (p, count, " ".join(sorted(names))))
open(os.path.join(out, "latin-names.tsv"), "w", encoding="utf-8").write("program\toccurrences\tnames\n" + "\n".join(latin) + "\n")
mentions = 0
for f in ("transcript.jsonl", "tmux.log"):
    path = os.path.join(out, f)
    if os.path.exists(path):
        mentions += open(path, encoding="utf-8", errors="replace").read().count(root)
open(os.path.join(out, "repo-mentions.txt"), "w", encoding="utf-8").write("%d\n" % mentions)
# Home-directory paths become ~ in every collected text file.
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
echo "collected into evidence/WR/acceptance/:"
cat "$OUT/products.tsv"
echo "STATUS: $(head -n 1 "$OUT/STATUS" 2> /dev/null || echo '(none)')"
echo "repository path named in the transcript: $(cat "$OUT/repo-mentions.txt") time(s)"
