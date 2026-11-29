# W08 design report: tooling

Designer: design-w08 (claude-opus), working in the jj workspace `.worktrees/w08-design`.
Deliverables: [`docs/tooling.md`](../../docs/tooling.md) (TL), [`docs/w08-test-plan.md`](../../docs/w08-test-plan.md)
(TP), the API skeleton (§3 below), ready-made fixtures in `evidence/W08/fixtures/` (checksums in
`fixtures.sha256`), the reference implementation `evidence/W08/reference/scanref.py`, and the
experiment code and outputs in `evidence/W08/experiments/`.

`swift build --build-tests -Xswiftc -warnings-as-errors` is clean with the skeleton;
`swift test --skip '\.W04_[1235]_'`: 238 tests in 21 suites pass.

---

## 1. Summary

- **`gikh scan`** reads the **compiler's index store** that the project's own build wrote
  (`--built`), through a small C target that `dlopen`s the toolchain's `libIndexStore.dylib`, and
  resolves each used symbol's USR to its Swift name path with **symbol graphs**
  (`swift-symbolgraph-extract`, cached per SDK). That gives dictionary-2 namespaces and
  declaration signatures for Swift and Objective-C APIs alike, protocol requirements the project
  implements (`body`, `run()`), and drops what the code does not spell (implicit uses). Without a
  build it falls back to a syntactic scan (names only, namespace `?`).
- **Formats**: `table` (grouped by module, aligned), `yaml` (a valid `bibliotek/selection.yaml`
  whose comments carry the status, so it can replace the hand-written selection), `diff` (the
  change to the selection). All byte-exact, sorted by Unicode scalars.
- **`gikh audit --compiled`** reads the index store of the **Mode C build**: Yiddish names
  resolve to ביבליאטעק's own wrapper symbols, English names to the framework's; the latter are
  listed as `fallback` (tracked by a task), `wrapped` (an A→B/B→C gap) or `uncovered`.
- **`gikh lexicon --add`** adds a *name* to `לעקסיקאן.yaml` and rejects a collision in the merged
  per-namespace, per-signature map with an exact message naming both entries and the dictionary.
  **`--scan`** lists Latin-letter words in the code of `.gikh` files (the W09x.5 check).
  **`--suggest`** copies dictionary-4 proposals into suggested and candidates, never canonical.
  All edits are **minimal textual appends**, never re-serialization.
- **`gikh to-hybrid`** (no other owner) is specified as a small composition of existing pieces.
- W08.4 is W07's `gikh bridge --generate --check` plus a script that varies locale, time zone and
  checkout path.

---

## 2. Experiments

All under `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/w08/` with Swift 6.4.2, Xcode 27.2, SDK
MacOSX27.2; command line only, no app launched. The Mode A apps were **copied** before building
(`.mode-a/` was only read).

### E1. What the index store records (CLI and SwiftUI apps)

Scratch SwiftPM packages with the apps' sources copied in (`cli-pkg` with ArgumentParser 1.8.2 as
a URL dependency, `ui-pkg`), `swift build --enable-index-store`. A dumper (E2) printed every
occurrence of the project's units: CLI 1 216, SwiftUI 3 640 occurrences. Findings:

- Every reference has the symbol's **Swift name** (`fileExists(atPath:)`, `default`), also for
  Objective-C declarations, and a USR: `s:…` for Swift (`s:10Foundation3URLV15fileURLWithPathACSSh_tcfc`),
  `c:…` for Clang (`c:objc(cs)NSFileManager(im)fileExistsAtPath:`).
- **Roles** separate what the source spells from what the compiler adds: string interpolation
  (`appendLiteral`), literal conversions (`init(arrayLiteral:)`, `KeyEquivalent` from `"n"`) and
  `Decodable`/`Encodable` implied by `Codable` carry the **implicit** bit (256).
- Accessors come with their property (`getter:path` beside `path`).
- **Implementations of requirements**: `var body` has relation `overrideOf` (2048) to
  `s:7SwiftUI4ViewP4body4BodyQzvp`; `func run()` to `ArgumentParser.AsyncParsableCommand.run()`;
  `static var configuration` to `ParsableCommand.configuration`.
