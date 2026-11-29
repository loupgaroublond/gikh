+++
id = "0098"
title = "Fallback: macros and `@main` are written in English (dictionary 5)"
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

`@Model`, `@Observable`, `@State`, `@Query`, `@Attribute`, `@Relationship`, `@Transient` and `@main` are written in English by B→C (dictionary 5). A typealias cannot rename a macro; `@State`/`@Query` are macros in SDK 27.2 that a typealias would bypass (E17); a Yiddish macro declaration loses `@Model`'s attribute metadata (E14).

Class `macro` of `docs/bibliotek-generator.md` §10 (design-report §5); created by the W07 implementation
(task 0064).

## Acceptance criteria

- Per macro: a Yiddish macro declaration with an expansion test proving identical expansion, or the dictionary-5 entry stays.
- Removing an entry is recorded in DECISIONS.md.
