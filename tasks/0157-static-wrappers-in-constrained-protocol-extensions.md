+++
id = "0157"
title = "Static wrappers in constrained protocol extensions reach the concrete type's static, not the protocol's"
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

Diagnosis report §4 and §8 item T2 (class STATIC-ON-CONCRETE, 9 lines): `Self.red` inside the wrapper's `extension ShapeStyle where Self == Color` reaches `Color.red`; likewise `.secondary`, `.dateTime`, `.iso8601`. A generator form that reaches the protocol's static was tried and works except for the ambiguous `iso8601`.

- Tests first (generator, fixture as the report's section 4); W09d.11 shows no `ShapeStyle`/`FormatStyle` line; a form for `iso8601` is found or the two lines are carried as a known difference with its reasoning.
- The goldens that change are listed for a reviewed lock change.

## Notes

2026-12-02T12:35:00Z: facts established, form decided, tests locked (D-0132; `evidence/W09/0157-0158-tests-report.md`). The implementation starts after task 0156 is merged (both change the generator).
