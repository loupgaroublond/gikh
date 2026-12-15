# Task 0201: the move to macOS SDK 27.3 (D-0154): report

One lane, in the jj workspace `.worktrees/sdk273`, on top of `attempt-003` (`7313e15c`). Nothing is
pushed, no bookmark is moved, the lock is **not** updated.

## Summary

- **The 27.3 interfaces change nothing in what the wrapper library wraps.** The SwiftUI and
  SwiftUICore interface files are the same declarations in another order. The generated library
  of 27.3 is the library of 27.2 with eight blocks of one file in another order; the manifest
  differs in `sdkVersion` and in 65 recorded line numbers.
- **No overload was re-marked.** The "23 overloads" of W07.9 were stale line numbers.
- **No Yiddish call of the five apps resolves to another overload** as far as this was tested
  (see "What is not verified").
- **Of the ten failures, four are the SDK** (W07.1, W07.9, W08.1 directly; W08.4 with a defect of
  `gikh bridge` on top) **and five are not** (W09a.10 to W09e.10: a stale build after the spelling
  pass, met because the check runs before the build check).
- **The three regenerated files were already in `7313e15c`.** This lane regenerated only the W08.1
  goldens' pinned inputs (30 locked files, a proposed lock change).
- **Two defects found, not fixed** (below): `gikh bridge --generate` accepts unknown options and
  writes; W09x.10 runs before W09x.7.

## The cause of each failure

Each check was run in the workspace with
`NO_COLOR=1 GIKH_MODE_A_DIR=<main checkout>/.mode-a scripts/check.sh --only <ID>`.

| Check | Cause | SDK? |
|---|---|---|
| W07.1 | The committed manifest, `CompiledBibliotek.swift` and `״גיך־ו״י.swift` were those of 27.2. The generator copies each original's interface line and writes members in interface order; 27.3 orders the SwiftUI and SwiftUICore interfaces differently. | yes |
| W07.9 | The manifest's recorded lines pointed into the 27.3 interface text at other declarations. All 25 `disfavored-original` entries are still marked `@_disfavoredOverload` in 27.3, at their new lines. | yes (line numbers only) |
| W08.1 | Only its guard: the goldens' `manifest.yaml` pinned `sdkVersion: "27.2"`. With the old pinned inputs, `gikh scan` under 27.3 prints all 15 outputs byte for byte as the goldens. | yes (the version string only) |
| W08.4 | Two things. The generated files were stale (the SDK). And the check's probe `gikh bridge --generate --no-such-option` is not refused: it runs the whole generation **and writes it**. With stale files that changes the tree under the check, which then says "the copy … does not hold the same generated files" and "this check changed files in the working tree". | partly; the rest is defect 1 |
| W09a.10 to W09e.10 | The check compares its own Mode C with the Mode C in `Examples/<app>/.build/DerivedData`, which only W09x.7 rebuilds. `W09x.10` sorts and runs before `W09x.7`. The spelling pass changed every app's `.gikh` (`a70e283f`), so the first run after it met the build from before. | no |

Evidence for each row:

- **W07.1, W07.9**: both pass at `7313e15c`, which holds the regenerated files. The 27.2 and the
  27.3 manifest are equal once `line:` values are removed, apart from `sdkVersion`
  (`evidence/W09/0201-manifest-line-moves.tsv`: the 65 moved lines, 59 in SwiftUI, 6 in
  SwiftUICore; the offsets run from -26352 to +21781, so whole blocks moved).
- **W08.1**: a copy of the check's scan step run with the old fixtures under 27.3: 15 of 15 outputs
  equal. After the regeneration the 15 outputs are again unchanged.
- **W08.4**: in the main checkout the three generated files have the modification time
  02:06:59 and `W08.4.log` 02:07:01 (the check before it ended 02:03:47; the failing line of the
  script comes seconds after the probe). In the workspace the same run left the generated files
  with a new modification time and the same bytes, and `ps` showed the probe running for minutes.
  `bridgeCommand` in `Sources/gikh/BridgeCommand.swift` looks only for `--check` after
  `--generate`. So the three files in `7313e15c` were most likely written by this probe, not by a
  deliberate run. They are what the generator makes (W07.1 passes).
- **W09x.10**: in the workspace all five pass under 27.3, both with no build present (the
  comparison is skipped) and after a fresh W09x.7. In the full run `W09a.10` is listed before
  `W09a.7`, which passed and rebuilt. The Mode C does not depend on the SDK change: the manifest is
  the same but for line numbers. That the old build predated the spelling pass is an inference: the
  old `DerivedData` is gone.

## What 27.3 changed in the interfaces

Xcode with 27.2 is no longer on this Mac, so there is no 27.2 interface text to compare. The
comparison rests on three things that survived:

