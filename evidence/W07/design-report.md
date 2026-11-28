# W07 design report — the ביבליאטעק generator and modules

Designer: design-w07 (claude-opus-5-5), 2026-11-28, in workspace `.worktrees/w07-design`.
Delivers: [`docs/bibliotek-generator.md`](../../docs/bibliotek-generator.md) (cited BG §N),
[`docs/w07-test-plan.md`](../../docs/w07-test-plan.md) (TP §N), and the API skeleton. All
experiments ran under `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/w07/` with Xcode 27.2
(27B52), Swift 6.4.2 (swiftlang-6.4.2.1.9), SDK macosx27.2 (26B118); command-line builds only,
no GUI app launched.

---

## 1. Files created (all new; no existing file edited)

| File | What |
|---|---|
| `docs/bibliotek-generator.md` | the W07 specification |
| `docs/w07-test-plan.md` | tests for W07.1–W07.7: fixtures (complete), expected outputs byte for byte, errors, script checks |
| `Sources/GikhCore/BibliotekError.swift` | `BibliotekError` |
| `Sources/GikhCore/BibliotekConfig.swift` | `WrapperGroup`, `InterfaceSource`, `InterfaceLocation`, `BibliotekConfig`, `SelectedSymbol`, `BibliotekSelection`, `InterfaceText` |
| `Sources/GikhCore/BibliotekGenerator.swift` | `DeclarationKind`, `FallbackClass`, `UnwrappedReason`, `InterfaceDeclaration`, `InterfaceReader`, `BibliotekMissingWord`, `GeneratedFile`, `BibliotekGeneration`, `BibliotekGenerator` (`generate`, `missingWords`, `compiledModuleName(ofTarget:)`) |
| `Sources/GikhCore/BibliotekManifest.swift` | `WrapperModule`, `ManifestEntry`, `UnwrappedSymbol`, `BibliotekManifest` (`text`, `load`, `compiledSource`, `fallbackContexts`, `dictionaryEntries`) |
| `Sources/GikhCore/BibliotekDictionary.swift` | `BibliotekDictionary.derive` (W07.3), `FormViolation`, `BibliotekFormCheck` (W07.1) |
| `Sources/GikhCore/InterfaceDiff.swift` | `InterfaceSymbol`, `InterfaceDiffResult`, `InterfaceDiff` (W07.7) |
| `Sources/GikhCore/MacroSelectorDictionary.swift` | dictionary 5 loader (W07.6) |
| `evidence/W07/design-report.md` | this report |

Every body is `fatalError("unimplemented: W07")`. `NO_COLOR=1 swift build --build-tests
-Xswiftc -warnings-as-errors` is clean (first build 43.7 s; last rebuild after the final skeleton
edits 5.6 s, "Build complete!", no warning). The skeleton does not import swift-syntax in any
public signature.

**Changes to existing files that the implementer must make** (not made here):

1. `Package.swift`: add `.package(url: "https://github.com/apple/swift-argument-parser.git",
   exact: "1.8.2")` (URL, not path: E4); add one target per group plus the umbrella with
   `path: "Sources/ביבליאָטעק/<target>"` and the product `ביבליאָטעק` (BG §8.3). `Package.resolved`
   changes; the SwiftPM fixtures under `Spikes/` that resolve the root package need theirs
   regenerated (as in D-0019).
2. `Sources/gikh/main.swift`: a `bridge` subcommand with the options of BG §14.
3. `Sources/GikhCore/Generated/CompiledBibliotek.swift`: new generated file (BG §8.4).
4. New files `bibliotek/config.yaml`, `bibliotek/selection.yaml`,
   `bibliotek/macros-and-selectors.yaml`, `bibliotek/interfaces/ArgumentParser.swiftinterface`.
5. New task files: one `fallback` task per class of §5 below (8 classes), and a `translation`
   task for the module-name words of §4 Q3.
6. `scripts/checks/W07.1.sh`–`W07.7.sh` (TP §3–§9) and `Spikes/bibliotek-client/` (TP §4.2).

---

## 2. Experiments

Paths are under `tmp/w07/`. "OK" means it built with `-warnings-as-errors` (and ran, where said).