- Missing: the declaring **type** of a member is not given (only the USR); for Objective-C the
  container in the USR is the Objective-C name (`NSFileManager`, `NSStringCompareOptions`), not
  the Swift one (`FileManager`, `NSString.CompareOptions`). Hence E4/E5.

### E2. Reading the store from SwiftPM without a header or a package

`libIndexStore.dylib` is in the toolchain (81 exported `indexstore_*` functions) but no header
ships, and no `c-index-test` or `indexstore` tool. A C target with a 30-line header (own
`typedef`s for the opaque handles and `indexstore_string_ref_t`) and a `.c` file that `dlopen`s
the dylib and calls 25 functions through `dlsym` pointers (the `_apply_f` variants with a context
pointer, so no blocks), used from Swift with `Unmanaged` contexts: builds with
`swift build -Xswiftc -warnings-as-errors`, 2 s. Code: `experiments/idxdump/`.

### E3. Where the store is, and Xcode vs SwiftPM

- SwiftPM (6.4.2, swift-build backend): `.build/out/v5` for one package,
  `.build/out/Products/Debug/index/store/v5` for another (the fixture). Hence TL §3.2.2's search
  for `v5/units` + `v5/records` instead of a fixed path.
- `xcodebuild -project TextTool.xcodeproj -scheme TextTool -derivedDataPath <dd> build
  CODE_SIGNING_ALLOWED=NO` (12 s, on a copy of `.mode-a/cli`): store at
  `<dd>/Index.noindex/DataStore` without any flag. Module name `texttool` (the product name).
- The Xcode store and the SwiftPM store of the same sources give **identical** occurrences
  (kind, roles, name, USR): `diff` of the 1 216 lines is empty. So the apps' normal Xcode builds
  are usable as `--built`, and project files are chosen by **path** (inside the project), not by
  module name.

### E4. Resolution alternatives that were tried and not chosen

| Mechanism | Result | Why not |
|---|---|---|
| `swiftc -dump-ast` (default text) on the CLI sources | 1.7 MB in 1 s; `decl="Foundation.(file).FileManager.fileExists(atPath:)"`, Swift names even for Objective-C | a debug format the compiler documents as unstable; needs Gikh to reproduce every compile argument (module paths, `-D DEBUG`, target, SDK) of an Xcode project; extension members name the extension's module but not the extended type's module (`Foundation.(file).String extension.init(data:encoding:)`) |
| `swiftc -dump-ast -dump-ast-format json` | `decl_usr`, `type_usr` | same USRs as the index, Objective-C types as `$sSo13NSFileManagerCD` (Objective-C names); "no format is guaranteed stable" (its help text) |
| demangling Swift USRs (`xcrun swift-demangle`) | `(extension in Foundation):Swift.String.init(data:encoding:)`, `static SwiftUI.Font.title : SwiftUI.Font` | works for Swift symbols only; Clang members keep Objective-C container names; parsing generic clauses (`SwiftUI.ShapeStyle< where A == SwiftUI.Color>.white`) is fragile |
| `swift-api-digester -dump-sdk -module Foundation` | 14 MB, 1.3 s | only the Swift overlay: no `NSFileManager` members at all |
| symbol graphs, default flags | Foundation 42 s / 46 MB, SwiftUI 32 s / **500 MB** | too slow and large; fixed by flags (E5) |
| binary symbols (`nm -u`) | see E10 | not declaration-level |
| IndexStoreDB as a package | not built | C++ and LMDB for a one-pass read; E2's 25 functions suffice |
| sourcekitd (cursor info per USR) | not tried beyond locating `sourcekitdInProc.framework` | an XPC/in-process C API, one request per symbol, with compile arguments again |

### E5. Symbol graphs as the USR → Swift path table

