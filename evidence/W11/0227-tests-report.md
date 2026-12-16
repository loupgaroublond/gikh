# Task 0227, tests first: report

Lane: tests only. Files: `Tests/GikhCoreTests/T0227_1_MacroDeclarations.swift` (12 tests), `T0227_2_MacroNamesInModeC.swift`
(16 tests), fixtures `Tests/Fixtures/T0227/{kit,model,lexicon,btoc,expansion}`, `scripts/test-counts/T0227` (28),
`scripts/w11/t0227-expansion.sh` and `scripts/w11/t0227_normalize.py`. Nothing in `Sources/`, `bibliotek/`, `lexicon/`,
`Examples/` or any existing file was changed. `testlock.py add` was not run.

At the base (30d2e1cb): 28 tests, **16 red, 12 green controls**. `swift list` at the base shows 1366 tests (1338 + 28).

## Run results

- New suites alone: `Test run with 28 tests in 2 suites failed ... with 47 issues`; the 16 reds and 12 greens below.
- The whole `swift test` could not be run in one command: it needs more than 10 minutes and the machine had load
  averages of 70 to 100 (other lanes). It was run in slices by `--filter`; every slice passed, no test outside T0227 failed:
  W02 to W05 399, W06 to W09 + W07Review + scaffold 421, T0104 to T0158 270, T0163 to T0165, T0169, T0186, T0187, T0189,
  T0193, T0205, T0222 116, T0194, T0197, T0206 58 = **1264 passed, 0 failed**. **Not completed** (compile-based suites that
  timed out under the load; 0 failures seen in the part that ran): T0204_1, T0210 (33 case lines passed, run cut at the
  time limit), T0211, T0213, together at most 74 tests; the orchestrator should run them. 1264 + 74 + 28 = 1366.
- `NO_COLOR=1 GIKH_ROOT=$PWD bash scripts/checks/W00.4.sh`: passes (231 task files valid).

## The tests (R = red at the base, G = green control that must stay green)

### T0227_1_MacroDeclarations (generator; fixtures `kit`, `model`, a hand-written `Kit.swiftinterface` in swiftc's form)

| Test | Pins | Result and base line | Passes when |
|---|---|---|---|
| theMacroIsDeclaredLikeTheSDKs (5 cases: State, Observable, Model, Query, Predicate) | `public macro <Yiddish name>` after the SDK's `@attached/@freestanding` roles, names and conformances, and the same `#externalMacro(module:type:)` (whitespace normalised) | R: `!blocks.isEmpty` (no block declares `public macro ״אָנפֿרעג`...); the Model case: `.selectedSymbolNotFound(namespace: Kit, english: Model)` | the generator reads `macro` declarations and writes them with the roles copied |
| theMacroIsInTheFileOfTheTypealiasOfTheSameName (4 cases) | the macro is in the wrapper file of the typealias of the same name | R: `!macroFiles.isEmpty` | same file as the alias |
| aMacroWithoutATypeIsDeclaredInTheWrapperOfItsNamespace | `Model` (no type): selecting `Kit` + `Model` selects the macro; it is in `״געצייג/״געצייג.swift` | R: `.selectedSymbolNotFound(... english: Model ...)` | a macro name is a selectable symbol |
| theModelFixtureDeclaresModelAlone | in the `model` fixture exactly `״מאָדעל` is declared | R: the same error | same |
| queryHasAnUnlabelledDeclaration | `public macro ״אָנפֿרעג() =` | R: `blocks.contains { ...count("public macro ״אָנפֿרעג() =" ...) == 1 }` | |
| queryHasTheLabelledDeclarationWhereTheInitializerIsWrapped | the full labelled form with the labels of the wrapper initializer (`פֿילטרירן`, `סאָרטירן descriptors`, `טראַנזאַקציע`), the `where` clause and the `#externalMacro` | R: `blocks.contains { ... == 1 }` | S2: the label the expansion calls exists in the library |
| exactlyTheFiveAreDeclaredAndNoOther | the set of declared names is the four of `kit` and `Query` twice | R: `Set(kit) == [...]` | |
| aLabelledQueryOverloadWithoutAWrappedInitializerIsNotDeclared | G: `Query(order:)`, with no initializer of that shape selected, is not declared | G | stays so |
| theOutOfScopeMacrosAreWrittenNowhere | G: `AttributeMacro`, `TransientMacro`, `RelationshipMacro`, a sixth macro's `TagMacro`/`KitMacros` appear in no generated file | G | |
| theTypealiasesAreUnchanged | G: the four aliases and `extension Kit::Query` are as before | G | |
| theManifestHasNoEntryForAMacro | G: the manifest has the 8 entries of the fixture and none of kind macro | G | |
| generationIsDeterministic | G: two runs agree byte for byte (files, paths, manifest rows) | G | |

