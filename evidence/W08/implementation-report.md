# W08 implementation report (task 0109: `gikh scan`, `gikh audit`, the lexicon subcommands)

Implementers: impl-w08 (all the code; braindump at `evidence/handoffs/impl-w08.md` in the main
checkout), then impl-w08b (verification, docs, this report). Workspace `.worktrees/w08-impl`, a jj
workspace based on 3658637a. Neither agent ran a jj or git command that writes. impl-w08b ran
`jj st` once, which snapshots the working copy into the workspace's own `@`. After that only
`jj diff`.

The canonical lexicon is unchanged. `lexicon/canonical.yaml` SHA-256 was
`8fd811ad667848c731f0140d97060635ada2cd00184f118d85a7e72348a49c6e` at the start, at the handover
and at the end of this report.

## 1. Files added or changed (`jj diff --name-only` in the workspace)

Under `Sources/`, `lexicon/` and `docs/` (these are the files to merge):

```
Sources/GikhCore/Audit.swift
Sources/GikhCore/GikhErrorText.swift          (new)
Sources/GikhCore/LexiconEditing.swift         (new)
Sources/GikhCore/LexiconTools.swift
Sources/GikhCore/Scan.swift
Sources/GikhCore/ScanCore.swift               (new)
Sources/GikhCore/SymbolResolution.swift
Sources/GikhCore/SyntacticScanner.swift       (new)
Sources/GikhCore/ToolingIndex.swift           (new)
Sources/gikh/BridgeCommand.swift
Sources/gikh/LexiconCommand.swift
Sources/gikh/ToolingCommands.swift
Sources/gikh/TranspileCommands.swift
Sources/gikh/main.swift
docs/tooling.md
lexicon/common-words.yaml                     (new: format: 1, words: [])
```

Evidence files: `evidence/W08/implementation-report.md` (this file) and
`evidence/spurious/20261130T054848Z-impl-w08b.log` (§4). In total, 18 files changed, with 2960
insertions and 145 deletions.

What each source file holds:

- `SymbolResolution.swift`: the skeleton bodies are filled in. `SymbolGraphTable` gained stored
  tables, `add(graphs:)`, `count` and `homeModule(of:)`.
- `ToolingIndex.swift`: the index dump codec and the store locator. It also holds the reader,
  which goes through the one `IndexStoreLibrary` layer (D-0064 item 5), plus the symbol-graph
  reader, `IndexResolver` (TL §3.3) and `IndexStorePaths`.
- `SyntacticScanner.swift`: TL §3.4, built on swift-syntax.
- `Scan.swift` and `ScanCore.swift`: classification, words, merging, and the three formats,
  including `yamlText(selection:)`.
- `Audit.swift`: the audit report and `droppingUnspelledInitializers`.
- `LexiconTools.swift` and `LexiconEditing.swift`: YAML append, `--add`, dictionary 4,
  `--suggest`, and the respelling note.
- `GikhErrorText.swift`: the `lexicon --check` error text, moved here from the CLI.
- CLI: `ToolingCommands.swift` (scan, audit, `lexicon --add`, `--scan`, `--suggest`, symbol-graph
  extraction and cache), `main.swift` (dispatch and usage), `LexiconCommand.swift` (dispatch),
  `BridgeCommand.swift` (`describe` made internal), and `TranspileCommands.swift`
  (`to-hybrid <file>` writes to standard output).

`docs/tooling.md`:

- §3.2.2: store depth corrected from 4 to 6.
- D-0064 items 1, 2 and 4: `keyword-word` added to §3.5.1 and §4.3; senses added to §3.6.2 and
  §3.6.3; the respelling note and refusal added to §5.2.3.
- New "§9. What the implementation settled".

## 2. Build and tests

Run by impl-w08b in the workspace after the last source edit:

```
$ NO_COLOR=1 swift build --build-tests -Xswiftc -warnings-as-errors
Build complete! (5.29 sec)
$ NO_COLOR=1 swift test -Xswiftc -warnings-as-errors
✔ Test run with 654 tests in 85 suites passed after 6.221 seconds.
```

All 95 W08 tests are among them, and nothing is skipped.

Lock check, after the stray build directories were removed (§5):

```
$ python3 -I scripts/testlock.py verify --tree-only
lock: 638 locked file(s) verified
```

## 3. Checks

