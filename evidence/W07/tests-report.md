# W07 tests report (tests-w07)

Workspace: `/Users/yankee/Documents/Projects/gikh/.worktrees/w07-tests`. Only new files under `Tests/`
were added; nothing under `Sources/`, `scripts/`, `Spikes/` or any existing `Tests/` file changed.
No jj/git command that writes was run on purpose. One note: I ran `jj status` once (read-only by
intent) to list the added files; jj snapshots the working copy when it does that, so the
workspace's working-copy commit now records the new files. Nothing was committed or described.

## Files added (25)

| Directory | Files |
|---|---|
| `Tests/Fixtures/W07/` | 8: `Kit.swiftinterface`, `Kit-v2.swiftinterface`, `config.yaml`, `selection.yaml`, `forms-bad.swift`, `macros-and-selectors.yaml`, `w07-6.gikh`, `w07-6.expected` |
| `Tests/Fixtures/W07/lexicon/` | 3: `canonical.yaml`, `suggested.yaml`, `candidates.yaml` |
| `Tests/Fixtures/W07/expected/` | 1: `manifest.yaml` |
| `Tests/Fixtures/W07/expected/״קיט/` | 1: `״קיט.swift` |
| `Tests/Fixtures/W07/expected/ביבליאטעק/` | 1: `ביבליאטעק.swift` |
| `Tests/GikhCoreTests/` | 11: `W07Support.swift`, `W07_0_Loaders.swift`, `W07_1_Reader.swift`, `W07_1_Generate.swift`, `W07_1_Forms.swift`, `W07_2_ModuleNames.swift`, `W07_3_Derivation.swift`, `W07_4_Words.swift`, `W07_5_Coverage.swift`, `W07_6_MacrosAndSelectors.swift`, `W07_7_SDKDiff.swift` |

(8 + 3 + 1 + 1 + 1 = 14 fixtures, plus 11 Swift files = 25, matching
`testlock.py verify --tree-only`, which reports exactly these 25 as "file is not locked" and
nothing else.)

## New test functions (`swift test list`; a parameterized function counts once)

| Suite | Functions |
|---|---|
| W07_0_Loaders | 7 |
| W07_1_Reader | 3 |
| W07_1_Generate | 4 |
| W07_1_Forms | 4 (one parameterized over 4 declarations) |
| W07_2_ModuleNames | 3 (one parameterized over 7 names) |
| W07_3_Derivation | 8 |
| W07_4_Words | 6 |
| W07_5_Coverage | 5 |
| W07_6_MacrosAndSelectors | 8 |
| W07_7_SDKDiff | 4 |
| **Total** | **52** |

## Build and regression evidence

- `NO_COLOR=1 swift build --build-tests -Xswiftc -warnings-as-errors`: `Build complete!`, no
  warning, no error.
- `NO_COLOR=1 swift test --skip '\.W04_[1235]_' --skip '\.W07_'`: `Test run with 238 tests in 21
  suites passed`.
- The W07 tests were not run (they hit `fatalError("unimplemented: W07")`).
- `python3 -I scripts/testlock.py verify --tree-only`: 25 problems, all "file is not locked" for
  the 25 new files above.

## How the fixtures were made and verified

1. Generated, not retyped: `tmp/w07-tests/gen.py` (run with `python3 -I`) extracts the 14 fenced
   blocks of plan §1 (between `## 1. Fixtures` and `## 2. Loaders`) in order and writes each as
   its lines joined with `\n` plus one final `\n`. Line counts: Kit 44, Kit-v2 50, wrapper 110,
   umbrella 4, manifest 38, forms-bad 35, selection 25, config 15 (as the plan says where it
   gives counts).
2. Byte-compared (`cmp`) with the designer's scratch files: all 17 comparisons identical:
   `tmp/w07/fixture/Kit.swiftinterface` (the real `swiftc` output), `tmp/w07/fixture/gen/wrapper.swift`
   and `umbrella.swift` (the files compiled in E20), and every file in `tmp/w07/testfix/`
   (Kit, Kit-v2, the 3 lexicon files, config, selection, expected-wrapper, expected-umbrella,
   expected-manifest, forms-bad, macros-and-selectors, w07-6.gikh, w07-6.expected). No
   difference found between plan and scratch files.
3. Scalar audit of every fixture: only `\n`, printable ASCII, U+05D0–U+05EA, U+05F4, U+05BE; no
   CR, no tab; each ends in exactly one `\n`. `grep -c '\\u[0-9A-F]'` finds nothing. `xxd` spot
   check: ״ is `d7 b4`; the umbrella ends `…import _קיט\n` (`5f d7 a7 d7 99 d7 98 0a`).