`swift-symbolgraph-extract -module-name M -target arm64-apple-macosx27.0 -sdk <sdk>
-minimum-access-level public -skip-synthesized-members -skip-inherited-docs`: Foundation 6.6 s /
28 MB, SwiftUI 2.2 s / 17 MB; the 16 modules of the examples' groups (Swift, _Concurrency,
_StringProcessing, Foundation, CoreFoundation, CoreGraphics, ObjectiveC, Observation, SwiftUI,
SwiftUICore, Charts, SwiftData, _SwiftData_SwiftUI, AppKit, UniformTypeIdentifiers, and
ArgumentParser with `-I` to the build's modules) in **35 s, 112 MB**, 54 graph files. Each symbol
has `identifier.precise` = **the index's USR**, `pathComponents` = the Swift path, and
`swiftExtension.extendedModule` for extension members:

- `c:objc(cs)NSFileManager(cpy)defaultManager` → `["FileManager", "default"]`
- `c:@E@NSStringCompareOptions@NSCaseInsensitiveSearch` → `["NSString", "CompareOptions", "caseInsensitive"]`
- `s:SS10FoundationE4data8encoding…` → `["String", "init(data:encoding:)"]`, extended module `Swift`

Joining the E1 USRs with the table: CLI 160 of 163 external symbols resolved, SwiftUI 274 of 284.
The misses and the rules they led to (TL §3.3):

| Miss | Rule |
|---|---|
| project extensions on framework types (`s:SS8TextToolE20collapsingWhitespace…`), project-synthesized `allCases`/`rawValue` | project symbols = declared in the project **or** USR mangles a project module (`s:8TextTool…`); synthesized conformance members mapped by name (step 1d) |
| `CGPoint.init(x:y:)`, `CGSize.init(width:height:)` (`s:So7CGPointV…`, importer-synthesized) | step 3d: the C type's `c:` entry |
| `SymbolEffect.bounce` (module `Symbols`, not in the config) | step 3c: extract the module on demand; it is then `no-group` (a W07 config gap) |
| `Array.filter(_:)` = `_ArrayProtocol.filter` (underscored, not in graphs) | stays `unresolved`; question Q4 |
| generic parameter `Element` (subkind 1013), operators | dropped |

### E6. Package interfaces

A `.swiftinterface` (not a built module) at `<dir>/Kit.swiftmodule/arm64-apple-macos.swiftinterface`
plus `-I <dir>` gives a symbol graph with the right USRs (`s:3Kit3BoxV7doubled2byS2i_tF` →
`["Box", "doubled(by:)"]`). That is `gikh scan --interface` (for ArgumentParser's committed
interface, BG §3.3).

### E7. The W08.1 fixture project

`NoteTool` (TP §1.1), `swift build --enable-index-store`: 52 occurrences in the project's unit.
The trimmed graphs (26 USRs, one `requirementOf`) and the dump are the fixture; the reference
implementation gives the goldens of TP §1.3. Run twice: byte-identical.

### E8. The real apps with all rules; comparison with the hand-written lists

Reference implementation over the E1 stores, config = BG §4's groups, empty manifest:
**CLI 151 symbols, SwiftUI 268** (`experiments/cli-scan.table.txt`,
`experiments/swiftui-scan.table.txt`). Compared with `evidence/W09/{cli,swiftui}/SYMBOLS.md`
(identifiers in backticks vs namespace components, base names and labels of the scan):

**In the hand lists, not found by the tool, and why:**

| CLI | Why |
|---|---|
| `isNewline` | not in the sources (hand-list error) |
| `URLResponse` | never spelled (the tuple `(data, response)` from `data(from:)`); the code uses `HTTPURLResponse`, which is found |
| `ARGUMENTS`, `OPTIONS`, `USAGE` | help-text strings |
| `RawRepresentable`, `key`, `value` | implicit (raw-value enums, dictionary iteration) |

| SwiftUI | Why |
|---|---|
| `ButtonStyle` | hand-list error: `.plain` is `PrimitiveButtonStyle.plain`, which is found |
| `KeyEquivalent` | implicit literal conversion of `"n"` |
| `SymbolEffect` | `bounce` is in module `Symbols`: unresolved until step 3c extracts it |
| SF Symbol names (`basket`, `leaf`, …) | strings |
| `Optional`, `Element`, `keyPath`, `binding` | implicit, generic parameters, or labels the hand list wrote from the call site |

