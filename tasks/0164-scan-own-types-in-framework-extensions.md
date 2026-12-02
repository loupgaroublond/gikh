+++
id = "0164"
title = "gikh scan reports own types nested in an extension of a framework type as untranslated framework members"
status = "review"
waypoint = "W09"
kind = "bug"
priority = 2
owner = "impl-0163"
depends_on = []
created = 2026-12-02T07:45:00Z
updated = 2026-12-02T07:45:00Z
evidence = ["evidence/W08/0163-impl-report.md", "evidence/W08/0138-0141-review.md", "evidence/W09/review-28-0146-0151-0163.md"]
closed_reason = ""
+++

## Acceptance criteria

Review finding F4 (should-fix; task 0141's own regression): `Color.Brand`, `Color.Shade(level:)` declared by the program in an extension of a framework type, and tuple-pattern statics, are now reported as untranslated framework members; before task 0141 they were hidden.

- Tests first (lane tests-0163); the controls of task 0141 keep passing.

## Notes

2026-12-02T07:49:00Z: tests locked with task 0163 (D-0126): 3 red tests at the head.

2026-12-02T12:33:00Z: implemented and merged (D-0131, which amends D-0126). Open: tasks 0167 and 0171; independent review with task 0170.

- Review 28 DISAGREES with this rule; D-0133 and D-0137 replace it (task 0175).
