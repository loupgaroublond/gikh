#!/usr/bin/env python3
"""Validate every task file in tasks/ (handover: "Task files", check W00.4).

  validate_tasks.py [--root DIR] [--summary]

Each tasks/NNNN-slug.md must start with TOML frontmatter between +++ lines,
with every required field and valid values. A done task needs evidence; a
wontfix task needs evidence and a closed_reason; every evidence path must be
a non-empty file under evidence/. tasks/TEMPLATE.md is checked for shape only.
"""
import datetime
import re
import sys
import tomllib
from pathlib import Path

STATUSES = {"open", "in_progress", "blocked", "review", "done", "wontfix"}
KINDS = {"feature", "test", "bug", "fallback", "translation", "decision", "chore"}
REQUIRED = {
    "id": str, "title": str, "status": str, "waypoint": str, "kind": str,
    "priority": int, "owner": str, "depends_on": list, "created": datetime.datetime,
    "updated": datetime.datetime, "evidence": list, "closed_reason": str,
}
WAYPOINT = re.compile(r"W(0[0-8]|09[a-e]?|1[0-2])")


def frontmatter(path: Path) -> dict:
    text = path.read_text(encoding="utf-8")
    match = re.match(r"\+\+\+\n(.*?)\n\+\+\+\n", text, re.DOTALL)
    if not match:
        raise ValueError("no +++ TOML frontmatter at the top of the file")
    return tomllib.loads(match.group(1))


def check_file(path: Path, root: Path, is_template: bool) -> tuple[dict | None, list[str]]:
    errors = []
    try:
        data = frontmatter(path)
    except (ValueError, tomllib.TOMLDecodeError) as error:
        return None, [str(error)]
    for field, kind in REQUIRED.items():
        if field not in data:
            errors.append(f"missing field '{field}'")
        elif not isinstance(data[field], kind) or isinstance(data[field], bool):
            errors.append(f"field '{field}' must be {kind.__name__}")
    for field in data:
        if field not in REQUIRED:
            errors.append(f"unknown field '{field}'")
    if errors:
        return data, errors
    if data["status"] not in STATUSES:
        errors.append(f"invalid status '{data['status']}'")
    if data["kind"] not in KINDS:
        errors.append(f"invalid kind '{data['kind']}'")
    if not WAYPOINT.fullmatch(data["waypoint"]):
        errors.append(f"invalid waypoint '{data['waypoint']}'")
    if not 0 <= data["priority"] <= 9:
        errors.append("priority must be 0-9")
    if not all(isinstance(item, str) for item in data["depends_on"] + data["evidence"]):
        errors.append("depends_on and evidence must be lists of strings")
        return data, errors
    if is_template:
        return data, errors
    if not re.fullmatch(r"\d{4}", data["id"]):
        errors.append("id must be four digits")
    if not re.fullmatch(re.escape(data["id"]) + r"-[a-z0-9]+(-[a-z0-9]+)*\.md", path.name):
        errors.append("file name must be <id>-<lower-case-slug>.md")
    if not data["title"].strip():
        errors.append("title is empty")
    if data["updated"] < data["created"]:
        errors.append("updated is before created")
    if data["status"] in ("done", "wontfix") and not data["evidence"]:
        errors.append(f"status is {data['status']} but evidence is empty")
    if data["status"] == "wontfix" and not data["closed_reason"].strip():
        errors.append("status is wontfix but closed_reason is empty")
    if data["status"] in ("in_progress", "review") and not data["owner"].strip():
        errors.append(f"status is {data['status']} but owner is empty")
    for evidence in data["evidence"]:
        target = root / evidence
        if not evidence.startswith("evidence/") or ".." in evidence.split("/"):
            errors.append(f"evidence must be a path under evidence/: '{evidence}'")
        elif not target.resolve().is_relative_to((root / "evidence").resolve()):
            errors.append(f"evidence resolves outside evidence/: {evidence}")
        elif not target.is_file() or target.is_symlink():
            errors.append(f"evidence path is not an existing file: {evidence}")
        elif target.stat().st_size == 0:
            errors.append(f"evidence file is empty: {evidence}")
    return data, errors


def main() -> int:
    args = sys.argv[1:]
    root = Path(__file__).resolve().parent.parent
    if "--root" in args:
        root = Path(args[args.index("--root") + 1]).resolve()
    tasks_dir = root / "tasks"
    if not tasks_dir.is_dir():
        print("tasks/ does not exist")
        return 1
    problems = 0
    tasks: dict[str, dict] = {}
    for path in sorted(tasks_dir.iterdir()):
        if path.name == ".DS_Store":
            continue
        relative = path.relative_to(root).as_posix()
        if not path.is_file() or path.suffix != ".md":
            print(f"{relative}: not a task file")
            problems += 1
            continue
        data, errors = check_file(path, root, path.name == "TEMPLATE.md")
        if data and not errors and path.name != "TEMPLATE.md":
            if data["id"] in tasks:
                errors.append(f"duplicate id {data['id']}")
            tasks[data["id"]] = data
        for error in errors:
            print(f"{relative}: {error}")
        problems += len(errors)
    for task in tasks.values():
        for dependency in task["depends_on"]:
            if dependency not in tasks:
                print(f"task {task['id']}: depends_on names unknown task {dependency}")
                problems += 1
    if "--summary" in args:
        by_waypoint: dict[str, dict[str, int]] = {}
        for task in tasks.values():
            counts = by_waypoint.setdefault(task["waypoint"], {})
            counts[task["status"]] = counts.get(task["status"], 0) + 1
        for waypoint in sorted(by_waypoint):
            parts = ", ".join(f"{n} {s}" for s, n in sorted(by_waypoint[waypoint].items()))
            print(f"{waypoint}: {parts}")
    if problems:
        print(f"task validator: {problems} problem(s) in tasks/")
        return 1
    print(f"task validator: {len(tasks)} task file(s) valid")
    return 0


if __name__ == "__main__":
    sys.exit(main())