**Found by the tool, not in the hand lists** (all real): the **declaring** types of members
(`Collection.map`, `StringProtocol.components(separatedBy:)`, `BidirectionalCollection.last`,
`Sequence.sorted(by:)`, `PrimitiveButtonStyle.plain`, `InsettableShape.strokeBorder`), the full
declaration signatures (`data(from:delegate:)`, `replaceItemAt(_:withItemAt:backupItemName:options:)`,
`print(_:separator:terminator:)`, `CommandConfiguration.init(commandName:abstract:usage:discussion:version:shouldDisplay:subcommands:groupedSubcommands:defaultSubcommand:helpNames:aliases:)`),
requirements the project implements (`ParsableCommand.configuration`, `LocalizedError.errorDescription`,
`View.body`, `App.body`, `Shape.path(in:)`, `ViewModifier.body(content:)`, `Animatable.animatableData`,
`Identifiable.id`), `NSObject.init()` for `DateFormatter()` (no-group: ObjectiveC is not in the
config), and project names the hand list left out. Both kinds of difference are what the
dictionary needs: W07 selects "where declared" (BG §5) and by declaration signature.

### E9. What a Mode C build's index records (W08.3)

A wrapper module `_פרוב` (`typealias ״אדרעס = Foundation.URL`, forwarding property `וועג`) and a
client compiled with `-index-store-path` (TP §1.4): the client's occurrences are `״אדרעס` with
the wrapper's USR (`s:0010___ChclDdua0011EdbgGbdDaDea`, defined in a unit of module `_פרוב`), `וועג`
likewise, and **English** names with the framework's USRs: `init(fileURLWithPath:)` (Foundation),
`lastPathComponent`, `print(_:separator:terminator:)`. Line numbers are the Mode C file's
physical lines (the `#sourceLocation` does not change them), so `.gikh` line = Mode C line − 1.

### E10. The binary's undefined symbols (rejected for W08.3)

`nm -u` of the Xcode-built CLI: 1 098 symbols; demangled they include `URL.init(fileURLWithPath:)`
and `URL.lastPathComponent.getter` but also `__DataStorage._bytes.getter` and type metadata
accessors; `fileExists` is absent (an Objective-C message: only `fileExistsAtPath:` in
`__objc_methname`). `@_transparent` wrappers leave nothing either (BG E19).

### E11. Fixtures checked with the real W02 code

A scratch package depending on the workspace's `GikhCore`: `ProjectDictionary.load` of the
`--add` fixtures and expected results (entry lines 4, 9, 13 as TP says); `NameMap(entries:)`
produced exactly the three collisions of TP §3.1 (`duplicateYiddishName` ×2,
`duplicateEnglishName`), the fourth case passed; `LexiconCheck.missingWords` gave `אוועקנעמען`;
`gikh lexicon --check` passed the three fixture lexicons and the expected post-`--suggest`
lexicon (4 entries, 3 candidates, no conflicts).

### 2.3 What the W08.1 goldens of the real apps should show

From E8: the goldens will list member symbols under their declaring protocols, full declaration
signatures, the implemented requirements, `unresolved` for `Array.filter` (Q4) and, until W07's
config adds them, `no-group` for `ObjectiveC` and `Symbols`. The reviewer of the goldens expects
those differences from `SYMBOLS.md` and no others.

---

## 3. Files created (all new)