### W08 (scripts from `.worktrees/w08-checks`, `GIKH_ROOT=<workspace>`)

- **W08.1** passes, but only with three script defects fixed in scratch copies. The proof run's
  output: `gikh scan matched the pinned table, yaml and diff goldens of all 5 example apps (15
  outputs); anchors, yaml-as-selection and to-hybrid smoke hold`. The defects:
  1. The `scan.diff` golden embeds the absolute `--selection` path.
  2. `.mode-a` is looked for only under ROOT.
  3. The to-hybrid smoke test needs a committed Mode B app.

  The fixed copies are `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/w08-impl/scripts/{W08.1.sh,w08-goldens.sh}`.
  checks-w08b is correcting the real scripts. Those scripts were not touched here.
- **W08.2** passes with the unmodified script: `--add rejects 6 kinds of bad entry ... real
  lexicon/ untouched`.
- **W08.3** passes with the unmodified script. impl-w08b reran it after the last CLI edit (the
  audit initializer filter). The first rerun failed only because the disk was full (§4). The
  second rerun exited 0 after 200 s:
  `7 W08_3_ tests ran and passed` /
  `gikh audit --compiled on a real index-store build listed the 3 English symbols exactly as expected (exit 1); with the init entry added: 1 wrapped, 0 uncovered (exit 0); no index store: exit 2`.
- **W08.4** passes when run in three steps by impl-w08. It needs about 19 minutes in total, which
  is longer than one tool call allows. Step 1 printed `15 files identical (786 wrapped, 63 unwrapped ...)`
  and step 3 printed `differs: bibliotek/manifest.yaml`. Each of the three steps exited 0.

### Goldens (for `Tests/Fixtures/W08/apps/<a>/`)

The goldens are in `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/w08-impl/goldens/apps/{cli,swiftui,charts,swiftdata,viewer}/`.
Their checksum list is `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/w08-impl/goldens/goldens.sha256`:
57 files, paths relative to `goldens/apps`. Check it with
`cd goldens/apps && shasum -a 256 -c ../goldens.sha256`; all 57 files report OK. They were left
in place for checks-w08b.

### Earlier checks (`run-checks.sh`, `GIKH_MODE_A_DIR=/Users/yankee/Documents/Projects/gikh/.mode-a`, `NO_COLOR=1`)

W00.1 to W07.1 all exited 0. The list is in `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/w08-impl/checks/results.txt`
(W01.6, W01.8 and W04.4b are excluded by the rules). The rest of W07:

```
W07.2 exit=0 181s :: ... the library builds warning-free, every module has a Yiddish name ...
W07.3 exit=0 37s  :: dictionary 2 derived from Sources/ביבליאָטעק equals the manifest, with no duplicates; ...
W07.4 exit=0 11s  :: gikh bridge --lexicon-check: every Yiddish word of the manifest and of dictionary 5 is in canonical or suggested
W07.5 exit=1 1s   :: 8 type names that the examples' SYMBOLS.md files list are not in bibliotek/selection.yaml
W07.6 exit=0 18s  :: dictionary 5 is documented, loads, and its fallback tasks exist; ...
W07.7 exit=0 20s  :: gikh bridge --diff lists exactly the 5 added and 3 removed symbols; ...
W07.8 exit=0 255s :: English calls compile and resolve to the originals with ביבליאָטעק imported, ...
```

**W07.5 does not pass at this base, contrary to the brief's expectation.** The names it reports
are `Author`, `Book`, `FileNode`, `Pane`, `Root`, `T`, `TokenKind` and `WeatherStore`. These are
the apps' own types, which the base's (pre-D-0063) step 2 now picks up from spans like
`Author?.none` and `\Book.title` in the shared `.mode-a/*/SYMBOLS.md`. That folder lives outside
the repository and is newer than the base: `charts/SYMBOLS.md` was changed today at 20:42. The
failure does not involve W08 code. The step is pure Python over `bibliotek/selection.yaml`,
`bibliotek/config.yaml` and `.mode-a`, and this workspace changes nothing under `bibliotek/`. It
is not a W08 regression. The script, or the SYMBOLS.md lists, belong to W07 or checks-w07.

## 4. Spurious failure (disk full)

