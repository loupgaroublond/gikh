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
