+++
id = "0194"
title = "Key-path rule: a tuple label declared in another file of the target makes Mode C not compile (review 0177 F2)"
status = "done"
waypoint = "W09"
kind = "bug"
priority = 1
owner = ""
depends_on = []
created = 2026-12-14T00:00:00Z
updated = 2026-12-14T00:00:00Z
evidence = ["evidence/W09/0193-impl-report.md", "evidence/W09/0193-review.md"]
closed_reason = "fixed, reviewed (PASS WITH FINDINGS), merged; follow-ups 0204, 0205; D-0157"
+++

## Acceptance criteria

- `typealias Stat = (count: Int, name: String)` in one file and `all.map(\\.count)` in another: Mode C compiles and runs like the English.
- Held tests first, then the fix.

## Notes

From the independent reviews of 2026-12-14 (`evidence/W09/0177-review.md`, `evidence/W09/0148-lock-change-review.md`).

2026-12-15: held tests written and locked (`Tests/Fixtures/T0193/held/`; report `evidence/W09/0193-tests-report.md`; red run: 15 fail, 13 controls pass). Implementation: lane t0193-impl.
