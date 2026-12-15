+++
id = "0212"
title = "The build makes no last-letter check (the user, D-0162): take it out of part 2 before the merge"
status = "open"
waypoint = "W09"
kind = "bug"
priority = 1
owner = ""
depends_on = ["0210"]
created = 2026-12-15T00:00:00Z
updated = 2026-12-15T00:00:00Z
evidence = []
closed_reason = ""
+++

## Acceptance criteria

- `compile`, `to-hybrid`, `transpile-for-build` do not refuse a name for its last letter; `verify` reports and `fmt` rewrites as before.
- The held tests that pin the refusal (`T0206_2`, `T0210_1`, parts of `T0210_6`) are corrected by their authors before locking.
- Docs and the design document say so.

## Notes

Not started; waits for the third review of part 2.
