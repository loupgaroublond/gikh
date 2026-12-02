+++
id = "0171"
title = "The call forms and the refusal of D-0131: locked tests, and a real B→C diagnostic in place of the rejected label"
status = "wontfix"
waypoint = "W09"
kind = "test"
priority = 1
owner = ""
depends_on = []
created = 2026-12-02T12:33:00Z
updated = 2026-12-02T13:36:00Z
evidence = ["evidence/W08/0163-impl-report.md"]
closed_reason = "Folded into task 0175 (D-0133): the refusal by a rejected label is removed, not turned into a diagnostic; the declaration is refused instead."
+++

## Acceptance criteria

D-0131 points 3 and 5.

- The probes p1 to p8 of `evidence/W08/0163-impl-probes/` become locked tests (each form: what the English reaches, what Mode C reaches; the refusal; a false refusal).
- The refusal becomes a B→C error with file and line (`gikh to-hybrid` exits non-zero), through a reviewed lock change of `Tests/GikhCoreTests/W04Support.swift`'s exhaustive switch; the label `gikh_writeTheTypeNameBeforeInit_task0163` goes.
- Before `w09-done`.
