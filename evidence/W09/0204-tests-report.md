# Tasks 0204, 0205: tests lane report (held suites)

Workspace `.worktrees/t0204-tests`, parent commit `a387fab4`. Apple Swift 6.4.4. Nothing under `Sources/`,
`scripts/`, `lexicon/`, `bibliotek/` or any locked file was changed (`jj diff --stat Sources`: `0 files changed`
after every mutation batch and at the end). No fix was written, not even as a prototype. The stale comments of
task 0205 were not touched.

## What was delivered

`Tests/Fixtures/T0204/held/` (four `.swift.txt` files, activated by copying to `Tests/GikhCoreTests/` without
`.txt`; `Tests/Fixtures/T0204/README.md` says which is which):

| File | Task | Today |
|---|---|---|
| `T0204Support.swift.txt` | both | helpers on top of `T0193Support` |
| `T0204_1_LabelsOfUnwrappedMembers.swift.txt` | 0204 | red: 8 tests, 4 fail, 4 controls pass |
| `T0204_2_MemberwiseCompoundNames.swift.txt` | 0204 | red: 5 tests, 3 fail, 2 controls pass |
| `T0205_1_SurvivingMutants.swift.txt` | 0205 | green: 14 tests pass |

Every program is English text in the test source, converted at test time by the `gikh` of the build. No Yiddish
word is written in the files, not even the library's name (the two steps of the build plugin are run by making
the facts file in a directory of its own and passing it to `T0193.outcomes` as `--target-facts <path>`).

## Task 0204: what each test pins

Every non-control test goes through `T0204.expectAll`: (1) the English program prints what the test says, and
its Mode C, built as `gikh compile` builds, prints the same; (2) B→C→B gives Mode B back byte for byte; (3) B→A
gives the English files back byte for byte; (4) the report condition below. Today only (1) fails, in every test
and every argument (`evidence/W09/0204-red-run.log`), each time with the defect's own compiler message.

**The report condition (`expectEnglishLabelsAreReported`), written to hold for either repair.** For each English
label word of the unwrapped members, on each line: the report has at least one row with that English word for
every place where Mode C has the label in English and Mode B (direction marks removed) has not, and no more
rows than the line has that word. If English→Yiddish stops translating the label, Mode B has it too and no row
is owed, as for the member's base name today. If B→C restores it, every restored label needs its row. The row's
class and task are not pinned.

### T0204_1_LabelsOfUnwrappedMembers

| Test | Today | Pins |
|---|---|---|
| `modeCCompilesAndMeansTheSame` (7 programs) | fails | `review-f1-compound-names`: the review's program (`xs.drop(while:)`, `FileManager.default.urls(for:in:)`, the latter shown by its type). `calls-keyword-labels`: `drop(while: …)`, with a trailing closure, with the label on a line of its own, beside a real `for … in … where`; `Data.subdata(in:)`. `compound-names-keyword-labels`: the names kept, applied at once, in an array literal. `ordinary-labels`: `suffix(from:)`, `advanced(by:)`, `partition(by:)`, `String.folding(options:locale:)` (Foundation), as calls and names. `wrapped-beside-unwrapped`: `sorted(by:)`/`partition(by:)` and `first(where:)`/`drop(while:)` on one line. `two-files`. `own-member-with-other-labels`: an own `drop(first:)` beside the library's `drop(while:)` |
| `withoutTargetFactsToo` | fails | `calls-keyword-labels` under `--no-target-facts` |
| `throughTheTwoStepsToo` | fails | `two-files` through `target-facts` + `--target-facts` |
| `theWrappedMemberBesideItKeepsItsYiddishForm` | fails (meaning) | in `wrapped-beside-unwrapped`: same meaning, and Mode C writes no `sorted`, `first`, `contains`, `where:` and reports none |
| `control_thePremise` | passes | the members used have English base names in Mode C (`.drop(`, `.urls(`, `.subdata(`, `.suffix(`, `.advanced(`, `.partition(`, `.folding(`). If one gets a wrapper or a lexicon word, this fails and says the tests need another member |
| `control_wrappedMembers` | passes | wrapped members alone: everything of `expectAll`, and they stay Yiddish |
| `control_ownDeclarationsMeanTheSame` (2 programs) | passes | own `drop(while:)`, `urls(for:in:)`, `subdata(in:)`, `suffix(from:)` and no library member of those names, in one file and in two: everything of `expectAll` |
| `control_ownDeclarationsKeepTheirYiddishLabels` (same 2) | passes | no English label of those declarations, calls or compound names in Mode C, no row for them, and the compound name has the labels of the declaration |

