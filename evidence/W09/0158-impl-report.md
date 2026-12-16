# Tasks 0157 and 0158: implementation report

Workspace `t0158`, parent `synkutpo` (`063cdac6`). Written early, extended after each step.

## Plan

1. Baseline at the parent: build, Mode C of the five apps, checks W09x.11 and W09b.12 (line counts BEFORE).
2. Apply the generator change of `evidence/W09/0157-0158-prototype.diff` (the form D-0132 accepted),
   adapted to the current sources.
3. Build (plain and `-warnings-as-errors`); `gikh bridge --generate`; commit the generated files separately.
4. Whole `swift test`; testlock verify.
5. `gikh verify Examples`; to-english byte compare; to-hybrid diff against the baseline.
6. Checks W09a.7 … W09e.7 (build) and W09x.11, W09b.12 (AFTER).
7. Proposed lock change of the W07 files (D-0132) under `evidence/W09/0158-proposed-lock-change/`.

## Log

(filled in below as the steps run)

### Step 1: baseline at the parent (`063cdac6`, tool built from it)

- `swift build`: complete.
- `gikh to-hybrid Examples/<app>/Sources -o <scratch>`: exit 0 for all five (cli 7, swiftui 8, charts 8,
  swiftdata 10, viewer 9 Swift files); kept in scratch for the comparison after.
- `python3 -I scripts/testlock.py verify` at the parent, before any change of mine: **62 problems already**:
  5 locked files changed without a manifest update (`Tests/Fixtures/W06/corpus/rewrites.gikh.expected`,
  `Tests/GikhCoreTests/W02_0_LexiconLoading.swift`, `W05_2_Markers.swift`, `W06_1_Golden.swift`,
  `W06_2_RoundTrip.swift`) and 57 files not locked (held suites and fixtures of tasks 0204, 0206, 0210, 0211,
  0213). Not mine; it makes every `scripts/check.sh` run also report `FAIL LOCK`, `LOCK-PINNED`, `LOCK-AFTER`.
  The measure for this lane is that the list does not change.
- Differing lines BEFORE (`scripts/check.sh --only <id>`, `NO_COLOR=1`, `GIKH_MODE_A_DIR` set):

| check | before |
|---|---|
| W09a.11 (cli) | 15 |
| W09b.11 (swiftui) | 10 |
| W09c.11 (charts) | 23 |
| W09d.11 (swiftdata) | 8 |
| W09e.11 (viewer) | 8 |
| W09b.12 (swiftui, requirements) | 2 |

### Step 2: the generator change

The prototype of the tests author (`evidence/W09/0157-0158-prototype.diff`, the form D-0132 accepted:
choices 1 to 4 and 6 to 9) applied to the current sources with `patch -p1`; it applied with offsets, no
conflict, and needed no adaptation. Files: `Sources/GikhCore/BibliotekGenerating.swift` (the emitter: a
local `@_transparent func viaProtocol<S: P>(_ s: S) -> S where S.A == Self.A …` for every static property
and function of an `extension P where Self == T` of a protocol, the protocol's own non-underscored
associated types in interface order; `@_transparent [nonmutating ]_modify { yield &<access> }` after
every `set`, except on type-corrected declarations), `BibliotekForms.swift` (the form check and the
derivation accept the three-statement getter and the `_modify` accessor), `InterfaceReading.swift`
(field `typeCorrected`).

- `swift build -Xswiftc -warnings-as-errors`: complete, no warning.
- Before regenerating, `swift test --filter 'T015[78]_'`: the generator, run and form suites green; the
  12 failures left were all in `T0157_4_Library` and `T0158_3_Library` (the real library, not yet
  regenerated), as the tests report predicts.

### Step 3: regeneration

