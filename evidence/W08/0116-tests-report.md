# Task 0116: tests before the implementation (tests-0116)

Author: tests-0116 (claude-opus-5-5). Workspace `.worktrees/t0116`, at 16fb0a7 (W08 merged).
Task: `tasks/0116-w08-review-follow-ups.md`; review `evidence/W08/review.md`; D-0072 (tentative).
I wrote only new files (list in §9). No jj/git write. No locked file touched; no `lexicon/` file
touched. Nothing was implemented in the workspace's `Sources/`.

## 0. Summary

- 32 new active tests in 7 suites, all named `W08R_…`
  (`swift test --filter '\.W08R_'`). None needs a new declaration, so nothing is held.
- **At head: 18 of the 32 fail**, each for the stated reason (§2). The 14 that pass are controls,
  plus the F10 pins of behaviour the head already has.
- **Against a throwaway prototype in scratch, all 32 pass** (§3). The full suite also runs there:
  722 tests. The only failures are the ones expected at head, from W06_11 and T0104 (they wait
  for other agents' fixes). All 95 locked `W08_` tests pass with the prototype.
- F9: neither path is reachable with a consistent lexicon. I recommend removing both, and give
  the proof in §4. Neither is pinned.
- F11 and F12: answered in writing (§5). There is a list of changes for checks-w08b's W08.x
  scripts.
- Test count: `scripts/test-counts/W08-0116-review-follow-ups` = 32.
- Hashes: `evidence/W08/0116-tests-before-lock.sha256`, 23 files.

## 1. The files and what each pins

| File | Finding | Tests | API used |
|---|---|---|---|
| `W08R_1_AuditInitializers.swift` | F1, F10 item 3 | 3 (one has 23 cases) | `AuditReport.droppingUnspelledInitializers(_:modeCTexts:)` |
| `W08R_2_AuditNoModeC.swift` | F2 | 4 | the `gikh` executable, plus `xcrun swiftc -index-file` |
| `W08R_3_AddKeywordWords.swift` | F3 | 3 (one has 7 cases) | the `gikh` executable |
| `W08R_4_GenericSpecialization.swift` | F4 | 7 | `SyntacticResolution` |
| `W08R_5_ArgumentLabels.swift` | F5, F10 item 7 (`s:So`) | 4 (two parameterized) | `IndexResolution.resolve` |
| `W08R_6_Resolution.swift` | F10 items 1, 2, 4, 5, 6, 7 | 10 | `IndexResolution.resolve`, `modulesToExtract`, `ScanReport.build` |
| `W08R_7_ScanInterpolation.swift` | F10 item 9 | 1 | `UntranslatedNameScanner.scan` |
| `W08RSupport.swift` | helpers | – | – |

### Fixtures (`Tests/Fixtures/W08R/`)

- **`add/`**
  - `lexicon/`:
    - The keyword words of `func`, `let`, `if`, `init` and `get`, as plain words.
    - `שאפן`, the compiled spelling table's variant of init's word, as a word of its own.
    - Three ordinary words.
    - All of these are in `suggested.yaml`; `canonical.yaml` is empty.
  - `project/לעקסיקאן.yaml`: one name.
- **`labels/`**
  - `project/Labels.swift`.
  - `index-dump.tsv`, made from it. This is **measured**: I ran
    `xcrun swiftc -index-file … -index-store-path …`, then
    `gikh scan project --dump-index --built store`.
  - A config, and small CoreGraphics and Foundation graphs listing CGPoint, CGSize, CGRect and
    `_NSRange` with their fields.
- **`resolve/`**: a hand-made dump of 13 lines (every line is described in the test file's
  header), and graphs for Swift, Foundation and Darwin.
  - Darwin is in no group.
  - `Encoding` is declared in Foundation with `swiftExtension` Swift.
  - The `description` requirement carries a `requirementOf` relationship.

### F1: what the 23 cases cover

They feed the public filter one constructor occurrence each, at the type name's UTF-8 column (as
the index records it; measured on my probe `calls.swift`).

**Kept: an English label is spelled** (13 cases, all failing at head):

