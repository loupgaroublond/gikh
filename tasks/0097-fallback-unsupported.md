+++
id = "0097"
title = "Fallback: declarations using features the generator does not copy"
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

Overloads skipped as `unsupported-feature`: `@_semantics("…requires_constant…")`, SwiftUI initializers over `Range<Int>` (`ForEach(0..<n)` needs a literal range), `@_lifetime`, `~Escapable`, `@_opaqueReturnTypeOf`, unknown attributes or modifiers, declarations a parse diagnostic falls in (docs/bibliotek-generator.md §6.3, §18).

Class `unsupported` of `docs/bibliotek-generator.md` §10 (design-report §5); created by the W07 implementation
(task 0064).

## Acceptance criteria

- Each case is either wrapped through a new copy rule (compiled and tested) or written in English by B→C.
- `ForEach(0..<n)` written in Mode B builds.
