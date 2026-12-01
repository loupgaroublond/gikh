#!/usr/bin/env bash
# name: W09x.4: the app's source directories hold only .gikh files
# W09x.4 (docs/w09-test-plan.md §2.2), no GUI: the app's source directories hold only .gikh files.
# - The source directories are every `sources:` path of every target of Examples/<app>/project.yml
#   whose buildPhase is not `resources` (read with `xcodegen dump`, not by hand), plus Harness/ for
#   the viewer. Every regular file under them ends in .gikh; no hidden file, no symbolic link; at
#   least as many .gikh files as lines in mode-a.sha256.
# - `git ls-files Examples/<app>` lists no .swift file (skipped, and said so, outside a git checkout).
# - No .swift and no .xcodeproj exists under Examples/ outside a .build/ directory (W04.6's rule;
#   after a W09x.7 build this is the check that the build wrote nothing outside .build/).
# Usage: check-4.sh <app>
export NO_COLOR=1  # task 0111, D-0076 (lib.sh sets it too)
W09_CHECK_NUMBER=4
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
w09_init "${1:-}"
require_converted
command -v xcodegen > /dev/null || fail "xcodegen is not installed (needed to read project.yml)"
xcodegen dump --spec "$EX/project.yml" --type json > "$WORK/spec.json" 2> "$WORK/spec.err" \
    || { cat "$WORK/spec.err"; fail "xcodegen cannot read Examples/$APP/project.yml"; }
python3 -I - "$WORK/spec.json" "$EX" "$APP" "$EX/mode-a.sha256" <<'PYTHON' | tee "$EVID/sources-only.txt" || exit 1
import json, os, sys
spec_path, ex, app, listing = sys.argv[1:5]
spec = json.load(open(spec_path, encoding="utf-8"))
dirs = []
for tname, target in sorted(spec.get("targets", {}).items()):
    sources = target.get("sources", [])
    if isinstance(sources, (str, dict)):
        sources = [sources]
    for s in sources:
        entry = {"path": s} if isinstance(s, str) else s
        if entry.get("buildPhase") == "resources" or entry.get("type") == "folder":
            continue
        dirs.append((tname, entry["path"]))
if app == "viewer":
    dirs.append(("(harness, in no target)", "Harness"))
if not dirs:
    print("Examples/%s/project.yml has no source paths" % app); sys.exit(1)
problems, gikh = [], []
for tname, rel in dirs:
    root = os.path.normpath(os.path.join(ex, rel))
    if not os.path.isdir(root):
        problems.append("the source path %s of target %s is not a directory" % (rel, tname)); continue
    print("source directory: %s (target %s)" % (rel, tname))
    for dp, dnames, fnames in os.walk(root, followlinks=False):
        for d in list(dnames):
            p = os.path.join(dp, d)
            if os.path.islink(p):
                problems.append("symbolic link: %s" % os.path.relpath(p, ex))
            if d.startswith("."):
                problems.append("hidden directory: %s" % os.path.relpath(p, ex))
        for f in fnames:
            p = os.path.join(dp, f)
            r = os.path.relpath(p, ex)
            if os.path.islink(p):
                problems.append("symbolic link: %s" % r); continue
            if f.startswith("."):
                problems.append("hidden file: %s" % r); continue
            if not os.path.isfile(p):
                problems.append("not a regular file: %s" % r); continue
            if not f.endswith(".gikh"):
                problems.append("not a .gikh file: %s" % r); continue
            gikh.append(r)
            print("  %s" % r)
want = sum(1 for line in open(listing, encoding="utf-8") if line.strip())
if len(gikh) < want:
    problems.append("only %d .gikh files in the source directories, fewer than the %d lines of mode-a.sha256" % (len(gikh), want))
for p in problems:
    print("PROBLEM: " + p)
if problems:
    print("Examples/%s: %d problems in the source directories; first: %s" % (app, len(problems), problems[0])); sys.exit(1)
print("%d .gikh files and nothing else in %d source directories (mode-a.sha256 lists %d)" % (len(gikh), len(dirs), want))
PYTHON

if git -C "$ROOT" rev-parse --is-inside-work-tree > /dev/null 2>&1; then
    tracked="$(git -C "$ROOT" ls-files -- "Examples/$APP" | grep -E '\.swift$')"
    [ -z "$tracked" ] || { echo "$tracked"; fail "git ls-files Examples/$APP lists .swift files"; }
    echo "git ls-files Examples/$APP: no .swift file" | tee -a "$EVID/sources-only.txt"
else
    echo "NOTE: $ROOT is not a git checkout; the git ls-files step did not run" | tee -a "$EVID/sources-only.txt"
fi

stray="$(cd "$ROOT/Examples" && find . \( -name .build -prune \) -o \( -name '*.swift' -o -name '*.xcodeproj' \) -print)"
[ -z "$stray" ] || { echo "$stray" | head -n 10; fail "Examples/ holds .swift or .xcodeproj outside .build/ (W04.6's rule): $(echo "$stray" | head -n 1)"; }
echo "no .swift and no .xcodeproj under Examples/ outside .build/" | tee -a "$EVID/sources-only.txt"
echo "evidence: $EVID/sources-only.txt"
echo "W09$LETTER.4: Examples/$APP's source directories hold only .gikh files"