4. swift-syntax 604 (the designer's `probe` release binary): 0 diagnostics for both interfaces,
   `forms-bad.swift`, and both expected Swift files.
5. `gikh lexicon --check Tests/Fixtures/W07/lexicon`: "28 entries, 0 candidates, no conflicts",
   exit 0.
6. Line numbers the tests rely on were checked against the files: reader lines (§3.1), wrapper
   lines 4/7/…/107 (§5.1) and 48–58 (§6.1), forms-bad lines 4…35 (§3.1), selection lines 3 and
   24, config line 9.
7. The test sources contain only ASCII, Hebrew letters, ״ and ־ (plus `→` in one comment);
   Yiddish with ״ is written `\u{05F4}` in Swift; no four-digit `\u` escape anywhere.

## Ambiguities and the readings chosen

1. **Manifest of the standard run.** §3.1 lists the wrapper and umbrella byte comparisons but
   not the manifest's; §1.8 calls `expected/manifest.yaml` "the manifest, byte for byte". I added
   `W07_1_Generate.theStandardRunsManifestIsTheExpectedManifestByteForByte`.
2. **Manifest loader test (§2)**: besides the round trip and counts (1/18/4), it also asserts
   `sdkVersion == "fixture"`, `inputs == ["Kit.swiftinterface"]` and the umbrella; these follow
   from the fixture and BG §9.1.
3. **Selection loader (§2)**: the plan names the first and last symbols; the test also checks all
   22 in file order with lines 3…24 (one item per line in the fixture).
4. **`interfaceDoesNotParse` label**: the plan writes `<label>`; the test uses
   `"bad.swiftinterface"`.
5. **One-declaration form cases (§3.1)**: only the kind and line 2 are asserted, not the excerpt:
   for `extension Kit::Box { @_transparent public func א() … }` on one line, whether the excerpt is
   the source line or the member's own first line is not settled by BG §11.
6. **Duplicate Yiddish names in derivation (§5.1 case 1)**: only the `GikhError` case and the
   namespace `Kit.Box` are asserted (as the plan says), not which entry is `first`/`second`.
7. **Derivation test sources** (overloads, duplicates): a plain `import Kit` (not `@_exported`)
   on line 1, so they produce no `#module` entry; the overload test expects exactly the one
   `(Kit.Box, count(of:), צאל(פון:))` triple. Members are written one per line, body on the same
   line, as in the plan.
8. **`notAWrapperForm` (§5.1)**: asserts the location `״קיט/forms-bad.swift:4` (the source's own
   label); the description is not asserted.
9. **"Returns no files" on a collision (§5.1)**: `generate` throws, so nothing is returned; the
   test asserts the exact `collision` error.
10. **Missing `slot` (§6.1)**: the expected `unwrapped` list is asserted in full (5 items, the new
    one after `old`), and `files[0]` must equal the expected wrapper minus lines 48–58.
11. **Ambiguous `value` (§6.1)**: for each of `init(value:)`, `value`, `makeBox(value:)`: not an
    entry, and exactly one unwrapped item `ambiguous-words`, fallback `untranslated` (per the
    `UnwrappedReason.ambiguousWords` doc comment), `words: ["value"]`.
12. **`זאכן` manifest edit (§6.1)**: the edited entry is `Kit.Box value`; expected
    `MissingWord(word: "זאכן", usedBy: [that entry with location nil])`.
13. **`frob()` selection (§7.1)**: inserted after line 24, so the location is `selection.yaml:25`.
14. **Dictionary-5 `format character` case**: the YAML line is built in Swift with a raw string
    so the file text holds `"\U0000200F״מאדעל"` (backslash, eight digits). An extra small test
    (`theEscapedFormatCharacterReachesTheLoader`) guards that the Swift literal really contains the
    backslash escape and not U+200F itself.
15. **Dictionary 5 extra**: `macroNamespace.path == "#macro"` is also asserted alongside
    `selectorNamespace(of:)`, and a test that the base one-macro file loads (1 entry), so each
    error row is a single change from a valid file.
16. **SDK diff**: also asserts that `symbols(in:)` does not contain `Kit.Box var old`.

## The deferred test (plan §8.1 "B→C applies it")

Fixtures `w07-6.gikh` and `w07-6.expected` are written and locked-ready. The test is **not**
in the target: today's `Sources/GikhCore/ModeC.swift` gives `BToC.transpile(_:gikhPath:dictionaries:)`
only `ModeCDictionaries(keywords: KeywordTable, fallbacks: FallbackTable)`. There is no way to pass
dictionary 2 (`NameMap` / `BibliotekManifest`, needed for `import ״קיט` → `import _קיט` via
`#module`, for `arguments: english` and for the selector's type namespace) or dictionary 5.
`docs/b-to-c.md` §7 says W07 adds "a `macros` property to `ModeCDictionaries`" with a default.

**Missing API (exact):** stored properties with defaults on `ModeCDictionaries`, for example

```swift
public var macros: [MacroSelectorDictionary.Entry] = []      // dictionary 5 (b-to-c.md §7)
public var bibliotek: BibliotekManifest? = nil                // dictionary 2 (BG §16.1)
```

plus an initializer taking them (`init(keywords:fallbacks:bibliotek:macros:)`). The names below
are this assumption; the implementer of W07/W04 should adapt the one constructor call and record
the adaptation.

Intended source (add to `W07_6_MacrosAndSelectors.swift` or a new `W07_6_BToC.swift` in the second
batch):

```swift
    // MARK: B→C applies dictionary 5 (plan section 8.1)

    /// The Mode C code lines of `text`: every line except W04's `#sourceLocation` lines and the
    /// implicit stdlib import B→C may add before the first one (BG §16.1, point 3).
    static func codeLines(_ text: String) -> [String] {
        W07.lines(text).filter { line in
            !scalars(line).starts(with: scalars("#sourceLocation(")) && !line.isEmpty
        }
    }

    @Test func bToCWritesDictionaryFiveNamesInEnglish() throws {
        let manifest = try W07.expectedManifest()
        let d5 = try W07.dictionary5()
        let dictionaries = ModeCDictionaries(
            keywords: try W03.table(),                     // keyword table of Tests/Fixtures/W03/lexicon
            fallbacks: try FallbackTable.load(SourceText(text: "format: 1\nentries: []\n", file: "f.yaml")),
            bibliotek: manifest,                           // ASSUMED: dictionary 2 (W07)
            macros: d5)                                    // ASSUMED: dictionary 5 (W07)
        let file = try BToC.transpile(
            try W07.text("w07-6.gikh"), gikhPath: "/fixtures/w07-6.gikh", dictionaries: dictionaries)
        let expected = W07.lines(try W07.text("w07-6.expected"))
        // Drop the lines before the first #sourceLocation (the implicit Swift-group import, which
        // the fixture manifest does not trigger: it has no `Swift` module) and the directives.
        let got = Self.codeLines(file.text)
        #expect(got.count == expected.count, "line count \(got.count)")
        for (index, pair) in zip(got, expected).enumerated() {
            expectScalars(pair.0, pair.1, "Mode C code line \(index + 1)")
        }
    }
```

Notes for whoever adds it: (a) the plan says the NameMap given is `manifest.dictionaryEntries +
d5.map(\.entry)`; if W04/W07 end up passing a prebuilt `NameMap` instead of the manifest, build it
with `try NameMap(entries: manifest.dictionaryEntries + d5.map(\.entry))`; (b) the empty fallback
table literal must be whatever `FallbackTable.load` accepts as an empty file (check
`docs/b-to-c.md` §4.5) — or use `W04.fallbackTable()`; (c) the `codeLines` filter drops empty
lines, and `w07-6.expected` has none.

## What the implementer / orchestrator must know

- Suites are named so `swift test --filter '\.W07_N_'` selects each criterion; the deferred test
  belongs to `W07_6_`.
- The tests read only `Tests/Fixtures/W07/` (and, in the deferred test, W03's fixture lexicon via
  `W03.table()`). `W07Support.swift` reuses W02Support's `fp`, `Loc`, `expectScalars`,
  `thrownError`, and defines `fp` overloads for every W07 type, `expectBytes`,
  `expectBibliotekError`, `thrownBibliotekError`, `W07.generate(...)` (the standard run with
  replaceable inputs).
- Asserted exact strings that are part of the API: `invalidValue` problems `"not a namespace"`,
  `"not a signature"`, `"not a task id"`, `"shape differs"`, `"format character"`,
  `"not english"`; `InterfaceSymbol.description`; `InterfaceDiffResult.text`.
- Lock rule: all 14 fixtures (including the `.swift`/`.swiftinterface` ones) are under
  `Tests/Fixtures/`; none are compiled.

VERDICT: TESTS WRITTEN, ONE DEFERRED
