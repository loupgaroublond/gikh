# Task 0214 (SwiftData model names in Mode C), tests first: report

Lane: tests only. Rule under test: D-0179 (default of L1). Nothing in `Sources/`, `lexicon/`, `bibliotek/`, `Examples/`,
`.mode-a/` or any existing file was changed. `testlock.py` was not run; `Tests/tests.lock` is untouched.

## Result at the base (7adfac6d)

`swift build --build-tests` then `swift test --filter T0214`: **54 tests, 42 red (the rule), 12 green controls**
(`Test run with 54 tests in 1 suite failed ... with 72 issues`). `scripts/test-counts/T0214` = 54.

`scripts/w09/t0214-store.sh` (run with `GIKH_T0214_SKIP_BUILD=1`), the red state, both variants:
`FAIL names: exit 134; *** Terminating app due to uncaught exception 'NSUnknownKeyException', reason: 'The key '״מחבר' is not defined for this NSKnownKeysDictionary'`
(the same line for `fixed`). Control `GIKH_T0214_CONTROL=1` (hand-written Mode C in `Tests/Fixtures/T0214/store/control`, ASCII
names plus the two aliases, no B→C): `PASS names: exit 0, output as expected` (in-memory and on-disk container, insert,
save, fetch with predicate and sort). So the script's logic and `expected.txt` are proven; only the missing feature makes it red.

## New paths

- `Tests/GikhCoreTests/T0214_1_ModelNamesInModeC.swift` (54 tests)
- `Tests/Fixtures/T0214/proj/לעקסיקאן.yaml` (names table, namespace `Library`)
- `Tests/Fixtures/T0214/example/` (a copy of `Examples/swiftdata/Sources/*.gikh` and its `לעקסיקאן.yaml`, 11 files)
- `Tests/Fixtures/T0214/store/{Models.gikh,main.gikh,expected.txt,proj/לעקסיקאן.yaml,control/Models.swift,control/main.swift}`
- `scripts/w09/t0214-store.sh`, `scripts/w09/t0214_run.py` (process-group runner with a limit)
- `scripts/test-counts/T0214`, this report

## How the tests call the code

Through `gikh to-hybrid <files> -o <dir> [--project <dir> --module Library] --fallback-report <tsv>` (the executable of the
same build, as T0145 does), one target per test; C→B in process (`CToB.transpile` with the written `.gikhmap`). The reason: the
project names table reaches B→C only through the CLI today; `ModeCDictionaries` has no slot for it, and the slot is the
implementer's to choose. The Mode C of each test is checked with `contains` on fragments (never whole files), so the place of
the `typealias` line and any added line do not matter.

## What each group pins (R red, G green at the base)

- Declarations (R): class names English (`final class Author {` under `@״מאָדעל`), one `typealias ״מחבר = Author` each, stored
  properties, property under `@Attribute`, `@Relationship(... inverse: \Book.author) var books: [Book]`, the inverse in the other class.
- Uses, one test per kind (R): member access on a typed parameter, chained access, assignment, `self.` in an init (the parameter
  keeps its name), bare use inside the class's own method, initializer call, array/optional, generic argument, metatype
  (`.self`), dictionary/tuple, key path, key path through a relationship, `#Predicate` body, predicate through a relationship,
  `@Query(sort:)`, `@Query(filter:)`, `FetchDescriptor` with `SortDescriptor`, `Schema([...])`, `ModelContainer(for:)`,
  extension of a model (body uses English members), constrained extension (`== Book`).
- Not renamed (G unless paired): computed property (G), method (G), transient property (G alone; R paired with a model property
  in the same file), local variable (G alone; R paired), local shadowing a property inside the class (R paired), string and
  comment (G alone; R paired), class without the macro (G), non-model property of the same name (R: the model's `ס.title` is
  renamed while `פּ.טיטל` is not), the same across two files (R).
- Across files (R): uses in file 2 of models declared in file 1.
- No entry in the table (R): model and property get an ASCII, non-keyword identifier, the same at declaration and use, the
  Yiddish name left only in the alias; a class with some entries and some not; no table at all; five look-alike names
  (`נאָמען`/`נאמען`, `א־ב`/`אב`) give different names; two runs give identical Mode C.
- Round trip (G; guards the feature once it lands): with the table, without it, each file of a two-file target, the whole
  swiftdata example copy (byte for byte against the formatted Mode B). `Verifier` (G).
- Report (G, R): the renames are not rows of the existing classes (G: the four macro rows only); each renamed Yiddish name is in
  the Mode B column of a row whose class is not one of the twelve existing ones, all under one class (R; the label is not pinned).
- Example (R): in the copy of the swiftdata example every `@״מאָדעל` class and stored property in `Models` is ASCII and each
  Yiddish model name stands once in the whole Mode C (its alias).

Validation of the expected fragments: a temporary oracle (a crude rename pass over today's output, removed again) made all
the English-table fragments pass except where the crude pass itself is wrong (bare use, locals, strings), whose fragments were
read by hand against the output.

## Open points for the orchestrator

1. "English where the project's names table has one": `לעקסיקאן.yaml` accepts only words that are in the lexicon (the loader
   says `the word שרײַבער is not in the lexicon`), and the example's own table has no entry for `״בוך` or `״מחבר` (their English
   comes from the lexicon words). The tests use table entries; whether the lexicon-derived English of the example (`Book`) also
   counts is not pinned (the example test asserts ASCII only).
2. Receivers: `x.טיטל` where `x`'s type must be inferred (the example's `אײַנטראָג.מחבר`, a tuple label of a non-model, next to a
   model property `מחבר`) is not tested; the implementer must not rename it, and a name-based rule would.
3. Init parameters and call labels (`״בוך(טיטל: …)`) are left alone by the tests; D-0179 does not say.
4. Where the alias stands, and its form on one line versus the line-for-line mapping (headerLineCount), is not pinned.
5. A fixed spelling that collides with an English name of another property of the same class is not tested (no way to build it
   without knowing the scheme).
6. The report class's label is not pinned (one class for all renames is).
7. `@Attribute(.unique)` etc. still fall back as today (rows `macro`); a Mode B written `@״באַציִונג(אומגעקערט: …)` without
   `אױסמעקן־כּלל` was left as `@״באַציִונג` by B→C today (not 0214's matter; the fixtures use the full form).
8. `swift test` for the whole suite was not run (only `--filter T0214`, 7 s). The store script needs `swift build --product ביבליאָטעק`
   (done by the script unless `GIKH_T0214_SKIP_BUILD=1`).
