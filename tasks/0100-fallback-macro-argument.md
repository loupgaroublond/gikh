+++
id = "0100"
title = "Fallback: framework members inside `#Predicate` / `#Expression` are English"
status = "open"
waypoint = "W11"
kind = "fallback"
priority = 2
owner = ""
depends_on = []
created = 2026-11-29T20:07:53Z
updated = 2026-11-29T20:07:53Z
evidence = []
closed_reason = ""
+++

Inside `#Predicate` the macro accepts only functions it knows by name: "The הייבט־אן(מיט:) function is not supported in this predicate" (E14); a Yiddish property gives SwiftData a key path to the wrapper. Dictionary 5 marks these macros `arguments: english`.

Class `macro-argument` of `docs/bibliotek-generator.md` §10 (design-report §5); created by the W07 implementation
(task 0064).

## Acceptance criteria

- Per member: proof that the Yiddish form translates to the same predicate, or the rule stays.
- The swiftdata example's predicates build and filter correctly.

## 2026-12-16 (from task 0229)

Evidence for what task 0227 leaves, in `evidence/W11/wontfix/0100/` (README there): a method inside the Yiddish `#״פּרעדיקאַט` is a
compiler error (`repro.swift`, `compiler.txt`); a property through its wrapper compiles and SwiftData stops the process
(`run-properties.swift`, `run.txt`, `DIFFERENT:` at `-Onone` and `-O`). Left open: the macro's name is task 0227's. To close after
0227: `status = "wontfix"`, `closed_reason` naming the compiler error and D-0172 item 3, `evidence` = `repro.swift`, `compiler.txt`, `run.txt`.