The first W08.3 rerun failed with `No space left on device` inside the swift-syntax build in the
script's temporary directory, which is outside the workspace. At that point the Data volume had
376 MiB free. This is recorded in `evidence/spurious/20261130T054848Z-impl-w08b.log`, together
with the command, `date -u`, `pgrep` and `df`. The orchestrator was told. After space came back
(26 GiB free), the rerun exited 0, and that result is appended to the same log. The orchestrator later
deleted the scratch directories `dd`, `w084work` and `w083work`. `mc` is kept.

## 5. Stray build directories

`Spikes/{names,plugin-error,plugin-hello,xcode-error}/.build` were 67 to 645 MB each. Their
modification times (21:20 to 21:27) match the predecessor's W01.x check logs
(`checks/W01.4.log` 21:20:42, W01.7 21:22:48). That means the W01 check scripts left them,
building in place, not the W08 work. They were removed. After that, nothing named `.build` or
`.swiftpm` remains under `Spikes/`, `Tests/` or `scripts/`, and the lock verifies 638 files. I
did not check which W01 script fails to clean up. That belongs to the W01 scripts' owner.

## 6. The real thing: scans of the five example apps

The apps were built with `xcodebuild -derivedDataPath`, from copies of `.mode-a`. The per-module
tables are `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/w08-impl/out/<a>.table` and `all.table`.

| app | symbols | covered | untranslated | groups (covered/untranslated) |
|---|---|---|---|---|
| cli | 148 | 140 | 8 | ArgumentParser 10/4, Foundation 63/1, ObjectiveC 3/0, Swift 64/3 |
| swiftui | 268 | 252 | 16 | CoreGraphics 1/0, Foundation 17/1, Observation 1/0, Swift 31/0, SwiftUI 201/15, Symbols 1/0 |
| charts | 263 | 247 | 16 | ? 0/1, Charts 53/8, Foundation 25/2, Observation 1/0, Swift 50/0, SwiftUI 118/5 |
| swiftdata | 210 | 200 | 10 | Foundation 22/2, Swift 34/1, SwiftData 29/3, SwiftUI 115/4 |
| viewer | 241 | 235 | 6 | AppKit 36/0, Foundation 38/2, ObjectiveC 1/0, Observation 1/0, Swift 63/1, SwiftUI 92/3, UniformTypeIdentifiers 4/0 |
| **merged** | **768** | **724** | **44** | ?, AppKit, ArgumentParser, Charts, CoreGraphics, Foundation 136/7, ObjectiveC, Observation, Swift 141/3, SwiftData 29/3, SwiftUI 309/18, Symbols, UniformTypeIdentifiers |

The first scan takes about 60 s, because it extracts the symbol graphs into the 114 MB cache.
Later scans take about 6 s.

**Audit.** The Mode C of the apps does not compile yet (cli has 8 errors, swiftui has 1; W09's
work), so SwiftPM writes no app units. impl-w08 made the index with `swiftc -index-file`, file by
file, against the built ביבליאָטעק. The procedure and its trap are in the handoff: each file needs
its own `-index-unit-output-path`. Results:

```
gikh audit: cli: 2 symbols used in English in Mode C: 2 fallback, 0 wrapped, 0 uncovered
fallback  ArgumentParser.AsyncParsableCommand  run()             ... wrapped; fallback: requirement (task 0092)
fallback  Foundation.LocalizedError            errorDescription  ... wrapped; fallback: requirement (task 0092)
gikh audit: swiftui: 6 symbols used in English in Mode C: 6 fallback, 0 wrapped, 0 uncovered
(#macro Observable(), #macro State(): dictionary 5, task 0098; Identifiable.id, App.body, Shape.path(in:), View.body: requirement, task 0092)
```

**Lexicon.**

- `gikh lexicon --scan` over the five Mode B outputs: `0 untranslated names (0 distinct) in 0 of 42 files`.
- `--suggest --from-scan` on a scratch copy: `0 suggested, 0 candidates, 0 known, 45 without a proposal`.
  Dictionary 4 is empty. The copy is byte-identical afterwards.
- `--add` on a scratch copy of charts' לעקסיקאן.yaml: collision, missing word and success all
  behave as specified.

The 45 words the scan reports as missing (for the translator): aliases antialiased backup blend
bound cloud collision comparator coordinate database delta design display edges eo era include
join maximum migration miter modifiers multi names nanosecond omitting ordinal orientation outer
parsing plan preset priority quarter replacements single span splits subcommand subsequences
transaction usage user weekday wrapping.

