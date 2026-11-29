# W07 tests: amendment 1 (D-0044) report (tests-w07)

Workspace: `/Users/yankee/Documents/Projects/gikh/.worktrees/w07-tests` (rebased by the
orchestrator). I only touched my own files (`Tests/Fixtures/W07/**`, `Tests/GikhCoreTests/W07*.swift`).
I ran no jj or git command that writes; `git log` and `git diff` were run read-only.

## Files added and changed (this round)

| | Files |
|---|---|
| Fixtures changed (2) | `Tests/Fixtures/W07/lexicon/suggested.yaml`, `Tests/Fixtures/W07/selection.yaml` |
| Fixtures added (6) | `Tests/Fixtures/W07/pile/Pile.swiftinterface`, `pile/config.yaml`, `pile/selection.yaml`, `pile/expected/״הויפן/״הויפן.swift`, `pile/expected/ביבליאטעק/ביבליאטעק.swift`, `pile/expected/manifest.yaml` |
| Swift added (1) | `Tests/GikhCoreTests/W07_4_Senses.swift` |
| Swift changed (9) | `W07Support.swift`, `W07_0_Loaders.swift`, `W07_1_Reader.swift`, `W07_1_Generate.swift`, `W07_1_Forms.swift`, `W07_3_Derivation.swift`, `W07_5_Coverage.swift`, plus `W07_4_Words.swift` and `W07_7_SDKDiff.swift` (only the helper rename below) |
| Unchanged | `W07_2_ModuleNames.swift`, `W07_6_MacrosAndSelectors.swift` and the other 12 fixtures |

All W07 files: 20 fixtures and 12 Swift files, 32 in total.

**Helper rename (needed to compile):** the W05 tests that are now in the tree define a global
`expectBytes(_:_:_:sourceLocation:)` with the same signature as my W07 helper, which made the
calls ambiguous. I renamed my helper to `expectW07Bytes` in every W07 file (`perl -pi`,
whole-word only). Nothing else in those files changed.

## Counts (`swift test list`; a parameterized function counts once)

| Suite | Before | Now |
|---|---|---|
| W07_0_Loaders | 7 | 10 |
| W07_1_Forms | 4 | 5 |
| W07_1_Generate | 4 | 5 |
| W07_1_Reader | 3 | 4 |
| W07_2_ModuleNames | 3 | 3 |
| W07_3_Derivation | 8 | 9 |
| W07_4_Senses (new) | – | 6 |
| W07_4_Words | 6 | 6 |
| W07_5_Coverage | 5 | 7 |
| W07_6_MacrosAndSelectors | 8 | 8 |
| W07_7_SDKDiff | 4 | 4 |
| **Total** | 52 | **67** |

## Build and regression evidence

- `NO_COLOR=1 swift build --build-tests -Xswiftc -warnings-as-errors`: `Build complete!`, no
  warning.
- `NO_COLOR=1 swift test --skip '\.W07_'`: `Test run with 333 tests in 33 suites passed`.
- The W07 suites were not run.
- `python3 -I scripts/testlock.py verify --tree-only`: "file is not locked" for exactly the 32 W07
  files (20 fixtures, 12 Swift files) and no other problem.

## How the new and changed fixtures were verified

1. **Generated, not retyped.** I extended `tmp/w07-tests/gen.py` with the six `pile/` blocks of
   amended TP §1.12; it skips the reference-only `Pile.swift` block. I ran it into a scratch
   directory first. `diff -r` against the existing fixtures found exactly the two changes of
   amendment §5.1:
   - `suggested.yaml`: the `reset` line became the `restore` and `restart` lines, and the four
     `pile`/`stack`/`queue`/`top` lines were added after `sort`;
   - `selection.yaml`: line 11 gained `senses: {reset: restore}`.

   Apart from those two files and the new `pile/`, everything was identical. After copying, the
   generated tree and the fixture tree are identical.
2. **Scratch cross-check (`cmp`): all identical.**
   - Every fixture against `tmp/w07/testfix2/`: all 14 top-level files, all 3 lexicon files, the
     `pile/` interface, config, selection, wrapper, umbrella and manifest.
   - `pile/Pile.swiftinterface` against `tmp/w07/pile/Pile.swiftinterface` (the real `swiftc`
     output).
   - The `pile/` wrapper and umbrella against `tmp/w07/pile/gen/wrapper.swift` and
     `umbrella.swift` (the files E-A4 compiled).

   I found no difference between the plan and the scratch files.
