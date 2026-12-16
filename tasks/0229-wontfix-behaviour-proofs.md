+++
id = "0229"
title = "Wontfix evidence for the fallbacks Yiddish would silently change: key paths, SwiftData member attributes, predicate members, @main"
status = "open"
waypoint = "W11"
kind = "chore"
priority = 2
owner = ""
depends_on = ["0227"]
created = 2026-12-16T14:40:00Z
updated = 2026-12-16T14:40:00Z
evidence = []
closed_reason = ""
+++

Needs first: the orchestrator's decision on question Q1 of `docs/w11-plan.md` §5 (a D-entry accepting, for these
cases only, a reproducer whose run or expansion dump prints `DIFFERENT: …`). W11.1 fails a `DIFFERENT:` proof whose
`closed_reason` cites no existing D-entry.

| Task | Reproducer and proof |
|---|---|
| 0168 | `print(\Character.isWhitespace == \Character.איז־פּוסטרױם)` through the real library prints `false`; also `MemoryLayout.offset(of:)` and the `@Environment` form (11 of the 14 rows). `DIFFERENT:` |
| 0098 (what 0227 leaves: `@main`, `Attribute`, `Relationship`, `Transient`, their arguments) | `@הױפּט struct A { static func main() {} }` → compiler error (unknown attribute); S3's expansion (`evidence/W11/spikes/attribute-metadata.txt`) for the member attributes: `DIFFERENT:` |
| 0100 (what 0227 leaves: members inside `#Predicate`) | a method → "The … function is not supported in this predicate" (E14), a compiler error; a property (`isEmpty`, `persistentModelID`) through a wrapper key path, fetched from an in-memory `ModelContainer` in a command-line program: `DIFFERENT:` or the runtime failure |

Write them under `evidence/W11/wontfix/<id>/`, set the three tasks to `wontfix`, and run W11.1.

## Acceptance criteria

- W11.1 prints no problem for 0098, 0100, 0168; the after reports of task 0230 show only the rows these tasks
  justify.

## Notes

0098 and 0100 wait for task 0227 so their wontfix covers only what is left.

## 2026-12-16 (from task 0228)

Task 0099 starts from `evidence/W11/wontfix/0099/`: `repro.swift` and `compiler.txt` (the plain route's error), `attempts.txt` (an `@objc` forwarder on `NSApplication` compiles), `run.txt` (its selector is `ענדיקן:`, Apple's is `terminate:`). Behaviour proof needed: Yiddish compiles and means something else.
