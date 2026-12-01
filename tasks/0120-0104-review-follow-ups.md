+++
id = "0120"
title = "Follow-ups of the 0104 review: fallback rules see only the current file"
status = "done"
waypoint = "W09"
kind = "bug"
priority = 1
owner = "orchestrator"
depends_on = ["0104"]
created = 2026-11-30T17:00:00Z
updated = 2026-12-01T04:00:00Z
evidence = ["evidence/W04/0104-review.md", "evidence/W09/btoc-implementation-report.md", "evidence/W09/btoc-build-and-tests-4e2b43f.log", "evidence/W09/btoc-review.md"]
closed_reason = ""
+++

## Acceptance criteria

From the independent review of task 0104 (accept with follow-ups; reproductions in the review).
Tests first, by a separate author, as for every task. D-0080 says how.

- F1 (silent change of meaning): the variadic rule (`דרוקן` to `print`) knows the names declared
  anywhere in the target, not only in the current file. A `דרוקן` declared in another file of the
  same module (a method called from an extension, a top-level function) is not rewritten to
  Swift's `print`.
- F2: the qualified form `״גיך.דרוקן(…)` compiles and always means the library's: with or without
  an explicit import of `״גיך`, and whether or not the file declares its own `דרוקן`. A→B's
  output for English `Swift.print` compiles after B→C.
- F3: the override and enum-case-pattern rules also use the target-wide set: an own enum declared
  in another file, own static members (the same file included), and an own class hierarchy split
  over files are not rewritten to English.
- F4: "library found" checks every wrapper module the umbrella imports, not only the umbrella's
  two files; a directory missing them gives the "library not found/incomplete" error and never an
  error naming `_GikhImplicitImports.swift` (docs/b-to-c.md section 8.2).

## Notes

The target-wide set of declared names is the W09 prepass (docs/w09-test-plan.md, lane L3). This
task belongs to the same writer as the W09 B→C work: one implementer for `ModeC*.swift`.

## 2026-12-01: merged, waiting for the independent review

Merged with the W09 B→C work at `4e2b43f` (D-0085 applied, D-0096). The orchestrator's own run there: 859 tests in 120 suites pass, the held suites of this task among them.

## 2026-12-01: closed

Independent review (`evidence/W09/btoc-review.md`, AGREES WITH FOLLOW-UPS): this task meets its criteria. The review's must-fix findings about the wider B→C work are task 0134, the rest task 0135.
