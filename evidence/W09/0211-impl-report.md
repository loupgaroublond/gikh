# Task 0211: implementation lane report

Workspace `.worktrees/rev-0204`, on top of `owyztwkn`. Implements D-0161 items 1 to 3 and the doc
corrections of item 4, for the review `evidence/W09/0204-review.md` (F1 to F4). Apple Swift 6.4.4.

## What changed

- `Sources/GikhCore/ModeCTargetFacts.swift`: a new list `TargetFacts.unknownImports`. It holds every module
  that a file of the target imports and that the library does not know, as written in Mode B. It is
  written as the new last line kind `unknown-import⟶module`, only when the list is not empty, and
  `parse` reads it back (after `extension-property`, one field). The prepass (`SharedDeclarations`)
  collects the first path component of every `import`.
- `Sources/GikhCore/ModeCUnwrappedLabels.swift`:
  - `KnownModules`, which says whether a module is known to the library.
  - The rule (§4.18) writes nothing when B→C has no target facts, when the facts list an unknown
    import, or when the converted file itself imports an unknown module.
  - `canCall`: further unlabelled arguments may follow the argument of any parameter, whether or not
    it is labelled (F2).
- `Sources/GikhCore/ModeC.swift`: `ModeCDictionaries.hasTargetFacts` (public, default `false`).
- `Sources/gikh/TranspileCommands.swift` and `BuildCommands.swift`: `hasTargetFacts` is true when the
  facts are computed (`to-hybrid` without an option, `compile`) or read (`--target-facts`). It is false
  under `--no-target-facts` and for `transpile-for-build` without `--target-facts`.
- `docs/b-to-c.md`:
  - §4.9a: the new list and how known modules are decided.
  - The facts file format.
  - §4.18: a new paragraph "Where the rule does not apply at all" (items 1 and 2); the variadic
    wording (item 3); the dictionary-2 condition said to have no effect today (F4); limit 4
    rewritten (another module and the opt-out removed from it, with F1 named; the extra loud
    cases of F3 added; `callAsFunction` said to be refused with or without the rule); the heading.
  - §8.5: under `--no-target-facts`, §4.18 does not apply at all.
- Tests: the three files of `Tests/Fixtures/T0211/held/` were copied to `Tests/GikhCoreTests/`, and the
  corrected held `T0204_1` was recopied over its active copy. All four are byte-identical to the held
  files (`cmp`). No test file was edited.

## Choices (for DECISIONS.md)

1. **How the stand-back covers the whole target: a new facts kind `unknown-import`.** It is the last
   kind and is written only when the list is not empty. Facts of a target that imports only known
   modules keep their old bytes, which includes all five apps (shown below). I checked the tests that
   pin the kinds:
   - `T0205` `theFactsFileHasBothKindsInOrderAndSorted`: its program imports only `Foundation`, so the
     new kind does not appear.
   - `T0205` `theTextOfFactsWithBothKinds` / `parseRefuses`, `T0134_5_FactsFormat`,
     `W09_1_TargetFacts`: they build facts without the new list, or refuse texts that are still
     refused.

   None of them refuses the new kind, and all pass.
2. **"A module the library knows"** is decided from dictionary 2 (the compiled manifest), which every
   command already has. A module is known if its name (backticks apart), or the compiled form of that
   name (`ModuleName.compiled`), matches one of:
   - the Yiddish name of a `WrapperModule` (one per group of `bibliotek/config.yaml`), its compiled
     name, or its English name;
   - the umbrella module.

   Everything else counts as unknown. That includes Apple modules that are no group of their own
   (`Darwin`, `Combine`, `XCTest`), and also `CoreFoundation` imported on its own even though the
   Foundation group reads it. This is the safe side: those targets lose the repair and are loud, as
   before the rule. Not chosen: a fixed list of names, or deriving modules from the manifest's
   `inputs` paths.
3. **`@testable import M`, `import struct M.X`, `import M.Sub`** all count as an import of `M` (the
   first path component). **An `import` behind `#if`** counts in every clause, because B→C does not
   evaluate conditions; the rule stands back (safe side, unpinned). `#if canImport(M)` without an
   `import` is not an import.