| # | What | Command / setup | Outcome |
|---|---|---|---|
| E1 | Where the interfaces are | `xcrun --show-sdk-path` vs `xcrun --sdk macosx --show-sdk-path`; `find` | **Plain `xcrun --show-sdk-path` returns `/Library/Developer/CommandLineTools/SDKs/MacOSX.sdk`** although `xcode-select -p` is Xcode; `--sdk macosx` gives `…/MacOSX27.2.sdk`. 1 096 `.swiftinterface` files (via the symlink: `find "$SDK/"`). Paths and sizes in BG §3.1 |
| E2 | Parse every interface with swift-syntax 604 (release probe, `probe/`) and count declarations | `probe <files>` | 0 diagnostics for all Swift interfaces; 0.01–0.20 s each. Counts (func/init/var/types): Swift 6194/1604/2150/1261; Foundation(Swift) 2525/948/2846/…; SwiftUI 2840/2040/2153; SwiftUICore 2205/708/2194; Foundation(Clang) 4042/1405/5660; AppKit(Clang) 4213/838/6011. **About 6 220 distinct English words** across them. Attribute census in BG §7.2 (`@available` 30 449, `@_originallyDefinedIn` 7 115, `@inlinable` 4 237, …) |
| E3 | Clang modules | `xcrun swift-synthesize-interface -module-name Foundation -sdk … -target arm64-apple-macos27.0 -include-submodules [-print-fully-qualified-types]` | Works: Foundation 5.1 MB / 94 494 lines in 2.9 s, AppKit 1.8 MB in 7.3 s; `URLSession`, `FileManager`, `NSView` are there and **in no `.swiftinterface`**. Two runs: same SHA-1 (deterministic). Foundation output: 10 parse diagnostics, all from one `@abi(…)` attribute at line 57 868 |
| E4 | ArgumentParser | clone 1.8.2; scratch package; `swift build -Xswiftc -enable-library-evolution -Xswiftc -emit-module-interface` | Interface emitted (39 KB, 659 lines, parses). A SwiftPM package with targets `״יסוד`, `״ארגומענט־פארזער`, umbrella `ביבליאָטעק` and a CLI using `@״אפציע(נאמען: .קורץ־און־לאנג, הילף: "וויפל מאל") var מאל: Int = 1` **builds and runs** (`--help` prints Yiddish option names). With a *path* dependency, `-Xswiftc -warnings-as-errors` fails on ArgumentParser's own deprecation warnings; with a *URL* dependency it builds. `extension ParsableCommand { public mutating func run() throws }` exists (default `run()`) |
| E5 | Scale | 500 / 5 000 generated wrappers in one module | 1.15 s / 4.93 s to build; dylib 158 KB / 1.1 MB |
| E6 | Basic forms (`exp/e01`) | typealiases (`String`, generic `Array<Element>`), computed property, labelled methods, generic `replacingOccurrences`, `init(חזרן:צאל:)`, static var, mutating, typed-throws `map`, `rethrows` `filter`, `async throws` static on `Task`, `throws` init on `Data` | OK and runs. **`@_transparent` on a `subscript` declaration: "error: '@_transparent' attribute cannot be applied to this declaration"**; on its `get` accessor: OK |
| E7 | Enums, overloads, classes, protocols (`exp/e02`) | static-var forwarding of cases; two overloads differing only by parameter type; settable forwarding property; nested-type typealias in extension; `@available(macOS 99, *)` member; class subclassed through its typealias; protocol extension forwarding | OK. `if case .אייגן(let n) = …` (payload through a static func): **"error: 'let' binding pattern cannot appear in an expression"** |
| E8 | Duplicates, deprecation, exhaustiveness, class inits (`exp/e03`) | two extensions declaring `func א()` on one type; a deprecated wrapper (marked deprecated) calling a deprecated member; `switch` over a non-`Equatable` enum using forwarded cases without `default`; `convenience init` forwarding on `JSONDecoder`, `URLSession` | **"error: invalid redeclaration of 'א()'"**; the deprecated wrapper compiles with no warning; **"error: switch must be exhaustive"**; convenience inits OK |
| E9 | SwiftUI (`exp/e04`) | `״בליק = View`, `״טעקסט`, generic `״ווערטיקאלער־שטאפל<Content: View>`, `@״צושטאנד` through `typealias = State`, modifiers returning `some View` with copied defaults, `@ViewBuilder` closure label on a `VStack` init, `Button` with `@MainActor` action, static color and alignment forwarding, `var גוף: Body { body }`, **a Yiddish macro declaration `public macro ״באמערקבאר() = #externalMacro(module: "ObservationMacros", type: "ObservableMacro")`** | All OK (type-check and link) |
| E10 | SwiftData (`exp/e05`) | Yiddish `macro ״מאדעל()` and `macro ״פרעדיקאט` pointing at Apple's implementations; `@״סביבה(\.מאדעל־קאנטעקסט)` through a forwarding `EnvironmentValues` property | OK |
| E11 | `body` (`exp/e06`) | `struct V: ״בליק { var גוף: some ״בליק { Text("x") } }` with `extension View { var גוף: Body { body } }` | **"error: type 'V' does not conform to protocol 'View'"** |
| E12 | Generic aliases and imports (`exp/e07`) | `typealias ״פאר־יעדן<Data, ID, Content> = ForEach<Data, ID, Content>`; `typealias = ObservableObject`, `Published` | **"error: type 'Data' does not conform to protocol 'RandomAccessCollection'"** until the `where` clause is copied; **"'ObservableObject' aliases 'Combine.ObservableObject' and cannot be used here because 'Combine' was not imported by this file"** until `import Combine`. With both, and with **module selectors in ordinary source** (`SwiftUICore::ForEach`, `Swift::Hashable`): OK. Result-builder (`@״בליק־בויער`) and global-actor (`@״הויפט־אקטיאר`) attributes through typealiases: OK |
| E13 | Stdlib generics (`exp/e11`) | `״זאמלונג = Swift::Collection` used as `some ״זאמלונג<Int>`; `Optional` and `Result` aliases with `~Copyable` constraints; `.גארנישט`, `.הצלחה(1)` | OK and runs |
| E14 | Inside macros (`exp/e08`) | `#Predicate<Item> { $0.name.צאל > 0 }` and `{ $0.name.הייבט־אן(מיט: "א") }`; `@״מאדעל` with a Yiddish `@״אטריביוט(.איינציק)` macro; `-Xfrontend -dump-macro-expansions` | Property: compiles. Method: **"error: The הייבט־אן(מיט:) function is not supported in this predicate (from macro 'Predicate')"**. Yiddish attribute: compiles, but the expansion has `PropertyMetadata(name: "code", …, metadata: nil)`; with English `@Attribute(.unique)` it is `metadata: SwiftData.Schema.Attribute(.unique)` — **silently lost** |
| E15 | Misc (`exp/e09`) | `@MainActor` `NSView` forwarding; `.buttonStyle(.בולט)` through `extension PrimitiveButtonStyle where Self == BorderedProminentButtonStyle`; `Text.שריפט` and `View.שריפט` overloads; variadic `func דרוקן(_ items: Any...) { print(items) }` | OK; overload resolution picks `Text`'s. The variadic wrapper prints **`[1, 2]`** for `דרוקן(1, 2)`: not a rename |
| E16 | Overrides, requirements (`exp/e10`) | `override func לאדן־בליק()` on `NSViewController`; `Identifiable` with a Yiddish `id`; a Yiddish `CodingKeys` enum | **"error: method does not override any method from its superclass"**; **"error: type 'P' does not conform to protocol 'Identifiable'"**; the Yiddish `CodingKeys` compiles and is ignored (synthesis makes its own) |
| E17 | `@State` in SDK 27.2 (`exp/e12`) | `-dump-macro-expansions` of English `@State private var n = 0` | SwiftUICore declares **`macro State`** (and `_SwiftData_SwiftUI` declares **`macro Query`**); English `@State` expands the macro (`_StatePropertyWrapperStorage`, `_stateNil`). `@״צושטאנד` through the typealias reaches the old property-wrapper struct instead: compiles, different code |
| E18 | Selectors (`exp/e13`) | `#selector(״אפליקאציע.terminate(_:))` and `#selector(״אפליקאציע.ענדיקן(_:))` | first OK; second **"error: argument of '#selector' refers to instance method 'ענדיקן' that is not exposed to Objective-C"** |
| E19 | Zero cost | `nm -u` of the E6 client (built at the default `-Onone`) | 0 references to the wrapper module; the client calls `Swift.String.count.getter` and `String.hasPrefix` directly |
| E20 | The test fixture end to end (`fixture/`) | real module `Kit`; its interface from `swiftc -emit-module-interface`; the expected wrapper and umbrella of TP §1.6–1.7 compiled as modules `_קיט` and `ביבליאטעק` against it with `-warnings-as-errors`; a client using every wrapper through `import ביבליאטעק` only | OK and runs (`8 5 16 9 2.0 2.0`, `l`, `1`); `rethrows` is preserved (the client's needless `try` was itself an error); `Kit::Box<Value>.Label` works as a nested alias; `nm -u` shows no wrapper symbol |
| E21 | Module-name mangling | SwiftPM target `״פּפֿאַבּיִשׂ־טעסט` | module `_פּפֿאַבּיִשׂ_טעסט`: scalars `005F 05E4 05BC 05E4 05BF 05D0 05B7 05D1 05BC 05D9 05B4 05E9 05C2 005F 05D8 05E2 05E1 05D8` — only ״ and ־ become `_`; every point survives; `ביבליאָטעק` (U+05B8) compiles as itself (E4) |
| E22 | Fixture checks | `probe` on every `.swift`/`.swiftinterface` fixture; `gikh lexicon --check` on the fixture lexicon; Ruby `YAML.load_file` on every YAML fixture | 0 diagnostics; "28 entries, 0 candidates, no conflicts"; all parse |

---

## 3. Decisions not settled by the design doc

Each is tentative, chosen as the simplest that meets W07.1–W07.7. For `DECISIONS.md`.

1. **Selection list, not "everything translatable"** (BG §5). Alternatives: wrap every
   declaration whose words the lexicon has; wrap whole frameworks. Reason: E2/E5 numbers (60 000
   declarations, 6 200 words, collisions that are each the user's call), and the design doc's
   scope "exactly what the five example apps need". Size and build time are not the constraint
   (5 000 wrappers: 4.9 s).
2. **Selection unit = (namespace, English signature); all overloads together** (BG §5, §9.2).
   Alternative: per overload (by type). Reason: it is `NameMap`'s unit; a translation is
   lexical, so overloads share it.
3. **Namespaces are group-based and use the declaring type's module** (BG §6.2): `SwiftUI.View`
   for SwiftUICore's `View`; `Swift.String` for Foundation's `String` extensions. Alternatives:
   the defining module (`SwiftUICore.View`) — what the index reports, but not what a developer
   imports; the extension's module — splits one type's members over several namespaces and hides
   real collisions. W06/W08 must map an index USR's module to the group with the same
   configuration.
4. **Groups are declared in `bibliotek/config.yaml`, including re-exports** (BG §4). Alternative:
   infer from `@_exported import` lines. Reason: Clang re-exports are invisible in interfaces;
   W07.2's client check proves every declared re-export.
5. **Clang APIs come from `swift-synthesize-interface`** (BG §3.2). Alternatives: symbol graphs
   (`swift-symbolgraph-extract`, JSON, a second parser); reading Objective-C headers. Reason:
   it is plain Swift, so one reader (swift-syntax) covers everything; deterministic (E3).
6. **ArgumentParser's interface is committed** (BG §3.3). Alternative: produce it on every
   generation. Reason: tests and W08.4 need fixed inputs; Apache-2.0 allows it.
7. **Types are copied verbatim with module selectors; every call is qualified** (`self.`,
   `Self.`, `M::`) (BG §7.3). Alternative: unqualified names. Reason: no shadowing by parameters
   or generic parameters (`Data`, E12), and member import visibility needs explicit imports
   anyway.
8. **Internal parameter names and generic parameter names stay English** (BG §7.2). Alternative:
   translate them. Reason: they are not part of any signature, never appear in `.gikh` files,
   and translating them would make more symbols depend on more words. They do appear in Xcode's
   completion placeholders (see Q5).
9. **B→C adds `import <Swift group's wrapper>` to every Mode C file** (BG §16.1). Alternative:
   every wrapper re-exports the Swift group and files with no import get nothing; or import the
   umbrella everywhere. Reason: mirrors Swift's implicit `import Swift`; a file with no import
   still needs `״שטריקל`.
10. **One member per extension block** (BG §7.3). Alternative: group members by extension
    header. Reason: each member then carries its own `where` and availability exactly; the
    output is longer but trivially deterministic and diffable.
11. **Declaration order: namespace, then signature, by Unicode scalars; overloads in input
    order** (BG §7.4).
12. **Attribute copy/drop/skip lists** (BG §7.2), from E2's attribute census. Unknown attributes
    skip the declaration (`unsupported`) rather than guess.
13. **Deprecated and unavailable declarations are not wrapped, and are not "covered" for W07.5**
    (BG §6.3, §15.2). Alternative: wrap them with the deprecation copied (E8 shows that compiles
    without warnings). Reason: with warnings as errors the examples cannot use them anyway.
14. **`init`/`subscript` with only `_` labels are `no-rename-needed` and count as covered**
    (BG §6.3). Reason: the Yiddish form would equal the English one (recursive or redeclared).
15. **Requirements win over same-signature extension members in a protocol namespace** (BG §7.1).
    Reason: E8's redeclaration error.
16. **Subscript signatures keep the base `subscript` on the Yiddish side** (BG §7.1, §9.4).
    Alternative: empty base as for `init` — would collide with an `init` of the same labels.
17. **The label `wrappedValue` of property-wrapper initializers stays English** (BG §7.1).
    Reason: the compiler calls `init(wrappedValue:…)` for `@X var v = 1`; it never appears in
    Mode B. LexiconCheck ignores Latin letters.
18. **A collision fails generation; nothing is written** (BG §7.1). Alternative: skip both
    symbols with a report. Reason: the design doc says duplicates fail loudly and a genuine
    collision is the user's decision.
19. **A missing word leaves the symbol unwrapped (fallback class `untranslated`) and generation
    succeeds; a missing module-name word fails generation** (BG §8.1, §15). Reason: the brief
    (never invent, count as fallback) for symbols; a library with a missing module name has no
    place to put anything. `--missing-words` reports both without failing.
20. **Manifest format** (BG §9.1): one-line flow items, every string double-quoted, fixed key
    order. Alternative: block style. Reason: diffs, determinism, a trivially exact reader.
21. **Dictionary 2 reaches B→C as manifest text embedded in the binary**
    (`CompiledBibliotek.swift`, BG §8.4). Alternatives: a resource bundle; a path argument to
    the plugin. Reason: the plugin runs `gikh` inside other packages; same pattern as the
    compiled keyword table. Derivation from sources (W07.3) proves the manifest equals the
    sources, which is what the design doc's "derived from the source files" requires.
22. **Fallback contexts live in the manifest** (`fallback: [requirement]`), not in the sources
    (BG §9.1). Reason: they are facts about the English declaration; the sources stay plain
    Swift; derivation compares the name triples only.
23. **Dictionary 5 uses namespaces `#macro` and `#selector.<type>`** (BG §12.1). Reason: macro
    and type can share an English name (`Predicate`, `Observable`, `State`), and `NameMap`
    rejects two English signatures in one namespace.
24. **`@State` and `@Query` in attribute position are dictionary-5 macros** (BG §12.2, E17).
25. **No Yiddish macro declarations in W07** although they work for some macros (E9, E10):
    they are not a W07.1 form and `@Model` silently ignores Yiddish property attributes (E14).
    A W11 candidate, macro by macro, each with an expansion test.
26. **`arguments: english` for `#Predicate`/`#Expression`** and its B→C rule (BG §12.3, E14).
27. **SDK diff symbols = (namespace, kind, signature) of non-deprecated, available
    declarations; a new overload is not a new symbol; newly deprecated counts as removed**
    (BG §13). Macros are not in the diff (they are not dictionary 2).
28. **Wrapper modules build in the package's Swift 6 language mode.** If a copied declaration
    fails there, the implementer adds it to an exclusion (reason `unsupported`) — not anticipated
    from the experiments, which all used Swift 6 mode.
29. **`gikh bridge` options** (BG §14), including `--check` for W08.4, `--verify-dictionary`
    (W07.3), `--lexicon-check` (W07.4), `--coverage` (W07.5), `--forms` (W07.1).
30. **Generated sources under `Sources/ביבליאָטעק/<target>/`, umbrella spelled pointed
    (`ביבליאָטעק`) as approved** (A3's default).

---

## 4. Open questions for the user (each with the answer designed around)

- **Q1. "Everything" vs the examples' symbols.** Tentative: the selection list (decision 1).
  Cost of changing later: low — the generator is the same; only the selection grows.
- **Q2. Namespaces for re-exported modules** (`SwiftUI.View` though `View` is in SwiftUICore).
  Tentative: group-based (decision 3).
- **Q3. Module names need ten words that the lexicon lacks:** `swift`, `core`, `graphics`,
  `observation`, `UI` (an acronym: your decision), `charts` (the plural; `chart` exists), `kit`,
  `uniform`, `identifiers` (plural), `parser`. Tentative: the translator drafts suggestions
  (acronym pattern for `UI`: ו״י); generation fails until they exist (decision 19). Also: is a
  framework group per Apple module what you want (`״קאר־גראפיק` for CoreGraphics), or fewer,
  larger Yiddish modules? Tentative: one per framework the examples use, plus CoreGraphics,
  because both SwiftUI and AppKit re-export it.
- **Q4. The implicit import of the stdlib wrapper in Mode C** (decision 9). Tentative: yes.
- **Q5. English internal parameter names in ביבליאטעק** (shown in Xcode's completion
  placeholders, never in `.gikh`). Tentative: English (decision 8).
- **Q6. Yiddish macro declarations** work for `@Observable` and `#Predicate` but silently break
  `@Model`'s property attributes. Tentative: no macro declarations now; dictionary 5 English
  fallbacks; W11 evaluates each macro.
- **Q7. Deprecated APIs**: not wrapped (decision 13).
- **Q8. A selection collision fails generation** (decision 18): every such case comes to you.

---

## 5. Fallback classes found (for W11; each a `fallback` task)

| Class | Reproducer (minimal) | Compiler result |
|---|---|---|
| `requirement` | `extension View { public var גוף: Body { @_transparent get { body } } }` then `struct V: ״בליק { var גוף: some ״בליק { Text("x") } }` (E11) | error: type 'V' does not conform to protocol 'View' |
| `requirement` (silent) | `struct K: Codable { let א: Int; enum ״קאדירונג־שליסלען: String, CodingKey { case א } }` (E16); a `ParsableCommand` with `func לויפן()` instead of `run()` (E4: default `run()` exists) | compiles; the Yiddish declaration is never used |
| `requirement` (`id`) | `struct P: Identifiable { let אידענטיפיקאטאר: Int }` (E16) | error: type 'P' does not conform to protocol 'Identifiable' |
| `override` | `final class C: NSViewController { override func לאדן־בליק() {} }` (E16) | error: method does not override any method from its superclass |
| `enum-case-pattern` (exhaustive) | forwarded `static var פירנדיק: Side { .leading }`; `switch ז { case .פירנדיק: …; case .נאכפאלגנדיק: … }` (E8) | error: switch must be exhaustive |
| `enum-case-pattern` (payload) | `static func אייגן(_ n: Int) -> Side { .custom(n) }`; `if case .אייגן(let n) = …` (E7) | error: 'let' binding pattern cannot appear in an expression |
| `variadic` | `@_transparent public func דרוקן(_ items: Any..., separator: String = " ") { print(items, separator: separator) }`; `דרוקן(1, 2)` (E15) | compiles; prints `[1, 2]` |
| `macro` (dictionary 5) | `@״מאדעל` declared as `#externalMacro(module: "SwiftDataMacros", type: "PersistentModelMacro")` with `@״אטריביוט(.איינציק) var code: Int` (E14) | compiles; `metadata: nil` (unique constraint lost) |
| `macro` (`@State`, `@Query`) | `@״צושטאנד` via `typealias ״צושטאַנד<Value> = State<Value>` (E17) | compiles; the property-wrapper struct, not SDK 27.2's `State` macro |
| `macro-argument` | `#Predicate<Item> { $0.name.הייבט־אן(מיט: "א") }` (E14) | error: The הייבט־אן(מיט:) function is not supported in this predicate |
| `selector` | `#selector(״אפליקאציע.ענדיקן(_:))` (E18) | error: argument of '#selector' refers to instance method 'ענדיקן' that is not exposed to Objective-C |
| `untranslated` | a selected symbol with a word not in the lexicon | — (cleared by translation) |
| `unsupported` | declarations with `@_lifetime`, `~Escapable`, `@_opaqueReturnTypeOf`, an unknown attribute, or inside a parse diagnostic (`@abi`, E3) | not attempted |

Not a fallback (works by rename, verified): typealiases of structs, classes, enums, protocols
(conformance and subclassing through the alias, `some`/`any`, primary associated types), generic
aliases with copied constraints, property wrappers through aliases (`@״סביבה`, `@״אפציע`,
`@״פארעפנטלעכט`), result builders and global actors through aliases, methods, overloads by
type, static members, `convenience`/struct/failable initializers, `async`/`throws`/typed
`throws`/`rethrows`, `mutating`, settable properties and subscripts, `@MainActor` members,
implicit-member statics on constrained protocol extensions (`.buttonStyle(.בולט)`), key paths to
forwarded properties (`\.מאדעל־קאנטעקסט`), nested types, enum cases in expressions and
`==`-comparisons, the type part of `#selector`.

---

## 6. Contradictions and gaps in the design doc

1. **"Generated from Apple's interfaces … `.swiftinterface` files"** misses most of AppKit and
   Foundation's classes, which are Objective-C (E3). Filled by `swift-synthesize-interface`.
2. **"`@_transparent` (falling back to `@_alwaysEmitIntoClient` only where `@_transparent` is
   rejected)"**: the only rejection found is on a `subscript` declaration, and accessor-level
   `@_transparent` covers it; the fallback is never needed.
3. **"Source files are the dictionary … not from YAML"** vs W07.3's "the generator's own mapping
   manifest" and B→C running inside other packages: resolved by deriving from sources for the
   check and project extensions, and shipping the (proven-equal) manifest in the binary
   (decision 21).
4. **"One Swift module per Apple framework"**: frameworks re-export lower modules (SwiftUICore,
   CoreGraphics, `_Concurrency`) and cross-import overlays (`_SwiftData_SwiftUI`); "per
   framework" is read as per configured group (decision 4).
5. **Macros**: the design puts `@Model`, `@Query` in dictionary 5 and says macros "cannot help"
   for `body`; it does not mention that Yiddish macro declarations are possible (E9, E10) or that
   `@State`/`@Query` are macros in this SDK (E17). Recorded in decisions 24–25.
6. **"A ביבליאטעק that contains only renames keeps A↔B one-to-one"**: true for the wrapped
   symbols; the `wrappedValue` label (decision 17) and the English `subscript` base (decision 16)
   are Latin text inside dictionary-2 signatures, never visible in Mode B.
7. **Variadic functions** (notably `print`) cannot be renamed at all; the design's examples
   (CLI string processing) will hit this. It is a fallback class.
8. **`xcrun --show-sdk-path`** returns the wrong SDK on this machine (E1); every tool must pass
   `--sdk macosx`.
9. The design doc lists W07.7's SDK diff and `gikh bridge --generate` but not the other
   `bridge` options this design adds (BG §14).

---

## 7. What the test writer must know

- Everything is in TP; fixtures are given complete and were all verified (E20, E22). The
  expected wrapper is 110 lines and must be copied byte for byte, including empty lines and the
  single final `\n`.
- Fixtures contain only Hebrew letters, ״ and ־: no pointed letters, no invisible characters, no
  `\u` escapes. Where a test needs an invisible character, write `\u{…}` in Swift and
  `"\U0000XXXX"` in YAML; never `\u` + four hex digits without braces (the file tools turn it
  into the literal character). Check fixtures with `xxd`.
- Locked tests read only `Tests/Fixtures/W07/` (and, for W07.6's B→C test, the W03 fixture
  lexicon). They never read `lexicon/`, `bibliotek/`, the SDK or `tasks/`; the script checks do.
- `expected/` uses directory names with ״ (`״קיט/`); paths and labels are compared by scalars.
- The W07.6 B→C test depends on W04's API, which was not available to this design; TP §8.1 says
  what to pass and what must come out, and that any adaptation to W04's API is recorded.
- `problem` strings of `invalidValue` are part of the API (BG §4, §5, §12.1).
- Suites: `W07_0_Loaders`, `W07_1_*`, `W07_2_ModuleNames`, `W07_3_Derivation`, `W07_4_Words`,
  `W07_5_Coverage`, `W07_6_MacrosAndSelectors`, `W07_7_SDKDiff`.

VERDICT: DESIGN COMPLETE