`gikh bridge --generate` (195 s, exit 0; "871 wrapped, 25 unwrapped"; type probes: 4 corrected, the
`CGPoint.x/y`, `CGSize.width/height` fields). Six wrapper modules change, exactly the counts of the tests
report §5 (AppKit +42, Swift +9, SwiftData +9, SwiftUI +69 −17, Foundation +75 −19, Symbols +3 −1);
`bibliotek/manifest.yaml` and `Sources/GikhCore/Generated/CompiledBibliotek.swift` unchanged.

- `swift build -Xswiftc -warnings-as-errors` with the new library: complete.
- `swift test --filter 'T015[78]_'`: **33 tests in 7 suites passed**.

### The proposed lock change (D-0132 "the lock change ahead")

`evidence/W09/0158-proposed-lock-change/w07.patch` (applies with `git apply`, checked with
`git apply --check`; NOT applied to the workspace). Four locked files, all from task 0158's third accessor:

1. `Tests/Fixtures/W07/expected/״קיט/״קיט.swift`: two `_modify` accessors (6 lines), identical to
   `evidence/W09/0157-0158-w07-golden.diff`.
2. `Tests/GikhCoreTests/W07_3_Derivation.swift`: `expectedLines` 60, 71, 79, 85, 91, 99, 107 become
   63, 77, 85, 91, 97, 105, 113 (entries after old line 55 move by 3, after old line 66 by 6).
3. `Tests/GikhCoreTests/W07_4_Words.swift`: `deletingLines(48...58, …)` becomes `48...61` (the subscript's
   block is 3 lines longer).
4. `Tests/GikhCoreTests/W07_8_Mutability.swift`: the helpers `property(…set:)` and `subscriptBlock(…set:)`
   append the `_modify` accessor after `set` (`nonmutating _modify` when `set` is `nonmutating set`), via a
   new helper `modify(_:)`.
5. **Not named in D-0132, found by the whole run:** `Tests/GikhCoreTests/T0151_1_TypeImports.swift`,
   `theModuleWhoseWrappersNameTheTypeImportsItsModule`: `count("self.height") == 2` ("getter and setter of
   Size.height") becomes `== 3` ("getter, setter and _modify of Size.height");
   `evidence/W09/0158-proposed-lock-change/t0151.patch`. Why it is legitimate: that suite's fixture field
   `Base.Size.height` is generated by the pure generator with no Clang type probes, so it is not
   type-corrected and gets `_modify` under D-0132 item 6 (the real `CGSize.height`, corrected, keeps get and
   set only, item 7, and does in the regenerated library). The tests author could not see it: T0151's suites
   were red at their head (tests report §5).

Checked in a scratch copy of the workspace (no `.jj`/`.git`, both patches applied with `git apply`):
`swift build --build-tests`, then `swift test --skip-build --filter 'W07_|T0151_'`: **141 tests in 28 suites
passed**. The scratch copy was deleted.

### Step 4: the whole suite (before the lock change; nothing under `Tests/` touched)

`swift test` (708 s): **1319 tests in 189 suites, 8 tests failed with 14 issues**; last line
`✘ Test run with 1319 tests in 189 suites failed after 708.228 seconds with 14 issues.`
The 8, all goldens of other suites that the new accessor legitimately changes, all fixed by the proposed lock
change above:

| suite | test | issues |
|---|---|---|
| W07_1_Generate | theStandardRunWritesTheExpectedWrapperAndUmbrellaByteForByte | 1 |
| W07_4_Senses | theStandardRunAppliesTheChosenSense, theOtherSenseGivesTheOtherWordAndNothingElseChanges, noChoiceLeavesTheSymbolUnwrappedAsAmbiguous | 3 |
| W07_4_Words | aMissingWordLeavesItsSymbolUnwrapped | 1 |
| W07_8_Mutability | anOriginalMutableThroughAnotherAccessorGetsAForwardingSetter (5 cases), setAndGetOnlyOriginalsKeepTheirAccessors (5 cases) | 8 |
| T0151_1_TypeImports | theModuleWhoseWrappersNameTheTypeImportsItsModule | 1 |

The 33 tests of `T0157_*`/`T0158_*` (21 previously red) all pass. `W07_3_Derivation` passes today and needs its
change only once the golden changes (as D-0132 says).

`python3 -I scripts/testlock.py verify` after the change: output identical to the parent's (the same 62
pre-existing problems; none mine). No path under `Tests/`, `scripts/` or `Spikes/` is changed by this lane.