4. **Facts scanned without dictionary 2** have an empty `unknownImports`. The rule needs the compiled
   data anyway (0204 choice 8). In the rule's own check of the converted file, any import counts as
   unknown when there is no manifest.
5. **The rule also checks the converted file's own imports**, besides the facts. This covers a facts
   file built otherwise, and the Mode A inputs of `to-hybrid`, which give no facts (§8.5,
   pre-existing).
6. **How "no target facts" is represented: `ModeCDictionaries.hasTargetFacts`, default `false`.**
   Empty facts cannot tell the opt-out apart from a target that declares nothing. A default of `false`
   means a caller that forgets to set it loses the rule: loud, never silent. `transpile-for-build`
   without `--target-facts` sees one file, so it is treated like the opt-out. The build plugin always
   passes `--target-facts` (§9.1a).
7. **`canCall` (F2).** After any argument that is not a trailing closure, further unlabelled arguments
   belong to the same parameter. This widens the stand-back only, so the change can only go in the
   loud direction: a library call that now also matches an own declaration keeps its Yiddish label
   (limit 1).

## Runs (all in the foreground, one at a time)

- `swift build`: `Build complete!`.
- `swift build -Xswiftc -warnings-as-errors`: `Build complete!`. It was run a second time after
  touching the five changed source files, and the flag reached 6 compile jobs (`-v`).
- Filtered `swift test --filter 'T0211|T0204|T0205'`:
  `✔ Test run with 44 tests in 5 suites passed after 157.155 seconds.`
- Whole `swift test` (exit 1, as designed), last line `✘ Test run with 1198 tests in 171 suites failed
  after 308.116 seconds with 76 issues.`
  - 21 distinct failing tests, all in the seven suites `T0157_1`, `T0157_2`, `T0157_3`, `T0157_4`,
    `T0158_1`, `T0158_2`, `T0158_3` (red by design).
  - Every `T0211_*`, `T0204_*` and `T0205_*` test passed. The 17 tests of T0211 include the 6 that
    were red before this change.
- `gikh verify Examples`: `verified 47 files: no problems`.
- **Apps.** The base tool was built from `git archive fa32d2d1` (`owyztwkn`) in a scratch directory.
  For each of `charts`, `cli`, `swiftdata`, `swiftui`, `viewer`, both tools ran `to-hybrid
  Examples/<app>/Sources -o … --fallback-report …`, `target-facts Examples/<app>/Sources -o …` and
  `to-english Examples/<app>/Sources -o …`.
  - `diff -r` of the two output trees shows **no difference**: Mode C, source maps, reports, facts
    and stderr are all the same.
  - No app has an `unknown-import` line or an `untranslated` row.
- **B→A of each app** (`to-english` output) equals `.mode-a/<app>/Sources` of the main checkout
  (`diff -r`, no output) for all five apps.
- `python3 -I scripts/testlock.py verify`, after the tests commit: 16 "file is not locked" lines and
  the summary line `lock: 16 problem(s)`. The 16 files are the held and active files of tasks
  0204/0205/0211 plus the two fixture READMEs. Nothing else is listed.

## Hand probes

These cover the items of `0211-tests-report.md`, "what a wrong implementation could still pass". Each
probe is an English program: A→B (`to-yiddish`), then B→C (`to-hybrid … --fallback-report`), then
`gikh target-facts`. Every program has the same `main` call:

    let xs = [3, 1, 2]
    print(Array(xs.drop(while: { $0 > 2 })), 3.advanced(by: 2))