3. **Scalar audit of all 20 fixtures:** only `\n`, printable ASCII, U+05D0–U+05EA, U+05F4 and
   U+05BE; no CR or tab; each ends in exactly one `\n`. No `\u` followed by four hex digits
   anywhere, in the fixtures or in the W07 Swift files.
4. **swift-syntax 604** (the designer's `probe`): 0 diagnostics for `pile/Pile.swiftinterface`
   and both `pile/` expected Swift files.
5. **`gikh lexicon --check Tests/Fixtures/W07/lexicon`:** "33 entries, 0 candidates, no
   conflicts".
6. **Line numbers checked against the files:**
   - Pile interface: `top()` on line 14, `Stack` on 16–18, `Queue` on 20–22, the conformance on
     line 24.
   - Pile wrapper: import on 4, typealiases on 7 and 9, extensions on 11 and 17, members on 12
     and 18.
   - Kit wrapper: lines 42–47 are the `אפשטעל` block and line 43 is its `func` line.
   - Manifest: line 25 is the `reset(to:)` entry.

## §5.2 items

1. **`W07_0_Loaders.theFixtureSelectionLoadsInFileOrder`:** `fp(SelectedSymbol)` now includes
   `senses`, rendered sorted by scalars. The expected list gives item 9 (line 11)
   `["reset": "restore"]` and every other item `[:]` (`W07.selectedSenses`). The new test
   `onlyItemNineOfTheFixtureSelectionChoosesASense` asserts this explicitly.
2. **`selectionErrorsAreThrownWithTheirLocations`:** it never asserted that `senses` is rejected.
   Its "extra key" case uses a top-level `extra` key, which is still an error, so no change was
   needed. The per-item rule (an item has `namespace`, `english` and optionally `senses`) is
   tested by the new item-level `extra` case.
3. **Tests that expect no ambiguity:** the standard run, `missingWords` (only `frobnicate`),
   `W07_4`'s `slot` and `value` variants, `W07_5`'s counts and errors, and `W07_1_Generate`'s
   reversed selection all load `selection.yaml` (or modify it by inserting or replacing other
   lines), so they keep line 11's `senses`. No W07 test builds a selection from scratch without
   it. The `value` variant replaces the `value` line, which still exists unchanged, and the
   `slot` line also still exists. So no change was needed.
4. **`W07_4_Words` lexicon-check over the manifest and dictionary 5:** unchanged.

## §5.3: the new tests

- **`W07_0_Loaders`:** three new tests.
  - `onlyItemNineOfTheFixtureSelectionChoosesASense`.
  - `sensesAreParsedAsAMappingOfWordsToSenseTags`: `{set: collection, URL: web}` gives the
    mapping, and `{}` gives `[:]`.
  - `senseErrorsAreThrownAtTheItemsLine`, with four cases:
    - `.malformed(t.yaml:3, "senses", "mapping")`;
    - `"not an English word"`;
    - `"empty"`;
    - item-level `extra` → `unknownKey`.
- **`W07_1_Reader.membersOfAnUnderscoredProtocolAreProjectedOntoEachConformer`:** the eight
  declarations of TP §3.1, with module `Pile`.
- **`W07_1_Generate.thePileRunWritesTheExpectedFilesAndManifestByteForByte`:** two files (paths
  compared by scalars, texts by bytes) and the manifest text.
- **`W07_1_Forms.thePileExpectedFilesHaveNoViolation`.**
- **`W07_3_Derivation.derivationFromThePileExpectedSourcesEqualsThePileManifest`:** five triples,
  equal to the manifest's `dictionaryEntries`; locations; and `NameMap` accepts them.
- **`W07_4_Senses`** (new suite, six tests):
  - the standard run applies `restore`;
  - `restart` changes only wrapper line 43 and manifest line 25 (the umbrella is unchanged);
  - with no choice: the full `unwrapped` list (ambiguous `reset(to:)` after `old`), the wrapper
    without lines 42–47, and the two `missingWords` items with `senses: ["restore", "restart"]`;
  - `rewind` → `unknownSense`;
  - `frob` → `senseForUnusedWord`;
  - `{to: restore}` → `unknownSense(word: "to")`.
- **`W07_5_Coverage`:** two new tests. `requirementFallbacks` of the standard run is exactly the
  one `Kit.Shape area` entry (compared with W04Support's `fp(FallbackEntry)`); for the `pile/`
  run it is `[]`.

## Ambiguities and the readings chosen

1. **Pile derivation lines.** TP §3.1 says the derived pile entries are at "line 4, then lines
   7, 9, 11, 17". Lines 11 and 17 of `pile/expected/״הויפן/״הויפן.swift` are the
   `extension Pile::Queue {` and `extension Pile::Stack {` lines; the members are on 12 and 18.
   - BG §9.4 says "Each entry's location is its declaration's line".
   - TP §5.1 does the same for Kit: `Label` at 20, inside the extension that opens on 19; and
     `count(of:)` at 24, its first attribute, inside the extension that opens on 23.

   **I assert 4, 7, 9, 12, 18**, the reading consistent with BG and the Kit test. The designer
   should confirm or correct this before locking.
2. **`SelectedSymbol.senses` comparison:** rendered with keys sorted by scalars, so dictionary
   order does not matter.
3. **`missingWords` with no choice:** asserts `senses: ["restore", "restart"]` in lexicon order,
   per the `BibliotekMissingWord.senses` doc comment and TP §6.1.
4. **`noChoice…` wrapper bytes:** I also assert `files.count == 2`. The umbrella is not compared
   in that case; it is compared in the `restart` case.
5. **`W07_4_Senses.theStandardRunAppliesTheChosenSense`** repeats `W07_1_Generate`'s wrapper and
   manifest comparisons, as TP §6.1 lists it as a sense case of its own.
6. The earlier report's readings still stand.

## The deferred test (TP §8.1 "B→C applies it", with amendment 1): STILL DEFERRED

In this workspace, `Sources/GikhCore/ModeC.swift` still declares only
`ModeCDictionaries(keywords: KeywordTable, fallbacks: FallbackTable)`. B→C has no input for
dictionary 2 (the `#module` rewrite of `import ״קיט` → `import _קיט`, and `arguments: english`)
or dictionary 5 (macros and the selector). `BToC.transpile`, `SourceMap`, `CToB.transpile` and
`ModeBFormatter.format` exist and are used below.

**Missing declaration (exact):** the stored properties on `ModeCDictionaries` that carry
dictionary 2 and dictionary 5 into B→C, with defaults. `docs/b-to-c.md` §7 names "a `macros`
property"; for dictionary 2 the source assumes the manifest. Assumed spelling:

```swift
public var bibliotek: BibliotekManifest? = nil                // dictionary 2 (BG §16.1)
public var macros: [MacroSelectorDictionary.Entry] = []      // dictionary 5 (b-to-c.md §7)
public init(keywords: KeywordTable, fallbacks: FallbackTable,
            bibliotek: BibliotekManifest? = nil, macros: [MacroSelectorDictionary.Entry] = [])
```

If W07's implementation names them differently, only the `ModeCDictionaries(...)` call below
changes. That is an adaptation to record, not a change to what is asserted.

Complete source for the second batch. It is written as an extension so it can live in a new file
`Tests/GikhCoreTests/W07_6_BToC.swift`, which keeps `W07_6_MacrosAndSelectors.swift` locked as it
is; the suite name still matches `\.W07_6_`.

```swift
// W07.6 (second batch): dictionary 5 applied by B→C, its source-map entries and the C→B round
// trip. Plan: docs/w07-test-plan.md section 8.1 (with amendment 1). Fixtures: Tests/Fixtures/W07/
// w07-6.gikh, w07-6.expected, expected/manifest.yaml, macros-and-selectors.yaml; the keyword
// table of Tests/Fixtures/W03/lexicon.

import Testing
import GikhCore

@Suite struct W07_6_BToC {

    static let gikhPath = "/fixtures/w07-6.gikh"

    static func dictionaries() throws -> ModeCDictionaries {
        ModeCDictionaries(
            keywords: try W03.table(),
            fallbacks: try FallbackTable(entries: []),
            bibliotek: try W07.expectedManifest(),   // ASSUMED: dictionary 2 (W07)
            macros: try W07.dictionary5())           // ASSUMED: dictionary 5 (W07)
    }

    static func transpile() throws -> ModeCFile {
        try BToC.transpile(try W07.text("w07-6.gikh"), gikhPath: gikhPath, dictionaries: try dictionaries())
    }

    /// The Mode C code lines: every line except W04's `#sourceLocation` directive lines.
    static func codeLines(_ text: String) -> [String] {
        W07.lines(text).filter { !scalars($0).starts(with: scalars("#sourceLocation(")) }
    }

    @Test func dictionariesTwoAndFiveMergeIntoOneStrictMap() throws {
        let entries = try W07.expectedManifest().dictionaryEntries + W07.dictionary5().map(\.entry)
        #expect(thrownError { try NameMap(entries: entries) } == nil)
    }

    @Test func bToCWritesTheExpectedModeCCodeLines() throws {
        let file = try Self.transpile()
        let got = Self.codeLines(file.text)
        let expected = W07.lines(try W07.text("w07-6.expected"))
        #expect(got.count == expected.count, "line count \(got.count)")
        for (index, pair) in zip(got, expected).enumerated() {
            expectScalars(pair.0, pair.1, "Mode C code line \(index + 1)")
        }
    }

    @Test func theModuleAndFallbackSourceMapEntriesAreExactlyTheSeven() throws {
        let file = try Self.transpile()
        let rows: [(Int, Int, Int, Int, SourceMapEntryKind, String, String)] = [
            (2, 8, 1, 9, .module, "_קיט", "\u{05F4}קיט"),
            (3, 2, 2, 2, .fallback, "Model", "\u{05F4}מאדעל"),
            (4, 6, 3, 6, .fallback, "Query", "\u{05F4}פראגע"),
            (4, 12, 3, 13, .fallback, "sort", "סארטיר"),
            (7, 11, 6, 10, .fallback, "Predicate", "\u{05F4}פרעדיקאט"),
            (7, 47, 6, 37, .fallback, "value", "ווערט"),
            (8, 31, 7, 25, .fallback, "load", "לאד"),
        ]
        let expected = rows.map {
            SourceMapEntry(
                kind: $0.4, swiftLine: $0.0, swiftColumn: $0.1, gikhLine: $0.2, gikhColumn: $0.3,
                swiftText: $0.5, gikhText: $0.6)
        }
        let got = file.sourceMap.entries.filter { $0.kind == .module || $0.kind == .fallback }
        #expect(got.map { fp($0) } == expected.map { fp($0) })
    }

    @Test func cToBGivesBackTheModeBText() throws {
        let file = try Self.transpile()
        let back = try CToB.transpile(file.text, sourceMap: file.sourceMap, keywords: try W03.table())
        // The fixture has no bidi markers: compare after both texts went through fmt's annotator.
        let original = try ModeBFormatter.format(try W07.text("w07-6.gikh"), spellings: .none).text
        let roundTrip = try ModeBFormatter.format(back, spellings: .none).text
        expectScalars(roundTrip, original, "C→B of B→C")
        expectW07Bytes(roundTrip, original, "C→B of B→C")
    }
}
```

Notes for whoever adds it:
1. `fp(SourceMapEntry)` comes from W04Support (locked) and renders the entry's texts by scalars.
2. `FallbackTable(entries: [])` is the empty table (`Fallbacks.swift`). If W07 wires
   `manifest.requirementFallbacks` into the table automatically, use
   `try FallbackTable(entries: manifest.requirementFallbacks)` instead: it changes nothing in
   `w07-6.gikh`, which declares no conformance.
3. The plan's statement that the implicit stdlib import is no longer a Mode C line (BG §16.1 item
   3, amendment) means the `#sourceLocation` filter is enough.

## shasum -a 256 of every W07 file under Tests/ (replaces the earlier list)

```
1bf8064bcbc1f9e7cbc9c1765c466943ecefe38a0381bfb113a1cdd0057cecd3  Tests/Fixtures/W07/Kit-v2.swiftinterface
c7fb5d733278a846bdb3c7fbb6899a0a3817c85168176ba14cce8b27fcc454a1  Tests/Fixtures/W07/Kit.swiftinterface
2026a3c79c66353ce76582da8b2602460359cb6626f5d8feb3125d04b3cbc1cc  Tests/Fixtures/W07/config.yaml
0c1ccf54fe67d1b8658ebb299585f63059bfa9d96533a2ebb553cea135356b22  Tests/Fixtures/W07/expected/manifest.yaml
e3a1cd40f17d4a8d6140ea7f6128973c74abe1d8d68c10f86fde5ca85a1001da  Tests/Fixtures/W07/expected/ביבליאטעק/ביבליאטעק.swift
277bf165dace6f5223b61adb360b6663164d2e74eff0429fed85299a83be6f6a  Tests/Fixtures/W07/expected/״קיט/״קיט.swift
3e86f7d934eeda31d28682070ff1fba84cb41d7272af65b6d9b271a0fc9350fb  Tests/Fixtures/W07/forms-bad.swift
8e531f5483f05c726e77c36295616a239fef2ad4baf3de4f9ab930ae30a5b5f2  Tests/Fixtures/W07/lexicon/candidates.yaml
4d5e0377fd3aa0ebd3a47bee04bbdb20213aaaa583ddcd4b75961b1be5c163c3  Tests/Fixtures/W07/lexicon/canonical.yaml
8dc6adaa96c299c6b3f9eb045a23f77f038d42395bcdd80950e5e026e8d1447b  Tests/Fixtures/W07/lexicon/suggested.yaml
159b8f97cd55e99fd61fd29621d9ec19012ab5054990efa5b45fbd53a2fc4fdf  Tests/Fixtures/W07/macros-and-selectors.yaml
0f8e3b7c42e7b1eeb7ec4426401db8b5c6dd363eca4ac01946de0249c9db4f27  Tests/Fixtures/W07/pile/Pile.swiftinterface
a346bd05e0672452121c66831fcb34ca50f2485f476dc244d2277487bdfeb118  Tests/Fixtures/W07/pile/config.yaml
58b0bd97124e5e55652d61ba3f2ab5e4563d5e654552aca9cdf497b02d0b8779  Tests/Fixtures/W07/pile/expected/manifest.yaml
8091523d9bb778831a70c34fdd79cad7663f15de01393adb8a5fad443dd94f77  Tests/Fixtures/W07/pile/expected/ביבליאטעק/ביבליאטעק.swift
9229fc538daa0b0ee3ec3ac3a3944600e6c45412c49be63111f85228dd11dd34  Tests/Fixtures/W07/pile/expected/״הויפן/״הויפן.swift
72f6ed685b718fd4cf79f06d2b28efd93e5ddd177a7eb2b131855aa0853048ae  Tests/Fixtures/W07/pile/selection.yaml
cb094026d776a75fb18e0bfacbe5d71edafb917ed16a7961af9755f8e158cf6c  Tests/Fixtures/W07/selection.yaml
8bddd4832d9c5cbaa2d8f9e31c5f8d837b1a2e8da917c7c512bf5a09dcda357a  Tests/Fixtures/W07/w07-6.expected
1fa02c991ef3edb4a8cd1fd6363564eac7875b20e18009c35f06f16faf3dd28c  Tests/Fixtures/W07/w07-6.gikh
3199832ec51966cf84038bcca528fff407ed720c075711ef72790dd60025e12e  Tests/GikhCoreTests/W07Support.swift
83cb2b10d2c55124f8aebf0111c7e40f2f9471e20e4df6d5e5517c989c416eb0  Tests/GikhCoreTests/W07_0_Loaders.swift
6ab3a204cf6458d086a715cacc50ccaf36484c439923210438e48196368d52e8  Tests/GikhCoreTests/W07_1_Forms.swift
564322963f8af8848180fa548fa9d2be5102b2ca81b0119e2b92ddac106b5862  Tests/GikhCoreTests/W07_1_Generate.swift
8f69fa2f490792f7102b857e511bb7748543547b9f8da668b61dc890f42b226d  Tests/GikhCoreTests/W07_1_Reader.swift
47b3e284d2323f1e9e1990ad2b98c6dca98bdefccdda2d72952dda049b52dda8  Tests/GikhCoreTests/W07_2_ModuleNames.swift
171d34189d2d6adf4638d0130ae27575873c2a22cb917cb1f86cabe8a544dddf  Tests/GikhCoreTests/W07_3_Derivation.swift
21e1fb02ab59ba6536131e361cb8e36ee6576871a7b5c87c74b6a2bb91efa7d0  Tests/GikhCoreTests/W07_4_Senses.swift
bc96545fa88b6f3f91ab2c0f8a25ae7e6dbd0f910e59e21734bfcec1e3129165  Tests/GikhCoreTests/W07_4_Words.swift
4475958ee2a9fc07285606589d6c30be32baa4d459dd965a59eebb8c59d242d9  Tests/GikhCoreTests/W07_5_Coverage.swift
ad52f9c0b2f1da431e14cb173ab5cd54f30e8e7a5cbcc30560bd7a975f03fd39  Tests/GikhCoreTests/W07_6_MacrosAndSelectors.swift
58272082d076e43fd24cdff48f1885c8655edbdd9252ac5eb279c989bc32e0e3  Tests/GikhCoreTests/W07_7_SDKDiff.swift
```

VERDICT: TESTS AMENDED, ONE DEFERRED
