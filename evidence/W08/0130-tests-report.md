# Task 0130, finding F2: tests before the fix (tests-0130), revised for D-0103

Workspace `.worktrees/t0130-tests` at head a751737e. Nothing under `Sources/`, no existing file
under `Tests/`, `scripts/`, `Spikes/` and no lexicon file was changed. No jj or git write.
This version replaces the first one: per the orchestrator's decision (D-0103) the mangling
heuristic is dropped, the tool refuses an incomplete store, and `w09-0.sh` gets a lock change.

## 1. What F2 really is (measured)

1. **With a complete index store the head is already right.** A store with one unit per file
   holds a declaration occurrence for every own extension member, so its USR is a "project
   symbol" (TL §3.3) and its uses are skipped (method, property, static member, subscript,
   initializer, constrained extension, extension of a protocol, overload of a framework name).
2. **F2 comes from the store check W09.0 builds** (`scripts/examples/w09-0.sh:66-67`, locked).
   One `swiftc -typecheck … -index-store-path` over several files writes **one unit** (named from
   the empty output path, `--<hash>`) that holds **only the last file**. The charts method is
   `extension Sequence { func average(of:) }` (`Models.swift:91-92`, not `extension Array`),
   called on arrays in `WeatherStore.swift`. Its declaration is not in the store and its USR
   starts with the extended type, so it is not a project symbol; the `receivedBy` relation places
   it at `Swift.Array`.
3. **So W09.0's scan covered one file per app**, and "no `+` line" hid real gaps (§2).
4. **Separate defect, syntactic path**: a member reached through a capitalized framework type
   name is reported although the project declares it (`Array.pair(…)` → `?.Array pair(_:_:)`,
   `Array<Double>.blank` → `?.Array blank`, `Array(twice:)` → `?.Array init(twice:)`).
5. **What the index writes for a file without code** (empty, or only a comment), with `swiftc -c`:
   a unit (`a_comment.o-<hash>`) whose main file is that file, with no record dependency, so no
   occurrence. "A unit without occurrences" and "no unit" are told apart by the units' main
   files, not by occurrences; `gis_unit_main_file` is already in the CIndexStore shim, unused.

## 2. The lock change for `scripts/examples/w09-0.sh` (not edited by me)

Replace lines 66-67

```
    if (cd "$ORIG" && find . -name '*.swift' -print0 | sort -z | xargs -0 xcrun swiftc -typecheck "${LIB[@]}" "${SWIFT_FLAGS[@]}" \
            -module-name "$MODULE" -index-store-path "$W/built/index") > "$W/index.log" 2>&1; then
```

by

```
    mkdir -p "$W/objects"; ORIG_ABS="$(cd "$ORIG" && pwd)"
    if (cd "$W/objects" && find "$ORIG_ABS" -name '*.swift' -print0 | sort -z | xargs -0 xcrun swiftc -c "${LIB[@]}" "${SWIFT_FLAGS[@]}" \
            -module-name "$MODULE" -index-store-path "$W/built/index") > "$W/index.log" 2>&1; then
```

(`swiftc -c` writes one object file, and so one unit, per source; the objects go to a scratch
directory; absolute source paths, so the store records paths the scan makes relative to the
app. The failure message "does not type-check" stays true enough: it now also compiles.)
Measured with exactly these lines, `LIB` and `SWIFT_FLAGS` as in the script (charts: 6 s):