### T0204_2_MemberwiseCompoundNames

| Test | Today | Pins |
|---|---|---|
| `modeCCompilesAndMeansTheSame` (3 programs) | fails | `review-observation`: `Item.init(id:name:)` kept, beside the call. `forms`: applied at once, passed to `map`, `Self.init(id:name:)`, a generic `Box<String>.init(id:value:)`. `three-files`: the struct, the conformance (`extension Item: Identifiable {}`) and the name in three files |
| `theNameHasTheLabelsOfTheCall` | fails | the labels of the compound name equal those of the call `Item.init(id: 3, name: "c")` on the next line, and the report condition for `id` |
| `withoutTargetFactsToo` | fails | `review-observation` under `--no-target-facts` |
| `control_modeCMeansTheSame` (3 programs) | passes | an `init(id: Double)` in an extension (its declaration stays Yiddish, §4.9 item 3); a type with its own `init(id:)`; a memberwise type without a renamed property |
| `control_aDeclaredInitKeepsItsLabel` (first 2) | passes | no `init(id:` in Mode C; the compound name has the declaration's Yiddish label |

## Task 0205: what each test pins

All pass today; `evidence/W09/0205-mutation-run.md` has the table (13 of 14 mutants killed; M17b shown
equivalent).

| Test | Kills | Pins |
|---|---|---|
| `anExtensionMemberOfAnotherFileIsTheOwnMember` (2 programs) | M10, M11 | the review's probe (c): `extension CGPoint { var y }`, `extension String { #if os(macOS) var count #else var isEmpty }` in one file, the key paths in another; and a member under two `#if` in a third file. English and Mode C print the same |
| `theComponentStaysYiddishAndTheOtherMemberDoesNot` | M10, M11 | the components stay Yiddish without rows; `\CGPoint.x` beside them is still English with two rows |
| `theFactsFileCarriesTheExtensionMembers`, `theFactsFileCarriesAMemberUnderIf` | M10, M11, M20, M21b | the facts file has one sorted `extension-property` line per member, with the name the extension declares; Mode C made with the file means the same and equals the one command's |
| `control_withoutTargetFactsTheOtherFileIsNotSeen` | | the documented opt-out: English name, one row |
| `ownLabelsOfAnotherFileKeepTheTupleLabelRuleBack` | M14 | D-0157 item 4: `typealias Step = (offset: Int, element: String)` elsewhere; `\.offset`, `[0].element`, `$0.element`, `\Step.element` stay Yiddish, no rows, same meaning; one command and two steps |
| `onlyTheDeclaredLabelStandsBack` | M14 | each name for itself: with only `offset` declared, `element` of `enumerated()` is still English with two `tuple-label` rows |
| `control_withoutTargetFactsTheLabelIsWrittenInEnglish` | | the opt-out for the same program |
| `theFactsFileHasBothKindsInOrderAndSorted` | M18, M21, M21a, M21b (also M10, M11, M20, M23b) | a target with 7 labels and 5 extension properties over three files, some repeated: line kinds in the order `parse` accepts, the two kinds last, each list strictly ascending by scalars, the same bytes for the files in either order, `parse` reads it and writes the same text, Mode C made with it means the same |
| `theTextOfFactsWithBothKinds` | M18, M20 | the exact text of facts built by hand (placeholder names), and `parse` back |
| `parseRefuses` (7 texts) | | the two kinds out of order, before an older kind, with a wrong number of fields or an empty field: `.malformed(line:)` |
| `aTupleLabelDoesNotKeepR1Back` (2 programs) | M23, M23b, M23c | a tuple label `y` in the file or in another file: `\CGPoint.y` is still the stored property (`stored at 8`, English, two rows) while the rootless `\.y` stays the label |
| `aTupleLabelIsNoExtensionPropertyInTheFacts` | M23, M23b | the facts list it as `tuple-label` only |
| `anUnderscoreIsNoTupleLabel` | M17, M17a | `(_: Int, size: Int)` and function types `(_ value: Int) -> Int`: exactly the two declared labels in the facts, none `_` |