### Step 5: the apps' sources

- `gikh verify Examples`: `verified 47 files: no problems`.
- `gikh to-english Examples/<app>/Sources -o <scratch>`: all five exit 0, "0 ambiguous places", and each output
  is byte for byte identical (`diff -r`) to the main checkout's `.mode-a/<app>/Sources`.
- `gikh to-hybrid Examples/<app>/Sources -o <scratch>`, new tool against the tool of the parent: **identical for
  all five apps** (`diff -r` empty). Expected: the two tasks change the wrapper library, not the Mode C text;
  the Mode C lines call the same wrapper names, and what those wrappers reach is what changed (step 6).

### Step 6: the apps build, and resolution parity

Build checks (`NO_COLOR=1 GIKH_MODE_A_DIR=<main checkout>/.mode-a scripts/check.sh --only <id>`; each run also
prints the three pre-existing `FAIL LOCK*` lines): **W09a.7, W09b.7, W09c.7, W09d.7, W09e.7 PASS** (xcodebuild
with warnings as errors builds the Yiddish texttool and the four `.app`s, Mode C is `gikh to-hybrid`'s).

Parity, BEFORE (parent's tool and library) and AFTER. The full outputs of `sil_parity.py` are under
`evidence/W09/0158-parity/{before,after}/<check>/<app>/` (run with `GIKH_EVIDENCE_OUT`; the "before" in a
scratch copy of the workspace with the parent's generator and library):

| check | before | after | lines gone (all of class STATIC-ON-CONCRETE, task 0157) | new |
|---|---|---|---|---|
| W09a.11 cli | 15 | 13 | Commands:154 (`FormatStyle.iso8601`), Commands:167 (`ParseStrategy.iso8601`) | none |
| W09b.11 swiftui | 10 | 3 | ContentView:72 (`.bar`), ContentView:95 (`.yellow`), PlateStudioView:61, Styling:57 (`.white`), RecipeDetailView:20, 57, 100 (`.secondary`) | none |
| W09c.11 charts | 23 | 11 | 8 × `.secondary`/`.primary`, HeatMapScreen:18 (`.white`), ComparisonScreen:37, HeatMapScreen:24, TrendsScreen:52 (`.dateTime`) | none |
| W09d.11 swiftdata | 8 | 1 | `.red` ×3, `.secondary` ×2, `.yellow`, Models:75 (`.dateTime`) | none |
| W09e.11 viewer | 8 | 8 | none (output identical) | none |
| W09b.12 swiftui | 2 | 2 | none (output identical) | none |

Task 0158's one line, cli `TextStatistics:72`, stays, as D-0132 item 10 foresaw: before, Mode C referenced
`Dictionary.subscript.getter` and the wrapper's getter closure; after, only
`implicit closure #1 in (extension):Dictionary.subscript.modify`, the closure through which the wrapper passes
its `@autoclosure` on. A tolerance in `sil_parity.py` (task 0160) is needed to clear it.
No `ShapeStyle`, `FormatStyle` or `ParseStrategy` line is left in any of the five apps.

### Step 7: the other checks that read the generated library

`scripts/check.sh --only W07` (all W07 checks), then W07.8 and W07.9 alone, W04.11, W04.12, W09a.10, W09b.10:
**PASS** W07.1, W07.2, W07.3, W07.4, W07.5, W07.6, W07.7, W07.9, W07.10, W07.11, W04.11, W04.12, W09a.10,
W09b.10. (The first `--only W07` run was cut by my own time limit of 500 s during W07.8; its leftover process,
mine, was stopped; W07.8 and W07.9 were then run alone.)

**FAIL W07.8** (a locked check script; not run by the tests author, tests report §7): its "mirror" part reads
each wrapper's forwarded property from the getter's body with the pattern `<base>.<name>` and so cannot read
the 37 new three-statement getters: `cannot read the parameters: 37` (exactly the 37 statics of D-0132 item 1),
and, because the name is not read, the two `@_disfavoredOverload` `ParseStrategy.iso8601` wrappers
(`״יסוד.swift:1020`, `:1031`) lose their reason: `attribute without reason: 2`. Nothing else in the check
fails (the English sample and the five apps' Mode A, compared with and without the library, are clean). There
is no generator form that satisfies both this pattern and the locked `T0157_1` text, which pins the
three-statement form; the check script has to learn the form, which is what D-0132 item 4 says of "the form
check and the derivation".

Proposed lock change: `evidence/W09/0158-proposed-lock-change/w07.8.patch` (3 lines: the property's name is
also read from `let member = [try ][await ]viaProtocol(.E)`). Checked in a scratch copy of the workspace with
the patch applied, `GIKH_MODE_A_DIR` set: **W07.8 PASS**, mirror `0 cannot read the parameters`,
`0 attribute without reason`, the five apps compared. (In the scratch copy, which has no `.git`, the runner
adds "this check changed files in the working tree": its fingerprint needs git; the same line appears for any
check run there.) Static functions in such an extension (none generated today) are not covered by the patch;
the check would report them loudly as "cannot read the parameters".

W07.8 was not run at the parent; that it passed there is inferred from the offenders being exactly the new
getters.

### Final builds

`swift build`: `Build complete!`; `swift build -Xswiftc -warnings-as-errors`: `Build complete!`, no warning.

## Summary of the proposed lock changes (`evidence/W09/0158-proposed-lock-change/`, none applied)

| patch | locked files | why |
|---|---|---|
| `w07.patch` | `Tests/Fixtures/W07/expected/״קיט/״קיט.swift`, `W07_3_Derivation.swift`, `W07_4_Words.swift`, `W07_8_Mutability.swift` | the `_modify` accessor (D-0132 "the lock change ahead") |
| `t0151.patch` | `Tests/GikhCoreTests/T0151_1_TypeImports.swift` | the `_modify` accessor; not foreseen in D-0132 |
| `w07.8.patch` | `scripts/checks/W07.8.sh` | the check reads the `viaProtocol` getter; not foreseen in D-0132 |

With `w07.patch` and `t0151.patch` applied the 8 failing tests pass (141 W07/T0151 tests checked); with
`w07.8.patch` applied W07.8 passes. A commit applying the test patches touches only `Tests/`; the script patch
only `scripts/`.

## Choices for DECISIONS.md

1. The prototype of the tests report was taken as is (no adaptation was needed after task 0156's merge); the
   regenerated library equals the tests report's regeneration in every per-file count.
2. Two lock changes beyond the four W07 files D-0132 named: `T0151_1_TypeImports.swift` (a fixture field that is
   not type-corrected gets `_modify`, as item 6 says) and `scripts/checks/W07.8.sh` (the mirror reader learns
   item 1's getter, as item 4 says of the form check and the derivation). Proposed, not applied.
3. `TextStatistics:72` (cli) stays in W09a.11 as item 10 foresaw; the tolerance belongs to task 0160.

## Not verified, failed, incidents

- FAILED: W07.8 until `w07.8.patch` is applied (above). The 8 tests above until `w07.patch` and `t0151.patch` are applied.
- Not run: the GUI checks (by instruction); the whole `scripts/check.sh`; `gikh bridge --generate --check`
  separately (the committed library is the generator's own output of this run).
- Pre-existing, not mine: `testlock.py verify` reports 62 problems at the parent and after (same output).
- No command was refused by the permission system. No unexplained failure (nothing under `evidence/spurious/`).