| File | What |
|---|---|
| `docs/tooling.md` | the specification |
| `docs/w08-test-plan.md` | the test plan |
| `Sources/GikhCore/SymbolResolution.swift` | `ToolingError`, index data (`IndexOccurrence`, `IndexRoles`, `IndexDump`, `IndexStoreReader`), `SymbolGraphTable`, `ResolvedSymbol`, `SymbolResolution`, `FrameworkSymbolResolver`, `IndexResolution`, `SyntacticResolution` |
| `Sources/GikhCore/Scan.swift` | `ScanStatus`, `ScanEntry`, `ScanDictionaries`, `ScanFormat`, `ScanReport` (build, three formats, merge), `ScanWords` |
| `Sources/GikhCore/Audit.swift` | `AuditStatus`, `AuditEntry`, `AuditReport` |
| `Sources/GikhCore/LexiconTools.swift` | `YAMLAppend`, `ProjectNameAddition`, `LexiconAddRejection`, `ProjectDictionaryEditor`, `UntranslatedName(Scanner)`, `CommonWords`, `SuggestionOutcome`, `SuggestionPlan`, `LexiconSuggester` |
| `Sources/gikh/ToolingCommands.swift` | `scanCommand`, `auditCommand`, `lexiconAddCommand`, `lexiconScanCommand`, `lexiconSuggestCommand`, `extractSymbolGraphs` |
| `evidence/W08/fixtures/…`, `evidence/W08/fixtures.sha256` | the 50 fixture files of TP §1, to copy into `Tests/Fixtures/W08/` |
| `evidence/W08/reference/scanref.py` | reference implementation of TL §3–§4's pure parts (goldens) |
| `evidence/W08/experiments/idxdump/` | the E2 reader (C shim + Swift), the basis of `Sources/CIndexStore/` |
| `evidence/W08/experiments/{cli,swiftui}-scan.table.txt` | E8 outputs |
| `evidence/W08/design-report.md` | this report |

Every body in the skeleton is `fatalError("unimplemented: W08")`. Nothing under `Tests/`,
`scripts/`, `Spikes/` or `lexicon/` was touched; no existing file was edited.

---

## 4. Decisions not settled by the design doc

Each: choice — alternatives — reason. To be recorded as one `DECISIONS.md` entry.

1. **Name resolution reads the index store of the project's own build** (`--built`). —
   `-dump-ast`, JSON AST, sourcekitd, demangling, IndexStoreDB (E4). — Stable, written by every
   build path Gikh uses (Xcode and SwiftPM, identical, E3), needs no compiler arguments from Gikh,
   and carries implicit/override information nothing else gives.
2. **The store is read through a `dlopen` C shim**, a new C target `CIndexStore`; no package
   dependency. — IndexStoreDB package; linking the dylib by absolute path. — 25 functions, no
   build-time toolchain path, `-warnings-as-errors` clean (E2).
3. **USRs are resolved with symbol graphs** extracted per module and cached per SDK version under
   `.build/gikh/symbolgraphs`. — demangling (Swift only), W07's `InterfaceReader` (no USRs),
   digester (no Clang). — exact Swift paths for Swift and Objective-C under the index's USRs (E5).
4. **Namespaces follow BG §6.2** (group of the extended type's module + Swift path; members
   where declared), so scan output, the selection and the manifest share keys. Grouping "by
   module" in reports is by **wrapper group** (Q2).
5. **Requirement implementations are uses** (`overrideOf`), with context `requirement` or
   `override`; synthesized conformance members are mapped by a six-name table. — ignore them. —
   They are exactly the `requirement` fallbacks W07.5 must account for.
6. **W08.3 uses the Mode C build's index store.** — binary undefined symbols (E10), Mode C text.
   — Only the index separates "wrapper used" from "English used" at declaration level (E9).
7. **`--format yaml` is a valid selection file with status in comments**; `--format diff` is
   against `bibliotek/selection.yaml`. — a separate status YAML plus a fourth `selection` format;
   diff against a previous scan. — one output serves W08.1 and W07.5 (BG §16.2 asks for the
   selection format) without breaking `BibliotekSelection.load`'s exact-keys rule; the diff is
   "what the scan would change".
8. **Several projects in one scan** (`<project> --built <dir>` pairs), merged. — scanning apps
   one by one and merging selection files by hand. — the selection is the union of five apps.
9. **Lexicon files are edited by minimal textual appends** (TL §5.1) and re-loaded before
   writing. — Yams round trip (drops comments and layout), a YAML editing library. — the files
   are hand-reviewed as diffs.
