# Task 0156 — tests lane report (key-path literals in Mode C)

Workspace `.worktrees/t0156-tests` at `fc71840f`. Swift 6.4.2. Nothing under `Sources/`, `bibliotek/`, `lexicon/` or
any locked file was changed in the workspace; the fix exists only as a scratch prototype
(`evidence/W09/0156-prototype.diff`). `<scratch>` below is the job's `tmp/tests-0156/`.

## Summary

- **The hazard is real and a program can observe it** (F1). Through the real pipeline, a fixture program whose English
  prints `stored at 8` prints `computed` in today's Mode C.
- **Rule proposed (smallest that is safe):** a property component of a key-path literal is written in English when the
  text alone tells it is a library member: R1 the root is known and dictionary 2 has the member in exactly that type;
  R2 otherwise, when no file of the target declares the word and the word has one original. Else it stays Yiddish
  (the wrapper: always compiles, same values). C→B needs no change: the `fallback` source-map entry restores it.
- **Held tests:** 2 suites, 18 tests. At head 10 fail and 8 (controls) pass (35 issues, 6 s), no hang, no crash. On the prototype
  18 pass; whole suite 1057 tests, only the by-design red suites of other lanes fail.
- **Apps with the prototype:** all 8 diagnosed lines are written in English (13 `key-path` fallbacks in swiftdata, cli,
  viewer; 1 in swiftui); every `.gikh` of the five apps comes back byte for byte. New check `scripts/checks/W09.13.sh`:
  exit 1 at head, exit 0 on the prototype.
- **Not done:** the apps' Mode C was not compiled and no SIL was read with the prototype (F6); no SwiftData
  `SortDescriptor`/`#Predicate` demonstration.

## Facts

### F1. The wrapper's key path differs observably (scratch `x1/main.swift`, real library of this build)

`swiftc -swift-version 6 main.swift _Imp.swift -I <products> -L <products> -lביבליאָטעק`, output:

    env == false                      \EnvironmentValues.אויסלײג־ריכטונג == \EnvironmentValues.layoutDirection
    char == false                     \Character.איז־פּוסטרוים == \Character.isWhitespace
    offset original Optional(8)       MemoryLayout<CGPoint>.offset(of: \CGPoint.y)
    offset wrapper nil                MemoryLayout<CGPoint>.offset(of: \CGPoint.איגרעק)
    kvc original Optional("lineSpacing")   (\NSMutableParagraphStyle.lineSpacing)._kvcKeyPathString
    kvc wrapper nil                        (\NSMutableParagraphStyle.ליניע־אָפּשטאַנד)._kvcKeyPathString
    set original true set wrapper false    Set<PartialKeyPath<CGPoint>>([\.x, \.y]).contains(…)
    value true                        reading through either gives the same value

So equality, hashing, the stored-property offset and the KVC string (what KVO and `NSSortDescriptor(keyPath:)` need)
all differ. SwiftData was not tried.

### F2. An own extension member of the same word wins silently (scratch `x2/main.swift`)

`extension String { var צאָל: Int { 42 } }` beside the library compiles; `"abc".צאָל` and `\String.צאָל` give 42, and
`\String.צאָל == \String.count` is false. So writing English for a word the program declares could silently change the
meaning. This is why a declared name stands back, also with a library root written out.

### F3. What A→B does today

`gikh to-yiddish` writes the Yiddish name in a key path like anywhere else (`\.rawValue` → `/.רוי־ווערט`,
`\CGPoint.y` → `/ק״ג־פּונקט.איגרעק`, `\.self` → `/.זיך`). Confirmed on the fixtures; pinned by `fromEnglishAndBack`.

### F4. The forms (fixture `Tests/Fixtures/T0156/forms`, Mode C on the prototype)

| Form | Mode B | Mode C with the rule |
|---|---|---|
| inferred root, library member | `מאַפּירן(/.רוי־ווערט)` | `\.rawValue` |
| key path as a function | `צעשפּאַלטן(וווּ־אָפּטײלער: /.איז־פּוסטרוים)` | `\.isWhitespace` |
| root written, library type | `/ק״ג־פּונקט.איגרעק` | `\ק״ג־פּונקט.y` (the type keeps its name) |
| inferred from a type annotation | `״שליסל־וועג<ק״ג־פּונקט, …> = /.איקס` | `\.x` |
| chain, own then library | `/.טיטל.צאָל` | `\.טיטל.count` |
| optional chaining, mixed | `/.עטיקעטן.ערשטער?.נאָמען.צאָל` | `\.עטיקעטן.first?.נאָמען.count` |
| subscript | `/.עטיקעטן[0].נאָמען` | unchanged |
| own members | `/.זײַט־צאָל`, `/״בוך.טיטל` | unchanged |
| `@Environment(\.x) var x` | `@״סביבה(/.אַוועקשיקן) … אַוועקשיקן` | `@״סביבה(\.dismiss) … אַוועקשיקן` (R1) |
| `.environment(\.x, v)` with an own `x` | `.סביבה(/.אויסלײג־ריכטונג, …)` | `\.layoutDirection` (R1) |
| the same word, unknown root, declared by the target | `[שליסל־וועג: /.אויסלײג־ריכטונג]` | unchanged (wrapper; safe) |
| `\.self`, tuple label `\.offset` | | as today |

