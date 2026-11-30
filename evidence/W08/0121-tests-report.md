# Task 0121: tests author's report (tests-0121)

I am tests-0121 (claude-opus-5-5). I wrote tests only. Workspace `.worktrees/t0121-tests` (jj
workspace `t0121-tests`, created at 10af05bd as the brief asked; no other jj command that writes).
Scratch: `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/tests-0121/`.

## 1. Files added (nothing existing was changed)

| File | What |
|---|---|
| `Tests/GikhCoreTests/T0121Support.swift` | helpers: fixture path, Mode C header, UTF-8 column, the case type and the one-file check |
| `Tests/GikhCoreTests/T0121_1_AuditNextLineClosure.swift` | R1, unit (3 tests, 14 cases) |
| `Tests/GikhCoreTests/T0121_2_AuditTypeSugar.swift` | R2, unit (2 tests, 15 cases) |
| `Tests/GikhCoreTests/T0121_3_AuditEndToEnd.swift` | R1 + R2 through `swiftc -index-file` and the `gikh audit` executable (1 test) |
| `Tests/GikhCoreTests/T0121_4_ScanTypeSugar.swift` | R3, syntactic scan (10 tests) |
| `Tests/GikhCoreTests/T0121_5_AddKeywordException.swift` | R4, and N2's half that compiles today (3 tests, 9 cases each for two of them) |
| `Tests/Fixtures/T0121/add/lexicon/{canonical,candidates,suggested}.yaml` | lexicon with קריגן, פֿאַראַן (U+05E4 U+05BF), צאל, רייזע as plain suggested words |
| `Tests/Fixtures/T0121/add/project/לעקסיקאן.yaml` | project dictionary (as W08R's, header changed) |
| `Tests/Fixtures/T0121/held/T0121_6_AddPoundKeyword.swift.txt` | N2, held: needs a new parameter (API in its header and §3) |
| `scripts/test-counts/T0121-review-follow-ups` | `19` (the active `@Test` functions; `swift test` reports "19 tests in 5 suites") |
| `evidence/W08/0121-tests-before-lock.sha256` | shasum -a 256 of the 12 files above |
| `evidence/W08/0121-tests-report.md` | this report |

The suites reuse the locked `W08RSupport.swift` helpers (`W08R.gikh`, `xcrun`, `snapshot`,
`expectSameFiles`, `temporaryDirectory`) and `W08R_3_AddKeywordWords.asciiTokens`; they do not
change them.

## 2. Measurements (Swift 6.4.2, `xcrun swiftc -index-file`, dumped with `gikh scan --dump-index`)

Probe `probe/src/v.swift` and `probe2/src/v.swift` in scratch (sources and `dump.tsv` kept, stores
deleted):

- `Button` / `{ … }` / `label: { … }`: kind 22, roles 73764, `init(action:label:)`, at the
  callee's column on the callee's line. Same for `Menu("t")` / `{ }` / `primaryAction:`
  (`init(_:content:primaryAction:)`), Allman `Menu` (`init(content:label:primaryAction:)`), and a
  blank line before `{` (Swift warns "separated from its callee by multiple newlines", still a call).
- `[Int](repeating:count:)`, `[String: Int](uniqueKeysWithValues:)`, `[[Int]](…)`,
  `[String: [Int]](minimumCapacity:)`, `[Int](\n repeating:…)`: kind 22, **roles 65540** (reference,
  no `call` bit), **at the `[`**. `[Int].init(…)` records two: 65540 at `[` and 73764 at `init`.
- `Int?(nilLiteral: ())` and `[Int]?(nilLiteral: ())`: **no constructor occurrence at all**, only
  the type `Int`. `Int?(exactly:)`, `URL?(fileURLWithPath:)`, `[Int]?(repeating:count:)` do not
  compile (a `T?(…)` call only takes `Optional`'s own inits). So `T?(…)` cannot drop a real row in
  the audit today; the two `?` audit cases are made-up occurrences (said so in the file).

## 3. What each test pins, and what a wrong implementation could still pass

### R1, `T0121_1_AuditNextLineClosure` (API `AuditReport.droppingUnspelledInitializers`)

Kept: next-line first closure with `label:` on its own later line; after the `}` on the same line;
a line comment, a block comment spanning the line end, or a blank line before the `{`; after an
argument list (`Menu("t")`); Allman throughout including `label:` / newline / `{`; after generic
arguments (`Button<Text>`). Dropped (the locked W08R_1 drop cases in Allman style, and traps): a
next-line unlabelled closure; the same then `.padding()`; the init's label in the next statement's
argument (`f(spacing:)`); in the next statement's labelled trailing closure (`f { } content: { }`);
inside the closure by another call; a labelled statement `spacing: while …` after the closure. All
cases again in one file, and a dropped next-line `HStack` directly before a kept next-line `Button`
whose occurrence is given a made-up name containing `label`, so reaching the next call's
`label: {` would keep it.

Could still pass: an implementation that allows line ends only when the next line starts with
`{` (fine, that is Swift); one that does not handle `#if` between the callee and the closure (not
Swift either). The 20 000-scalar limit is unchanged and untested here.

### R2, `T0121_2_AuditTypeSugar`

Kept (roles 65540 at `[`): `[Int]`, `[String: Int]`, `[[Int]]`, `[String: [Int]]`,
`[String: Int?]`, `[(Int, Int)]`, label on the next line, a block comment holding `)` between `]`
and `(`, inside `(try …)`; made-up `Int?(nilLiteral:)` and `[Int]?(nilLiteral:)`; control
`[Int].init(…)` at `init` (passes now). Dropped, with made-up initializer names so a wrong reading
keeps them: labels only inside the sugar as tuple element labels (`[(count: Int, repeating: Int)](xs)`);
the label only in a later `.map { g(count:) }`; only in the next statement. All in one file too.

Could still pass: an implementation that skips the bracket with a naive depth count that is fooled
by a string or comment holding `]` inside the type (types cannot hold strings, so harmless); one
that keeps the `[` occurrence of `[Int].init(…)` as well, which makes USES count 2 for one call (not
pinned, choice C4).

### R1 + R2 end to end, `T0121_3_AuditEndToEnd`

One Mode C file, indexed by `xcrun swiftc -index-file`, audited by the built `gikh`. Pins rows
`init(action:label:)` (FIRST `src/v.gikh:3`), `init(repeating:count:)` (`:10`),
`init(uniqueKeysWithValues:)` (`:11`), and no `init(alignment:spacing:content:)` row (next-line
`HStack`). Guards against a fix that works on made-up occurrences but not on the compiler's
(65540 roles, `[` columns). Takes ~9–17 s (one `swiftc` run).

### R3, `T0121_4_ScanTypeSugar` (API `SyntacticResolution`)

Pins `?.Array init(repeating:count:) init` for `[UInt](…)`, `[[Float]](…)`, `(try [Int16](…))`,
`[Int32].init(…)`; `?.Dictionary init(uniqueKeysWithValues:) init` / `init(minimumCapacity:)` for
`[String: Double](…)`, `[Character: [UInt8]](…)`; `?.Optional init(nilLiteral:) init` for
`Int64?(…)`; each element type `? T type` (element types chosen so no other part of the text gives
the same row); the sugared and the spelled-out `Array<Int>(…)` give the same initializer rows.
Controls (pass now): `[one].count` and `[one, two].count` give no `?.Array` row and no `? one type`;
`let h: [Character]` gives `? Character type`.

Could still pass: an implementation that also emits `? Array type` for sugar (not pinned, C2); one
that treats `[SomeCapitalizedValue](…)` (an array of an enum case or static value) as a type: that
cannot be called in Swift, so harmless.

### R4, `T0121_5_AddKeywordException` (API `ProjectDictionaryEditor.refuseKeywordWord`, and the CLI)

Accepted, library and command (exit 0, `added <english> = <yiddish> to …`, the entry in
`לעקסיקאן.yaml`, no other file touched): `App.Store.get()` = `קריגן()`, `get(count:)` =
`קריגן(צאל:)`, the property `get` = `קריגן`. Still refused, naming `get`, nothing written:
`Get()` (case differs: A→B compares exactly), `set()` (another contextual keyword: an
"English is any keyword" shortcut fails), `getter()` (a prefix/contains comparison fails). Control
(passes now): `ProjectDictionaryEditor.add` with dictionary 1 accepts `get() = קריגן()`, so check
3a is the only blocker today.

Could still pass: an implementation that applies the exception in `refuseKeywordWord` but the CLI
refuses for another reason in a project where dictionary 2 or 5 maps `get` (not the fixture's
case). The locked W08R_3 (`fetch()` = `קריגן()` refused) still guards the main rule.

### N2, active half (T0121_5) and held half (T0121_6)

Active, passing now (controls that a wrong "always check after `#`" implementation would fail):
`App.Store.check()` = `פֿאַראַן()`, `App.check()` = `פֿאַראַן()` (a file-scope function) and the
property `present` = `פֿאַראַן` are accepted by the library and the command.

Held (`Tests/Fixtures/T0121/held/T0121_6_AddPoundKeyword.swift.txt`), assumed API:

```swift
extension ProjectDictionaryEditor {
    public static func refuseKeywordWord(
        _ addition: ProjectNameAddition, spellings: SpellingTable, keywords: KeywordTable,
        canFollowPound: Bool = false
    ) throws(LexiconAddRejection)
}
```

Pins, with `canFollowPound: true`: `App.check()` and `App.check` = `פֿאַראַן` refused naming
`#available` and showing the name; `App.available()` accepted (A→B's `#` exception);
`App.fetch()` = `קריגן()` still refused naming `get`; `App.get()` = `קריגן()` accepted;
`פֿאַראַן־צאל()` accepted (whole names). With `false`: `App.check()` accepted.

### R5, R6, N1: no unit tests; what a reviewer should check

- R5: `Sources/gikh/main.swift` usage line, the missing-`--compiled` error in
  `Sources/gikh/ToolingCommands.swift` and docs/tooling.md §4.5 no longer say `<build dir>`; they
  say the directory holding the Mode C sources and their index store, in words that agree with the
  exit-2 message of §4.2. `grep -rn "build dir" Sources docs/tooling.md` should find nothing for
  `--compiled`.
- R6: §4.2's "a call keeps its row when it spells one anywhere" now includes a first trailing
  closure on a later line and type-sugar callees; §9 item 7 "Not handled" lists regex literals in
  an argument list (N1) and still the 20 000-scalar limit; §5.2.2 check 3a states the exception
  (a name whose English is the keyword itself is accepted) and the `#` rule's scope as decided;
  §3.4's table lists sugar callees with their `?.Array` / `?.Dictionary` / `?.Optional` rows, and
  D-0081 item 6's known gap keeps only the module-qualified specialization.
- N1: no test, by design (D-0083 does not ask for a fix). A reviewer can confirm the docs line.

## 4. Runs

At the head (10af05bd sources, my tests added), `NO_COLOR=1 swift build --build-tests -Xswiftc
-warnings-as-errors` exit 0 (`build3.log`), then:

```
$ NO_COLOR=1 swift test --skip-build --filter '\.T0121_'         (scratch test2.log)
✔ anArrayLiteralOfValuesGivesNoSugarRows, sugarInATypePositionGivesTheElementType,
  theEditorItselfAcceptsTheKeywordsOwnName                       (controls)
✘ the other 16, e.g.
  ↳ dropped: ["init(action:label:)@2", … "init(action:label:)@34"]; kept: []
  ↳ dropped: ["init(repeating:count:)@2", "init(uniqueKeysWithValues:)@3", …]; kept: []
  ↳ missing «?.Array init(repeating:count:) init»; the scan gave: ["? Int type", "? count var"]
  ↳ App.Store.get() = קריגן(): refused, but A→B writes it: … reads קריגן as the keyword `get` …
  ↳ no init(action:label:) row … (audit rows: HStack, Int, String, Text, print, Button types only)
✘ Test run with 19 tests in 5 suites failed after 16.737 seconds with 60 issues.
```

Every failure is the finding's own (row dropped, no sugar row, keyword-own-name refused); the
parametrized drop cases and N2 accept cases pass.

**Prototype.** A scratch copy of `Sources/` + `Tests/` (deleted; its diff kept as scratch
`proto.diff`, 124 lines) with: `callLabels` skipping a leading `[…]` and `?`/`!`, and skipping line
ends before the first `{`; the R4 exception and the `canFollowPound` parameter; sugar callees in
`SyntacticScanner`. Built with the workspace's `.build` as `--scratch-path`, the held file moved
in:

```
$ swift test --skip-build --filter '\.(T0121_|W08R_)'     → ✔ 52 tests in 13 suites passed
$ swift test --skip-build                                  → 817 tests, failures only in
  W07_10_{Autoclosure,ConstantRange,FormArguments} (expected, D-0063) and W09_1…W09_5 (B→C tests
  written before their implementation, D-0082)
```

So the tests are satisfiable together, with the locked W08_ and W08R_ suites still passing. The
workspace was then rebuilt from its own sources before the head run above.

`python3 -I scripts/testlock.py verify`: 24 problems, all of them my new, not yet locked T0121
files ("file is not locked" / "uncommitted new file"); no locked file differs.

## 5. Open choices for DECISIONS.md (none settled by D-0081/D-0083)

- **C1 (R3 namespace).** The sugar's initializer row is `?.Array` / `?.Dictionary` / `?.Optional
  init(<labels>) init`, as for the spelled-out specialization, so the manifest status lookup
  matches. Pinned.
- **C2 (R3).** Whether `? Array type` (etc.) is reported for sugar. Not pinned. I recommend not:
  Mode B never spells those names.
- **C3 (N2, how `--add` knows a name can follow `#`).** Not pinned. The library half is held with
  `canFollowPound:`. The command must tell a project macro from a function: Swift declares macros
  at file scope only, but a file-scope *function* `App.check()` = `פֿאַראַן()` is written by A→B and
  T0121_5 pins it as accepted (the criterion's "only where A→B would"). Options: read the project's
  `.gikh`/Mode A sources for `macro <name>`; or a flag `--macro`; or, rejected by the pinned test,
  refusing every file-scope name. If the orchestrator wants the third, the `App.check()` cases in
  T0121_5 must be removed before locking.
- **C4 (R2).** `[T].init(…)` records an occurrence at `[` too; keeping it (as the prototype does)
  counts two USES for one call. Not pinned either way.
- **C5.** `T?(…)` has no constructor occurrence on Swift 6.4.2; the audit's `?` handling is pinned
  only on made-up occurrences.

## 6. Cleanup

Deleted: the workspace `.build` (and no `.swiftpm` existed), the prototype copy, the probe index
stores, the `probe3` scratch. Kept in scratch: probe sources and dumps, build/test logs,
`proto.diff`. `du -sh` afterwards: workspace 13M, scratch 632K. `df`: 20 GiB free. No spurious
failure recorded. One command (`testlock verify; jj diff --name-only …`) was stopped before its
`jj diff` ran, to avoid a working-copy snapshot; the lock check was rerun alone.

VERDICT: DONE