**Finding for W09.** In the cli app, `static let configuration` was translated to a Yiddish name.
As a result, ArgumentParser silently uses its default configuration. The index shows only an
implicit default `configuration`, so audit cannot see the problem.

## 7. Open design question: can `scan --format yaml` regenerate `bibliotek/selection.yaml`?

Today it cannot. The merged scan of the five apps, run with `--format diff` against the selection
(849 items), prints 4 `+` lines and 95 `-` lines (`out/all.diff`). Only 3 of the selection's 7
`senses` survive. I reclassified the 95 with a script, `tmp/impl-w08b/enc.py`. It treats every
ancestor of every namespace the scan reports as an enclosing type, at any depth, not just the
direct parent. By that rule, **75** of the 95 are enclosing types of used members and **20** are
other cases. The predecessor counted 72 and 23. The 3 that differ are deeper ancestors, which the
predecessor's count left out (for example `SwiftData.Schema Attribute` above `…Attribute.Option`).

### (a) Would adding enclosing types to scan's yaml contradict a locked W08 test or golden?

**Yes, if it is the default.** The locked NoteTool fixture uses members whose enclosing types it
does not list:

- `Foundation.Data write(to:options:)` without `Foundation Data`
- `Swift.Array count` without `Swift Array`
- `Swift.Collection map(_:)` and `split(...)` without `Swift Collection`

Emitting those three types would change these locked files byte for byte:

- `Tests/Fixtures/W08/scan/expected.yaml` (three new item lines; the counts in the group headings)
- `expected-senses.yaml` (the same)
- `expected.diff` and `expected-senses.diff` (three new `+` lines each, because `selection.yaml`
  lacks those types too)

The tests `W08_1_Formats` (`expected.yaml`, `expected.diff`) and `W08_1_Senses` would fail. The
W08.1 app goldens in scratch would change too, but they are not locked yet.

**No, if it is opt-in.** A new flag, for example `--enclosing-types`, that only adds item lines
contradicts no locked test. Neither does a separate output. The table format, the syntactic
goldens, the self-diff test and the load-as-selection tests are unaffected either way.

### (b) Remaining differences if enclosing types were added (all ancestors, selectable groups)

**Still `-` (20).** None of these types has a member the scan sees.

| item | why the index does not report it |
|---|---|
| `AppKit NSTextStorage` | It is only the inferred type of `textView.textStorage?` (viewer `SourceTextView.swift:35`). The member the app calls is recorded on `NSMutableAttributedString`. |
| `CoreGraphics sin(_:)` | The index records `Darwin.sin(Double)` (`s:6Darwin3sinyS2dF`), which is absent from Darwin's symbol graph, so the scan reports it as `? sin(_:)` unresolved. Darwin is in no config group. |
| `Foundation FileHandle` | No use in any app source. `cli/SYMBOLS.md` still names `FileHandle.standardError`, so this selection item is stale. |
| `Foundation IndexSet` | It is only the inferred type of the `offsets` closure parameter of `.onDelete` (swiftdata). It carries one of the 7 senses. |
| `Foundation URLResponse` | It is only the inferred type of `response` in `let (data, response) = try await session.data(from:)` (cli). |
| `Foundation.FileManager DirectoryEnumerator` | It is used only in `viewer/Harness/main.swift` (`enumerator(at:)`), which no Xcode target compiles, so the index never sees it. |
| `Observation Observable` | The protocol is added by the `@Observable` macro's expansion. The source spells only the macro, which is covered through dictionary 5. |
| `Observation ObservationRegistrar` | It appears only inside the `@Observable` expansion. |
| `Swift ArraySlice` | It is only the inferred type of slices, or appears in the Harness. |
| `Swift CodingKey` | It belongs to the synthesized `Codable` conformance (implicit occurrences are skipped, TL §3.3 1a). No source spells `CodingKeys`. |
| `Swift CommandLine` | It is used only in `viewer/Harness/main.swift`. |
| `Swift.Identifiable ID` | It is an associated type, inferred from the `id` declarations and never spelled. |
| `Swift.String UTF8View` | It is only the inferred type of `.utf8`. The member `Swift.String utf8` itself is in the scan. |
| `SwiftUI Anchor` | It is only the inferred type of the `GeometryProxy` subscript argument (charts). |
| `SwiftUI ButtonStyle` | `.buttonStyle(.plain)` resolves to the `PrimitiveButtonStyle` overload, which the scan reports. `ButtonStyle` is only the other overload's type. |
| `SwiftUI FileDocumentWriteConfiguration` | The source spells the typealias `WriteConfiguration`, and the scan reports `SwiftUI.FileDocument WriteConfiguration` instead. |
| `SwiftUI KeyEquivalent` | `.keyboardShortcut("n")` converts a string literal (an implicit occurrence). |
| `SwiftUI Material` | `.regularMaterial` is a static member of `ShapeStyle` (reported as `SwiftUI.ShapeStyle regularMaterial`). `Material` is only its inferred type. |
| `SwiftUI.Namespace ID` | It is only the inferred type of `@Namespace var swatchSpace`. |
| `Symbols BounceSymbolEffect` | It is only the inferred type of `.bounce`, which is reported as `Symbols.SymbolEffect bounce`. |

