+++
id = "0064"
title = "W07 implementation: the generator, modules, manifest, dictionaries 2 and 5, SDK diff"
status = "in_progress"
waypoint = "W07"
kind = "feature"
priority = 1
owner = "impl-w07 (opus)"
depends_on = ["0063","0046"]
created = 2026-11-28T22:29:02Z
updated = 2026-11-29T17:47:55Z
evidence = []
closed_reason = ""
+++

Implement `docs/bibliotek-generator.md` against the locked tests; make the changes to existing files
listed in `evidence/W07/design-report.md` section 1; create one `fallback` task per fallback class of
its section 5.

## Acceptance criteria

- Every W07 locked test passes; the generated library builds warning-free; regeneration is byte-identical.

From the W05 design (`evidence/W05/design-report.md` section 5, item 6): every B→C rewrite of a name
into English that W07 adds (dictionary-5 macros, selectors, `#Predicate` arguments) must be recorded in the
source map as a `fallback` entry, or C→B and `verify` cannot undo it.

From the W08 design (`evidence/W08/design-report.md` section 6, item 6; D-0040): `bibliotek/config.yaml`
needs groups for the `ObjectiveC` and `Symbols` modules, which the examples use; `CGPoint` is declared in
CoreFoundation in SDK 27.2; decide `Array.filter` (declared on `_ArrayProtocol`, QUESTIONS F4).

D-0044 (amendment 1) adds: sense choices in the selection; groups for `ObjectiveC` and `Symbols`; members
of hidden protocols wrapped on conforming types; `fallback` source-map entries for dictionary-5 rewrites;
the plugin and `gikh compile` write `_GikhImplicitImports.swift`; `FallbackTable.builtIn` from the
manifest.

Started by impl-w07 in .worktrees/w07-impl on the held tests.