Fixture `shadow`: the target declares `count` and `y`. `\.צאָל` on the own type, `\Shelf.איגרעק` and
`["ab"].map(\.צאָל)` all stay Yiddish (the last is a library member the text cannot tell from the own one);
`\ק״ג־פּונקט.y` is written in English (R1).

### F5. Today's facts when the root cannot be resolved

B→C is syntactic. It knows: dictionary 2 (namespace, names, kind; no types), dictionary 5, the file, and
`TargetFacts.declaredNames` (every name declared at file scope or in a member block of any file of the target, flat,
without the declaring type). The manifest has no word with two originals today (214 `var`s, checked), so the ambiguous
case exists only in the fixture manifest of suite 2.

### F6. Not established

- Whether the apps' Mode C compiles with the prototype and what their SIL shows: not run (no xcodebuild, budget).
  W09a–e.12 (SIL parity) should be rerun by the implementer; the diagnosis expects the 8 lines to go.
- `cli` `TextStatistics:44` and `charts` `WeatherStore:74` `\.צאָל` (`count`) stay Yiddish under the rule, because
  cli declares an own `count` (TextStatistics.gikh:6) — R2 stands back. They are not among the 8 diagnosed lines.

## Interface: numbered choices for the orchestrator

1. **What B→C writes.** For each property component (no arguments) of a key-path literal, W its Yiddish name:
   - R1, first component only, root known from the text — (a) the root is written as an identifier type that is
     exactly one dictionary-2 type and that no file of the target declares, or (b) the literal has no root and is the
     first, unlabelled argument of an attribute or member call listed in dictionary 5's `key-path-roots:` (choice 4):
     if dictionary 2 has a `var` W in exactly that type's namespace, write its English name, also when the target
     declares W elsewhere. Not when this file declares W in an extension (F2).
   - R2, any component: if no file of the target declares W (`declaredNames`, the file's own declarations, its tuple
     labels), W is not a dictionary-5 tuple label, and all dictionary-2 `var`s named W have one English base name:
     write it.
   - Otherwise Yiddish. Types, subscripts, `self`, methods and everything outside key-path literals are untouched.
   Recommended. Alternative 1b: R2 only (no dictionary-5 section); then `@Environment(\.dismiss) private var dismiss`,
   3 of the 8 lines, keep the wrapper.
2. **C→B.** Nothing new: each rewrite is a `fallback` source-map entry and `CToB` restores every `fallback` entry.
   Round trips are byte-exact (tests). Resolution "like any English name" is not needed.
3. **Report and map.** Source map kind `fallback`; fallback report class `key-path`; the task is the manifest's
   `fallbackTasks` entry for class `key-path` (new `FallbackClass.keyPath`, configured in `bibliotek/config.yaml`,
   carried by the generator although no entry uses it); empty without it. A task file of kind `fallback` is needed
   (the prototype uses a scratch placeholder `0163`; the tests pin only "one four-digit task").
4. **`key-path-roots:` in dictionary 5** (optional section, shape of `selectors:` without a task):
   `{type: SwiftUI.EnvironmentValues, english: Environment, yiddish: ״סביבה}` and
   `{type: SwiftUI.EnvironmentValues, english: "environment(_:_:)", yiddish: "סביבה(_:_:)"}`. The Yiddish names are
   the lexicon's existing words for those two APIs (no new word). Alternative: generate the table from the interfaces
   (parameters typed `KeyPath<Concrete, …>`), a larger generator change.
5. **Root not resolvable: Yiddish is the safe side.** The wrapper always compiles and reads the same values; English
   for an own member does not compile, or (F2) silently means another member. A word with several originals and no
   known root stays Yiddish and is not reported (it is not a fallback; `gikh audit` could list it later).
6. **`--no-target-facts`.** Only the file's own declarations stand back, so an own member declared in another file is
   written in English and the program does not compile (or, F2, changes meaning). Same nature as the other rules under
   the opt-out (D-0116); document it. Not pinned by a test.
