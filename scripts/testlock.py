#!/usr/bin/env python3
"""Lock: every file under Tests/, scripts/ and Spikes/ is checksummed in Tests/tests.lock.

  testlock.py verify [--root DIR] [--tree-only]
  testlock.py add PATH...            lock new files (never changes an entry)
  testlock.py relock D-NNNN PATH...  replace entries; needs a reviewed DECISIONS.md entry

verify fails when:
   1. a locked file is missing or its SHA-256 differs from the manifest
   2. a file under Tests/, scripts/ or Spikes/ is not in the manifest
   3. a symlink exists under Tests/, scripts/ or Spikes/
  (build output directly inside a fixture directory is not locked: Spikes/<fixture>/X
  where X is .build or .swiftpm or ends in .xcodeproj or .xcworkspace, with everything
  below it; anywhere deeper such names are scanned like any file; tracking such a
  path is a failure, rule 4)
  and, unless --tree-only (used by the self-test on a plain directory):
   4. locked files or the manifest differ from what HEAD holds (compared by
      blob hash), refs/replace/ is not empty, HEAD tracks build output under
      Spikes/, or the repository is shallow or has a grafts file (either hides
      history from rules 5-8)
   5. a commit since the pinned base changes the manifest together with other files
   6. a commit since the base changes or removes a manifest entry without a
      "Lock-Change: D-NNNN" trailer; the cited DECISIONS.md entry must name every
      changed path, carry a "Reviewed by:" line, and be cited by one commit only
   7. a commit since the base changes files under Tests/ together with files
      outside Tests/ (tests are committed on their own)
   8. a merge commit holds a locked file or manifest entry that matches none of
      its parents, or drops a parent's manifest entry
   9. a .swift file inside a test target's directory is not compiled by that
      target (per `swift package describe`), or a .swift file under Tests/ is
      outside every test target and not under Tests/Fixtures/

In a jj colocated checkout git's HEAD is the parent of the working-copy change,
so "committed" means made with `jj commit` (or described and followed by `jj new`).
"""
import hashlib
import json
import re
import subprocess
import sys
from pathlib import Path

MANIFEST = "Tests/tests.lock"
ROOTS = ("Tests", "scripts", "Spikes")
# The commit attempt-003 started from. A fixed hash, so moving `main` hides nothing.
BASE = "18fae58c33c079cc5172a0215757820e81b88a09"
SKIP_NAMES = {".DS_Store"}
SKIP_PARTS = {"__pycache__"}
# Build products directly inside a Spikes/ fixture (the spike packages and Xcode projects build
# in place; DerivedData lives in .build, xcuserdata in the .xcodeproj). Never locked, never
# scanned; HEAD must not track them. Only at Spikes/<fixture>/<name>: deeper, a source directory
# could hold such a name and SwiftPM would compile what is in it.
BUILD_PARTS = {".build", ".swiftpm"}
BUILD_SUFFIXES = (".xcodeproj", ".xcworkspace")


