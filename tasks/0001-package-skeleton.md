+++
id = "0001"
title = "Working branch, package skeleton and .gitignore"
status = "review"
waypoint = "W00"
kind = "chore"
priority = 0
owner = "orchestrator (claude-fable-5-2)"
depends_on = []
created = 2026-11-28T02:20:00Z
updated = 2026-11-28T02:35:00Z
evidence = ["evidence/W00/check-pre-tag.log"]
closed_reason = ""
+++

Create the working branch `attempt-003`, a SwiftPM package (latest tools version) with an empty
`GikhCore` library and a `gikh` executable, and a `.gitignore` covering `.build/`, `.worktrees/`,
DerivedData, generated `.xcodeproj` and `.mode-a/`.

## Acceptance criteria

- W00.1 passes: `swift build --build-tests -Xswiftc -warnings-as-errors` succeeds (D-0006).

## Notes

Branch and worktree layout: D-0001.
