+++
id = "0153"
title = "W09e.12: in the viewer's Mode C the requirement Identifiable.id of Pane is witnessed by no callee"
status = "open"
waypoint = "W09"
kind = "bug"
priority = 1
owner = ""
depends_on = []
created = 2026-12-02T05:20:00Z
updated = 2026-12-02T05:20:00Z
evidence = ["evidence/W09/apps-checks-first-run.log"]
closed_reason = ""
+++

## Acceptance criteria

Check W09e.12 with task 0145 merged: `Pane: Identifiable`: the witness of `Identifiable.id.getter` is `Workspace:13 App.Pane.id.getter` in Mode A "but by no callee in Mode C". Before task 0145 the same file failed to compile (`cannot assign to property: 'אײַדי' is a get-only property`, Workspace.gikh:19).

- Say what witnesses the requirement in Mode C (a stored property read directly, a wrapper, a default) and whether the program means the same; if not, fix the transpiler, tests first; if the check's comparison is at fault, propose a lock change to `scripts/examples/check-12.sh`.
- W09e.12 passes.
