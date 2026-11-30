+++
id = "0094"
title = "Fallback: enum cases in `case` patterns and exhaustive `switch` are English"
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

Forwarded cases (`static var`) match only through `~=` for `Equatable` enums and lose exhaustiveness ("switch must be exhaustive", E8); a payload cannot be bound ("'let' binding pattern cannot appear in an expression", E7). Mode C writes the English case in patterns.

Class `enum-case-pattern` of `docs/bibliotek-generator.md` §10 (design-report §5); created by the W07 implementation
(task 0064).

## Acceptance criteria

- B→C writes the English case name in `case` patterns over manifest enums.
- A `switch` over a framework enum without `default`, and `if case .x(let v)`, build.

## 2026-11-30 (task 0104)

The fallback now works: the `enum-case-pattern` context is applied by B→C; the apps' one case (viewer `DocumentWindow`) now compiles. The English it writes stays a fallback to remove or justify at W11.
