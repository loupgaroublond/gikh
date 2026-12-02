+++
id = "0175"
title = "B→C refuses an own initializer in an extension of a library type with a variadic initializer that shares a label with it (D-0133)"
status = "wontfix"
waypoint = "W09"
kind = "bug"
priority = 1
owner = ""
depends_on = []
created = 2026-12-02T13:36:00Z
updated = 2026-12-02T18:20:00Z
evidence = ["evidence/W08/0171-tests-report.md", "evidence/W08/0172-tests-report.md", "evidence/W09/review-28-0146-0151-0163.md"]
closed_reason = "Withdrawn by D-0139: review 29 found ten more silent programs under the refusal rule; the English-labelled twin (task 0183) replaces it. Never implemented; its held tests were not locked."
+++

## Acceptance criteria

Replaces the rule of tasks 0163 (D-0126, D-0131); tasks 0167 and 0171 are folded in.

- As D-0133 decides; the held tests of tests-0171b locked; the lock changes (`W04Support.swift`, `T0163_1`, `T0163_2`) reviewed and applied; the rewriting and the rejected label removed; docs (`docs/b-to-c.md` §4.7) reworded.
- A condition of `w09-done`.
- D-0137 too: an initializer in a protocol extension, when the target makes such a library type conform; the fact `library-conformance`.
- Tests: 69 held under `Tests/Fixtures/T0172/held/` (workspace `.worktrees/t0171-tests` until locked); lock-change patches in `evidence/W08/0172-proposed-lock-change/`; prototype `evidence/W08/0172-prototype.diff`.