| | units of charts | occurrences by file | `gikh scan` charts | `+` lines, charts |
|---|---|---|---|---|
| before | 1 (`--24KNEE10D69XM`) | `WeatherStore.swift` 580; the other 7 files 0 | 44 symbols | 1: `Swift.Array average(of:)` (false) |
| after | 8 (`ComparisonScreen.o-…` … `WeatherStore.o-…`) | 352, 564, 625, 107, 424, 667, 474, 580 | 267 symbols (the W08 golden's count) | 4, all real: `Foundation UserDefaults`, `UserDefaults.set(_:forKey:)`, `UserDefaults.standard`, `SwiftUI.App init()` |

All five apps, after: 7, 8, 8, 10, 9 units for 7, 8, 8, 10, 9 sources (before: 1 each). One scan
of the five against `bibliotek/selection.yaml`: before, 3 `+` lines (the checks report); after,
**6, all real** (`evidence/W08/0130-five-apps-scan-with-complete-stores.diff`):
`Foundation UserDefaults`, `Foundation.NSRange init(_:in:)`, `UserDefaults.set(_:forKey:)`,
`UserDefaults.standard`, `SwiftUI.App init()`, `SwiftUI.DismissAction callAsFunction()`.
(`CGPoint.y` of the checks report is gone.) I used the script's module names except for swiftui
(`Notes` instead of `RecipeBook`); the module name does not enter the result.
With the prototype of the refusal, the "before" stores give
`gikh: scan: the index store under …/cli/built is incomplete: no unit for Sources/Commands.swift, Sources/Errors.swift, Sources/FileLoader.swift and 3 more`, exit 2.

## 3. The rules the tests pin

- **Complete store (regression pins):** no own extension member is reported in any format;
  framework members beside them are, with their uses. Shadowing follows the compiler:
  `word.hasPrefix(3)` is the own overload (not reported), `word.hasPrefix("a")` Swift's (one
  use); `word.first` is the own `String.first`, preferred to `Collection.first` (not reported).
- **Refusal, scan (D-0103 item 2 and its amendment):** exit 2, empty stdout, stderr starts with
  `gikh: `, has the word `incomplete` and names the file (path relative to the project), in each
  format, when (a) a project `.swift` file has no unit and its top-level directory under the
  project (first path component) holds, at any depth, a file that has a unit (so
  `Sources/App/Model.swift` is missing when `Sources/App/Views/…` has units); a file directly in
  the project directory, when another file directly in it has a unit; or (b) the store has no
  unit for any source file of the project. **Not refused:** an empty or comment-only file (it has a
  unit); `Package.swift`; files under dot-directories; a `.swift` file in a top-level directory
  none of whose files has a unit (a target the build did not compile).
- **Refusal, audit:** a Mode C file (`#sourceLocation` first line) under `--compiled` with no
  unit: exit 2, empty stdout, `gikh: `, `incomplete`, the file named.
- **Syntactic path:** `T.f(…)` / `T.p` on a framework type name give no `?.T` member row when
  the project declares a function/property of that name (by name, as TL §3.4 does for `x.f()`);
  `T(<labels>)` / `T.init(<labels>)` give none when an extension of `T` declares an initializer
  with exactly those labels; framework members and initializers beside them stay.

## 4. Files (all new)

```
Tests/GikhCoreTests/T0130Support.swift
Tests/GikhCoreTests/T0130_1_OwnExtensionIndex.swift
Tests/GikhCoreTests/T0130_2_OwnExtensionFormats.swift
Tests/GikhCoreTests/T0130_3_OwnExtensionSyntactic.swift
Tests/GikhCoreTests/T0130_4_OwnExtensionAudit.swift
Tests/GikhCoreTests/T0130_5_ScanIncompleteStore.swift
Tests/GikhCoreTests/T0130_6_AuditIncompleteStore.swift
Tests/Fixtures/T0130/OwnExt/Sources/OwnExt/{Extensions,Use,SameFile}.swift
Tests/Fixtures/T0130/index-dump.tsv                   (236 occurrences, real: `swiftc -c`, Swift 6.4.2)
Tests/Fixtures/T0130/symbolgraphs/Swift.symbols.json  (Swift's graph cut to the dump's USRs, 58 symbols)
Tests/Fixtures/T0130/expected.table.txt, expected.yaml, expected-empty-selection.diff   (the head's output)
scripts/test-counts/T0130                             (29)
evidence/W08/0130-tests-before-lock.sha256            (the 16 files above)
evidence/W08/0130-tests-at-head.log                   (`swift test --filter '\.T0130_'` at the head)
evidence/W08/0130-prototype.diff                      (throwaway prototype, for the implementer; not a proposal)
evidence/W08/0130-five-apps-scan-with-complete-stores.diff
evidence/W08/0130-tests-report.md
```