1. the manifest of 27.2 (commit `576f4e69`) against that of 27.3;
2. the generated library of 27.2 against that of 27.3;
3. the symbol graphs of both SDKs, cached by `gikh scan` in the main checkout's
   `.build/gikh/symbolgraphs/{27.2,27.3}` (18 modules each). The diff is
   `evidence/W09/0201-symbolgraph-diff-27.2-27.3.txt`, made by `evidence/W09/0201-sgdiff.py
   <symbolgraphs dir> <out>`.

The toolchain moved too: Swift 6.4.2 to 6.4.4. Symbol-graph differences can be the extractor's.

**Re-marked: none found.** The same 25 `disfavored-original` entries (Button 2, DragGesture 1,
ForEach 6, Group 5, LabeledContent 2, Section 5, SpatialTapGesture 1, WindowGroup 3), with the same
siblings and shapes; W07.9 finds each marked in 27.3. Old and new lines:
`evidence/W09/0201-disfavored-original-lines.tsv`. The 90 `@_disfavoredOverload` wrappers of
`״גיך־ו״י.swift` are the same 90.

**Removed: none** (52131 symbols in 27.2, all present in 27.3).

**Added: 34 in the SDK** (and 40 in ArgumentParser, see below):

| Module | Added |
|---|---|
| SwiftUI | `ScrollGestureAxisLock` (7 symbols), `ToolbarContainerBehavior` (5) |
| SwiftUI, on `View` | `scrollGestureAxisLock(_:)`, `toolbarContainerBehavior(_:)`, `directTouchSystemGesturesDisabled(_:)`, and four `draggable` overloads for `Transferable & Identifiable` items: `draggable(_:)`, `draggable(_:preview:)`, `draggable(_:containerNamespace:)`, `draggable(_:containerNamespace:preview:)` |
| Foundation | `URLSessionTaskMetrics.EarlyDataStatus` (5), `URLSessionTaskTransactionMetrics.earlyDataStatus`, `NSGrammaticalCase.instrumental`, `Morphology.GrammaticalCase.instrumental`, `possessorMorphology` (6 symbols) |
| AppKit | `NSWindow.disablesDirectTouchSystemGestures` |

**Changed: 16 declarations**

- Foundation: 12 properties of `AttributeScopes.FoundationAttributes` (`morphology`, `inflect`,
  `presentationIntent` and nine more) are `var … { get }` in an extension instead of `let`.
- SwiftUICore: `ArrangementViewStyleConfiguration.Primary` and `.Secondary` are `nonisolated`
  instead of `@MainActor @preconcurrency`.
- AppKit: `NSTextField.borderShape` is introduced in macOS 26.1 instead of 26.0;
  `init(pasteboardPropertyList:ofType:)` is listed under `NSAttributedString` instead of `NSString`.

**ArgumentParser: 40 symbols more, not the SDK.** The package is the same (1.8.2) and its interface
is the committed `bibliotek/interfaces/ArgumentParser.swiftinterface`. All 40 are implicit members
(`==`, `hash(into:)`, `hashValue`, literal-type aliases). I take it for the 6.4.4 extractor; not
traced further.

**Order.** The SwiftUI and SwiftUICore interface files hold their declarations in another order.
This is the only change the generator sees.

### What that means for the wrappers

- None of the added or changed declarations is in `bibliotek/selection.yaml` or in the manifest.
  No family the library wraps gained a member: the `unwrappedOverloads` and `incompleteFamilies`
  sections are the same.
- `״גיך־ו״י.swift`: the same 1029 (extension, member) pairs; 8 of 435 blocks stand elsewhere. For
  example the two `אָנפֿילן` and the two `קנעפּל־סטיל` overloads swapped places. The other twelve
  module files are unchanged.
- `CompiledBibliotek.swift` embeds the manifest: the same 66 lines differ.

### What that means for the five apps' Mode C

- **Nothing changes.** Mode C is made from the `.gikh` files, the lexicon and the manifest's names;
  none of those changed with the SDK. `Examples/` has no change after five fresh builds.
- **Overload changes: none found.** The apps use none of the added or changed declarations (no
  `draggable`, the only family that gained overloads). W07.9 passes under 27.3: 28 SDK pairs and 7
  fixture pairs resolve to the wrapper of the declaration their English twin resolves to.

## Regenerated files

- **Already in `7313e15c`, verified here, not changed by this lane:** `bibliotek/manifest.yaml`,
  `Sources/GikhCore/Generated/CompiledBibliotek.swift`, `Sources/ביבליאָטעק/״גיך־ו״י/״גיך־ו״י.swift`.
  `gikh bridge --generate --check` finds them current (W07.1, W08.4). The other compiled tables
  (`CompiledKeywordTable`, `CompiledSpellingTable`, `CompiledLexiconText`) come from the lexicon,
  not the SDK.
