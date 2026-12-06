+++
id = "0185"
title = "Resolution parity at zero: every known-differences list is empty"
status = "open"
waypoint = "W11"
kind = "test"
priority = 3
owner = ""
depends_on = ["0184"]
created = 2026-12-06T20:20:00Z
updated = 2026-12-06T20:20:00Z
evidence = ["evidence/W09/0147-0153-diagnosis-report.md"]
closed_reason = ""
+++

## Acceptance criteria

Asked for by the user on 2026-12-06: ultimately W09x.11 comes to zero differing lines for all five apps, with nothing carried on a list.

- Every entry of the known-differences lists of task 0184 is removed, each by a fix in the generator or the transpiler (task 0157 for the statics, a form for `iso8601`, a `Substring` wrapper or a general answer for WITNESS-DISPATCH) or by a comparison rule that went through a reviewed lock change with its own tests (the diagnosis report's P5 for the inlining artefacts).
- The known-differences mechanism stays, with empty lists, so a new difference still fails the check.

## Notes

Backlog; not a condition of W09.