No held test: everything compiles against today's API. The refusal is tested through the
`gikh` executable and `xcrun swiftc` (as the locked T0121_3 does), so no new API is assumed.

## 5. Tests: 29 active in 6 suites, 0 held. At the head 16 pass, 13 fail

`swift test` at the head with these files: 920 tests in 131 suites (891 + 29); the only failures
are the 13 below. Build with `-warnings-as-errors`: clean.

| Suite | Test | Head |
|---|---|---|
| 1 Index (6) | withTheCompleteStoreAnOwnExtensionMemberIsNotReported (19 cases: other file, same file) | pass |
| | withTheCompleteStoreNoOwnNameAppearsAtAllAndNothingIsUnresolved (35 rows) | pass |
| | withTheCompleteStoreTheFrameworkMembersBesideThemAreReportedWithTheirUses | pass |
| | anOwnOverloadOfAFrameworkMethodLeavesOnlyTheFrameworkCall | pass |
| | anOwnPropertyNamedLikeAFrameworkPropertyIsNotAUseOfTheFrameworkOne | pass |
| | theOwnExtensionMembersAreProjectSymbolsAndTheFrameworkMembersAreNot | pass |
| 2 Formats (4) | table, YAML, diff against an empty selection (goldens; no own name), diff against the framework selection (headers only) | pass |
| 3 Syntactic (8) | anOwnStaticMethodOfAFrameworkType, anOwnStaticPropertyOfAFrameworkType, anOwnInitializerOfAFrameworkType, anOwnInitializerDoesNotHideAnotherTypesInitializerWithTheSameLabels, anOwnStaticMemberOfAnExtensionOfAProtocolReachedThroughAConformingType, theFixtureSourcesGiveNoRowForAnOwnMember | **fail** (the `?.T` rows of §1.4) |
| | theFixtureSourcesKeepTheirFrameworkRowsAndOwnInstanceMembersAreNotReported, anOwnInstanceMemberOfAConstrainedOrProtocolExtensionIsNotReported | pass |
| 4 Audit (1) | theAuditListsNoOwnExtensionMemberAndKeepsTheFrameworkMembersBesideThem (complete store) | pass |
| 5 ScanIncompleteStore (8) | theOneUnitStoreOfW090IsRefusedNamingTheFileWithoutAUnit (table, yaml, diff) | **fail**: exit 0 and a report |
| | aStoreThatLacksOneFileOfADirectoryIsRefused | **fail**: exit 0 |
| | aFileWithoutAUnitInASiblingSubdirectoryOfTheSameTopLevelDirectoryIsRefused (`Sources/App/Views` has units, `Sources/App/Model.swift` and `Sources/Other/Deep/more.swift` none) | **fail**: exit 0 |
| | aFileWithoutAUnitDirectlyInTheProjectDirectoryIsRefusedWhenAnotherThereHasOne | **fail**: exit 0 |
| | aOneUnitStoreWithoutAnyOccurrenceIsRefused | **fail**: "0 symbols", exit 0 |
| | aStoreWithNoUnitForAnySourceFileOfTheProjectIsRefused | **fail**: "0 symbols", exit 0 |
| | withAUnitPerFileTheScanRunsAndTheOwnExtensionMembersAreNotReported | pass |
| | filesOutsideTheBuildAndFilesWithoutCodeAreNoReasonToRefuse | pass |
| 6 AuditIncompleteStore (2) | aStoreWithoutAUnitForAModeCFileIsRefused | **fail**: exit 1 and a report about the other file only |
| | withAUnitPerModeCFileTheAuditRunsOverBoth | pass |