In short, the 20 fall into these groups:

- 12 are inferred types, which are never spelled, so Mode B never needs their names.
- 3 come only from the Harness: `DirectoryEnumerator`, `CommandLine`, and `ArraySlice` (partly).
- 2 come from macro expansions.
- 1 is implicit (`CodingKey`).
- 1 is stale (`FileHandle`).
- 1 is an unresolved C function (`sin`).

**Still `+` (4).** These are the original four:

- `Foundation.CGPoint y`: real. `Styling.swift` uses `.y`, and the AST scripts that made the
  selection missed it. It belongs in the selection.
- `Foundation.NSRange init(_:in:)`: real. It belongs in the selection.
- `SwiftUI.App init()`: a requirement initializer with no label, so there is no name to translate.
- `SwiftUI.DismissAction callAsFunction()`: the call is spelled `dismiss()`, so no member name is
  spelled.

**New `+` from enclosing types (31).** These are enclosing types the scan would add that the
selection lacks:

- AppKit `NSText`
- ArgumentParser `ParsableCommand`
- Charts `AxisMarkValues`, `MarkDimension`, `AnnotationOverflowResolution.Boundary`,
  `AnnotationOverflowResolution.Strategy`
- Foundation `FloatingPointFormatStyle`, `NSString`, `NSString.CompareOptions`,
  `NumberFormatStyleConfiguration`, `NumberFormatStyleConfiguration.Precision`, `ParseStrategy`,
  `Date.FormatStyle.DateStyle`, `Date.FormatStyle.Symbol`, `Date.FormatStyle.Symbol.Month`,
  `Date.FormatStyle.TimeStyle`
- ObjectiveC `NSObject`
- Swift `BidirectionalCollection`, `BinaryFloatingPoint`, `BinaryInteger`, `FloatingPoint`,
  `MutableCollection`, `RandomAccessCollection`, `RangeReplaceableCollection`
- SwiftUI `Angle`, `Animatable`, `DynamicViewContent`, `InsettableShape`, `VerticalEdge`,
  `DragGesture.Value`, `MagnifyGesture.Value`

Four of these are exactly D-0063's missing types: `SwiftUI.Angle`, `Charts.AxisMarkValues`,
`Charts.MarkDimension` and `Charts.AnnotationOverflowResolution.Strategy`. This suggests the scan
finds what the hand-made AST selection missed. The protocol ones appear because the members the
apps use are declared in protocol extensions, for example `last` on `BidirectionalCollection`.

**Senses.** The senses on `CharacterSet`, `Axis.Set` and `Edge.Set` would come back, so 6 of the
7 would survive. Only `IndexSet`'s would be lost, together with the item.

### (c) Recommendation

1. Add enclosing types as an **opt-in** flag, `gikh scan --format yaml --enclosing-types` (any
   depth, only in a selectable group). The default output and the locked goldens stay as they
   are. §3.8 step 1 and W07.5 step 2 would use the flag. If the orchestrator would rather make it
   the default, that needs a lock change for the four NoteTool files (D-0048 process). That is
   more churn for no gain.
2. Accept that a regenerated selection drops the 12 inferred types, the 2 macro-expansion types,
   `CodingKey` and the stale `FileHandle`. Mode B never spells them, so they need no Yiddish name.
   (If someone wants them for readability of diagnostics, they belong in a small hand-kept list,
   not in the scan.)
