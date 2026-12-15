+++
id = "0197"
title = "B to C: a call with keyword labels in a compound name gets English labels the declaration does not have"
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

- `mover.move(from:in:for:)` (found in review 0148): Mode C's call matches its declaration; today the call becomes English `in:`/`for:` while the declaration keeps Yiddish labels, there is no report row and `gikh compile` refuses it.
- Held tests first, then the fix.

## Notes

From the independent reviews of 2026-12-14 (`evidence/W09/0177-review.md`, `evidence/W09/0148-lock-change-review.md`).

2026-12-15: held tests written and locked (`Tests/Fixtures/T0193/held/`; report `evidence/W09/0193-tests-report.md`; red run: 15 fail, 13 controls pass). The tests lane found the defect is wider: 52 of the 102 keyword-table words usable as labels are written in English in every compound-name form (a single label, `T.init(for:)`, enum cases, library members such as `first(where:)`). Implementation: lane t0193-impl.
