+++
id = "0163"
title = "B→C: the variadic fallback of task 0140 ignores the program's own initializers on a library type (silent change of meaning)"
status = "done"
waypoint = "W09"
kind = "bug"
priority = 1
owner = "impl-0163"
depends_on = []
created = 2026-12-02T07:45:00Z
updated = 2026-12-02T07:45:00Z
evidence = ["evidence/W08/0163-impl-report.md", "evidence/W08/0138-0141-review.md", "evidence/W09/review-28-0146-0151-0163.md"]
closed_reason = ""
+++

## Acceptance criteria

Review of tasks 0138 to 0141, finding F1 (must-fix). With an own `extension ModelContainer { convenience init(for schema: Schema) }`, the English `ModelContainer(for: schema)` reaches the own initializer; Mode C compiles with no diagnostic and reaches SwiftData's variadic initializer (`evidence/W08/0138-0141-review/probes/`). No example app does this. Must be fixed before `w09-done`.

- Tests first (lane tests-0163): Mode C reaches what the English reaches, or the conversion fails loudly; never a silent difference. The neighbouring cases (another file of the target, other labels, generic extensions, an alias) and the other fallback rules of `ModeCFallbackContexts.swift` are looked at for the same hole, task 0095's function rule included.
- The controls of D-0115 keep passing.

## Notes

2026-12-02T07:49:00Z: confirmed on a second type, rule decided, tests locked (D-0126): 5 red tests at the head. The alias and other-module cases are task 0167.

2026-12-02T12:33:00Z: implemented and merged (D-0131, which amends D-0126). Open: tasks 0167 and 0171; independent review with task 0170.

- Review 28 DISAGREES with this rule; D-0133 and D-0137 replace it (task 0175).

2026-12-16: done with the twin's merge (D-0189).
