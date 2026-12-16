+++
id = "0164"
title = "gikh scan reports own types nested in an extension of a framework type as untranslated framework members"
status = "done"
waypoint = "W09"
kind = "bug"
priority = 2
owner = "impl-0163"
depends_on = []
created = 2026-12-02T07:45:00Z
updated = 2026-12-16T16:00:00Z
evidence = ["evidence/W08/0163-impl-report.md", "evidence/W09/review-28-0146-0151-0163.md", "evidence/W09/0213-impl-tests.log"]
closed_reason = "D-0131: a program's own type nested in an extension of a framework type hides it from the scan; T0164 passes; review 28 notes F10 only"
+++

## Acceptance criteria

Review finding F4 (should-fix; task 0141's own regression): `Color.Brand`, `Color.Shade(level:)` declared by the program in an extension of a framework type, and tuple-pattern statics, are now reported as untranslated framework members; before task 0141 they were hidden.

- Tests first (lane tests-0163); the controls of task 0141 keep passing.

## Notes

2026-12-02T07:49:00Z: tests locked with task 0163 (D-0126): 3 red tests at the head.

2026-12-02T12:33:00Z: implemented and merged (D-0131, which amends D-0126). Open: tasks 0167 and 0171; independent review with task 0170.

- Review 28 DISAGREES with this rule; D-0133 and D-0137 replace it (task 0175).

2026-12-16: closed by the W12 close-out (`evidence/W12/closeout-report.md`). Criterion: tests first (T0164_OwnNestedSyntactic, 3 tests, D-0126); controls of 0141 keep passing. `evidence/W09/0213-impl-tests.log:5322` `✔ Suite T0164_OwnNestedSyntactic passed`; implementation `evidence/W08/0163-impl-report.md`, D-0131. Review 28's DISAGREES verdict (line 320) is about the own-initializer rule of task 0163; its section on this scan fix (`evidence/W09/review-28-0146-0151-0163.md:132-141`) records only note F10 (name-only hiding, loud downstream, index path exact); the disagreeing rule is task 0183 (open).