## Open choices (not decided here)

1. **Which step repairs 0204.** English→Yiddish (do not translate the label of a member without a wrapper) or
   B→C (restore it, with a report row). The tests accept both. Neither step has types today, so neither can
   tell `xs.drop(while:)` from an own `bag.drop(while:)` by the receiver; see 2 and 3.
2. **The controls on own declarations constrain a simple English→Yiddish rule.**
   `control_ownDeclarationsKeepTheirYiddishLabels` was asked for in the brief ("the own one must keep its
   Yiddish labels"). A rule "a label after a base name that stays English is not translated" would leave an own
   `func drop(while:)` with an English label in Mode B and Mode C; it compiles and means the same, and this
   control refuses it. If that rule is what is wanted, this one test is the one to take out, before locking.
   `control_ownDeclarationsMeanTheSame` holds either way.
3. **An own member and a library member with the same base name AND the same labels in one target** (own
   `Bag.drop(while:)` beside `xs.drop(while:)`): not tested. Without types one of the two is wrong whichever
   step repairs it. With different labels (`own-member-with-other-labels`) it is tested for meaning only, which
   both repairs can meet; a B→C repair that stands back for the base name alone (as R2 does) fails that program.
4. **The class and task of the report row** for a restored label (`untranslated`? a new class?) and whether
   `scripts/examples/fallbacks.py` must learn it: not pinned. That script counts every Latin token of Mode C;
   with an English→Yiddish repair the label would be a Latin token without a row, exactly as the base name
   `drop` is today. The example apps have no such member, so W09x.10 does not see it.
5. **The row for `init(id:…)`**: the tests require a row with English `id` on the line; that it is class
   `requirement` like the call's is not pinned.
6. **D-0157 item 4's price** (`enumerated().map(\.offset)` is refused in a target that declares `offset`) is not
   pinned: a test that expects a refusal would hold a known wrong result in place.

## Facts found on the way (not fixed, no task yet)

- **`self.init(id: …, name: …)` inside an extension's `init` of a memberwise type with a renamed property** is
  not covered by §4.9 item 3 (`T(…)`, `T.init(…)`, `Self(…)`): Mode C keeps the Yiddish label and the compiler
  says `incorrect argument label in call (have '<Yiddish>:<Yiddish>:', expected 'id:<Yiddish>:')`. It is a call,
  not a compound name; same at `a387fab4` without any of these files. My control avoids it
  (`self = Item(id: …)`). Not tested.
- **A library member without a wrapper whose base name HAS lexicon words** is Yiddish in Mode B and Mode C,
  base name and all, and is refused: `xs.prefix(while:)` (only `prefix(_:)` is wrapped), `.documentDirectory`,
  `type(of:)`, `.userDomainMask` (half translated). This is the wider "the library does not have it" case and
  not task 0204's; the programs here avoid such members, which is why `urls(for:in:)` is only named, never
  called.
- The members without a lexicon word for the base name found by a survey of about 200 names: `drop`, `suffix`,
  `partition`, `advanced`, `subdata`, `urls`, `folding`, `merging`, `rotate`, `truncatingRemainder`,
  `ordinality`, `intersects`, `converted`.

## What a wrong implementation could still pass

- A repair for exactly the base names used here (`drop`, `urls`, `subdata`, `suffix`, `advanced`, `partition`,
  `folding`) and no other. The tests cannot enumerate the library.
- A B→C repair that writes English for every label after any English base name passes the 0204 programs
  except the own-declaration controls and `own-member-with-other-labels`; an own FREE function with an
  untranslated name is covered only by `suffix(from:)` in `control-own-two-files`.
- Subscripts, enum cases with payloads, initializers of library types without a wrapper (`T(label:)`),
  `#selector`, key paths with method components, and labels inside macros are not tested.
- A report row with the wrong column, a wrong `yiddish` text or a wrong class passes (line and English word
  only are compared). Over-reporting up to the number of occurrences of the word on the line passes.
- `urls(for:in:)` is checked only through the type of the value (`shape`), never called.
- T0204_2: a compound name of a memberwise initializer where a defaulted property is left out, a nested type,
  a typealias of the type, and a renamed property other than `id` are not tested. `init(id:)` controls are text
  and meaning for two shapes only.
- T0205: another module of the project (limit 2) is not constructed; R1 (b) (a root from dictionary 5) is not
  tested across files; the extension-member rule across files is tested for `var` only, not `let`/`static`.
- All: programs are compiled with `swiftc -swift-version 6` on macOS only; warnings are not checked; `gikh
  compile` itself is not run.

## Runs

- **Red/green run** (`evidence/W09/0204-red-run.log`): `swift test --skip-build --no-parallel --filter
  'T0204_|T0205_'` with the four files active: 27 tests in 3 suites; `T0204_*` 13 tests, 7 fail and 6 controls
  pass; `T0205_1` 14 pass; none against its expectation; every argument of every failing parameterized test
  fails. An earlier run of the same files had the same result.
- **Whole suite with the files inactive:** `Test run with 1154 tests in 166 suites failed … with 76 issues`;
  21 failing tests, all in the seven `T0157_*`/`T0158_*` suites.
- **Lock:** `python3 -I scripts/testlock.py verify`: `6 problem(s)`: the five new files `file is not locked`
  and `commit ab3683480 changes test files together with non-test files (PROGRESS.md)`. Nothing else. I locked
  nothing.
- **Mutation run:** `evidence/W09/0205-mutation-run.md`.
- **Reachability of the red tests, by hand:** for each of the ten failing programs the Mode C of today was
  edited by a script (the labels of the unwrapped member, or of the memberwise compound name, replaced by the
  English ones), compiled as the tests compile and run: each prints what the test expects. Controls print the
  same unedited.

## Verified, and not

- Verified by running: everything under "Runs".
- **Not verified:** no green run of `T0204_*` exists (no prototype). In particular the report condition and the
  B→A comparison were never seen to fail or to pass on a repaired tool; they pass today on every program, and
  today no label is English, so the lower bound of the report condition has never been exercised. Its first two
  drafts were wrong in ways the red run showed (a regex construct Swift does not have; an upper bound that
  counted labels only and refused the row of `self.id`), which is a reason to read it once more before locking.
- The whole suite was not run with the four files ACTIVE (only the filtered run).
- `scripts/check.sh`, warnings-as-errors and the example apps were not run; nothing here changes sources.
- `scripts/test-counts/` has no file for these 27 tests (locked directory, the orchestrator's).
- No unexplained failure occurred; nothing went to `evidence/spurious/`.

## Clean-up

The copies in `Tests/GikhCoreTests/` are removed (`jj st` clean before the evidence was written). My scratch in
the job's temporary directory (probe programs, mutant logs, the copies of the three source files) is deleted.
The workspace's `.build` (about 900 MB) is the only build directory I created and is left in place for the
next lane in this workspace. Found, not mine and not touched: the job's temporary directory is shared and holds
other lanes' leftovers, among them `mut/`, a 1.5 GB copy of the tree with a `.build`.

VERDICT: DELIVERED (T0204_* held and red, T0205_1 green with the review's survivors killed; not locked; no green run of T0204_*)