- **By this lane:** the W08.1 goldens, below.
- **The apps' generated files:** no change.
- **Hand-maintained configuration:** no edit. `bibliotek/config.yaml`, `selection.yaml` and
  `macros-and-selectors.yaml` record no fact of the SDK that 27.3 changed. The
  `disfavored-original` list is generated (it is part of the manifest).
- **Documents:** `docs/bibliotek-generator.md`, two sentences that name today's SDK now say 27.3.
  The other mentions of 27.2 in the documents and in `scripts/checks/W07.9.sh` describe what was
  observed then and are left.

## Locked files changed (proposed lock change, not re-locked)

One commit, `Tests/` only. Command:

```
GIKH_MODE_A_DIR=<main checkout>/.mode-a scripts/w08-goldens.sh --replace
```

30 files: for each of `cli`, `swiftui`, `charts`, `swiftdata`, `viewer` under
`Tests/Fixtures/W08/apps/<app>/`:

| File | Reason |
|---|---|
| `manifest.yaml` | the copy of `bibliotek/manifest.yaml`: `sdkVersion: "27.3"`, which W08.1's guard reads, and everything since the last regeneration (`6690159b`) |
| `config.yaml`, `macros-and-selectors.yaml` | the copies of the current files (the keys of tasks 0156 and 0168, the respelled names) |
| `lexicon/canonical.yaml`, `lexicon/suggested.yaml`, `lexicon/candidates.yaml` | the copies of the current lexicon (the spelling pass) |

The script always copies all seven inputs, so the change carries more than the SDK. **No expected
output changed**: `scan.table.txt`, `scan.yaml`, `scan.diff`, `selection.yaml`, `sources.sha256`
and `anchors.txt` of all five apps are byte-identical. Every pinned copy now equals its original.

`python3 -I scripts/testlock.py verify` reports these 30 files and the known problem about commit
`ab3683480`, nothing else. No check and no test was edited.

## Defects found, not fixed

1. **`gikh bridge --generate <unknown option>` runs and writes.** Only `--check` is looked for.
   W08.4's probe relies on a refusal. Effect: every run of W08.4 rewrites the library in the
   working tree (same bytes when it is current; a silent regeneration when it is not, as on
   2026-12-15). Fix: refuse unknown options before generating (exit 64 as the other commands).
2. **W09x.10 runs before W09x.7** and compares against whatever build is lying there. After any
   change to an app's Mode C the first full run fails `.10` for each app and the second passes.
3. **For the record, not new:** W09a.11 fails in the workspace as in the full run (15 lines). The
   spelling report lists `.11` of all five apps as failing before the SDK moved. Not traced here.

## Where scripts depend on `xcrun` without `--sdk macosx`

Nowhere for the SDK version or path: `scripts/w08-goldens.sh`, `scripts/checks/W08.1.sh` and the
CLI all pass `--sdk macosx`. Several checks compile with a bare `xcrun swiftc` (W04.6, W04.7,
W04.9, W07.8, W07.9, W07.10 among them); on this Mac that driver passes the Xcode 27.3 SDK
(`swiftc -v`), although `xcrun --show-sdk-path` names the Command Line Tools SDK (27.0) and
`xcrun --show-sdk-version` fails.

## Verified (in the workspace, SDK 27.3, Swift 6.4.4)

- `scripts/check.sh --only`: W07.1, W07.9, W08.4 PASS at `7313e15c`; W08.1, W09a.10 to W09e.10
  (and W09a.7 to W09e.7) PASS with the goldens commit on top. The LOCK lines fail as expected.
- `swift build`: complete.
- `swift test`: 1126 tests in 162 suites; 21 tests fail, 76 issues, all in the seven suites
  `T0157_1` to `T0157_4` and `T0158_1` to `T0158_3`.
- `gikh verify Examples`: "verified 47 files: no problems".

## What is not verified

- **Declarations outside the library's selection** may have been re-marked
  (`@_disfavoredOverload`, default arguments) without this report seeing it: the symbol graphs do
  not carry those, and the 27.2 text is gone. For what the library wraps or records as a gap, the
  equal manifests and wrappers do show it.
- **W07.1, W07.9 and W08.4 were not rerun after the goldens commit.** That commit changes only
  fixtures of W08.1.
- **The other 35 failures of the full run** (W00.3, W00.7, the GUI checks, W09x.2, .3, .8, .9, .11,
  .12, W09e.5) were not looked at, except W09a.11 as said.
- **No GUI check was run.**
