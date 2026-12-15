+++
id = "0193"
title = "Key-path rule: an own extension member under #if in the same file is not seen (silent difference, review 0177 F1)"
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

- `extension CGPoint { #if true var y: String { 'own y' } #endif }` with `\\CGPoint.y`: Mode C means what the English means (`own y`), not the library's member.
- Held tests first (a separate lane), then the fix; D-0135 choice 4 is amended.

## Notes

From the independent reviews of 2026-12-14 (`evidence/W09/0177-review.md`, `evidence/W09/0148-lock-change-review.md`).

2026-12-15: held tests written and locked (`Tests/Fixtures/T0193/held/`; report `evidence/W09/0193-tests-report.md`; red run: 15 fail, 13 controls pass). Implementation: lane t0193-impl.