7. **`gikh verify` / `fmt`.** Not affected: they work on Mode B. `to-hybrid`, `transpile-for-build`, `compile` change.
8. **Known limits to record.** (a) An own extension, in another file, of a library root, declaring the same Yiddish
   word as a library member of that root: R1 writes English and the library's member is meant. Closing it needs a new
   target fact (members declared in extensions). (b) A name declared by another module of the project (not in the
   target's facts) is unknown to R2: compile error. (c) An own property that is a renamed requirement (`id` of an own
   `Identifiable`) still stands back in a key path (`\.איידי` stays the wrapper); `\Own.איידי` could use
   `TargetFacts.properties`. (d) A locked test (`W09_5.aNonCallableDictionaryTwoMemberOfThatNameKeepsIt`) requires
   that a word that is both a tuple label and a dictionary-2 `var` stays Yiddish in a key path; R2 honours it.

## The tests (held: `Tests/Fixtures/T0156/held/*.swift.txt`; activate by copying to `Tests/GikhCoreTests/*.swift`)

`T0156_1_KeyPathForms` (through the `gikh` executable, compiled dictionaries; uses `W08R` and `T0145` helpers):

| Test | Pins | At head |
|---|---|---|
| `modeCIsTheGolden` (forms, shadow) | Mode C of both targets, byte for byte (`mode-c/*.swift.txt`) | fails |
| `everyComponentWrittenInEnglishIsInTheFallbackReport` | rows of class `key-path` (`key-path-rows.tsv`), one 4-digit task | fails |
| `theProgramInModeCPrintsWhatTheEnglishProgramPrints` | compiles and runs Mode C; `stored at 8`, not `computed` | fails |
| `aRootKnownFromDictionary5BeatsANameTheTargetDeclares` | R1(b), and R2's stand-back for the same word | fails |
| `fromEnglishAndBack` | A→B gives the fixture; A→B→C golden; →B byte-exact | fails |
| `modeBComesBackByteForByte` | B→C→B byte-exact | passes |
| `aMemberTheFileDeclaresInAnExtensionStaysYiddish` | F2 guard | passes |
| `anOwnAttributeOfThatNameGivesNoRoot` | an own `Environment` wrapper gives no root | passes |
| `theEnglishProgramsPrintWhatIsExpected` | `expected.txt` is what English prints | passes |
| `theProgramsOwnMembersStayYiddish` | own members, `\.self`, member accesses outside key paths | passes |
| `aNameTheTargetDeclaresStaysYiddishOnItsOwnTypesAndWithAnUnknownRoot` | shadow target | passes |
| `theTupleLabelRuleStillClaimsItsLabels` | `\.offset` stays class `tuple-label` | passes |

