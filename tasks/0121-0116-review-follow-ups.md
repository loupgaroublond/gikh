+++
id = "0121"
title = "Follow-ups of the 0116 review: the audit drops rows for next-line closures and type sugar"
status = "done"
waypoint = "W08"
kind = "bug"
priority = 1
owner = "orchestrator"
depends_on = ["0116"]
created = 2026-11-30T17:15:00Z
updated = 2026-12-01T03:40:00Z
evidence = ["evidence/W08/0116-review.md", "evidence/W08/0121-tests-report.md", "evidence/W08/0121-implementation-report.md", "evidence/W08/0121-review.md"]
closed_reason = ""
+++

## Acceptance criteria

From the independent review of task 0116 (reproductions there). Tests first, by a separate author.

- R1: the audit keeps an initializer's row when its first trailing closure starts on a later line
  and a labelled closure follows (`Button` / `{ … }` / `label: { … }`). The locked drop cases stay
  dropped.
- R2: the audit keeps the row of an initializer called through type sugar that spells an English
  label: `[Int](repeating:count:)`, `[String: Int](uniqueKeysWithValues:)`, `Int?(…)`.
- R3: the syntactic scan sees a sugared callee (`[Int](…)`, `[String: Int](…)`), the initializer
  and the type names inside the sugar.
- R4: `lexicon --add` does not refuse a name whose English is the keyword itself (`get()` with
  `קריגן()`); it applies A→B's own exception, so the two agree.
- N2: `--add` refuses a word that reads as a `#` keyword after `#` only where A→B would (project
  macro names), or docs/tooling.md says the rule is out of scope; D-0083 item 3 picks the first.
- R5: the usage line, the missing-option error and docs/tooling.md say what `--compiled` takes
  (the directory holding the Mode C sources and their index store), agreeing with the exit-2
  message.
- R6, N1: docs/tooling.md §4.2, §9 item 7 and §5.2.2 say what the code does; regex literals in an
  argument list are listed under "Not handled".

## Notes

The W08 goldens are locked after this task merges (D-0083 item 4).

## 2026-12-01: closed

Independent review: AGREES WITH FOLLOW-UPS (`evidence/W08/0121-review.md`). The follow-ups are task 0133.
