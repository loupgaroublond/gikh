+++
id = "0092"
title = "Fallback: protocol requirements are declared with their English names in Mode C"
status = "wontfix"
waypoint = "W11"
kind = "fallback"
priority = 2
owner = ""
depends_on = []
created = 2026-11-29T20:07:53Z
updated = 2026-12-16T17:00:00Z
evidence = ["evidence/W11/wontfix/0092/repro.swift", "evidence/W11/wontfix/0092/compiler.txt", "evidence/W11/wontfix/0092/attempts.txt", "evidence/W11/wontfix/0092/run.txt", "evidence/W11/wontfix/0092/README.md"]
closed_reason = "The Yiddish route fails (\"type 'P' does not conform to protocol 'Identifiable'\"); the one route that compiles, `@_implements` with `ID` and `id`, writes 4 English names in Mode C where today it writes 1, and fails with an opaque `id` type."
+++

Where a conforming type *declares* a requirement (`body`, `id`, `run()`, `init(from:)`, `CodingKeys`, `makeNSView(context:)`, `path(in:)`, associated types), Mode C writes the English name. A forwarding member does not satisfy a requirement: "type 'V' does not conform to protocol 'View'" (design-report E11, E16); a requirement with a default implementation compiles silently with the Yiddish name and is never used (`CodingKeys`, `ParsableCommand.run()`). Consequence seen in W07: the memberwise initializer of a type whose `id` is renamed gets the English label `id` (swiftui Models.gikh:59).

Class `requirement` of `docs/bibliotek-generator.md` §10 (design-report §5); created by the W07 implementation
(task 0064).

## Acceptance criteria

- B→C renames every requirement of `bibliotek/manifest.yaml` (`requirementFallbacks`, `fallbackContexts`) in conforming declarations, including the memberwise-initializer label case.
- The five example apps' Mode C has no "does not conform" error.
- W11 removes each case a wrapper can serve, with a compile test.
