+++
id = "0197"
title = "B to C: a call with keyword labels in a compound name gets English labels the declaration does not have"
status = "open"
waypoint = "W09"
kind = "bug"
priority = 1
owner = ""
depends_on = []
created = 2026-12-14T00:00:00Z
updated = 2026-12-14T00:00:00Z
evidence = []
closed_reason = ""
+++

## Acceptance criteria

- `mover.move(from:in:for:)` (found in review 0148): Mode C's call matches its declaration; today the call becomes English `in:`/`for:` while the declaration keeps Yiddish labels, there is no report row and `gikh compile` refuses it.
- Held tests first, then the fix.

## Notes

From the independent reviews of 2026-12-14 (`evidence/W09/0177-review.md`, `evidence/W09/0148-lock-change-review.md`).