Every failing refusal test fails on all five expectations (status, stdout, `gikh: `,
`incomplete`, the file name): the right reason. The not-refused test also holds `Harness/`,
`Tests/AppTests/`, `Tools/gen/deep/` and a root-level `script.swift`, none with a unit. Against the throwaway prototype (scratch copy,
`evidence/W08/0130-prototype.diff`: the units' main files read through `gis_unit_main_file`, the
top-level-directory rule in `scan`, the Mode C rule in `audit`, two `declared` checks and a per-type
set of own initializer labels in the syntactic scanner): "Test run with 920 tests in 131 suites
passed". Head and prototype were run in one scratch tree (build, run, patch, build, run).

## 6. Point 4: golden lines that hold an own-extension symbol

**None.** `grep -n 'average(of\|adding(days\|startOfMonth\|shortDescription\|formattedValue'
Tests/Fixtures/W08/apps/*/scan.*` prints nothing; the W08 goldens were made from complete stores
(xcodebuild). No W08 golden changes. The lock change is `scripts/examples/w09-0.sh` (§2).

## 7. Choices no decision settles

1. **Which files must have a unit**: settled by the amendment of D-0103 (top-level directory),
   after I reported that "every project `.swift` file" would refuse the viewer app
   (`Harness/main.swift` is outside its target; a package's unbuilt `Tests/` likewise). Both
   directions are pinned. Left to the rule as stated, untested: a package with two targets under
   `Sources/` of which only one was built is refused.
2. Not checked against the real W08.1/W08.3 runs (xcodebuild; not mine to run): the implementer
   must run them with the refusal in place. The five apps with `swiftc -c` stores passed the
   prototype's same-directory form (§2); the top-level form was not rerun on them (all their
   sources under `Sources/` have units, so it cannot differ).
3. Audit: only Mode C files (first line `#sourceLocation`) count; another `.swift` under
   `--compiled` without a unit is not pinned. `--dump-index` on an incomplete store: not pinned.
   Several projects in one scan: only the single-project case is tested.
4. Message wording after `gikh: ` is the implementer's; the tests need the missing file's
   relative path in it and, for W09.0's store, not the path of the file that has a unit.
5. Syntactic: by name for `T.f`/`T.p`, by type and exact labels for initializers. Not pinned:
   the `? T type` row; an own initializer in an extension of a protocol; a call with other labels
   than declared (defaults); `[T].p` through sugar (D-0093 item 2).
6. `scripts/test-counts/T0130` holds 27 (all active, the failing ones included).
7. docs/tooling.md §3.2 (the store must hold a unit per source file; exit 2), §3.4's table and
   §4.5 need the new sentences (implementer). docs or the W09 plan should say how a check builds
   a store.

## 8. What a wrong implementation could still pass

- Deciding "has a unit" from occurrences instead of the units' main files passes everything but
  `filesOutsideTheBuildAndFilesWithoutCodeAreNoReasonToRefuse` (the empty and comment-only
  files) — that test is the only guard.
- Refusing only when the store has a single unit, or only when the unit's name starts with `--`:
  `aStoreThatLacksOneFileOfADirectoryIsRefused` stands against it, nothing else.
- Comparing file names without their directories.
- An audit that refuses whenever any `.swift` under `--compiled` lacks a unit passes too.
- Syntactic: hiding every initializer of a type that has an own one fails; hiding by labels on
  any type fails (`Set(minimumCapacity:)` must stay); the rest of §7.5 is free.
- The formats are pinned for one fixture and the W08 dictionaries only.

## 9. Other notes

- `python3 -I scripts/testlock.py verify`: 32 problems (16 files), all of them my 16 new files (each "not
  locked" and "uncommitted new file"); nothing else.
- The second prototype build took over 10 minutes of wall time (other builds were running); it
  finished and passed; no failure to record under evidence/spurious.
- Disk: deleted the workspace's `.build` and `.swiftpm`, the scratch prototype copies, symbol
  graph caches and every experiment store. `du -sh`: workspace 24M, scratch about 1M (logs).

VERDICT: DONE