`T0156_2_KeyPathRules` (`BToC.transpile` with W09's fixture manifest plus three placeholder `var`s):
`aLibraryMemberIsWrittenInEnglishWithOneFallbackEntry` (map rows, `FallbackUse` with task `0999`, invariants, C→B),
`aWordWithSeveralOriginalsNeedsAKnownRoot`, `onlyPropertyComponentsOfKeyPathsAreWritten`,
`aFileThatDeclaresTheNameKeepsIt` (file and target facts), `withoutATaskForTheClassTheFallbackHasNone` — all fail at
head (the manifest loader refuses the class `key-path`); `withoutAManifestNothingChanges` passes.
API assumed: the manifest accepts `{class: key-path, task: …}`; nothing else new.

Check `scripts/checks/W09.13.sh` (suggested id W09.13; text only, no screen, no compiler): for the five apps, no
key-path component that R2 would write is left Yiddish; swiftdata+cli+viewer report at least 8 `key-path` fallbacks;
each app's `.gikh` comes back byte for byte from its Mode C. Head: exit 1 (5 components named, 0 fallbacks),
`evidence/W09/0156-check-head.log`; prototype: `W09.13: ok (13 key-path fallbacks in the three apps)`,
`evidence/W09/0156-check-prototype.log`. It mirrors R2 in Python and does not check R1.

What a wrong implementation could still pass: one that hard-codes `Environment` instead of reading dictionary 5 (no
test loads a dictionary 5 without the section through the CLI); one that ignores the cross-file extension limit 8(a);
one that rewrites method components or key paths inside macro arguments differently (not covered); the R1 guard for a
root named by a dictionary-2 type with two namespaces is not tested.

## Red and green

- Head (scratch copy with the suites activated): `swift test --filter 'T0156_'` → 18 tests, 10 fail, 8 pass
  (`0156-red-t0156.log`). `swift test` → `1057 tests in 149 suites failed … 112 issues`; failing suites: T0146_1,
  T0146_2, T0151_1, T0151_2, T0155_1 (by design) and the two T0156 (`0156-red-all.log`).
- Prototype: `swift test --filter 'T0156_'` → `Test run with 18 tests in 2 suites passed` (`0156-green-t0156.log`).
  `swift test` → `1057 tests in 149 suites failed … 77 issues`; failing suites only T0146_1, T0146_2, T0151_1,
  T0151_2, T0155_1 (`0156-green-all.log`). Outside T0156 the failing tests are the same in both runs except one:
  `T0151_2 theSameProgramCompilesOptimized(importing:)` failed in the prototype run and not in the head run. It
  belongs to a suite that is red by design (task 0151, a compiler crash) and was not investigated; not rerun.
- A first prototype turned the locked `W09_5_TupleLabels.aNonCallableDictionaryTwoMemberOfThatNameKeepsIt` red; the
  rule was corrected (limit 8(d)), not the test.
- Logs had the home directory replaced by `<home>`, `<workspace>`, `<scratch>`.

## The apps with the prototype

`gikh to-hybrid Examples/<app>/Sources --fallback-report`, then `gikh to-yiddish` of the Mode C, `cmp` with the sources:

| App | `key-path` fallbacks | `.gikh` round trip |
|---|---|---|
| swiftdata | 8: `modelContext` ×5, `dismiss` ×2, `undoManager` | 10/10 files identical |
| cli | 2: `rawValue`, `isWhitespace` | 7/7 |
| viewer | 3: `layoutDirection` ×2, `isNewline` | 9/9 |
| swiftui | 1: `dismiss` | 8/8 |
| charts | 0 | 8/8 |

The 8 diagnosed lines (`dismiss` ×2, `undoManager`, `rawValue`, `isWhitespace`, `layoutDirection` ×2, `isNewline`) are
all written in English. Left Yiddish on a library member: `\.צאָל` in cli (own `count` declared) and charts.

## Prototype (`evidence/W09/0156-prototype.diff`, about 150 lines)

`BibliotekGenerator.swift` (`FallbackClass.keyPath`), `BibliotekGenerating.swift` (carry the class's task),
`MacroSelectorDictionary.swift` and `MacroSelectorLoader.swift` (`key-path-roots:`), `ModeCBuiltins.swift` (the rule),
`bibliotek/config.yaml`, `manifest.yaml`, `macros-and-selectors.yaml` and their compiled copy in
`Generated/CompiledBibliotek.swift` (edited by hand, not regenerated: `gikh bridge --generate --check` was not run),
and a placeholder task file. Docs to change by the implementer: `docs/b-to-c.md` §4.11, §4.12 and a new §4.17;
`docs/bibliotek-generator.md` §12.1a; a decision in `DECISIONS.md`.

## Could not do / incidents

- One `rm -r` on a path built from shell variables was refused by the permission system; not worked around (the
  files were overwritten in place instead, later removals used literal paths).
- No app was compiled with the prototype; no SIL check; no SwiftData demonstration; checks W09a–e.12 not run.

## Choices no decision settles

Choices 1, 3, 4, 5, 6 and the limits in 8 above; the check id W09.13; the fixture names left English by the lexicon
(`loud`, `Panel`, `tilted`, `Shelf`, `shelves`, `zzProbe`, `across`), which are not lexicon suggestions.

## Files added (nothing else changed)

- `Tests/Fixtures/T0156/held/T0156_1_KeyPathForms.swift.txt`, `T0156_2_KeyPathRules.swift.txt`
- `Tests/Fixtures/T0156/forms/` and `shadow/`: `english/{Model,main}.swift`, `gikh/{Model,main}.gikh`,
  `mode-c/{Model,main}.swift.txt`, `expected.txt`, `key-path-rows.tsv`
- `Tests/Fixtures/T0156/support/Probe.swift`
- `scripts/checks/W09.13.sh`
- `evidence/W09/0156-tests-report.md`, `0156-prototype.diff`, `0156-tests-before-lock.sha256` (20 files),
  `0156-red-t0156.log`, `0156-red-all.log`, `0156-green-t0156.log`, `0156-green-all.log`, `0156-check-head.log`,
  `0156-check-prototype.log`

Cleanup: deleted the workspace's `.build`, the scratch prototype's `.build`, the head copy and the check's temporary
directory. Afterwards `du -sh`: workspace 28M, scratch 35M (sources of the prototype, experiment programs, logs).

VERDICT: DONE
