+++
id = "0237"
title = "Follow-ups of the 0214 review (SwiftData model names)"
status = "open"
waypoint = "W10"
kind = "bug"
priority = 3
owner = ""
depends_on = []
created = 2026-12-16T21:00:00Z
updated = 2026-12-16T21:00:00Z
evidence = []
closed_reason = ""
+++

From `evidence/W09/0214-review.md`, non-blocking.

## Acceptance criteria

- F2: a model nested in a type and named qualified in a key path SwiftData reads is not renamed (`Couldn't find \Label.…` at run time); treat leading model components as the root.
- FU-1: the `macro-argument` rule renames a member of a non-model value inside `#Predicate` by its lexicon English.
- FU-2: a persisted member inside `#if` in a model: give it the same `#error` or handle it.
- FU-3: `#Unique`/`#Index` have no Yiddish macro; `readBySwiftData` must also accept `MacroExpansionDeclSyntax` when they get one.
- FU-4: `@Relationship(inverse:)` alone is not recognised by the macro table.
- FU-6: restate D-0179 item 3's reason (schema shared, data not) for the user's L1 decision.
- FU-7: a property whose ASCII name equals a `PersistentModel` member (`modelContext`, `persistentModelID`, `id`) is not guarded against.