10. **`--add` writes names to `לעקסיקאן.yaml`** (dictionary 3), qualified as
    `<namespace>.<signature>`. — words into `suggested.yaml`. — LF §1 already names `--add` as
    the project dictionary's writer, and the design doc's collision rule is per namespace and
    signature (Q1).
11. **`--add` compares with dictionaries 1, 2, 5 as B→C sees them** (compiled), the new entry
    last, and reports the earlier entry's dictionary or `file:line`. — only dictionary 3. — the
    design doc names Gikh upgrades (new dictionary-2 names) as a collision source.
12. **`--add` requires every Yiddish word to be in canonical or suggested.** — accept and let
    W02.8's check fail later. — LF §8 already requires it; failing at the door is cheaper.
13. **`--scan` reports every `word`/`poundKeyword` token with a Latin letter**, in the W02.12
    sense, with `file:line:column`, and exits 1 when any is found. — only ASCII; names only (not
    English keywords). — W09x.5 asks for "Latin-letter keywords or names".
14. **Dictionary 4 is `lexicon/common-words.yaml`** with per-word proposals carrying the
    candidate fields. — compiled into the binary; a plain word list. — `--suggest` needs
    origin/register/etymology to write candidates; never read by the transpiler.
15. **`--suggest` writes the first proposal as suggested and all as candidates; known words and
    words without a proposal are skipped and listed** (Q3). — candidates only. — the design doc:
    "a missing canonical word is filled with a suggested word"; agents may write suggested.
16. **`--suggest`'s default words are the manifest's `missing-words`**; `--from-scan` reads the
    `words:` of a scan YAML. — require `--from-scan`. — matches BG §15's translator loop.
17. **Exit codes 0/1/2/64** across the new commands (TL §2).
18. **Syntactic fallback** for `scan` only, namespaces `?`/`?.T`, never selectable; `audit` has
    none (exit 2). — fail without a build. — the design doc says the scan "analyzes any Swift
    codebase"; a codebase may not build.
19. **`gikh to-hybrid`** owned by TL §6: one file to standard output, Mode B via B→C without the
    `#sourceLocation` line, Mode C stripped of it, Mode A via W06. — leave unowned. — the design
    doc lists it, and nothing else specified it (Q5).
20. **W08.1's real-app goldens pin their inputs** (config, manifest, selection, dictionary 5,
    lexicon, source checksums, SDK version) next to the goldens. — goldens against the live
    `bibliotek/` and `lexicon/`. — otherwise every translation or regeneration would be a lock
    change.
21. **W07.5.sh step 2 becomes "scan of the five apps, `--format diff`, no `+` line"** (TL §3.8).

---

## 5. Questions for the user, each with the answer designed around

- **Q1. What does `gikh lexicon --add <english> <yiddish>` add: a word or a name?** Tentative:
  a **name** in the project dictionary, `<namespace>.<signature>` (decision 10). A word-level
  `--add` would be a second command (`--add-word`) later if wanted.
- **Q2. "Grouped by module": the framework (`SwiftUI`) or the declaring module (`SwiftUICore`)?**
  Tentative: the **wrapper group**, i.e. the module a developer imports and the first component
  of the dictionary namespace. SwiftUICore never appears.
- **Q3. May `--suggest` write a suggested entry without a person choosing among the
  proposals?** Tentative: **yes**, the first proposal; all proposals also go to candidates for
  review. The note says it was proposed by the tool.
- **Q4. `Array.filter` resolves to `_ArrayProtocol.filter(_:)`**, an underscored protocol that
  neither the symbol graphs nor W07's reader include. Tentative: scan reports it `unresolved`;
  W07 decides whether ביבליאטעק wraps it on `Swift.Array` (a W07 config or reader change).
- **Q5. `gikh to-hybrid src/` on directories?** Tentative: one file at a time to standard output
  in this round; directories can follow the W06 conventions later.

---

## 6. Contradictions and gaps in the design doc

