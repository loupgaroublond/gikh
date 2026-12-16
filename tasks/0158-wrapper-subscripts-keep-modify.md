+++
id = "0158"
title = "Wrapper subscripts and properties have no modify accessor: a default expression can run twice under +="
status = "done"
waypoint = "W09"
kind = "bug"
priority = 2
owner = ""
depends_on = []
created = 2026-12-02T07:05:00Z
updated = 2026-12-02T07:05:00Z
evidence = ["evidence/W09/0158-review.md"]
closed_reason = "merged and locked, D-0167"
+++

## Acceptance criteria

Diagnosis report §8 item T3 (class SUBSCRIPT-MODIFY, 1 line): the wrapper of `Dictionary.subscript(_:default:)` has get and set only.

- Tests first: under `+=` through the wrapper the default expression runs once, as through the original; decide the wrapper form (`_modify`, or `unsafeAddress`-free forwarding) and say which other wrappers need it.

## Notes

2026-12-02T12:35:00Z: facts established, form decided, tests locked (D-0132; `evidence/W09/0157-0158-tests-report.md`). The implementation starts after task 0156 is merged (both change the generator).