- trailing-closure labels:
  - on the same line;
  - on a later line;
  - two after an unlabelled closure;
  - one after `Menu()`;
- generic argument lists:
  - with a comma (`Dictionary<String, Int>(uniqueKeysWithValues:)`);
  - with a comma, and the label on the next line;
  - nested and wrapped in parentheses;
  - holding a tuple type;
  - holding a comma, then a trailing closure after `await` (`Task<Int, Never>(priority:) { }`);
- something before the label that holds a `)` or a quote:
  - a block comment holding `)`;
  - a line comment holding `)`;
  - a raw string `#"\"#`;
  - an interpolation whose nested string holds `)`.

**Kept already at head** (3 controls): the label inside the parentheses; `Set<Int>(…)`;
`Dictionary<String, Int>.init(…)`.

**Dropped** (7 cases):

- `Capsule()`;
- `HStack { }`;
- a multi-line `VStack { }` followed by `.padding()`;
- `VStack { Text("a").frame(alignment:) }`: the init's label is spelled only by an inner call;
- `HStack { }` followed by a next statement `f(spacing:)`;
- `Pair<Int, Int>(1)`;
- `Text("a")`.

A further test puts all 23 calls in one file. The function's other occurrences pass through.

### F2: the setup

- A temporary directory holds:
  - `proj/src/v.swift`: Mode C, with first line `#sourceLocation(file: "src/v.gikh", line: 1)`, which calls `print`;
  - its index store, at `proj/build/store`;
  - a config with `groups: []`, so nothing is extracted and each run takes about 1 s.
- The control, `--compiled proj`, gives exit 1 and one `uncovered` row at `src/v.gikh:2`. It
  passes at head.