1. **`gikh scan <project> [--built <.build>] [--interface <file>]`**: the design doc does not say
   what `--interface` does. Read as "an extra interface for symbol resolution" (a package
   dependency's `.swiftinterface`, E6).
2. **Dictionary 4 has no format and no content** anywhere in the repository; "bundled reference
   list" only. TL §5.4.1 defines it; it starts empty until the translator fills it.
3. **"`gikh lexicon --add` rejects an entry that collides"** without saying which file it writes;
   LF §1 says the project dictionary (followed).
4. **`gikh to-hybrid` and `gikh to-english` (Mode A) had no owner** among W04/W05/W07; W06's
   document is in progress. TL §6 takes `to-hybrid`; `to-english` is left to W06.
5. **W07's selection loader requires exactly two keys per item**, while BG §16.2 asks scan's YAML
   to "print the selection format": the status therefore lives in comments (decision 7).
6. **W07's config has no group for `ObjectiveC` or `Symbols`**, which the examples use
   (`ObjCBool`, `NSObject.init()` behind `DateFormatter()`, `SymbolEffect.bounce`); and `CGPoint`
   is declared in `CoreFoundation` in SDK 27.2, so it falls under the Foundation group, not
   CoreGraphics. Scan reports them (`no-group`, namespace `Foundation.CGPoint`); W07 should add
   the groups.
7. **`.mode-a/` is gitignored**, so a fresh clone (W12.1) has no Mode A input for W08.1; the
   script regenerates it through W09x.3's `to-english` once that exists (TP §2.2 step 1).

---

## 7. Required changes to existing files and APIs

- **`Package.swift`**: add `.target(name: "CIndexStore")` (path `Sources/CIndexStore`; copy
  `experiments/idxdump/Sources/CIndexStore/` and rename functions as wanted) and make
  `GikhCore` depend on it. No new package dependency. (The skeleton compiles without it: the
  bodies that will use it are `fatalError`.)
- **`Sources/gikh/main.swift`**: usage lines and cases `scan`, `audit`, `to-hybrid` calling the
  new functions.
- **`Sources/gikh/LexiconCommand.swift`**: `lexiconCommand` dispatches `--add`, `--scan`,
  `--suggest` to the new functions before its two-argument guard.
- **`lexicon/common-words.yaml`**: new file `format: 1\nwords: []\n` (by the implementer, not an
  agent's translation work).
- **`scripts/checks/W08.1.sh`–`W08.4.sh`**, `scripts/w08-goldens.sh`: new. **`W07.5.sh`**: step 2
  replaced as TL §3.8 says (reviewed if locked).
- **`bibliotek/config.yaml`** (W07): groups for `ObjectiveC` and `Symbols` (gap 6) — W07's call.
- No change to any existing public API; W08 only adds types. It uses W07's
  `BibliotekConfig`, `BibliotekManifest`, `BibliotekSelection`, `MacroSelectorDictionary` and
  W02's `Lexicon`, `ProjectDictionary`, `NameMap`, `LexiconCheck`, `Orthography`, and W03's
  `ModeBLexer`, `KeywordTable` as they are.

---

## 8. What the test writer must know

- Copy `evidence/W08/fixtures/` to `Tests/Fixtures/W08/` and verify with `fixtures.sha256`
  (TP §0.3). Do not regenerate the index dumps or graphs: they are real tool output.
- The goldens were produced by `evidence/W08/reference/scanref.py` (`scan`, `syntactic`, `audit`
  subcommands), which implements TL §3.3–§3.6 and §4; if a golden seems wrong, check the rule in
  TL first, then the reference; a disagreement between TL and a golden is a design bug to report,
  not to fix silently.
- Locked Swift tests read only `Tests/Fixtures/W08/`; script checks do everything that needs the
  SDK, the toolchain or `.mode-a/`.
- W08.1's real-app goldens are produced by `scripts/w08-goldens.sh` at implementation time and
  reviewed against `evidence/W08/experiments/` and `SYMBOLS.md` before they are locked (TP §2.2).
- `W08.3.sh` needs a fixture package (`Tests/Fixtures/W08/audit-build/`) whose `.gikh` file must
  be in `gikh fmt` form; write it with `gikh fmt` (W05) at lock time.
- Never write `\u` + four hex digits without braces.

VERDICT: DESIGN COMPLETE