| Probe (files besides `main`) | Mode C of the call, new tool | `untranslated` rows | facts | base tool |
|---|---|---|---|---|
| p1: `main` imports `Foundation` **and** `ZzLib` | `xs.drop(בשעת: …)`, `3.advanced(דורך: 2)` | 0 | `unknown-import ZzLib` | `while`, `by`, 2 rows |
| p2: `Other`: `#if canImport(ZzLib)` / `import ZzLib` / `#endif` / `import Foundation` (the only unknown import is behind `#if`) | Yiddish labels | 0 | `unknown-import ZzLib` | |
| p3: `Other`: `@testable import ZzLib` | Yiddish labels | 0 | `unknown-import ZzLib` | |
| p4: `Other`: `import struct ZzLib.Bag` | Yiddish labels | 0 | `unknown-import ZzLib` | |
| p5: three files, `A` imports `QqKit`, `B` imports nothing | Yiddish labels | 0 | `unknown-import Qq־כּלים` (A→B translated `Kit`) | 2 rows |
| p6: `main` imports `Darwin` (an Apple module the library does not wrap) | Yiddish labels | 0 | `unknown-import Darwin` | 2 rows |
| p7: `main` imports Foundation, SwiftUI, Charts, SwiftData, AppKit, Observation, UniformTypeIdentifiers | `xs.drop(while: …)`, `3.advanced(by: 2)` | 2 | none | same |
| p8: no import | English labels | 2 | none | same |
| p9: `import Foundation.NSString` | English labels | 2 | none | |

Apart from the `untranslated` rows, the base tool's report rows are the same as the new tool's (p1,
p5, p6, p7). Its facts differ only by the `unknown-import` line.

The opt-out and the facts option (program p8):

| Command | Mode C | rows |
|---|---|---|
| `to-hybrid b --no-target-facts` | `xs.drop(בשעת: …)`, `advanced(דורך: 2)` | 0 |
| `to-hybrid b --target-facts facts.txt` | `while`, `by` | 2 |
| `transpile-for-build b/main.gikh …` (no facts) | Yiddish labels | |
| `transpile-for-build … --target-facts facts.txt` | `while`, `by` | |
| p5: `transpile-for-build b/main.gikh … --target-facts` (facts with `unknown-import`, call in another file) | Yiddish labels | |
| a hand-written facts file with `unknown-import` before `extension-property` | refused: `bad.txt:3: error: not a line of a 'gikh-target-facts 1' file`, exit 1 | |
| a facts file of `unknown-import⟶ZzLib` only | read; Yiddish labels | |

Labelled variadics (F2):

- `struct Bag { func zzq(items: Int...) … }` / `print(Bag().zzq(items: 1, 2, 3))` gives
  `print(Bag().zzq(זאַכן: 1, 2, 3))`, with no row and B→A exact. The standard-output form
  `gikh to-hybrid main.gikh` gives the same.
- Two files: `Bag.swift` declares `zzr(from:items:by:)` with `items: Int...` and a default `by`; `main`
  holds `bag.zzr(from: 1, items: 2, 3, 4, by: 2)` and `[3, 1].drop(while: …)`. The result is
  `bag.zzr(פֿון: 1, זאַכן: 2, 3, 4, דורך: 2)` (kept) beside `.drop(while: …)` (restored), with exactly
  one row, `untranslated while בשעת`, and B→A exact.
- That these compile and print the same is shown by `T0211_1.anOwnLabelledVariadicKeepsItsLabel`
  (passes).

Covered by the suites, which compile and run the programs:
- the review's two-module program, its compound-name form, and the import placed in another file of
  the target (`anOwnMemberOfAnotherModuleIsNeverReplacedByTheLibrarys`,
  `whereAnUnknownModuleIsImportedTheRuleDoesNotApply`);
- the opt-out with two files (`underTheOptOut…`);
- the controls showing that the tool does not just refuse everything (`control_knownModulesStillGetTheirLabels`,
  `control_withTheFactsTheOwnMemberOfAnotherFileIsMeant`, `T0211_2`).

Not probed: R18, a label with two dictionary readings. As the tests lane measured, today's
dictionaries have no such label.

## Seen, not mine

In a file that itself imports an unknown module (p1, p6), `print` stays `דרוקן` in Mode C. The base
tool does the same, so this is pre-existing and comes from another rule. I did not look into it.

## Not verified / limits

- p1 to p9 were checked as text only: no compiler was run on them. The two-module programs of
  `T0211_1` were compiled and run by the suite.
- Mode A `.swift` inputs of `to-hybrid` still give no facts (pre-existing, §8.5). If one of them
  imports an unknown module, only that file itself stands back (choice 5), not the target's other
  files. The apps and the build go through `.gikh` files only.
- F5 (the empty task field of the rows) was not touched; it was not part of this job.
- No GUI check, no app build.

Nothing failed unexplained; nothing went to `evidence/spurious/`. No command was refused.