- Three cases must give exit 2, with nothing on standard output and a standard-error line that
  starts `gikh: ` and contains `Mode C`:
  - `--compiled proj/build` (the reviewer's `.build` case);
  - `--compiled proj/build/store` (the reviewer's store-root case);
  - `--compiled proj` over a build of plain Mode A, where no file has the first line.

### F3: the cases

Seven refusals, each in a fresh copy of the fixture:

- `run()` = `פֿונקציע()` (func);
- the property `value` = `לאָז` (let);
- the type `Store` = `אויב` (if), twice: with the project file present, and with none (the file
  must not be created);
- `make()` = `שאַפֿן()` (init);
- `make()` = `שאפן()`, init's variant;
- `fetch()` = `קריגן()` (the contextual keyword `get`).

Each one requires:

- exit 1, with standard output empty;
- standard error that:
  - starts `gikh: lexicon --add: `;
  - contains the keyword's English as an ASCII token;
  - contains the Yiddish signature (as bytes);
  - does not say "neither canonical nor suggested" (so it was not refused for another reason);
  - has no `note:`;
- a snapshot of every file under the temporary directory identical before and after: no file
  changed, removed or created.

Two controls pass at head:

- `count` = `צאל` is added;
- the compound `פֿונקציע־צאל()` is added. A→B compares whole names, so a compound that only
  contains a keyword's word is not a keyword.

### F4

`SyntacticResolution` must give `? T type` and `?.T <signature>` for each of:

- `Dictionary<String, Int>(uniqueKeysWithValues:)`;
- `Array<Int>(repeating:count:)`;
- `(try Set<String>(minimumCapacity:))`;
- `await Task<Int, Never> { 1 }`, which gives `init(_:)`;
- `Dictionary<String, Int>.init(minimumCapacity:)`;
- `Optional<Int>.some(1)`, which gives `?.Optional some(_:) func`.

It must also keep the generic arguments as types (`String`, `Int`, `Never`). The unspecialized
call is the control.

### F5: the general rule, from measurement

**Probes.** `labels.swift` and the fixture `Labels.swift`, indexed with Swift 6.4.2. The dump
lines are in `Tests/Fixtures/W08R/labels/index-dump.tsv`.

**What the index records for a memberwise initializer.** These initializers are:

- a C struct's: `CGPoint(x:y:)` with CGFloat arguments, `NSRange(location:length:)`,
  `CGSize(width:height:)`;
- equally a Swift struct's own (`Box(w:h:)`; also seen in the locked NoteTool dump, lines 17:25
  and 17:46).

For each call, every argument label is recorded as a reference to the stored property of that
name. The roles are **65540 = reference + containedBy only**. The label is recorded on the line
where it is written: lines 9–10 and 15–16 are labels of calls that begin on lines 8 and 14.

**What a real member use records.** It always has `read` (8) or `write` (16), and an accessor
occurrence at the same position. This holds for every form:

| Use | Roles |
|---|---|
| `p.y` | 65548 |
| `q.y = …` | 65556 |
| `&q.x` | 65564 |
| `\CGPoint.y` and `\.x` (key paths) | 65548 |

**Overlay initializers record no label at all.** These are `CGPoint(x: 1, y: 2)` with `Int`
arguments (CoreGraphics' `init(x: Int, y: Int)`) and `CGSize(width: 1, height: 2)`.

**So the general rule:** an instance-property reference whose roles have neither `read` nor
`write` is an argument label, not a use. No such reference appeared in my probes for a real use.

The tests pin the outcome as use lines, not the mechanism:

| Symbol | Uses (lines) |
|---|---|
| `Foundation.CGPoint x` | 20, 21 |
| `Foundation.CGPoint y` | 11, 11, 12 |
| `Foundation._NSRange location` | 19 |
| `Foundation._NSRange length` | 19 |
| `Foundation.CGSize width` | 19 |
| `Foundation.CGSize height` | no row |

No field of the three structs may have a use on label lines 7, 9, 10, 13, 15, 16 or 17.

The controls pass at head:

- the three initializers resolve through step 3d (`s:So…` → the C type);
- the `CGRect` reads `midX`, `minY` and `height`, which are on label lines, stay.

A rule keyed to "same line as the initializer" (the review's suggestion) fails lines 9–10 and
15–16.

### F10

| Item | Pinned by | What fails a wrong implementation |
|---|---|---|
| 1 | `W08R_6` | A missing host-type fallback. A `receivedBy` member is checked (`Swift.Array filter(_:)`), and so is an init through the type at its position (`Foundation.Data init(fixture:)`). |
| 2 | `W08R_6` | Missing dedupe: two units record the same occurrence, and the expected uses are `[5, 5]`. Over-dedupe: the two columns must still count twice. |
| 3 | `W08R_1` | Both "returns its input" and "drops every init". |
| 4 | `W08R_6` | `homeModule` through the enclosing extension: the expected namespace is `Swift.String.Encoding utf8`, with group Swift. |
| 5 | `W08R_6` | The contexts: `override` for `Operation.main()`, `requirement` for `description`, and `requirement` for an unknown USR. |
| 6 | `W08R_6` | Index mode: `mystery()` is unresolved (namespace `?`, reason `unresolved`); `sin(_:)` is namespaced `Darwin`, reason `no-group`; neither is selectable. |
| 7 | `W08R_6`, `W08R_5` | `modulesToExtract`, in order of first use, including the module of an `overrideOf` USR, gives `Foundation, ArgumentParser, Symbols`. The `s:So` mapping is checked in `W08R_5`. |
| 8 | – | See F9 (§4). |
| 9 | `W08R_7` | Names inside Mode B interpolations (`/(qux)`, `/(foo.bar("y"))`) are reported with their columns; the string's own text is not. |

## 2. Failing at head

Command, in the workspace:

```
NO_COLOR=1 swift build --build-tests -Xswiftc -warnings-as-errors   → Build complete! (60.53 sec)
NO_COLOR=1 swift test --skip-build --filter '\.W08R_'
✘ Test run with 32 tests in 7 suites failed after 4.657 seconds with 91 issues.
```

The full log is `evidence/W08/0116-tests-at-head.log`. The failing tests, and why each fails:

- **W08R_1** fails 13 of its 23 cases, plus the one-file test. The message is
  `result == [occurrence]`, "dropped, but the call spells an English label". All 7 drop cases
  and the 3 kept controls pass.
- **W08R_2** fails all three exit-2 tests. The output shows the vacuous pass:
  `--compiled proj/build: exit 0`, `… a report was printed`, with the stdout
  `gikh audit: proj: 0 symbols … 0 uncovered`. The same holds for `proj/build/store` and for
  the Mode A build. The control passes.
- **W08R_3** fails all 7 cases, each with "exit 0". At head:
  - every keyword word is accepted and written to the file (the snapshot check reports the file
    changed or created);
  - the `שאפן()` case also prints `note: … kept as written; Mode B (gikh fmt) writes it שאַפֿן()`.
    That note is wrong as well, because keyword-aware `fmt` does not respell a keyword's variant
    (D-0045). This is the second point of F9.
  - Both controls pass.
- **W08R_4** fails 6 of 7 tests. For example:
  - `missing «? Dictionary type»; the scan gave: ["? Int type", "? String type", "? count var"]`;
  - `missing «?.Optional some(_:) func»; the scan gave: ["? Int type", "? some(_:) func"]`.

  The control passes.
- **W08R_5** fails 3 of 4 tests:
  - `Foundation.CGPoint y: uses on lines [7, 10, 11, 11, 12]`;
  - `Foundation.CGPoint x: uses on lines [7, 9, 20, 21]`;
  - `Foundation.CGSize height has uses on lines [17]`;
  - `Foundation._NSRange length: uses on lines [13, 16, 19]`, and the like.

  The 6 control cases pass.
- **W08R_6 and W08R_7** pass at head. They pin the behaviour against the wrong implementations
  of F10.

## 3. Validation against a prototype (scratch only)

**Setup.** `…/tmp/tests-0116/proto` is a clone of the workspace's `Package.swift`, `Sources`,
`Tests`, `Plugins`, `bibliotek` and `lexicon`. The prototype diff is
`…/tmp/tests-0116/prototype.diff` (260 lines). It is not offered as the implementation.

**What the prototype changes:**

- **F1:** `AuditSpelling.spelledLabels` is rewritten. It:
  - skips the name, a balanced `<…>` and `.init`;
  - collects labels at depth 1 of `(…)`, skipping comments, strings (raw, multi-line, nested
    interpolations) and nested brackets;
  - then collects `label:` before each further `{` after a first trailing closure.
- **F2:** `auditCommand` throws
  `ToolFailure("no Mode C file (first line #sourceLocation) among the files the index records under <compiled>", 2)`
  when `modeCFiles` is empty.
- **F3:** before `add`, `lexiconAddCommand` checks each name of the Yiddish signature: base name,
  and also its labels. It respells the name whole with `SpellingTable.compiled` and looks it up
  in `KeywordTable.compiled`, giving
  `<yiddish> uses the word <w> of the keyword <english>: Mode B would read it as the keyword`.
- **F4:** `SyntacticScanner` unwraps a `GenericSpecializationExprSyntax` callee or base, and
  walks its generic arguments.
- **F5:** `IndexRoles.read` and `.write` are added. In `IndexResolver.uses`, a kind-19 reference
  with neither role is skipped.

**Results:**

```
cd …/proto && NO_COLOR=1 swift build --build-tests -Xswiftc -warnings-as-errors   → Build complete! (170.31 sec)
NO_COLOR=1 swift test --skip-build --filter '\.W08R_'
✔ Test run with 32 tests in 7 suites passed after 5.450 seconds.
NO_COLOR=1 swift test --skip-build
✘ Test run with 722 tests in 97 suites failed after 17.867 seconds with 65 issues.
```

- **The 32 W08R tests** pass. The log is `evidence/W08/0116-tests-prototype.log`.
- **The full suite** has 722 = 690 + 32 tests. Every failing test is in `W06_11_SmallPoints.swift`
  (6) or `T0104_*` (the positive cases): exactly the ones the brief says fail at head on purpose.
  All 95 locked `W08_` tests pass.
- **The `gikh` executable:** I also checked that `swift test` (without `--skip-build`) rebuilds
  `gikh`. I deleted `.build/out/Products/Debug/gikh`; `swift test --filter '\.W08R_2'` rebuilt
  it, and the 4 tests passed.

## 4. F9: unreachable with a consistent lexicon. I recommend removing both paths

**Experiment** (real lexicon, workspace binary at head):

- `gikh lexicon --spelling-table lexicon` is byte-identical to
  `Sources/GikhCore/Generated/CompiledSpellingTable.swift`. So the compiled table is exactly
  `SpellingTable.generate(lexicon/)`.
- The table has 939 variant rows; the lexicon has 962 canonical and suggested words. **No
  lexicon word is a variant** (the reviewer's count, re-measured).

**Why this always holds, and not only for today's lexicon.** It follows from the code:

1. `LexiconLoader.checkAcrossEntries` throws `variantConflict` when an entry's variant equals
   another entry's `yiddish`, within a tier.
2. `LexiconLoader.merge` drops a suggested entry that clashes with a canonical one
   (`spellingClash`, through `clashingSpellings`), in both directions.

So for any `Lexicon` L, no word of `L.entries` is a key of `SpellingTable.generate(L)`.

**The note never fires.** `--add` check 6 admits only words of `L.entries`.
`LexiconEditing.respelled` changes only:

- the scalars of variant keys;
- normalization, which `ProjectNameAddition.parse` has already applied.

So `respelled(x) == x` for every admitted name, and the note never fires.

**The D-0054 refusal needs an inconsistent dictionary.** It needs another entry Y in the
namespace with Y ≠ x and `respelled(Y) == x`. Y must then contain a variant word, and that is
not a word of L. Y is either:

- a dictionary-3 entry, which `gikh lexicon --check` and `verify` (check 6 over dictionaries 1,
  2, 3, 5) report as a missing word;
- or a dictionary-2 or dictionary-5 entry, which is generated from L and so official.

**When both paths can be reached.** Only when `--lexicon` is not the lexicon the binary's table
was compiled from: in the window after a lexicon edit and before the compiled tables are
regenerated (W05's checks require that). Demonstrated in scratch (`…/tmp/tests-0116/f9`), with a
lexicon whose only word is `פאראן`, the compiled table's variant of `פֿאַראַן`:

```
$ gikh lexicon --add 'App.S.a()' 'פאראן()' --project p --lexicon lex
added App.S.a() = פאראן() to …/p/לעקסיקאן.yaml
gikh: lexicon --add: note: פאראן() is kept as written; Mode B (gikh fmt) writes it פֿאַראַן()
$ gikh lexicon --add 'App.S.b()' 'פאראן()' --project p2 --lexicon lex     # p2 holds a() = פֿאַראַן()
gikh: lexicon --add: b() = פאראן() would be written פֿאַראַן() in Mode B, the Yiddish signature of a() = פֿאַראַן() in p2/לעקסיקאן.yaml:3 (D-0054)
exit=1     (file SHA-256 unchanged)
```

**Recommendation: remove both paths.** Delete `ProjectDictionaryEditor.respellingNote`, its
call in `lexiconAddCommand`, and the paragraph in TL §5.2.3, and record the reason. The note is
also wrong for a keyword's variant (`שאפן` → "Mode B writes it `שאַפֿן`"; it does not: D-0045).
The F3 refusal now precedes that case.

If the orchestrator prefers to keep them, they can be pinned through the public
`respellingNote(_:spellings:otherEntries:)`, using a hand-made `SpellingTable(rows:)`. No locked
test or check exercises them today. Nothing in my tests depends on either path.

## 5. F11 and F12: answers, and changes I suggest for checks-w08b

I wrote no W08.x script.

### F11: the check scripts (for checks-w08b, `.worktrees/w08-checks`)

1. **W08.1.** The app goldens are the implementation's output.
   - After the F5 fix, every C-struct field row that comes from labels disappears from them
     (`Foundation.CGPoint x/y`, and any `CGSize width/height`, `NSRange location/length` that are
     only labels). The goldens must be regenerated after task 0116, not before.
   - Before they are locked, someone other than the implementer should review them. A
     syntactic-versus-index comparison (review §3.3) would be a cheap extra step.
   - `W08R_5` pins the label rule independently of the goldens.
2. **W08.2 step 5** is vacuous while `lexicon/common-words.yaml` is empty.
   - Either give the step a scratch dictionary 4 with one proposal over a copy of the real
     lexicon, and assert a write to `suggested.yaml` and `candidates.yaml` with canonical
     byte-identical;
   - or make the step say explicitly that it proves only "no write when dictionary 4 is empty",
     and rely on the fixture steps for the positive case.
3. **W08.2, new step for F3.**
   - On a copy of the real lexicon: `--add 'X.S.run()' 'פֿונקציע()'` must give exit 1, a
     message naming `func`, and every file byte-identical.
   - `W08R_3` covers this at test level through the executable, so this step is optional
     evidence.
4. **W08.3, new steps for F1 and F2** (both are covered at test level by `W08R_1` and
   `W08R_2`):
   - F2: the same build audited with `--compiled <pkg>/.build` and with the store root, where the
     Mode C file lies outside, must give exit 2.
   - F1: a Mode C file in the fixture with `Dictionary<String, Int>(uniqueKeysWithValues: …)`
     must give a row for that initializer.

### F12: small robustness points

- **`--suggest` writes two files without rollback.** I found no reliable way to make the second
  atomic write fail while the reads succeed, short of injecting faults, so there is no test.
  - Suggestion: write both to temporary files first, then rename both.
  - Risk if left: `suggested.yaml` changes and `candidates.yaml` does not. Both are agent tiers,
    reviewed as diffs, and canonical is never at risk.
- **A CRLF `לעקסיקאן.yaml` gives a misleading message.** A test would have to choose the
  message, and nothing decides it. Recommendation for a decision: refuse with
  `<file> has CRLF line ends` (or normalize). Not pinned.
- **The symbol-graph cache key omits the `-I` inputs.** No test: it needs real extraction.
  Suggestion: add a hash of each `-I` module's `.swiftinterface` or `.swiftmodule` to the key.
  Low risk while ArgumentParser is pinned (`exact: "1.8.2"`).
- **An unsanitized `-module-name` in `--interface`.** Suggestion: refuse a module name that is
  not an identifier, with exit 2. Every Swift module name is one, so this needs no decision.
  Testing it means running `gikh scan --interface` with real extraction, so there is no test.
  Canonical cannot be reached (review §2).
- **`gikh audit` never sees English project names.** This is by design (TL §4.1); W09 uses
  `lexicon --scan` on Mode B for those. No test.

## 6. Choices no decision settles (for the orchestrator to record)

1. **Tests that run the CLI.** `W08R_2` and `W08R_3` run the `gikh` executable of the same build:
   the products directory that holds the test bundle, found with `Bundle(for:)`. `W08R_2` also
   runs `xcrun swiftc -index-file`, as `W06Support.buildIndex` does. The locked W08 tests never
   run xcrun; these are new tests, and F2 and F3 are command-line behaviour. `swift test`
   rebuilds `gikh` (checked, §3).
2. **F2's message.** The tests require exit 2, standard output empty, and standard error starting
   `gikh: ` and containing `Mode C`. The wording is the implementer's; the reviewer's proposal
   fits. A build with no Mode C file at all inside `--compiled` (Mode A) is treated the same.
3. **F3's message.**
   - Required: exit 1; standard output empty; standard error with prefix `gikh: lexicon --add: `,
     the keyword's English as a token and the Yiddish signature; no `note:`.
   - The exact text is the implementer's.
   - "Keyword" means every row of `KeywordTable.compiled`, contextual ones included (`get`), as
     A→B uses it.
   - "Any of its spellings" means through `SpellingTable.compiled`, as A→B does (D-0051).
   - A compound name that only contains a keyword's word is accepted (pinned).
   - **Not pinned:** an argument label that is a keyword's word. A→B treats labels by another
     path, so this needs a decision. My prototype refused labels too, and every locked test
     still passed.
4. **F3's fixture lexicon** keeps its words in `suggested.yaml`, with `canonical.yaml` empty.
5. **F4** also covers `T<…>.init(…)` and `T<…>.f(…)`: TL §3.4's `T.init(…)` and `T.f(…)` rows,
   read for a specialized `T`. `Task<Int, Never> { 1 }` gives `?.Task init(_:)`.
6. **F5's rule** is stated from measurement (§1). The tests pin use lines, not the mechanism.
7. **F1.** These are not pinned:
   - Yiddish trailing-closure labels on an English initializer (they cannot compile without a
     wrapper);
   - statement labels after a call;
   - calls longer than the 20 000-scalar window.
8. **F10 item 7.** `modulesToExtract` includes the module of an `overrideOf` USR
   (`ArgumentParser`). This is the head's behaviour, now pinned.

## 7. What a wrong implementation could still pass

- **F1:**
  - a scanner that mis-skips the raw-string interpolation `\#(…)` inside `#"…"#`;
  - one that treats a Yiddish label as English;
  - one that keeps a call because of a statement label written `word: {` on the line after the
    call. That is not valid Swift for a statement label, but a sloppy implementation could match
    it.
- **F2:** an implementation that exits 2 only when the store has no occurrences in any relative
  file, but reports clean when relative files exist and none is Mode C. My Mode A case covers
  the common form of that.
- **F3:**
  - labels either way;
  - `#`-keywords (`#אויב` as a name cannot be written anyway);
  - a refusal placed after check 6, which is indistinguishable here because the fixture holds
    every word.
- **F4:** a module-qualified specialization (`Swift.Array<Int>(…)`) is not pinned. N4 (module
  qualifiers read as types) remains as the review left it.
- **F5:**
  - an implementation that drops a reference of any kind lacking read and write. Enum cases
    (kind 15) never carry read; no test has a framework enum case, so dropping them would show
    only in W08.1's goldens.
  - Adding such a case is cheap if the orchestrator wants it.
- **F10:**
  - The CLI's on-demand loop (`extendOnDemand` actually being called and the table extended) is
    still pinned only by W08.1 and W08.3 runs on real builds.
  - Dedupe of occurrences that differ only in relations is not pinned.

## 8. Evidence of state

```
python3 -I scripts/testlock.py verify     → 23 problems, every one "file is not locked: <one of my new files>"
                                             (no locked file changed)
shasum -a 256 -c evidence/W08/0116-tests-before-lock.sha256   → 23 OK
df -h /System/Volumes/Data                → 8.8 GiB at start (reported to the orchestrator; no build then); 16–19 GiB free when I built
```

No spurious build or test failure occurred.

## 9. Files added (all new; nothing changed)

- `Tests/GikhCoreTests/W08RSupport.swift`
- `Tests/GikhCoreTests/W08R_1_AuditInitializers.swift`
- `Tests/GikhCoreTests/W08R_2_AuditNoModeC.swift`
- `Tests/GikhCoreTests/W08R_3_AddKeywordWords.swift`
- `Tests/GikhCoreTests/W08R_4_GenericSpecialization.swift`
- `Tests/GikhCoreTests/W08R_5_ArgumentLabels.swift`
- `Tests/GikhCoreTests/W08R_6_Resolution.swift`
- `Tests/GikhCoreTests/W08R_7_ScanInterpolation.swift`
- `Tests/Fixtures/W08R/add/lexicon/{canonical,suggested,candidates}.yaml`
- `Tests/Fixtures/W08R/add/project/לעקסיקאן.yaml`
- `Tests/Fixtures/W08R/labels/{config.yaml,index-dump.tsv,project/Labels.swift}`
- `Tests/Fixtures/W08R/labels/symbolgraphs/{CoreGraphics,Foundation}.symbols.json`
- `Tests/Fixtures/W08R/resolve/{config.yaml,index-dump.tsv}`
- `Tests/Fixtures/W08R/resolve/symbolgraphs/{Swift,Foundation,Darwin}.symbols.json`
- `scripts/test-counts/W08-0116-review-follow-ups` (32)
- `evidence/W08/0116-tests-before-lock.sha256`
- `evidence/W08/0116-tests-at-head.log`
- `evidence/W08/0116-tests-prototype.log`
- `evidence/W08/0116-tests-report.md` (this file)

VERDICT: DONE