def sha(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def parse_manifest(text: str, where: str) -> dict[str, str]:
    entries: dict[str, str] = {}
    for number, line in enumerate(text.splitlines(), 1):
        if not line.strip() or line.startswith("#"):
            continue
        match = re.fullmatch(r"([0-9a-f]{64})  (.+)", line)
        if not match:
            sys.exit(f"{where}:{number}: malformed line")
        if match.group(2) in entries:
            sys.exit(f"{where}:{number}: duplicate entry {match.group(2)}")
        entries[match.group(2)] = match.group(1)
    return entries


def read_manifest(root: Path) -> dict[str, str]:
    path = root / MANIFEST
    return parse_manifest(path.read_text(encoding="utf-8"), MANIFEST) if path.exists() else {}


def write_manifest(root: Path, entries: dict[str, str]) -> None:
    lines = ["# Locked files: sha256, two spaces, path. See scripts/testlock.py and DECISIONS.md D-0003."]
    lines += [f"{digest}  {name}" for name, digest in sorted(entries.items())]
    (root / MANIFEST).write_text("\n".join(lines) + "\n", encoding="utf-8")


def build_output(name: str) -> bool:
    parts = name.split("/")
    return (len(parts) >= 3 and parts[0] == "Spikes"
            and (parts[2] in BUILD_PARTS or parts[2].endswith(BUILD_SUFFIXES)))


def lockable(name: str) -> bool:
    parts = name.split("/")
    return (parts[0] in ROOTS and name != MANIFEST and not build_output(name)
            and parts[-1] not in SKIP_NAMES and not SKIP_PARTS.intersection(parts))


def scan(root: Path) -> tuple[list[str], list[str]]:
    """Returns (regular files, symlinks) under the locked roots."""
    files, links = [], []
    for top in ROOTS:
        stack = [root / top] if (root / top).exists() or (root / top).is_symlink() else []
        while stack:
            path = stack.pop()
            name = path.relative_to(root).as_posix()
            if build_output(name):
                continue
            if path.is_symlink():
                links.append(name)
            elif path.is_dir():
                if path.name not in SKIP_PARTS:
                    stack.extend(path.iterdir())
            elif lockable(name):
                files.append(name)
    return sorted(files), sorted(links)


def git(root: Path, *args: str) -> str:
    return subprocess.run(
        ["git", "--no-replace-objects", "-C", str(root), *args],
        check=True, capture_output=True, text=True,
    ).stdout


def verify_committed(root: Path, files: list[str]) -> list[str]:
    """The locked files and the manifest on disk are exactly what HEAD holds.

    Compares blob hashes, so index flags such as assume-unchanged hide nothing.
    """
    problems = []
    if git(root, "for-each-ref", "refs/replace").strip():
        problems.append("refs/replace/ is not empty: replaced objects can hide history")
    if git(root, "rev-parse", "--is-shallow-repository").strip() != "false":
        problems.append("the repository is shallow: commits before its shallow boundary escape the history rules")
    grafts = Path(git(root, "rev-parse", "--git-path", "info/grafts").strip())
    if not grafts.is_absolute():
        grafts = root / grafts
    if grafts.exists() or grafts.is_symlink():
        problems.append(f"a grafts file exists ({grafts}): grafted parents can hide history")
    for name in git(root, "ls-tree", "-r", "-z", "--name-only", "HEAD", "--", "Spikes").split("\0"):
        if name and build_output(name):
            problems.append(f"HEAD tracks build output under Spikes/: {name}")
    head = locked_blobs(root, "HEAD")
    try:
        head[MANIFEST] = git(root, "rev-parse", f"HEAD:{MANIFEST}").strip()
    except subprocess.CalledProcessError:
        pass
    on_disk = list(files) + ([MANIFEST] if (root / MANIFEST).is_file() else [])
    hashes = git(root, "hash-object", "--no-filters", "--", *on_disk).split() if on_disk else []
    working = dict(zip(on_disk, hashes))
    for name in sorted(set(head) | set(working)):
        if name not in working:
            problems.append(f"uncommitted deletion of a locked path: {name}")
        elif name not in head:
            problems.append(f"uncommitted new file under a locked directory: {name}")
        elif head[name] != working[name]:
            problems.append(f"uncommitted change to a locked path: {name}")
    return problems


def manifest_at(root: Path, commit: str) -> dict[str, str]:
    try:
        return parse_manifest(git(root, "show", f"{commit}:{MANIFEST}"), f"{commit[:9]}:{MANIFEST}")
    except subprocess.CalledProcessError:
        return {}


def locked_blobs(root: Path, commit: str) -> dict[str, str]:
    blobs = {}
    # -z: names are not quoted, so non-ASCII paths (Spikes/names/Sources/...) match the disk.
    for line in git(root, "ls-tree", "-r", "-z", commit, "--", *ROOTS).split("\0"):
        if not line:
            continue
        meta, name = line.split("\t", 1)
        if lockable(name):
            blobs[name] = meta.split()[2]
    return blobs


def decision_section(decisions: str, decision: str) -> str | None:
    match = re.search(rf"^## {decision}\b.*?(?=^## |\Z)", decisions, re.MULTILINE | re.DOTALL)
    return match.group(0) if match else None


def verify_history(root: Path) -> list[str]:
    problems = []
    decisions_path = root / "DECISIONS.md"
    decisions = decisions_path.read_text(encoding="utf-8") if decisions_path.exists() else ""
    try:
        lines = git(root, "rev-list", "--parents", f"{BASE}..HEAD").splitlines()
    except subprocess.CalledProcessError:
        return [f"cannot list commits since the pinned base {BASE[:9]}"]
    cited: dict[str, str] = {}
    for line in lines:
        commit, *parents = line.split()
        short = commit[:9]
        after = manifest_at(root, commit)
        if len(parents) > 1:
            parent_manifests = [manifest_at(root, p) for p in parents]
            for name, digest in after.items():
                if not any(m.get(name) == digest for m in parent_manifests):
                    problems.append(f"merge {short} has a manifest entry from neither parent: {name}")
            for manifest in parent_manifests:
                for name in manifest:
                    if name not in after:
                        problems.append(f"merge {short} drops the manifest entry for {name}")
            parent_blobs = [locked_blobs(root, p) for p in parents]
            for name, blob in locked_blobs(root, commit).items():
                if not any(b.get(name) == blob for b in parent_blobs):
                    problems.append(f"merge {short} holds a version of {name} that is in neither parent")
            continue
        if not parents:
            continue
        files = [f for f in git(root, "diff", "-z", "--no-renames", "--name-only", parents[0], commit).split("\0") if f]
        in_tests = [f for f in files if f.startswith("Tests/") and f != MANIFEST]
        outside = [f for f in files if not f.startswith("Tests/")]
        if MANIFEST in files and len(files) > 1:
            problems.append(f"commit {short} changes {MANIFEST} together with other files")
        if in_tests and outside:
            problems.append(f"commit {short} changes test files together with non-test files ({outside[0]})")
        before = manifest_at(root, parents[0])
        changed = sorted(n for n, d in before.items() if after.get(n) != d)
        if not changed:
            continue
        message = git(root, "show", "-s", "--format=%B", commit)
        trailer = re.search(r"^Lock-Change: (D-\d{4})$", message, re.MULTILINE)
        if not trailer:
            problems.append(f"commit {short} changes the locked entry {changed[0]} without a Lock-Change: D-NNNN trailer")
            continue
        decision = trailer.group(1)
        section = decision_section(decisions, decision)
        if decision in cited:
            problems.append(f"{decision} is cited by two lock changes ({cited[decision]} and {short})")
        cited[decision] = short
        if section is None:
            problems.append(f"commit {short} cites {decision}, which is not in DECISIONS.md")
            continue
        if not re.search(r"\*\*Reviewed by:\*\* *(?!pending)\S", section):
            problems.append(f"commit {short} cites {decision}, which has no 'Reviewed by:' sign-off")
        for name in changed:
            if name not in section:
                problems.append(f"commit {short} changes {name}, which {decision} does not name")
    return problems


def verify_targets(root: Path) -> list[str]:
    """Rule 9: no .swift file in a test target can be switched off by Package.swift."""
    if not (root / "Package.swift").exists():
        return []
    try:
        described = subprocess.run(
            ["swift", "package", "--package-path", str(root), "describe", "--type", "json"],
            check=True, capture_output=True, text=True).stdout
        targets = json.loads(described[described.index("{"):])["targets"]
    except (subprocess.CalledProcessError, ValueError, KeyError) as error:
        return [f"cannot describe the package: {error}"]
    compiled = set()
    target_dirs = []
    for target in targets:
        if target["type"] == "test":
            if not target["path"].startswith("Tests/") or target["path"].startswith("Tests/Fixtures"):
                return [f"test target {target['name']} must live under Tests/, outside Tests/Fixtures ({target['path']})"]
            target_dirs.append(target["path"] + "/")
            compiled.update(f"{target['path']}/{source}" for source in target["sources"])
    files, _ = scan(root)
    problems = []
    for name in files:
        if not (name.startswith("Tests/") and name.endswith(".swift")):
            continue
        if any(name.startswith(directory) for directory in target_dirs):
            if name not in compiled:
                problems.append(f"test source is not compiled by its test target: {name}")
        elif not name.startswith("Tests/Fixtures/"):
            problems.append(f".swift file under Tests/ is neither in a test target nor under Tests/Fixtures/: {name}")
    return problems


def verify(root: Path, tree_only: bool) -> int:
    entries = read_manifest(root)
    problems = []
    files, links = scan(root)
    for name in links:
        problems.append(f"symlink under a locked directory: {name}")
    for name, digest in sorted(entries.items()):
        path = root / name
        if not path.is_file() or path.is_symlink():
            problems.append(f"locked file missing: {name}")
        elif sha(path) != digest:
            problems.append(f"locked file changed without a manifest update: {name}")
    for name in files:
        if name not in entries:
            problems.append(f"file is not locked: {name}")
    if not tree_only:
        problems += verify_committed(root, files)
        problems += verify_history(root)
        problems += verify_targets(root)
    for problem in problems:
        print(problem)
    if problems:
        print(f"lock: {len(problems)} problem(s); first: {problems[0]}")
        return 1
    print(f"lock: {len(entries)} locked file(s) verified")
    return 0


def main() -> int:
    args = sys.argv[1:]
    root = Path(__file__).resolve().parent.parent
    if "--root" in args:
        index = args.index("--root")
        root = Path(args[index + 1]).resolve()
        del args[index:index + 2]
    tree_only = "--tree-only" in args
    args = [a for a in args if a != "--tree-only"]
    if not args:
        sys.exit(__doc__)
    command, rest = args[0], args[1:]
    if command == "verify":
        return verify(root, tree_only)
    if command in ("add", "relock"):
        decision = ""
        if command == "relock":
            if not rest or not re.fullmatch(r"D-\d{4}", rest[0]):
                sys.exit("relock needs a decision ID: testlock.py relock D-NNNN PATH...")
            decision, rest = rest[0], rest[1:]
            decisions = (root / "DECISIONS.md").read_text(encoding="utf-8")
            if decision_section(decisions, decision) is None:
                sys.exit(f"{decision} is not in DECISIONS.md")
        entries = read_manifest(root)
        for argument in rest:
            target = Path(argument).resolve()
            found = [p for p in sorted(target.rglob("*")) if p.is_file()] if target.is_dir() else [target]
            for path in found:
                name = path.relative_to(root).as_posix()
                if not lockable(name) or path.is_symlink():
                    continue
                digest = sha(path)
                if command == "add" and name in entries and entries[name] != digest:
                    sys.exit(f"{name} is already locked with a different checksum; use relock with a decision ID")
                entries[name] = digest
        if command == "relock":
            entries = {n: d for n, d in entries.items() if (root / n).is_file()}
        write_manifest(root, entries)
        print(f"{MANIFEST}: {len(entries)} entries")
        if command == "relock":
            print(f"commit the manifest alone, with the trailer 'Lock-Change: {decision}'")
        return 0
    sys.exit(__doc__)


if __name__ == "__main__":
    sys.exit(main())
