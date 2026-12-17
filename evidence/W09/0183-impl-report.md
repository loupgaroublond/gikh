# Task 0183: the English-labelled twin (D-0139), implementation report

Implementation lane, workspace `t0183b`. Base: `attempt-003` at `knmklkmt` (D-0187; the chain was first made
on `utowqouu` and rebased onto the tip after the force-push of D-0186 rewrote it). Locked files: none touched.
Decision: **D-0188** (the implementation's choices). No `Examples/*/Sources/*.gikh`, `bibliotek/` or
`lexicon/` file was changed.

## 1. What changed

| file | change |
|---|---|
| `Sources/GikhCore/ModeCFallbackContexts.swift` | the prototype's rule: the own-initializer label rewriting (`ownVariadicInitializers`), the implicit `.init` refusal and the label `gikh_writeTheTypeNameBeforeInit_task0163` removed; the twin planned for every initializer with a body directly in an extension any of whose first names is a Yiddish label of any variadic initializer entry; the `#error` for an own variadic parameter; rule B also recognises `T.self.init(…)` and `(T)(…)`, recursively |
| `Sources/GikhCore/ModeCWriter.swift` | `ModeCPlan.twins`; the twin's text written after the declaration's `}` as one inserted `fallback` entry with leading `; `, one fallback-report row (class `variadic`, task 0095) |
| `Sources/GikhCore/CToB.swift` | the twin removed with its `; ` in the branch task 0214 added for inserted texts of several tokens (the prototype's own C→B hunk no longer applied: 0214 had rewritten that code) |
| `Sources/GikhCore/ModeCModels.swift` | task 0214's model rule writes no alias, rename or forwarder for a model or stored property whose name is already its ASCII name (D-0188 point 3) |
| `docs/b-to-c.md` §4.7 | the twin, the two call forms, the `#error`, the implicit `.init`, D-0139's two limits; task 0167's limits restated |
| `DECISIONS.md` | D-0188 |
| `Tests/GikhCoreTests/T0183_6_ImplementationChoices.swift`, `scripts/test-counts/T0183-impl` | 2 new tests of D-0188 point 3 (unlocked; red without the fix, green with it) |

The prototype diff (`evidence/W08/0183-prototype.diff`) applied to `ModeCFallbackContexts.swift` and `docs/b-to-c.md`
whole, to `ModeCWriter.swift` in 2 of 3 hunks (the third, the `ModeCPlan` fields, was placed by hand beside 0214's
new fields and `keyPathWrappers`), and not to `CToB.swift` (rewritten, see the table).

### Why the model rule changed

With only the twin in, 20 of the 73 T0183 tests were red, all at `swiftc` with `invalid redeclaration of 'n'`
or `circular reference`: the fixture programs declare `@Model final class Item { var n: Int = 0; init() {} }`
(Latin names), and the forwarder rule that landed today (task 0214, D-0183) wrote
`; typealias Item = Item` and `; var n: Int { get { n } set { n = newValue } }` for them. A name that is its own
ASCII name needs neither. Mode B written by A→B is all Yiddish, so this changes no app (section 3).

## 2. Tests

- `swift build`: complete, no `warning:` line (also after touching every `Sources/GikhCore` file to force a
  recompile; and the whole run's log, which builds the test target, has none).
- `swift test --filter T0183`: **73 tests in 6 suites passed** (before the model-rule fix: 53 green, 20 red, all
  refused at `swiftc` for the redeclarations of section 1).
- `swift test --filter T0183_6`: 2 passed; with `ModeCModels.swift` restored to the base, both red (the alias and
  the forwarder are written), as they should be.
- Neighbours, one filter `'T0214|T0227|W07_6|W09_6|T0163|T0164|T0165|T0104'` (the brief's four plus the locked
  own-initializer suites and T0104's round trip): **162 tests in 15 suites passed**.
- The whole `swift test`, once, on the rebased tree: `Test run with 1507 tests in 203 suites passed after 826.019
  seconds with 5 known issues.` Zero failures; the 5 known issues are the five `limit_` tests of `T0183_4`
  (`withKnownIssue`, as designed). XCTest: 0 tests. The tests lane ran 1411 (T0183 included); the 96 more are
  T0183_6's 2 and the suites merged since.
- `T0163_1`/`T0163_2`: green, as the tests lane predicted (section 4 of its report).

## 3. The five apps

Mode C regenerated with the base tool (built from `utowqouu`) and with the new one, `gikh to-hybrid
Examples/<app>/Sources -o … --fallback-report … --key-path-report …`, then `diff -r`: **identical for all five**
(Mode C, `.gikhmap` files, fallback report, key-path report). No app has an extension initializer with a label of
a variadic entry, and none has a Latin model name. So `.10`, `.11`, `.12` were not run (the brief asks them only
for an app whose Mode C changes).

Checks, one at a time, `NO_COLOR=1 GIKH_MODE_A_DIR=…/.mode-a scripts/check.sh --only W09x.7`, each its own line:

- `PASS W09a.7 xcodebuild with warnings as errors builds the Yiddish texttool executable from Examples/cli's .gikh files, and the generated Mode C is gikh to-hybrid's`
- `PASS W09b.7 xcodebuild with warnings as errors builds the Yiddish .app from Examples/swiftui's .gikh files, and the generated Mode C is gikh to-hybrid's`
- `PASS W09c.7 xcodebuild with warnings as errors builds the Yiddish .app from Examples/charts's .gikh files, and the generated Mode C is gikh to-hybrid's`
- `PASS W09d.7 xcodebuild with warnings as errors builds the Yiddish .app from Examples/swiftdata's .gikh files, and the generated Mode C is gikh to-hybrid's`
- `PASS W09e.7 xcodebuild with warnings as errors builds the Yiddish .app from Examples/viewer's .gikh files, and the generated Mode C is gikh to-hybrid's`

The LOCK lines failed with 4 problems: my two new unlocked files (`T0183_6_ImplementationChoices.swift`,
`scripts/test-counts/T0183-impl`) and two history problems (`79c82660a`, `6f9969fb6`: test files committed with
`evidence/W09/0214-tests-report.md`), which the force-push of D-0186 has since repaired on the branch; these runs
were on the pre-rebase base. W09c.7 ran partly in parallel with W09d.7 (the user moved W09c.7's command to the
background while it ran); both passed.

## 4. Choices (D-0188)

1. The twin's text is the prototype's, as `T0183_1` pins it; the own variadic parameter gives the `#error`.
2. C→B removes the twin in task 0214's inserted-text branch: a multi-token inserted `fallback` entry after `; `
   goes with the `; ` and nothing after it.
3. The model rule writes nothing for a name that is already its ASCII name.
4. `docs/b-to-c.md` §4.7 as written.

No proposed lock change: nothing under `evidence/W09/0183-proposed-lock-change/`.

## 5. Tasks 0137, 0163, 0166

- **0163** (the variadic fallback ignores the program's own initializers): **covered.** Every T0183_3 program
  (own initializers in extensions of the library type, of a protocol, through aliases, in other files, with and
  without facts) prints what the English prints; the rest is D-0139's two documented limits, pinned by
  `T0183_4_Limits`. The locked `T0163_1`/`T0163_2` stay green.
- **0166** (call shapes under rule B): **covered.** `T.init(…)`, `M.T(…)`, `M.T.init(…)` and the reference are
  pinned green by `T0183_2.theFormsRuleBHadAreKept`; `T.self.init` and `(T)(…)` are new; an implicit `.init` is
  left alone (documented); an own alias is twinned (`alias-*` programs right). The label that "came out as the
  keyword `for`": probed with the real lexicon, `״מאָדעל־באַהעלטער.שאַפֿן(פֿאַר:)` gives
  `״מאָדעל־באַהעלטער.init(for:)` and `…init(for:configurations:)`, valid Swift.
- **0137** (`self.init(…)` in an extension initializer not recognised as a MEMBERWISE call): **not covered.**
  It is about the memberwise rule (`ModeCRequirements.swift`, `MemberwiseCalls.typePath`) for the program's own
  types, which the twin does not touch; nothing in T0183 tests it. It should stay open (a compile error, loud).

## 6. Count files

See `evidence/W09/0183-count-gap.md`.

## 7. Commits

In order, on `attempt-003` (`knmklkmt`), each with explicit paths; the `Tests/` commit touches nothing else:

1. `pslsztnl` the twin (Sources: `CToB`, `ModeCFallbackContexts`, `ModeCWriter`, `ModeCModels`; `docs/b-to-c.md`)
2. `vnwznpxv` `docs/b-to-c.md` §4.7 and two source comments
3. `kxxrvupl` `Tests/GikhCoreTests/T0183_6_ImplementationChoices.swift` (unlocked)
4. `qvunvzws` `scripts/test-counts/T0183-impl` (unlocked)
5. `ovxxkurx` `DECISIONS.md` D-0188
6. `onnzxtyq` this report and `evidence/W09/0183-count-gap.md`
7. this report's commit list

## 8. What remains

- Locking `T0183_6_ImplementationChoices.swift` and `scripts/test-counts/T0183-impl` (orchestrator), and an
  independent review of the twin (task 0183's note asks for one).
- The eight count files of `0183-count-gap.md` (a reviewed lock change).
- Task 0137 stays open (not covered, section 5); tasks 0163 and 0166 can close with this one.
- Not done: `.10`/`.11`/`.12` of the apps (no Mode C changed); the mutation run of the prototype was not repeated
  on the implementation.
