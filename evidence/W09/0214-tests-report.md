# Task 0214 (SwiftData model names in Mode C), tests first: report (revised to the forwarder design)

Lane: tests only. Nothing in `Sources/`, `lexicon/`, `bibliotek/`, `Examples/`, `.mode-a/` or any existing file was changed.
`testlock.py` was not run; `Tests/tests.lock` is untouched.

## The rule now pinned (forwarder)

Mode C: the model class has the ASCII name and a `typealias <Yiddish> = <ASCII>`; each persisted stored property is
declared with the ASCII name and, on the same line, a Yiddish forwarder
`var title: ״שטריקל; var טיטל: ״שטריקל { get { title } set { title = newValue } }`. Renamed to ASCII, and only these:
member names in `#״פּרעדיקאַט` bodies (also a captured value's member), key paths in `״סאָרטירן־באַשרײַבער`, `@״אָנפֿרעג`
(sort and filter), `FetchDescriptor` sort descriptors, `@Relationship(inverse:)`, and `זיך.<property> =` in the model's own
initializer. Everything else (ordinary member access, chains, assignments, bare use inside the class, initializer calls and
labels, key paths outside SwiftData, tuple labels, locals, computed properties, methods, `@Transient` properties, strings,
types without the macro, files other than the declaring one) keeps the Yiddish name. Mode C has Mode B's line count plus the
`#sourceLocation` line. English where the project's names have it, otherwise a fixed ASCII spelling (not pinned beyond:
valid non-keyword identifier, same everywhere, distinct for distinct names, deterministic).

## Probe (scratch only; a plain SwiftData program with the forwarder shape, swiftc and a run)

| | Result |
|---|---|
| (a) compiles under `@Model`, forwarder on the same line | holds; the macro neither persists nor complains |
| (b) store control, in memory and on disk | holds: the full control (`Tests/Fixtures/T0214/store/control`, the library's Yiddish macros) prints the expected output, exit 0 |
| (c) read and write through the Yiddish forwarder, save, refetch | holds (`b1.טיטל = "ב־נײַ"` and `a.״נאָמען = …` persisted; fetched by predicate and sort) |
| (d) predicate or sort with the Yiddish forwarder | compiles, aborts at run time: `SwiftData/DataUtilities.swift:85: Fatal error: Couldn't find \Book.זײַט־צאָל on Book with fields [...]` (also `\Book.טיטל` in a sort) |
| (e) relationship, optional, array of models | holds (`books` and `author` with forwarders; inverse maintained: 2 books) |
| (f) init | assigning through the forwarder is refused at compile time (`'self' used in property access 'טיטל' before all stored properties are initialized`); `self.<ASCII> = …` works |
| (g) observation | holds: `withObservationTracking` on the forwarder fires on an ASCII write, and a write through the forwarder fires an observer of the ASCII property |
| (h) tuple label `(טיטל:, מחבר:)` | compiles and runs untouched |

## Result at the base

`swift test --filter T0214`: **45 tests, 27 red (the rule), 18 green controls** (`failed ... with 40 issues`). Count file: 45.
`scripts/w09/t0214-store.sh` at the base, both variants: `FAIL names: exit 134; NSUnknownKeyException, reason: 'The key
'״מחבר' is not defined for this NSKnownKeysDictionary'`. With `GIKH_T0214_CONTROL=1`: `PASS names: exit 0, output as expected`.

## Paths (all as in the first commit; changed in this one)

`Tests/GikhCoreTests/T0214_1_ModelNamesInModeC.swift` (rewritten, 45 tests), `Tests/Fixtures/T0214/store/control/{Models,main}.swift`
(forwarder shape; the main uses the Yiddish forwarders for ordinary access and ASCII only in the predicate and sort key path),
`scripts/w09/t0214-store.sh` (comment), `scripts/test-counts/T0214`, this report. Unchanged: `proj/`, `example/`, `store/*.gikh`,
`expected.txt`, `t0214_run.py`.

## Groups

Declarations (R): ASCII class, alias once, property plus same-line forwarder (with an entry, optional, under `@Attribute`,
relationship array with inverse, the inverse in the other class), line count, init assignment. Renamed (R): predicate body,
through a relationship, captured value, sort-descriptor key path (and through a relationship), `FetchDescriptor` sort, `@Query`
sort and filter, another file. Not renamed (G): ordinary access, chain and assignment, bare use inside the class, initializer
call and labels, key path outside SwiftData, tuple label, transient, computed property and method, local, string and comment,
class without the macro, other file; one red pairing a non-model's same-named property with the model's renamed declaration.
No entry (R): class, property, mixed class, no table at all, look-alike names distinct, deterministic. Round trip (G): with and
without the table, two files, the example. `Verifier` (G). Report (G ordinary rows; R own class). Example (R).

## Open points

1. Settled by the forwarder design: the inferred receiver (old 2), parameters and labels (old 3). Still open: where the alias
   stands relative to the line count (the line count pin forces it onto a line of Mode B, e.g. after the class's closing brace).
2. A TYPE written inside a renamed key path or a predicate's generic argument (`\Book.title` or `\״בוך.title`) is unpinned (`{B}`
   fragments accept either). Type positions elsewhere are unpinned too (alias or ASCII).
3. Names-table words must be in the lexicon (old 1) and whether lexicon-derived English counts: unchanged, not pinned beyond
   ASCII for the example. The lead's phrase "the lexicon-derived English B→C would give" is therefore not pinned to a value.
4. `#Index` / `#Unique` are not tested (no Yiddish macro name known to the fixtures).
5. A member of a model written inside a predicate through a local whose type is not the model (rare) cannot be told apart by
   name; not tested. A fixed spelling that collides with another property's English name: not tested.
6. Report class label: not pinned (one class for all renames). Whether predicate-body renames are reported: not pinned.
7. Whole `swift test` not run (only `--filter T0214`).
