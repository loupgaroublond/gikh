+++
id = "0204"
title = "A compound name or call of a library member that has no wrapper gets Yiddish labels and does not compile"
status = "done"
waypoint = "W09"
kind = "bug"
priority = 1
owner = ""
depends_on = []
created = 2026-12-15T00:00:00Z
updated = 2026-12-16T00:00:00Z
evidence = ["evidence/W09/0213-review.md"]
closed_reason = "merged and locked, D-0165"
+++

## Acceptance criteria

- `xs.drop(while:)`, `xs.drop(while: f)`, `FileManager.default.urls(for:in:)`: Mode C compiles and means what the English means. The label of a member the library does not wrap is not translated by English to Yiddish, or is restored by B to C with a report row.
- Also `Item.init(id:name:)` on a memberwise type with a renamed property (section 4.9 item 3 does not cover compound names).
- Held tests first.

## Notes

From the review `evidence/W09/0193-review.md`; D-0157.
