#!/usr/bin/env bash
# name: the release is trimmed: a local release's repository and tarball hold the same files, only Package.swift (no test target), Package.resolved, Sources/, Plugins/, README.md, docs/install.md and a LICENSE; none of Examples, Tests, Spikes, evidence, tasks, scripts, tools, bibliotek, lexicon, release, the decision log or agent files; nothing private; the formula's sha256 is the tarball's. A missing LICENSE is reported, not failed
# docs/release.md §1.3, §5. Makes a local release in a temporary directory (scripts/release/local-release.sh)
# and inspects it; builds nothing (scripts/release/release-build-proof.sh builds the trimmed release).
set -u
fail() { echo "$1"; exit 1; }
ROOT="${GIKH_ROOT:?GIKH_ROOT is not set}"
WORK="$(mktemp -d)" || fail "cannot create a temporary directory"
WORK="$(cd "$WORK" && pwd -P)"
trap 'rm -rf "${WORK:?}"' EXIT
bash "$ROOT/scripts/release/local-release.sh" "$WORK/release" > "$WORK/release.log" 2>&1 || { cat "$WORK/release.log"; fail "local-release.sh failed"; }
. "$WORK/release/release.env"
REPO="$WORK/release/gikh.git"
mkdir -p "$WORK/unpacked" && tar -xzf "$WORK/release/gikh-$VERSION.tar.gz" -C "$WORK/unpacked" || fail "cannot unpack the tarball"
git -C "$REPO" -c core.quotepath=false ls-tree -r --name-only "$VERSION" > "$WORK/tag.txt" || fail "no tag $VERSION"
(cd "$WORK/unpacked/gikh-$VERSION" && find . -type f | sed 's|^\./||' | LC_ALL=C sort) > "$WORK/tarball.txt"
python3 -I - "$WORK" "$REPO" "$VERSION" "$SHA256" <<'PYTHON' || exit 1
import hashlib, os, re, subprocess, sys, unicodedata
work, repo, version, sha = sys.argv[1:5]
problems = []
nfc = lambda s: unicodedata.normalize("NFC", s)
tag = sorted(nfc(l) for l in open(os.path.join(work, "tag.txt"), encoding="utf-8").read().split("\n")[:-1])
tarball = sorted(nfc(l) for l in open(os.path.join(work, "tarball.txt"), encoding="utf-8").read().split("\n")[:-1])
if tag != tarball:
    problems.append("the tarball and the tag differ: %d files only in the tag, %d only in the tarball" % (len(set(tag) - set(tarball)), len(set(tarball) - set(tag))))
EXCLUDED_DIRS = {"Examples", "Tests", "Spikes", "evidence", "tasks", "scripts", "tools", "bibliotek", "lexicon", "release", ".claude", ".vscode", ".jj", ".build"}
EXCLUDED_FILES = {"DECISIONS.md", "QUESTIONS.md", "PROGRESS.md", "CLAUDE.md", "gikh-handover.md", "gikh-design_5.md", "LEXICON-REVIEW.md"}
ALLOWED = re.compile(r"^(Package\.swift|Package\.resolved|README\.md|docs/install\.md|LICENSE(\.[A-Za-z]+)?|Sources/.+|Plugins/.+)$")
for f in tag:
    parts = f.split("/")
    if parts[0] in EXCLUDED_DIRS or any(p in EXCLUDED_DIRS - {"release"} for p in parts[:-1]) or parts[-1] in EXCLUDED_FILES:
        problems.append("excluded path in the release: %s" % f)
    elif not ALLOWED.match(f):
        problems.append("a file outside the release's allow-list: %s" % f)
for must in ["Package.swift", "README.md", "docs/install.md"]:
    if must not in tag:
        problems.append("the release has no %s" % must)
if not any(f.startswith("Sources/gikh/") for f in tag) or not any(f.startswith("Plugins/") for f in tag):
    problems.append("the release lacks Sources/gikh or Plugins")
pkg = open(os.path.join(repo, "Package.swift"), encoding="utf-8").read()
if re.search(r"testTarget|Tests/|Examples|Spikes", pkg):
    problems.append("the release's Package.swift names tests, examples or spikes")
if not re.search(r"^Built from commit [0-9a-f]{40} ", subprocess.run(["git", "-C", repo, "log", "-1", "--format=%B", version], capture_output=True, text=True).stdout, re.M):
    problems.append("the release commit does not name its source commit")
got = hashlib.sha256(open(os.path.join(work, "release", "gikh-%s.tar.gz" % version), "rb").read()).hexdigest()
formula = open(os.path.join(work, "release", "homebrew-gikh", "Formula", "gikh.rb"), encoding="utf-8").read()
if got != sha or ('sha256 "%s"' % got) not in formula:
    problems.append("the formula's sha256 is not the tarball's")
for p in problems:
    print(p)
if problems:
    sys.exit("%d problem(s)" % len(problems))
print("the release holds %d files: %s" % (len(tag), ", ".join(sorted({f.split("/")[0] for f in tag}))))
if not any(f.startswith("LICENSE") for f in tag):
    print("NOTE: the release has no LICENSE; choosing one is the user's decision (evidence/WR/fix-report.md)")
PYTHON
python3 -I "$ROOT/scripts/release/privacy-scan.py" --root "$WORK/unpacked/gikh-$VERSION" "$WORK/unpacked" || fail "the release tarball holds private data"
echo "the release is trimmed, its tarball is its tag, and it holds nothing private"