3. The Harness (`viewer/Harness/main.swift`) is Mode A code that gets translated too. It should
   be scanned as its own project with a SwiftPM or `swiftc -index-store-path` build, or be moved
   into an Xcode target. Otherwise `CommandLine` and `DirectoryEnumerator` lose their wrappers.
4. `sin`: W07 should decide whether the C math functions get a config group (Darwin), or whether
   the scan maps `Darwin` functions to the `CoreGraphics` group. Until then it is reported as
   unresolved, which is correct behaviour.
5. Of the 4 `+` lines: `CGPoint y` and `NSRange init(_:in:)` go into the selection.
   `App init()` and `DismissAction callAsFunction()` also go in, and the generator should
   classify them as `no-rename-needed`, which is W07's call. Without that, the "no `+` line" rule
   of W07.5 step 2 cannot hold.

## 8. Choices no decision settles (for `DECISIONS.md`)

1. **Store search depth 6, not 4.** SwiftPM writes the store at depth 5 below `.build` and 6 below
   the package. With 4, W08.3 fails. TL §3.2.2 is now corrected.
2. **Home module via the enclosing extension (`homeModule(of:)`).** `String.Encoding.utf8` is
   declared inside `extension String` in Foundation and has no `swiftExtension` of its own, so it
   would otherwise get the wrong namespace (Foundation instead of `Swift.String.Encoding`, which
   is what the manifest uses).
3. **Host-type fallback for USRs absent from the graphs.** For initializers, the type at the same
   position is used; otherwise the `receivedBy` relation; only then is the symbol unresolved.
   Members of underscored protocols (`_ArrayProtocol.filter`) and Clang-imported members would
   otherwise all be unresolved, although the manifest wraps them.
4. **Identical occurrences recorded by several units count once** (compared ignoring the module).
   A file compiled for two targets would otherwise double its use counts.
5. **The syntactic scan skips package manifests, `*.xcodeproj` and dot directories.** A manifest
   is not project code, and W08.1 step 2 failed on NoteTool's `Package.swift`.
6. **A committed `file:` interface is used when no build provides the module; otherwise the
   module is skipped with a note.** Without this, every app that does not use ArgumentParser would
   exit 2.
7. **Audit drops initializer calls that spell no label in Mode C.** `״קאַפּסל()` and a
   trailing-closure init spell only the Yiddish type name, so they are not English. Keeping them
   gave 7 false "wrapped" rows in swiftui.
8. **A duplicate word in dictionary 4 is `duplicateSense` with `EntryReference(tier: .candidates, …)`.**
   There is no dictionary-4 tier in `EntryReference`, and candidates is the tier the proposals feed.
9. **`--suggest` failures are reported as `GikhError`.** An unappendable file is
   `wrongType(<file>:1, entries, list)`, and a new tier conflict is
   `duplicateSense(first: canonical, second: suggested)`. This reuses the loader's existing error
   cases instead of adding new ones.
10. **`--add` message texts the design left open:**
    - The `cannotAppend` text.
    - The project-file label `<--project>/לעקסיקאן.yaml` (a bare name for `.`).
    - The note on standard error: `gikh: lexicon --add: note: …`.
    - The merge refusal ending in `(D-0054)`.
    - Dictionary 2's source spelled as the unpointed `ביבליאטעק (dictionary 2)`.

    The locked test fixes the last one. The others follow the existing `gikh: <command>: <message>`
    convention.
11. **Syntactic macros are covered when dictionary 5 has the base name, and the reason stays
    `syntactic`.** That is the same rule as index mode (§3.5.1), while the reason still says how
    the symbol was found.
12. **`to-hybrid <file>` without `-o` runs W06's `-o` path into a temporary directory and prints
    the one file without its first line.** This keeps W06's multi-file form unchanged and gives
    TL §6's standard-output form, Mode A input included (checked by hand: a Mode A file printed
    Mode C, exit 0).
13. **`--format yaml` reads `--selection` only when it is given.** D-0064 item 2 says "without
    `--selection` nothing is carried". Reading the default file silently would make the output
    depend on the repository state.

## 9. Notes for W09

- The cli app's `static let configuration` must stay English, or be wrapped as a requirement
  fallback (§6).
- The Mode C of cli and swiftui does not compile yet (8 errors and 1 error).
- The 45 missing words (§6) are for the translator.
- `viewer/Harness` needs a build that writes an index if it is to be scanned (§7 c3).

VERDICT: DONE
