#!/usr/bin/env python3
"""Test lock: every file under Tests/ is checksummed in Tests/tests.lock.

  testlock.py verify [--root DIR] [--no-git]
  testlock.py add PATH...            lock new files (never changes an entry)
  testlock.py relock D-NNNN PATH...  replace entries; needs a DECISIONS.md entry

verify fails when:
  - a locked file is missing or its SHA-256 differs from the manifest
  - a file exists under Tests/ that is not in the manifest
  - (git) a commit since main changes the manifest together with other files
  - (git) a commit since main changes or removes an existing manifest entry
    without a "Lock-Change: D-NNNN" trailer naming an entry in DECISIONS.md
  - (git) a commit since main changes files under Tests/ together with files
    outside Tests/ (tests are committed on their own)
"""
import hashlib
import re
import subprocess
import sys
from pathlib import Path

MANIFEST = "Tests/tests.lock"
BASE = "main"


def sha(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def read_manifest(root: Path) -> dict[str, str]:
    entries: dict[str, str] = {}
    path = root / MANIFEST
    if not path.exists():
        return entries
    for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
        if not line.strip() or line.startswith("#"):
            continue
        match = re.fullmatch(r"([0-9a-f]{64})  (.+)", line)
        if not match:
            sys.exit(f"{MANIFEST}:{number}: malformed line")
        if match.group(2) in entries:
            sys.exit(f"{MANIFEST}:{number}: duplicate entry {match.group(2)}")
        entries[match.group(2)] = match.group(1)
    return entries


def write_manifest(root: Path, entries: dict[str, str]) -> None:
    lines = ["# Locked test files: sha256, two spaces, path. See scripts/testlock.py."]
    lines += [f"{digest}  {name}" for name, digest in sorted(entries.items())]
    (root / MANIFEST).write_text("\n".join(lines) + "\n", encoding="utf-8")


def test_files(root: Path) -> list[str]:
    tests = root / "Tests"
    if not tests.is_dir():
        return []
    found = []
    for path in sorted(tests.rglob("*")):
        relative = path.relative_to(root).as_posix()
        if path.is_file() and relative != MANIFEST and path.name != ".DS_Store":
            found.append(relative)
    return found


def git(root: Path, *args: str) -> str:
    return subprocess.run(
        ["git", "-C", str(root), *args], check=True, capture_output=True, text=True
    ).stdout


def verify_history(root: Path) -> list[str]:
    problems = []
    decisions = (root / "DECISIONS.md").read_text(encoding="utf-8") if (root / "DECISIONS.md").exists() else ""
    commits = None
    for base in (BASE, f"origin/{BASE}"):  # a fresh clone has only origin/main
        try:
            commits = git(root, "rev-list", "--no-merges", f"{base}..HEAD").split()
            break
        except subprocess.CalledProcessError:
            continue
    if commits is None:
        return [f"cannot list commits since {BASE}: neither {BASE} nor origin/{BASE} exists"]
    for commit in commits:
        short = commit[:9]
        files = [f for f in git(root, "show", "--name-only", "--format=", commit).splitlines() if f]
        touches_tests = [f for f in files if f.startswith("Tests/") and f != MANIFEST]
        outside = [f for f in files if not f.startswith("Tests/")]
        if MANIFEST in files and len(files) > 1:
            problems.append(f"commit {short} changes {MANIFEST} together with other files")
        if touches_tests and outside:
            problems.append(f"commit {short} changes test files together with non-test files ({outside[0]})")
        if MANIFEST in files:
            diff = git(root, "show", "--format=", "--unified=0", commit, "--", MANIFEST)
            removed = [l for l in diff.splitlines() if re.match(r"-[0-9a-f]{64}  ", l)]
            if removed:
                message = git(root, "show", "-s", "--format=%B", commit)
                trailer = re.search(r"^Lock-Change: (D-\d{4})$", message, re.MULTILINE)
                if not trailer:
                    problems.append(f"commit {short} changes a locked entry without a Lock-Change: D-NNNN trailer")
                elif f"## {trailer.group(1)}" not in decisions:
                    problems.append(f"commit {short} cites {trailer.group(1)}, which is not in DECISIONS.md")
    return problems


def verify(root: Path, use_git: bool) -> int:
    entries = read_manifest(root)
    problems = []
    for name, digest in sorted(entries.items()):
        path = root / name
        if not path.is_file():
            problems.append(f"locked file missing: {name}")
        elif sha(path) != digest:
            problems.append(f"locked file changed without a manifest update: {name}")
    for name in test_files(root):
        if name not in entries:
            problems.append(f"file under Tests/ is not locked: {name}")
    if use_git:
        problems += verify_history(root)
    for problem in problems:
        print(problem)
    if problems:
        print(f"test lock: {len(problems)} problem(s); first: {problems[0]}")
        return 1
    print(f"test lock: {len(entries)} locked file(s) verified")
    return 0


def main() -> int:
    args = sys.argv[1:]
    root = Path(__file__).resolve().parent.parent
    if "--root" in args:
        index = args.index("--root")
        root = Path(args[index + 1]).resolve()
        del args[index:index + 2]
    use_git = "--no-git" not in args
    args = [a for a in args if a != "--no-git"]
    if not args:
        sys.exit(__doc__)
    command, rest = args[0], args[1:]
    if command == "verify":
        return verify(root, use_git)
    if command in ("add", "relock"):
        if command == "relock":
            if not rest or not re.fullmatch(r"D-\d{4}", rest[0]):
                sys.exit("relock needs a decision ID: testlock.py relock D-NNNN PATH...")
            decision, rest = rest[0], rest[1:]
            decisions = (root / "DECISIONS.md").read_text(encoding="utf-8")
            if f"## {decision}" not in decisions:
                sys.exit(f"{decision} is not in DECISIONS.md")
        entries = read_manifest(root)
        for argument in rest:
            target = Path(argument).resolve()
            files = [p for p in sorted(target.rglob("*")) if p.is_file()] if target.is_dir() else [target]
            for path in files:
                name = path.relative_to(root).as_posix()
                if not name.startswith("Tests/") or name == MANIFEST or path.name == ".DS_Store":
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