### T0227_2_MacroNamesInModeC (B→C with `CompiledBibliotek.modeCDictionaries`, real dictionary 5 and manifest)

| Test | Pins | Result and base line | Passes when |
|---|---|---|---|
| stateStaysYiddishWithNoFallbackEntry | `@״צושטאַנד private var ק = 0`, no `fallback` source-map entry, no row | R: base writes `@State private var ק = 0` and `macro 0098 State` | dictionary 5 has no `State` entry |
| observableStaysYiddish | `@״באַאָבאַכטבאַר` / `class ״ד { }` | R: base writes `@Observable` | |
| modelStaysYiddishAndItsMemberAttributesStayEnglish | `@״מאָדעל` Yiddish; `@Attribute(.unique)` English; rows `macro Attribute`, `macro-argument unique` | R: base writes `@Model` and a third row | |
| predicateKeepsItsNameAndItsMembersStayEnglish | `#״פּרעדיקאַט<״בוך> { בוך in בוך.persistentModelID == אי }`; one row, `macro-argument persistentModelID`, task 0100 | R: base writes `#Predicate` and two rows | |
| queryWithoutArgumentsStaysYiddish | `@״אָנפֿרעג private var ה: [״עטיקעט]`, no row | R: base writes `@Query` | |
| querySortStaysYiddishWhereTheLibraryHasTheLabelledInitializer | `@״אָנפֿרעג(סאָרטירן: \״עטיקעט.נאָמען)`, no row (the compiled manifest has `SwiftData.Query` `init(filter:sort:...)`, asserted) | R: base writes `@Query(sort: ...)` with rows `macro Query`, `macro sort` | |
| querySortFallsBackWhereTheLibraryHasNoLabelledInitializer | G: with the `SwiftData.Query` initializers removed from the manifest, `@Query(sort: ...)` and rows `macro Query`, `macro sort` as today | G | the rule reads the manifest (or keeps that entry) |
| attributeRelationshipTransientAndMainStayEnglishWithTheirRows | G: `@Transient`, `@Relationship(deleteRule:inverse:)`, `.cascade`, `@main` and the six rows with task 0098 | G | |
| aMacroOutsideTheFiveStillFallsBackEvenWhenTheFileDeclaresTheName | G: the sixth macro `Transient` falls back even in a file declaring `״דורכגײענדיק` | G | |
| theEnglishSpellingInModeBIsHandledAsToday | G: `@State`, `@Observable`, `@Query(sort:)` written in Mode B are written as is, no row | G | |
| aFilesOwnStateIsNotRewrittenToTheLibrarys | a file declaring its own `״צושטאַנד` and using `@״צושטאַנד` keeps it | R: base rewrites it to `@State` (a silent change of meaning) | |
| theFixtureWithAllFiveIsWrittenAsExpected | `all-five.gikh` gives `all-five.expected`; fallback entries are exactly Attribute, unique, Transient, persistentModelID, main | R: 6 code lines differ | |
| theFallbackReportLosesTheMacroRowsOfTheFiveAndNothingElseMoves | the rendered report equals `all-five.report.after.tsv` | R: `same` false (12 rows against 5) | |
| theExpectedReportIsTheReportOfTheHeadWithOnlyThoseRowsRemoved | G: `after` is `before` (the base's report, recorded) minus the seven `macro` rows of the five and `sort`, every other row byte for byte | G | |
| cToBGivesBackTheFileWithAllFive | G: formatted B → C → B is equal byte for byte | G | |
| verifyHasNothingToReportOnTheFileWithAllFive | G: `Verifier.verify` on the formatted file has no problem | G | |

### The expansion equality (not a `swift test`): `scripts/w11/t0227-expansion.sh`

It needs the built library and the compiler, so it is a script, as the house does for the apps. For each of
`state observable model query query-sort predicate` it compiles `Tests/Fixtures/T0227/expansion/<m>.en.swift` and
`<m>.yi.swift` (`import ביבליאָטעק`) with `-Xfrontend -dump-macro-expansions`, normalises both with
`scripts/w11/t0227_normalize.py` (mangled names, macro file names, base64 strings, positions, the five names) and
requires equality. Steps: the generated sources must contain `public macro ״...` for the five (red at the base:
`the generated library declares no macro named: ״צושטאַנד ״באַאָבאַכטבאַר ״מאָדעל ״אָנפֿרעג ״פּרעדיקאַט`, exit 1);
`swift build --product ביבליאָטעק`; then the pairs. The script's own logic was checked in a control mode
(`GIKH_T0227_DECLARATIONS=evidence/W11/spikes/M2.swift`, experiment S1's declarations): state, observable, model, query
and predicate PASS (67, 128, 138, 112, 157 normalised lines); `query-sort` is skipped there (M2 has no Yiddish
initializer, S2); with a deliberately wrong `״צושטאַנד` the script exits 1 for `state`. The library mode itself and the
`query-sort` pair were not run (they need the implementation).

## What I could not pin, and the readings I took

1. **How a macro is selected.** Nothing in the design says. I read it as the dictionary-2 unit: `{namespace: Kit,
   english: State}` selects the type and the macro of that name; a macro-only name (`Model`) is selectable too (today it
   fails with `selectedSymbolNotFound`). If the implementation prefers another form (a `macros:` key, or auto-emitting
   the five whenever the interface has them), `T0227_1` tests that select `Model` (3 tests, the `model` fixture) change
   their selection file, not their assertions. The reviewer should say which.
2. **A labelled overload is selectable only through its initializer.** There is no signature form for `Query(sort:)` as a
   macro in the selection, so the labelled macro is declared when the library has the Yiddish-labelled initializer
   (the fixture selects `Kit.Query` `init(filter:sort:transaction:)`), and not otherwise (`Query(order:)` control).
   The `State<Value>(wrappedValue:)` / `(initialValue:)` overloads are not pinned: their Yiddish labels need initializers
   whose existence in the real library I did not check; only `State()` is.
3. **Verbatim copy.** I pin the roles, `names:`/`conformances:` and `#externalMacro` as the interface prints them
   (`Kit::Observable`, module-qualified), whitespace aside. Whether the generator would rather write a Yiddish alias in a
   `conformances:` list is not decided by the task; mine is the reading "copied".
4. **B→C for `@״אָנפֿרעג(סאָרטירן:)`.** The fixtures pin "Yiddish where the compiled manifest has a `SwiftData.Query`
   initializer", "English with today's two rows where it has none". A rule that did not read the manifest at all
   (dictionary 5 only) would fail the second test; I think reading the manifest is what S2 asks. Say if not.
5. **A file's own `״צושטאַנד`.** Not a control, as the lead's brief expected: at the base B→C rewrites the use to
   `@State` even in a file that declares its own type of that name. It is red, and passes by the same change
   (dictionary 5 no longer names the five). For the macros outside the five a green control (own `״דורכגײענדיק`) pins
   today's behaviour.
6. **Mangled names / W09x.11, `@State` at run time.** Not testable here (GUI, SIL parity): W09x.11 and W09x.9 remain the
   acceptance checks of the task. The W09x.10 table and W11.2 counts are not touched by these tests.
7. **`gikh verify`** does not read dictionary 5 (it passes B→C only the keywords and fallbacks), so "unchanged" is
   pinned through `Verifier.verify` and the full B→C→B round trip.
8. The compiled constants (`CompiledBibliotekData`) are read from `bibliotek/`; the B→C reds go green only after the
   implementation changes `bibliotek/macros-and-selectors.yaml` and regenerates them.
