+++
id = "0184"
title = "Resolution parity passes on no unexplained difference: a reviewed known-differences list"
status = "done"
waypoint = "W09"
kind = "test"
priority = 1
owner = ""
depends_on = []
created = 2026-12-06T20:20:00Z
updated = 2026-12-16T11:25:00Z
evidence = ["evidence/W09/0184-report.md", "evidence/W09/0184-review.md"]
closed_reason = "D-0168: the lists are merged and locked; the one unlisted charts line is task 0169; the lists are brought to empty by task 0185"
+++

## Acceptance criteria

The user's decision of 2026-12-06 (to be recorded in `DECISIONS.md` when work resumes): W09x.11 no longer needs zero differing lines. It passes when every differing line is in a reviewed known-differences list and no entry of the list is stale (the diagnosis report's proposal P6).

- A known-differences file per app (line, Mode A reference, Mode C reference, kind, reason); the kinds are those of the diagnosis report §4: the inlining artefacts (OPTIONAL, BRIDGE, AUTO-LOC, LINE, OBJC-INIT), WITNESS-DISPATCH, and STATIC-ON-CONCRETE until task 0157 is in.
- The check fails on a differing line that is not listed and on a listed line that no longer differs. This is a lock change of `scripts/examples/`, reviewed independently, tests first.
- Task 0158 (the subscript wrapper) is implemented, not listed: it can change behaviour.
- The lines of swiftui and charts are classified first (task 0172); a line of no known kind is a finding, not a list entry.
- W09a.11 to W09e.11 pass.

## Notes

The list is a shortcut, not the end state: task 0185 brings every list to empty.
