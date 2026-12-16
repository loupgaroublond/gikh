# The ביבליאטעק generator (W07)

This document specifies how ביבליאטעק, Gikh's framework wrapper library, is generated from
Apple's interfaces, what the generated Swift looks like, the files around it (configuration,
selection, manifest, dictionary 5), the checks W07.1–W07.7 run on it, and the `gikh bridge`
command. The Swift API is the skeleton in `Sources/GikhCore/Bibliotek*.swift`,
`InterfaceDiff.swift` and `MacroSelectorDictionary.swift`; the tests are planned in
[`w07-test-plan.md`](w07-test-plan.md). The experiments behind every rule here are in
`evidence/W07/design-report.md` (cited as **E***n*) and, for amendment 1, in
`evidence/W07/design-amendment-1.md` (cited as **E-A***n*).

**About the Yiddish words in this document.** Every Yiddish word that is not in
`lexicon/canonical.yaml` is a placeholder that shows a rule. The generator never invents words:
it uses only the lexicon (§15).

---

## 1. What is generated, in one picture

```
 bibliotek/config.yaml ─┐   (groups, where interfaces are, umbrella, fallback tasks)
 bibliotek/selection.yaml┤  (which English symbols to wrap)
 lexicon/*.yaml ─────────┤  (words)
 SDK .swiftinterface ────┤  (Swift modules)
 swift-synthesize-interface (Clang modules: Objective-C/C APIs)
 bibliotek/interfaces/*.swiftinterface (packages: ArgumentParser)
                         ▼
              read declarations (swift-syntax 604)          §6
              select (namespace + English signature)         §5, §7.1
              translate names (NameConverter, lexicon only)  §15
              emit Swift: typealias + forwarding members     §7
                         ▼
 Sources/ביבליאָטעק/<target>/<target>.swift   one per framework group, plus the umbrella  §8
 bibliotek/manifest.yaml                      what was emitted; dictionary 2 as data      §9
 Sources/GikhCore/Generated/CompiledBibliotek.swift   manifest + dictionary 5 embedded    §8.4
```

`gikh bridge --generate` runs this. The core (`BibliotekGenerator.generate`) is pure: it gets
interface *texts*, the configuration, the selection and the lexicon, and returns file texts and
the manifest. Reading the SDK, running `swift-synthesize-interface` and writing files are the
CLI's job (§14).

---

## 2. Where things live

| Path | What | Written by |
|---|---|---|
| `bibliotek/config.yaml` | groups, interface locations, umbrella word, deployment target, type imports, fallback tasks (§4) | people |
| `bibliotek/selection.yaml` | the symbols to wrap (§5) | an agent from the examples' symbol lists; `gikh scan --format yaml` from W08 on |
| `bibliotek/interfaces/ArgumentParser.swiftinterface` | interface of a package dependency (§3.3) | `gikh bridge --package-interface` |
| `bibliotek/macros-and-selectors.yaml` | dictionary 5 (§12) | people / agents (suggested words only) |
| `bibliotek/manifest.yaml` | the generator's mapping manifest (§9) | `gikh bridge --generate` |
| `Sources/ביבליאָטעק/<target>/<target>.swift` | one wrapper module per group (§8) | `gikh bridge --generate` |
| `Sources/ביבליאָטעק/ביבליאָטעק/ביבליאָטעק.swift` | the umbrella module (§8) | `gikh bridge --generate` |
| `Sources/GikhCore/Generated/CompiledBibliotek.swift` | manifest and dictionary 5 as string constants (§8.4) | `gikh bridge --generate` |

Generated files are committed (W08.4 regenerates them and compares). Nothing generated is ever
edited by hand.

---

## 3. Inputs: interfaces

### 3.1 Apple's Swift interfaces

The SDK is `xcrun --sdk macosx --show-sdk-path` (Xcode 27.3: `…/MacOSX27.3.sdk`; 27.2 until D-0154). **Not** plain
`xcrun --show-sdk-path`: on this machine that returns the Command Line Tools SDK (E1). The CLI
always passes `--sdk macosx`, or takes `--sdk <path>`.

The interface of a Swift module is `<module>.swiftmodule/arm64e-apple-macos.swiftinterface`
(the `arm64-apple-macos` file is the same API). Measured (E1, E2):

| Module | Path under the SDK | Size | Lines |
|---|---|---|---|
| Swift | `usr/lib/swift/Swift.swiftmodule/` | 2.5 MB | 60 454 |
| _Concurrency | `usr/lib/swift/_Concurrency.swiftmodule/` | 0.3 MB | 7 932 |
| Foundation (Swift part) | `System/Library/Frameworks/Foundation.framework/Versions/C/Modules/Foundation.swiftmodule/` | 1.3 MB | 23 727 |
| SwiftUI | `System/Library/Frameworks/SwiftUI.framework/Versions/A/Modules/SwiftUI.swiftmodule/` | 2.0 MB | 34 290 |
| SwiftUICore | `System/Library/Frameworks/SwiftUICore.framework/Versions/A/Modules/SwiftUICore.swiftmodule/` | 1.5 MB | 27 907 |
| Charts | `System/Library/Frameworks/Charts.framework/Versions/A/Modules/Charts.swiftmodule/` | 0.2 MB | 3 233 |
| SwiftData | `System/Library/Frameworks/SwiftData.framework/Versions/A/Modules/SwiftData.swiftmodule/` | 0.08 MB | 1 483 |
| AppKit (Swift part) | `System/Library/Frameworks/AppKit.framework/Versions/C/Modules/AppKit.swiftmodule/` | 0.2 MB | 4 153 |
| Observation | `usr/lib/swift/Observation.swiftmodule/` | 0.01 MB | 160 |

swift-syntax 604.0.0 parses every one of them with no diagnostics in 0.01–0.2 s (release
build, E2). Interfaces write qualified names with **module selectors**, `SwiftUICore::View`,
`Swift::Int`, `SwiftUICore::Edge.SwiftUICore::Set`; swift-syntax 604 parses them, and Swift 6.4.2
accepts them in ordinary source too (E12), so the generator copies types verbatim.

SwiftUI re-exports SwiftUICore; most of what developers call "SwiftUI" (`View`, `Text`,
`VStack`, `padding`) is declared in SwiftUICore. `@Query` lives in the cross-import overlay
`_SwiftData_SwiftUI`.

### 3.2 Clang modules: Objective-C and C APIs

`URLSession`, `FileManager`, `NSView`, `NSApplication` and most of AppKit and of Foundation's
classes are **not** in any `.swiftinterface`: they are Objective-C, imported by the Clang
importer. Their Swift view is produced by

```
xcrun swift-synthesize-interface -module-name <Module> -sdk <sdk> \
      -target arm64-apple-macos27.0 -include-submodules -print-fully-qualified-types
```

Foundation: 5.1 MB, 94 494 lines, 2.9 s; AppKit: 1.8 MB, 45 035 lines, 7.3 s (E3). The output
is deterministic (two runs, same SHA-1, E3). It parses with swift-syntax (AppKit with no
diagnostics; Foundation with 10 diagnostics from one `@abi(...)` attribute, E2: the reader
skips the declaration a diagnostic falls in and records it as `unsupported-feature`, §6.3).
With `-print-fully-qualified-types` types are written `Swift.String`, `Foundation.URLRequest`
(dot, not `::`). The synthesis of a module with a Swift overlay contains the overlay too, so a
declaration read from both interfaces is kept once: compared by kind, namespace, signature,
`static`, generic and `where` clauses and parameter and result types, with module qualification
and the ownership words `__shared`, `__owned`, `borrowing`, `consuming` ignored (§18 items 2, 20).

**`CGFloat` printed as `Double` (D-0074 item 5, task 0106 F5).** In the syntheses of
CoreFoundation and Foundation, `swift-synthesize-interface` prints a C `CGFloat` as
`Swift.Double`, while Swift imports it as `CoreFoundation.CGFloat` (`CGPoint.x`, `CGSize.width`);
a real C `double` prints the same, so the text cannot tell them apart. The type of such a
declaration is therefore the compiler's: `gikh bridge` lists, through
`BibliotekGenerator.typeProbes`, every *wrapped* declaration read from an interface labelled
`clang:<Module>` whose type text has `Swift.Double`, and type-checks one probe line per
assignment of `CoreFoundation.CGFloat` to those occurrences (all of them in one
`swiftc -typecheck -swift-version 5` run against the same SDK and target, with every SDK module
of the configuration imported, underscored modules and SwiftUICore aside, as a program importing
ביבליאָטעק sees them: the importer types `CGPoint.x` as `Double` when only Foundation is loaded
and as `CGFloat` once CoreGraphics is, so the answer depends on the imports): a property as
`let _: (T).Type = type(of: v.x)`, a function or initializer as its unapplied reference with the
function type written out (`let _: (CoreFoundation::CGPoint) -> (P) -> R = CoreFoundation::CGPoint.f(l:)`).
Metatypes and function types are compared exactly: the implicit `Double`↔`CGFloat` conversion of
values does not apply to them. If the text as synthesized type-checks, nothing changes (the
memberwise `CGPoint(x:y:)` printed `Double` resolves to the overlay's real `Double` overload). If
exactly one other assignment type-checks, it is the correction; none or several stop the run. A
generic, mutating, effectful-getter, operator or subscript declaration cannot be named by such a
probe: it is reported on standard error (`type not probed (<why>): …`) and left as synthesized.
The corrections are passed to `BibliotekGenerator.generate(…, typeCorrections:)`, applied to the
wrappers, and recorded in the manifest's `typeCorrections` (§9.1). `--generate --check` probes again
and compares, so a changed SDK shows as a differing manifest and library.

A corrected type is only half of it: the wrapper module itself must be compiled with the same
view of the C declaration as the programs that use it. That is the configuration's `typeImports`
table (§4, §7.4; D-0123).

### 3.3 Packages: ArgumentParser

A package ships no interface. ArgumentParser's is produced once, from the version pinned in
`Package.swift` (1.8.2), by building it with library evolution:

```
swift build -Xswiftc -enable-library-evolution -Xswiftc -emit-module-interface
```

in a scratch package that depends on it (E4; 39 187 bytes, 659 lines, parses cleanly). The
result is committed as `bibliotek/interfaces/ArgumentParser.swiftinterface`, with its version in
the first comment line the CLI adds. `gikh bridge --package-interface ArgumentParser` regenerates
it (§14). ArgumentParser is licensed Apache 2.0, so committing its interface is fine.

**Root package dependency:** `swift-argument-parser` must be a URL dependency
(`.package(url: "https://github.com/apple/swift-argument-parser.git", exact: "1.8.2")`), not a
path dependency: with a path dependency `swift build -Xswiftc -warnings-as-errors` fails on
ArgumentParser's own deprecation warnings; with the URL dependency it builds (E4).

---

## 4. `bibliotek/config.yaml`

```yaml
format: 1
deploymentTarget: "27.0"
umbrella: ביבליאָטעק
groups:
  - {english: Swift, modules: [Swift, _Concurrency, _StringProcessing], reexports: []}
  - {english: ObjectiveC, modules: [ObjectiveC], reexports: [Swift]}
  - {english: Foundation, modules: [Foundation, CoreFoundation, _DarwinFoundation1, _DarwinFoundation3], reexports: [Swift, ObjectiveC, Observation]}
  - {english: Observation, modules: [Observation], reexports: [Swift]}
  - {english: CoreGraphics, modules: [CoreGraphics], reexports: [Foundation]}
  - {english: UniformTypeIdentifiers, modules: [UniformTypeIdentifiers], reexports: [Foundation]}
  - {english: Symbols, modules: [Symbols], reexports: [Foundation]}
  - {english: SwiftUI, modules: [SwiftUI, SwiftUICore], reexports: [Foundation, CoreGraphics, Observation, UniformTypeIdentifiers, Symbols]}
  - {english: Charts, modules: [Charts], reexports: [SwiftUI]}
  - {english: SwiftData, modules: [SwiftData, _SwiftData_SwiftUI], reexports: [Foundation, Observation]}
  - {english: AppKit, modules: [AppKit], reexports: [Foundation, CoreGraphics, UniformTypeIdentifiers]}
  - {english: ArgumentParser, modules: [ArgumentParser], reexports: [Swift]}
interfaces:
  - {module: Swift, sdk: usr/lib/swift/Swift.swiftmodule/arm64e-apple-macos.swiftinterface}
  - {module: _Concurrency, sdk: usr/lib/swift/_Concurrency.swiftmodule/arm64e-apple-macos.swiftinterface}
  - {module: _StringProcessing, sdk: usr/lib/swift/_StringProcessing.swiftmodule/arm64e-apple-macos.swiftinterface}
  - {module: ObjectiveC, sdk: usr/lib/swift/ObjectiveC.swiftmodule/arm64e-apple-macos.swiftinterface}
  - {module: ObjectiveC, clang: true}
  - {module: Foundation, sdk: System/Library/Frameworks/Foundation.framework/Versions/C/Modules/Foundation.swiftmodule/arm64e-apple-macos.swiftinterface}
  - {module: Foundation, clang: true}
  - {module: CoreFoundation, sdk: usr/lib/swift/CoreFoundation.swiftmodule/arm64e-apple-macos.swiftinterface}
  - {module: CoreFoundation, clang: true}
  - {module: _DarwinFoundation1, sdk: usr/lib/swift/_DarwinFoundation1.swiftmodule/arm64e-apple-macos.swiftinterface}
  - {module: _DarwinFoundation3, clang: true, submodule: _stdlib}
  - {module: Observation, sdk: usr/lib/swift/Observation.swiftmodule/arm64e-apple-macos.swiftinterface}
  - {module: CoreGraphics, sdk: System/Library/Frameworks/CoreGraphics.framework/Versions/A/Modules/CoreGraphics.swiftmodule/arm64e-apple-macos.swiftinterface}
  - {module: CoreGraphics, clang: true}
  - {module: UniformTypeIdentifiers, sdk: usr/lib/swift/UniformTypeIdentifiers.swiftmodule/arm64e-apple-macos.swiftinterface}
  - {module: UniformTypeIdentifiers, clang: true}
  - {module: Symbols, sdk: System/Library/Frameworks/Symbols.framework/Versions/A/Modules/Symbols.swiftmodule/arm64e-apple-macos.swiftinterface}
  - {module: Symbols, clang: true}
  - {module: SwiftUI, sdk: System/Library/Frameworks/SwiftUI.framework/Versions/A/Modules/SwiftUI.swiftmodule/arm64e-apple-macos.swiftinterface}
  - {module: SwiftUICore, sdk: System/Library/Frameworks/SwiftUICore.framework/Versions/A/Modules/SwiftUICore.swiftmodule/arm64e-apple-macos.swiftinterface}
  - {module: Charts, sdk: System/Library/Frameworks/Charts.framework/Versions/A/Modules/Charts.swiftmodule/arm64e-apple-macos.swiftinterface}
  - {module: SwiftData, sdk: System/Library/Frameworks/SwiftData.framework/Versions/A/Modules/SwiftData.swiftmodule/arm64e-apple-macos.swiftinterface}
  - {module: _SwiftData_SwiftUI, sdk: System/Library/Frameworks/_SwiftData_SwiftUI.framework/Versions/A/Modules/_SwiftData_SwiftUI.swiftmodule/arm64e-apple-macos.swiftinterface}
  - {module: AppKit, sdk: System/Library/Frameworks/AppKit.framework/Versions/C/Modules/AppKit.swiftmodule/arm64e-apple-macos.swiftinterface}
  - {module: AppKit, clang: true}
  - {module: ArgumentParser, file: bibliotek/interfaces/ArgumentParser.swiftinterface}
typeImports:
  - {type: CGFloat, module: CoreGraphics}
fallbackTasks:
  - {class: requirement, task: "NNNN"}
  - {class: override, task: "NNNN"}
  - {class: enum-case-pattern, task: "NNNN"}
  - {class: variadic, task: "NNNN"}
  - {class: key-path, task: "NNNN"}
  - {class: untranslated, task: "NNNN"}
  - {class: unsupported, task: "NNNN"}
```

This is the whole file for SDK 27.2 (amendment 1); `NNNN` are the ids of the `fallback`
tasks (six, and `key-path` since task 0156), which the orchestrator creates. Every `sdk:` path exists in Xcode 27.2's SDK and every
`clang: true` module synthesizes and parses with no diagnostics except Foundation's one `@abi`
declaration (§3.2; amendment E-A5). Notes:

- **`ObjectiveC`** holds `NSObject` (Clang part) and `ObjCBool` (Swift part); the examples reach
  `NSObject.init()` through `DateFormatter()` and `ObjCBool` through
  `FileManager.fileExists(atPath:isDirectory:)`. Foundation re-exports it.
- **`Symbols`** holds `SymbolEffect` and `.bounce` (`extension Symbols::SymbolEffect where Self ==
  Symbols::BounceSymbolEffect`). SwiftUI re-exports it, as `import SwiftUI` makes `.bounce`
  usable in English.
- **`CGPoint`, `CGSize`, `CGRect`** are declared in the Clang part of **CoreFoundation** in SDK
  27.2, and `CGFloat` in CoreFoundation's Swift part, so their namespaces are
  `Foundation.CGPoint`, `Foundation.CGFloat` (§6.2), not `CoreGraphics.…`. CoreGraphics keeps
  `CGContext`, `CGColor`, `CGImage` and the like.
- Module names, all converting with the current lexicon (`evidence/translations/module-name-words-report.md`):
  `Swift` ״גיך, `ObjectiveC` ״אָביעקטיװ־צע, `Foundation` ״יסוד, `Observation` ״באַאָבאַכטונג,
  `CoreGraphics` ״קערן־גראַפֿיק, `UniformTypeIdentifiers` ״אײנהײטלעך־טיפּ־אידענטיפֿיקאַטאָרן,
  `Symbols` ״סימבאָלן, `SwiftUI` ״גיך־ו״י, `Charts` ״דיאַגראַמען, `SwiftData` ״גיך־דאַטן, `AppKit`
  ״אַפּ־כּלים, `ArgumentParser` ״אַרגומענט־צעגלידערער. (Suggested words; the user reviews them.)

- **A group** is one wrapper module. `english` is the module a developer imports in Mode A and
  the first component of every namespace of the group's declarations (§6.2). `modules` are the
  Swift modules whose declarations it wraps; the first is the one the wrapper
  `@_exported import`s first. `reexports` are other groups whose wrapper modules it
  `@_exported import`s, so that `import SwiftUI`'s Yiddish counterpart brings the Yiddish names
  of what `import SwiftUI` brings in English. The list is declared, not inferred (Clang
  re-exports are invisible in `.swiftinterface` files); W07.2's client check proves each one.
- **`interfaces`**: exactly one of `sdk: <path under the SDK>`, `clang: true`, `file: <path in
  the repository>` per item. Items are read in file order; that order decides the order of
  overloads (§7.4).
- **`submodule`** (optional, only with `clang: true`; task 0222): a dotted path of identifiers
  naming one Clang submodule of `module` (`_stdlib` of `_DarwinFoundation3`). It is synthesized
  alone, `-module-name <module>.<submodule>` without `-include-submodules`, and its declarations
  count as `module`'s (namespace, module selector, `@_exported import`); the manifest's input is
  `clang:<module>`, as for a whole module (one Clang item per module). The reason: the synthesis of a whole module with
  `-include-submodules` prints only the `import` lines of an **explicit** submodule, never its
  declarations, and `exit(_:)` is declared in the explicit submodule `_DarwinFoundation3._stdlib`
  (SDK 27.3). Not given: the whole module, as before. Any other use is
  `invalidValue(key: "submodule", problem: "only with clang" | "not an identifier")`.
- **`umbrella`**: the Yiddish-only lexicon word for the umbrella module (canonical
  `ביבליאָטעק`, sense `library-name`; question A3 still open). Its compiled name equals it (no
  ״ or ־).
- **`deploymentTarget`**: availability is judged against it (§7.2).
- **`typeImports`** (optional; task 0151, D-0123): each item `{type: <name>, module: <module>}`
  says "a wrapper module that names `<name>` must be compiled with `<module>` loaded". A group
  one of whose generated declarations has `type` as a whole identifier (qualified or not;
  `CGFloat` and `CoreFoundation::CGFloat`, not `CGFloatLike`) gets a plain `import <module>`
  among its other modules (§7.4). Nothing is written when `module` is one of the group's own
  modules or the group's interfaces import it already, and the import is never `@_exported`
  (the wrapper module of CoreGraphics re-exports Foundation's, not the other way round).
  `module` must be a module a program can import by that name. The manifest does not record
  the table.

  *Why the row exists.* The Clang importer types the C typedef `CGFloat` as `Swift.Double` in a
  compilation where the Swift module CoreGraphics is not loaded, and as `CGFloat` where it is:
  with only `import Foundation`, `type(of: CGSize().height)` is `Double`. Foundation's
  interfaces do not import CoreGraphics, so the Foundation wrapper module was compiled in the
  `Double` view, while every program that imports ביבליאָטעק has CoreGraphics loaded. The body
  of a `@_transparent` wrapper is serialized into the wrapper module and read back in the
  client: the wrappers of `CGPoint.x`, `y`, `CGSize.width`, `height` recorded a `Double` field,
  the client found a `CGFloat` one, and swift-frontend 6.4.2 crashed in the deserializer with
  no error message (signal 11 in MandatoryInlining at `-Onone`; `@inlinable` only moves it to
  `-O`). Type-checking never reads a serialized body, so W09.0 could not see it; check W09.0b
  compiles each app's Mode C to SIL and does. Measurements:
  `evidence/W09/0151-tests-report.md`.

  *The trigger is the name, which is broader than the risk.* What is at risk is a wrapper whose
  body uses a C or Objective-C declaration with the C type `CGFloat` in its own signature (a
  struct field, a function's or method's parameter or result). Any wrapper naming the type
  gets the import (the Charts module too, which loads CoreGraphics anyway): the line costs
  nothing where it is not needed. A declaration the type probes cannot form (§3.2, "type not
  probed") keeps `Swift.Double` in its text and would not trigger the rule by itself; there is
  none today, and W09.0b and the test `everyWrapperModuleThatSeesCGSizeTypesItsFieldsAsCGFloat`
  see such a module from the outside.

  *When to add a row.* When the Clang importer's typing of a C or Objective-C declaration
  depends on whether some Swift module is loaded, and a wrapper module that touches such
  declarations can be compiled without it. The signs: `gikh bridge --generate` reports a type
  correction (§3.2) for a declaration of a group whose interfaces do not import the module
  that owns the Swift-side type; or a program using a wrapper crashes the compiler "While
  deserializing SIL function", or stops with "reference to declaration … broken by a context
  change", while `-typecheck` passes. The row names the type the importer substitutes and the
  module that must be loaded; then `gikh bridge --generate`, and W09.0b. `CGFloat` is the only
  such type known in SDK 27.2.
- **`fallbackTasks`**: the task id (four digits, quoted) of the `fallback` task that tracks each
  class. The generator fails if it needs a class that has no task
  (`fallbackClassWithoutTask`). The class `key-path` (§10; task 0156, D-0127) is optional: no
  entry needs it, it is B→C's alone, and a configuration without it gives a manifest without it.

Validation, first error thrown (`BibliotekError`): YAML syntax; the document is a mapping; top
keys only `format`, `deploymentTarget`, `umbrella`, `groups`, `interfaces`, `fallbackTasks`, all
required, and the optional `typeImports` (`unknownKey`, `missingKey`); `format` is `1`; then
items in document order, each with exactly its keys (a `typeImports` item: `type` and `module`,
both required, reported at the item's line); `english`, module names and a `typeImports` item's
`type` and `module` match `[A-Za-z_][A-Za-z0-9_]*`
(`invalidValue(problem: "not an identifier")`); `class` is a `FallbackClass` raw value
(`"unknown fallback class"`); `task` is four digits (`"not a task id"`); an interface's module is
in some group (`"module in no group"`); then `moduleInTwoGroups`, `unknownReexport` (also a
group re-exporting itself).

---

## 5. `bibliotek/selection.yaml`

```yaml
format: 1
symbols:
  - {namespace: Swift, english: Set, senses: {set: collection}}
  - {namespace: SwiftUI, english: VStack}
  - {namespace: SwiftUI.View, english: "padding(_:)"}
  - {namespace: SwiftUI.VStack, english: "init(alignment:spacing:content:)"}
  - {namespace: Swift.Sequence, english: "map(_:)"}
  - {namespace: SwiftUI.Edge, english: leading}
```

- **The unit of selection is the dictionary's unit:** a namespace (§6.2) and an English
  signature (`Signature`, docs/lexicon-format.md §7). Every overload with that signature in that
  namespace is wrapped (`padding(_:)` with `CGFloat` and with `EdgeInsets`).
- A type is selected by its plain name in its parent namespace (`SwiftUI` + `VStack`,
  `SwiftUI.Font` + `Weight`); selecting a type wraps only its name, not its members.
- Members are selected where they are **declared**: `map(_:)` lives on `Swift.Sequence`, not
  `Swift.Array`. A selected symbol found in no interface fails generation
  (`selectedSymbolNotFound`, with its line) so typos cannot hide.
- Subscripts are `subscript(label:)`; initializers `init(label:)`; enum cases their plain name,
  or `name(label:)` for a case with a payload.
- **Members of an internal or underscored protocol** are selected on the public type that
  conforms to it: `{namespace: Swift.Array, english: "filter(_:)"}` for `_ArrayProtocol.filter`
  (§6.1).
- Validation: as §4 for file-level keys (`format`, `symbols`); per item the keys `namespace`
  (valid namespace text, no `#`) and `english` (a `Signature` whose base and labels are ASCII
  identifiers, labels may be `_`), both required, and optionally `senses` (§5.1); any other key is
  `unknownKey`; then `selectedTwice`.

### 5.1 Choosing a word's sense (amendment 1)

A lexicon word may have several senses (`set`: `assign` שטעלן / `collection` מענגע; `open`:
`access` / `verb`; `reading`: `activity` / `measurement`). The generator never chooses one
(§15.1). An item chooses for its own symbol:

```yaml
  - {namespace: Swift, english: Set, senses: {set: collection}}
  - {namespace: SwiftUI.Binding, english: "init(get:set:)", senses: {set: assign}}
  - {namespace: Foundation.NSMutableAttributedString, english: "setAttributedString(_:)", senses: {set: assign}}
```

- `senses` is a mapping. Each key is a **lookup key** as the lexicon writes `english` (a
  lower-case word `set`, or an acronym `URL`; docs/lexicon-format.md §3.3), else
  `invalidValue(<item line>, key: "senses", problem: "not an English word")`; each value is a
  sense tag, non-empty (`problem: "empty"`); a list or scalar in place of the mapping is
  `malformed(<item line>, key: "senses", expected: "mapping")`. `senses: {}` is the same as no key.
- **Applied** as the lookup filter of the name conversion of that symbol only (base name and
  every label, §7.1 step 2): a lookup of a chosen key returns only the entries of
  `Lexicon.entries` with that `english` and that `sense`. Other words are looked up as usual. One
  choice per word per symbol: a word used twice in one name gets the same sense both times.
- **Checked by the generator** (it has the lexicon), item by item in selection order, and within
  an item key by key in Unicode-scalar order, before any translation: first whether the key is a
  lookup key of the name, then whether the sense exists. A chosen (word, sense) with no such entry is `unknownSense(<item line>, word:,
  sense:)`; a chosen word that is not a lookup key of the symbol's base name or labels is
  `senseForUnusedWord(<item line>, word:)`. Both fail generation: a choice that does nothing is a
  mistake to fix, not to ignore. A choice for a word with only one entry is allowed if that entry
  has the chosen sense (it pins the word against a later second sense).
- **No choice for an ambiguous word:** as before, unwrapped with reason `ambiguous-words`,
  fallback class `untranslated`, `words` the ambiguous keys; `--missing-words` lists each with its
  sense tags (`BibliotekMissingWord.senses`) so a person can add the choice.
- **The manifest does not record the choice.** Its entry holds the result (`״מענגע`), which is
  all B→C and A↔B use; the choice stays in `selection.yaml`, an input of the deterministic run
  (§17). W08's `gikh scan --format yaml` knows no senses: when its output replaces or diffs the
  selection, existing `senses` keys must be carried over (a W08 consequence, amendment 1 §6).

**Selection policy (decided here; D-candidate 1).** The generator wraps only the selected
symbols, not "everything the lexicon can translate". Numbers (E2, E5): the interfaces the
examples need hold about 60 000 public declarations built from about 6 200 distinct English
words, against 308 suggested words today; 5 000 wrappers build in 4.9 s and 500 in 1.2 s. Size
and build time would allow everything, but "everything" would (a) make the wrapped set change
every time a translator adds a word, (b) surface thousands of signature collisions that are each
the user's decision (design doc: a genuine collision goes to the user) for APIs nobody uses, and
(c) contradict the design doc's scope ("covers exactly what the five example apps need").
Until W08's `gikh scan` exists, the selection is the provisional list written from the examples'
`SYMBOLS.md` files; from W08 on, `gikh scan --format yaml` of the examples' Mode A sources
produces it in this format.

---

## 6. Reading interfaces (`InterfaceReader`)

### 6.1 Which declarations count

From the parsed interface, in source order:

- **Types:** `struct`, `class`, `enum`, `protocol`, `actor`, `typealias` declared `public` or
  `open` at top level or inside a counted type; kind `type`. Plus `associatedtype`s of a counted
  protocol (kind `type`, context `requirement`).
- **Members** of a counted type's body, or of an `extension` of any type: `func`, `var`/`let`
  (each binding of a pattern-binding list), `init`, `subscript`, `public` or `open`. Members
  of a **protocol body** count without a modifier (they are requirements).
- **Enum cases** of a counted enum, one per element (`case leading, trailing` is two).
- **Top-level** `public func` and `public var`/`let`.

**Members of a non-public or underscored protocol** (amendment 1). A member declared in an
`extension` of a protocol that is not counted (it is `internal`, or its name starts with `_`)
is counted once **for each counted type of the same interface that conforms to that protocol**
(in its declaration's inheritance clause or in an `extension T : P`), in that type's namespace,
in conformer order of appearance. `_ArrayProtocol.filter(_:)` in the Swift interface becomes
`Swift.Array filter(_:)`, `Swift.ArraySlice filter(_:)`, `Swift.ContiguousArray filter(_:)`; the
wrapper is emitted in `extension Swift::Array` with the protocol extension's `where` clause and
types copied verbatim (`Self.Element` works there, E-A1). Not counted when the conformance is
itself in another interface.

**Members of an underscored type under its public alias** (§6.1a; task 0138, D-0111 item 1). When
an interface declares a top-level `public typealias A = M._T` without generic parameters, where
`A` is not underscored and `_T` is an underscored struct, class, enum or actor that the **same
interface** declares at top level in its own module `M`, each member declared in an
`extension _T` of that interface (written `M::_T`, `M._T` or `_T`) is counted once in the
namespace of `A`, once per such alias in order of appearance, exactly as any member of an
extension of `A` would be. Foundation's Clang-side text has `public typealias NSRange =
Foundation._NSRange` and `extension Foundation::_NSRange { init(_:in:) … }`: the three overloads
are `Foundation.NSRange init(_:in:)`, and the wrappers are emitted in `extension
Foundation::NSRange`; the underscored name is written nowhere. The limits are deliberate:
members of the hidden type's **body** are not counted (`location`, `length`); an alias in
another interface than the extension does not count (the result would depend on interface
order); a generic alias, an alias of a public type, and an underscored type without a public
alias change nothing. An extension of a `@propertyWrapper` hidden type keeps §7.1's
`wrappedValue` rule.

Not counted: anything else whose base name or any enclosing type name starts with `_`; `deinit`;
operator functions (a name that is not an identifier); `precedencegroup`, `operator` and
`macro` declarations (macros are dictionary 5, §12; five of them are read for §7.5, §6.2a); `@_spi` declarations;
members of extensions whose extended type cannot be resolved (§6.2).

`english` is the declaration's `Signature`: plain name for types, properties and payload-less
cases; `name(label:…)` for functions, `init(label:…)`, `subscript(label:…)`, a case with a
payload `custom(_:)`. A parameter's label is its first name (`_` when it has none).

### 6.2 Namespaces

A namespace is the group's English name followed by the type path:

- the group of a module is the configuration group whose `modules` contain it;
- a top-level declaration of module *M* has namespace *group(M)* (`SwiftUICore`'s `View` →
  `SwiftUI`);
- a member of type *T*, declared in *T*'s body or in an `extension` of *T*, has namespace
  *group(module of T)* `.` *T's type path* — the module that **declares T**, not the module of
  the extension: Foundation's `extension Swift::String { func replacingOccurrences(of:with:) }`
  is in `Swift.String`, and its wrapper is emitted in the Foundation wrapper (§7.4);
- the extended type's module comes from its module selector (`Swift::String`) or, in Clang
  output, from a leading component that is a module of the configuration (`Swift.String`);
  an unqualified name is resolved in the interface's own module. If neither works, the
  extension's members are not counted.

`contexts` (fallback contexts that apply even when the symbol is wrapped):
`requirement` for protocol-body members and associated types; `override` for `open` members of
classes and for `required` initializers; `enum-case-pattern` for enum cases.

### 6.2a Macros (task 0227)

Every top-level `public macro` that is not underscored and not `@_spi` is read apart from the
declarations of §6.1: its module, its namespace (the group of the module), its name, every
attribute as written (`@available`, `@attached(…)`, `@freestanding(…)`), its generic clause,
parameters (as §7.2 reads a function's), result type, definition after `=` (with the `module:` and
`type:` strings of an `#externalMacro`) and `where` clause, and the skip reason of its own
`@available` (§6.3). Macros never enter the outcome of §7.1, the manifest or the coverage: they
are written by §7.5 only.

### 6.3 Skip reasons found while reading

| `skip` | When |
|---|---|
| `deprecated` | an `@available` makes it deprecated on macOS at the deployment target: `@available(*, deprecated…)`, or `@available(macOS, deprecated: V)` / `(OSX, …)` with V ≤ `deploymentTarget`, or a `renamed:` with `deprecated` |
| `unavailable` | `@available(*, unavailable)`, `@available(macOS, unavailable)`, `obsoleted: V` ≤ target, `@available(swift, obsoleted: V)` with V ≤ 6 |
| `no-rename-needed` | an `init` or `subscript` whose labels are all `_` (or none): its Yiddish form would be the English form |
| `variadic` | a parameter type ends in `...` |
| `unsupported-feature` | the original is `@_disfavoredOverload` and its wrapper could be called without a Yiddish label (D-0061); an attribute outside §7.2's lists; `@_lifetime`/`@lifetime`; `@_unsafeNonescapableResult`; a type containing `~Escapable` or `@_opaqueReturnTypeOf`; a closure default (`= { … }`) on a parameter whose function type returns a bare generic parameter that another parameter's type also names (the wrapper would not compile: SE-0347's "cannot use default expression for inference"; three `Slider` initializers in SDK 27.2); a declaration a parse diagnostic falls in |

Each `@available` that applies to the enclosing type or extension applies to the member too.
`@available(macOS, introduced: 10.0, deprecated: 100000)` (Apple's "to be deprecated") is not
deprecated: 100000 > the target.

---

## 7. Generating Swift

### 7.1 Selection, translation, outcome

For each selected symbol, the declarations with that namespace and English signature (none:
`selectedSymbolNotFound`). If a namespace is a protocol and at least one of those declarations is
a requirement, only the requirement declarations are used (a default implementation in an
extension has the same signature; wrapping both would redeclare the wrapper, E8).

Then, in this order, the first that applies decides:

1. every declaration has `skip` `deprecated` → unwrapped, reason `deprecated`; likewise
   `unavailable`; `no-rename-needed`; then the remaining declarations are those with no skip; if
   none is left, the reason is that of the first declaration's skip (`variadic` → fallback
   `variadic`, `unsupported-feature` → fallback `unsupported`);
2. the names translate (§15), with the item's sense choices applied as the lookup filter (§5.1):
   the base name with `NameConverter.toYiddish`'s algorithm (`init` → empty base;
   `subscript` stays `subscript`), each label likewise (`_` stays `_`; the label `wrappedValue` of
   an initializer of a `@propertyWrapper` type stays `wrappedValue`, which the compiler
   requires: it calls `init(wrappedValue:…)` by that name for `@Option var top = 3`. The rule
   holds for an initializer in the type's body and, since task 0139 (D-0111 item 2), for one in
   an `extension` of a type that the **same interface** declares `@propertyWrapper`, which is
   where every ArgumentParser initializer is declared; a property wrapper declared in another
   interface than the extension is not recognized). Any `untranslated` issue → unwrapped `missing-words` (fallback `untranslated`,
   `words` = the missing lookup keys); else any `ambiguous` issue → `ambiguous-words`;
3. otherwise **wrapped**: one manifest entry, and one Swift declaration per remaining overload.

Then all wrapped entries, plus one module entry per group, go through `NameMap(entries:)`; a
`duplicateYiddishName` becomes `BibliotekError.collision` and **nothing is written**. Fixing it
is the user's decision (a lexicon or selection change, recorded in `DECISIONS.md`).

### 7.1a Overload families (D-0084, task 0110)

A call that leaves defaulted labels out reaches every overload of its base name, while the
selection names symbols by full signature. After §7.1 has run for the selection
(`BibliotekGenerating.families`, `Sources/GikhCore/BibliotekFamilies.swift`):

- **Call shape.** What a call of a declaration writes: the labels in parentheses (a defaulted or
  variadic parameter may be left out) and the trailing closures (a suffix of the written
  parameters whose types are functions and that are not `@autoclosure`; none for subscripts). A
  property, a type and a case without payload have the one shape `.`. For an initializer or a
  subscript a shape that writes no translated label (only `_`, and `wrappedValue` of a property
  wrapper) is left out: it reaches the English original, as in English (D-0061). At most the first
  14 optional parameters are varied.
- **Family.** Declarations of one namespace and one English base name, both static or both not,
  both called or both read; unavailable ones are not members; a default implementation of a
  protocol requirement is the same member as the requirement. Two members are *confusable* when
  they share a call shape.
- **Item 1, completion.** A member no rule of its own skips (§6.3) that is confusable with a
  selected or added one is added and wrapped as if selected, to a fixpoint. Its sense choices
  (§5.1) are those of the selected overloads it is confusable with, for the lookup keys it has.
- **Item 2, together or not at all.** When a selected or added member lacks words (missing,
  ambiguous, another keyword's word), every member connected to it by confusability is withheld:
  a selected one becomes unwrapped with the word reason (`missing-words` before `ambiguous-words`
  before `keyword-word`), fallback `untranslated`, `words` those of the members lacking them, in
  §7.4 order. An added one that is withheld is in no list but `incompleteFamilies`;
  `--missing-words` names it in `usedBy`.
- **Item 3, recorded.** A member skipped by a rule of its own (a D-0061 disfavored original,
  variadic, unsupported feature, deprecated) withholds nothing. It is recorded in the manifest's
  `incompleteFamilies` when confusable with a wrapped member, and in `unwrappedOverloads` when a
  wrapped signature has it as an overload (§9.1).
- **Item 4.** An incomplete family is never an error; `gikh bridge --families` lists them.
- **Item 5 (amends D-0061 item 2).** For a call shape that several wrappers of a family share,
  when the one English takes (approximated: the one with the fewest parameters, if unique) is
  disfavored only because an English call could reach it (D-0061 item 2 b), every other wrapper of
  that shape that could take the same call is `@_disfavoredOverload` too, so the ranking among
  wrappers is that of the originals. "Could take the same call" is judged by the parameters the
  shape writes: it is false only when at some position the two types have different concrete
  outermost types (`[SortDescriptor<E>]` against `KeyPath<E, V>`; optionality ignored; a generic
  parameter, `some`, `any` and an `@autoclosure` are open). In SDK 27.2 the rule marks no wrapper
  (check W07.8 requires every attribute in the library to follow D-0061 item 2 a or b).

### 7.2 What is copied from the original declaration

**Copied verbatim** (token by token, §17): generic parameter clauses, `where`
clauses, parameter types (with `inout`, `borrowing`, `consuming`, `sending`, `@escaping`,
`@Sendable`, `@autoclosure`, `@_inheritActorContext`, `isolated`, `repeat each`), default
argument expressions, effects (`async`, `throws`, `throws(E)`, `rethrows`), result types
(`some View`), internal parameter names (a parameter with one name gets that name as its
internal name; one with no usable internal name gets `p0`, `p1`, … by position).

**Declaration attributes, copied** (each on its own line, in source order): `@available(…)` of
the enclosing types (outermost first), then of the enclosing extension, then of the member;
`@discardableResult`; `@_disfavoredOverload`; `@preconcurrency`; `@MainActor` and
`@_Concurrency::MainActor`; `@_unavailableFromAsync`. **Modifiers, copied:** `static` (`class` is
written `static`), `mutating`, `nonmutating`, `nonisolated`, `consuming` and `borrowing` (`__consuming`
is written `consuming`; `_ArrayProtocol.filter` is `consuming`, E-A1). **Parameter attributes**
written before a parameter's first name (`@_inheritActorContext get: …` in `Binding.init(get:set:)`,
`@_implicitSelfCapture`, `@_nonEphemeral`) are copied verbatim in front of the Yiddish label
(E-A3).

**Dropped:** `@inlinable`, `@_alwaysEmitIntoClient`, `@_transparent`, `@inline(…)`,
`@_effects(…)`, `@_semantics(…)`, `@_specialize(…)`, `@_specializeExtension`, `@backDeployed(…)`,
`@_originallyDefinedIn(…)`, `@objc`, `@nonobjc`, `@NSCopying`, `@IBAction`, `@IBOutlet`,
`@export(…)`, `@c`, `@abi(…)`, `@unsafe`, `@safe`, `@frozen`, `@_fixed_layout`,
`@_documentation(…)`, `@_hasMissingDesignatedInitializers`, `@_inheritsConvenienceInitializers`,
`@_implements(…)`, `@_noMetadata`; modifiers `open` (written `public`), `final`, `dynamic`,
`optional`, `override`, `required`, `convenience`. Any other declaration attribute → skip
`unsupported-feature` (§6.3). The lists are the attributes that occur in the interfaces read
(E2's count); a new SDK that brings a new attribute shows up as `unsupported-feature` until it
is classified.

**Added:** `@_transparent` on every function, initializer and accessor (zero cost: at `-Onone`
the client binary references the original API directly and no wrapper symbol, E19). It is
rejected on a `subscript` declaration itself (E6), so subscripts and properties carry it on
their accessors. `@_alwaysEmitIntoClient` (the design doc's fallback) was never needed.

### 7.3 The forms

Indentation is four spaces. *Y* is the Yiddish base name, *E* the English one, *M* the
declaring module of the outermost type (or of a top-level declaration), *T* the type path.
*params* are `[<parameter attributes> ]<Yiddish label> <internal name>: <type>[ = <default>]`,
or `_ <internal name>:` (after the attributes) when the English label is `_`. *args* are `<English label>: <prefix><internal name><suffix>`
(no `label: ` for `_`), prefix `&` for `inout`, `repeat each ` for a pack, suffix `()` for
`@autoclosure`. *effects* are copied; the call is prefixed `try ` if the original throws or
rethrows and `await ` if it is `async` (`try await`).

**Top-level type** (`T` has no parent):

```swift
public typealias Y<GP> = M::E<args>[ where <requirements>]
```

`<GP>` is the original generic parameter clause, verbatim (`<Data, ID, Content>`); `<args>` its
parameter names (`<Data, ID, Content>`; a pack `each T` gives `repeat each T`); the `where`
clause is the original's. A protocol (even with primary associated types) gets no `<GP>`: `some
״זאמלונג<Int>` works through a plain alias (E13). Without the copied `where` clause a generic
alias does not compile (`ForEach`, E12).

**Nested type** (`T` = `Outer[.Mid]`, its parents' generic parameters `P…`):

```swift
extension M::Outer[.Mid] {
    public typealias Y<GP> = M::Outer<P…>[.Mid<P…>].E<args>[ where …]
}
```

(`Kit::Box<Value>.Label` compiles inside `extension Kit::Box`, E20.) An associated type, and
a protocol's own member alias (`FileDocument.ReadConfiguration`, `NSViewRepresentable.Context`;
D-0057 item 4; such an alias is no requirement, so it gets no fallback context):
`extension M::P {` / `    public typealias Y = Self.E` / `}`.

**Members** all sit alone in an extension of the declaring type, `M::T` without generic
arguments, with the original extension's `where` clause (members of a type body or protocol
body get none):

```swift
extension M::T[ where <requirements>] {
    <copied attributes>
    [@_disfavoredOverload ]@_transparent public [static ][mutating ][nonisolated ]func Y<GP>(<params>)<effects>[ -> R][ where …] {
        <try ><await >self.E(<args>)
    }
}
```

**A parameter whose label is its internal name is written once** (task 0139, D-0111 item 2):
`init(wrappedValue: Value, נאָמען name: …)`, not `wrappedValue wrappedValue: Value`, which the
compiler warns about ("extraneous duplicate parameter name"), an error in this package's build.
A different internal name is kept and forwarded (`wrappedValue _wrappedValue: T?`).

**`@_disfavoredOverload` mirrors the original** (D-0061 item 2, replacing D-0057 item 1's "every
wrapper"). It opens a forwarding wrapper's declaration line, once, after the copied attribute
lines, **exactly when** (a) the original is `@_disfavoredOverload`, or (b) an English call could
reach the wrapper: an initializer or subscript (the same base name as the original) callable
without writing a Yiddish label, that is, every labelled parameter has a default, stays English
(`wrappedValue` of a property wrapper), or is the last parameter and of a function type that is
not `@autoclosure` (a trailing closure; only the last parameter counts; D-0074 item 4: a call cannot
pass a closure to an autoclosure, so `Dictionary.subscript(_:default:)` is not reachable without
its Yiddish label). Every other wrapper (and every enum-case form,
type alias and import) carries no such attribute, so among Yiddish overloads the compiler ranks as
among the English ones (a string literal takes the `LocalizedStringKey` overload, a `String` value
the `StringProtocol` one). Where a call fits both an original and its wrapper (`Text("a")`), the
compiler takes the original, so importing ביבליאָטעק changes no existing call. An original that is
disfavored **and** reachable without a Yiddish label is not wrapped (its wrapper would tie with it:
`Button(title) { }`; its unlabelled Yiddish form works through the type alias, its labelled form
has none: task 0107): that overload is skipped as `unsupported-feature`, and a symbol all of whose
overloads are such is unwrapped with that reason.

Receiver: `self` for instance members, `Self` for static ones of structs, enums and protocols,
and **the module-qualified type** (`AppKit.NSColor.clear`, `Kit.Gadget.make(count: count)`) for
static members of classes (D-0058: a `@_transparent` wrapper reading `Self.<member>` in a class
extension crashes Swift 6.4.2 when called); top-level functions are emitted
at top level with receiver `M::` (`Kit::makeBox(value: value)`). The receiver is always written,
so a parameter can never shadow the original.

Initializer: `[@_disfavoredOverload ]@_transparent public init[?](<params>)<effects> {` / `<try >self.init(<args>)` / `}`;
in an extension of a class it is `public convenience init` (E8).

Property (`var`, or `let`), settable (a wrapper is as mutable as its original, D-0057 item 3)
when the original is a `var` whose accessor list has `set`, `_modify`, `modify` (printed `yielding
mutate`) or `unsafeMutableAddress` (`nonmutating set` when that accessor is `nonmutating`), or a
stored `var` with no accessor list in a struct or class. An accessor whose own `@available`
attributes make it deprecated or unavailable (judged as a declaration's, §6.3) does not count
(task 0222): `CommandLine.arguments` has a deprecated `set`, obsoleted in Swift 6, and its wrapper
is read-only, as the property is to a Swift 6 program:

```swift
extension M::T {
    [@_disfavoredOverload ]public [static ]var Y: <type> {
        @_transparent get[ async][ throws] {
            <try ><await >self.E
        }
        @_transparent [nonmutating ]set {
            self.E = newValue
        }
    }
}
```

Subscript: the same accessors with `self[<args>]`, declared `[@_disfavoredOverload ]public
subscript(<params>) -> R`.

Enum case without payload, and with payload:

```swift
extension M::T {
    public static var Y: Self {
        @_transparent get {
            .E
        }
    }
}

extension M::T {
    @_transparent public static func Y(<params>) -> Self {
        .E(<args>)
    }
}
```

A payload element `custom(Swift::Int)` is parameter `_ p0: Swift::Int`; a labelled element
`pair(a: Int)` is `<Yiddish a> a: Int`.

Protocol requirements are wrapped in `extension M::P` the same way (the call dispatches through
the protocol: `self.body`). `body`'s wrapper `גוף` is readable, but a conforming type must still
*declare* `body` (E11): that is the `requirement` fallback.

### 7.4 One file per group

```
// GENERATED by `gikh bridge --generate`. Do not edit.
// <Yiddish module name>: Yiddish names for <group english>.

@_exported import <each module of the group, in config order>
@_exported import <compiled name of each re-exported group's wrapper, in config order>
[@preconcurrency ]import <each other module, sorted by Unicode scalars>

<declaration>

<declaration>
```

- "Other modules": the union of the `import` lines of the group's interfaces, minus `Builtin`,
  names starting with `_`, dotted submodules (`Darwin.sysdir`) and the group's own modules;
  `@preconcurrency` when any of those interfaces writes it. Without them Swift 6's member import
  visibility rejects the wrapper (`ObservableObject` needs `import Combine`, E12).
- To these are added the `typeImports` modules of the configuration (§4; D-0123): for each
  item, in file order, whose `type` one of the group's declarations names as a whole identifier
  (in the wrapper's text as it is written, so after the type corrections of §3.2), `module`,
  unless it is one of the group's own modules or is in the set already (an interface's
  `@preconcurrency` is kept). It is sorted and written with the others, once, never
  `@_exported`. In the library of SDK 27.2: `import CoreGraphics` in the Foundation group's and
  the Charts group's files.
- Declarations are separated by one empty line; the file ends with `\n` after the last `}` (or
  after the imports when there is no declaration).
- **Order (determinism, W08.4):** entries are sorted by namespace path, then by English
  signature text, both compared by Unicode scalar values; the overloads of one entry follow in
  input order (interface item order, then line). Each declaration is emitted in the file of the
  group of the **interface it was read from** (so the original's framework is imported), even if
  its namespace belongs to another group.
- The umbrella file:

  ```
  // GENERATED by `gikh bridge --generate`. Do not edit.
  // <umbrella>: every Yiddish wrapper module.

  @_exported import <compiled name of each group's wrapper, in config order>
  ```

No date, path, SDK build number or tool version appears in any generated Swift file.

### 7.5 Yiddish macro declarations (task 0227; docs/w11-plan.md §1.3, S1 and S2)

Five SDK macros get a Yiddish declaration that names Apple's own implementation, so the attribute
expands to the same code as the English one (S1: equal `-dump-macro-expansions` once mangled
names are normalised; `scripts/w11/t0227-expansion.sh` checks it for the built library):

| English | Implementation (`#externalMacro`) | Interface | Yiddish |
|---|---|---|---|
| `State` | `SwiftUIMacros.StateMacro` | SwiftUICore | `״צושטאַנד` |
| `Observable` | `ObservationMacros.ObservableMacro` | Observation | `״באַאָבאַכטבאַר` |
| `Model` | `SwiftDataMacros.PersistentModelMacro` | SwiftData | `״מאָדעל` |
| `Query` | `SwiftDataMacros.QueryMacro` | _SwiftData_SwiftUI | `״אָנפֿרעג` |
| `Predicate` | `FoundationMacros.PredicateMacro` | Foundation | `״פּרעדיקאַט` |

The table is `BibliotekMacros.implementations`; it is the only place the five are named.

- **Selection.** A `selection.yaml` item `{namespace: G, english: N}` without labels, `N` one of
  the five, selects every macro named `N` read from an interface of group `G`, beside the type of
  the same name when there is one (`State`, `Query`, `Predicate`, `Observable` are also types and
  get their `typealias` as before). A name that only a macro has (`Model`) is selectable: it is not
  `selectedSymbolNotFound` and gets no manifest entry. Any other macro (`Attribute`,
  `Relationship`, `Transient`, `ModelActor`, `ObservationTracked`, …) is written nowhere,
  whatever the selection: SwiftData reads its member attributes by name (S3, task 0229).
- **Which overloads.** A macro is declared when it is neither deprecated nor unavailable on macOS
  and its `#externalMacro` names the implementation of the table. A macro whose parameters are all
  unlabelled (`State()`, `Query()`, `Observable()`, `Model()`, `Predicate(_:)`) is declared as is.
  A macro with labels is declared **only** when dictionary 2 has a wrapped initializer of the type
  `G.N` with the same English labels; the macro's labels become that initializer's Yiddish labels.
  The expansion copies the labels into a call `.init(<labels>: …)` (S2), so a Yiddish label the
  library has no initializer for would not compile. With the selection of SDK 27.3: `Query()`,
  the three labelled `Query` overloads (`filter:sort:transaction:`, and `filter:sort:order:transaction:`
  with `Value` and with `Value?`), `State()` and `State(initialValue:)`, `Observable()`, `Model()` and the
  one `Predicate` (Foundation's Clang synthesis repeats it; it is declared once); `State(wrappedValue:)` is not declared (no
  `init(wrappedValue:)` is selected), nor are `Query`'s `animation:` and `sectionBy:` overloads.
- **Text.** The SDK's declaration with the Yiddish name and labels: each attribute on its own
  line, copied (§17's spacing), then `public macro <Yiddish><generics>(<parameters>)[ -> <result>]
  = <definition>[ <where>]`. Parameters are written as §7.3 writes a wrapper's (Yiddish label, the
  original's internal name, type, default). Types stay module-qualified as the interface prints
  them (`Observation::Observable` in a `conformances:` list).
- **Where.** In the file of the group of the interface it was read from (§7.4), after that
  group's wrappers, in interface order then source order: `״צושטאַנד` in the SwiftUI group's
  file beside `public typealias ״צושטאַנד<Value> = SwiftUICore::State<Value>`, `״מאָדעל` in the
  SwiftData group's file. The attribute `@״צושטאַנד` resolves to the macro, the type
  `״צושטאַנד<Int>` to the alias (as SwiftUI has `struct State` and `macro State`).
- **Limits.** The expansion's peers have mangled names that contain the macro's name (`…5StatefMp_…`
  against the punycode of `״צושטאַנד`), and `@State`'s storage is found at run time through such
  names: the GUI apps' run (W09x.9) is the proof that it works, not the compile. A use of a labelled
  overload the library does not declare (`@״צושטאַנד(װיקל־װערט: …)`) does not compile.

---

## 8. Modules, targets and names

### 8.1 Names

A group's Yiddish module name is `NameConverter.toYiddish(group english)` with no issue
(`Foundation` → `״יסוד` through the canonical `foundation` entry; `SwiftUI` → `Swift` +
the acronym `UI`). If a group's name or the umbrella word does not translate, generation fails
with `moduleNameUntranslatable` (no partial library: every symbol needs its module).
`gikh bridge --missing-words` lists those words without failing (§15).

### 8.2 Compiled names (D-0022)

The SwiftPM target is named with the Yiddish name; the compiler's module name is
`compiledModuleName(ofTarget:)`, which gives the same result as W04's `ModuleName.compiled` for
every Gikh name (the implementer may implement one with the other): ״ and ־ (and any other scalar not valid in a C99 identifier)
become `_`; Hebrew letters and all sixteen pointed letters' marks are kept (measured for ״ ־ and
U+05B4 U+05B7 U+05B8 U+05BC U+05BF U+05C2, E21). `״יסוד` → `_יסוד`;
`״סוויפט־ו״י` → `_סוויפט_ו_י`. B→C writes the compiled name in `import` (D-0022); wrapper files
`@_exported import` each other by compiled name.

### 8.3 SwiftPM targets (a change to `Package.swift`, made by the implementer)

**Language mode** (D-0061 item 1): each wrapper module is built in the language mode of the
interfaces it wraps: the lowest `-language-mode N` or `-swift-version N` among the group's
interfaces' `swift-module-flags`; an interface without a flags line (a Clang synthesis) states
none; 6 when none states one. The manifest records it (`languageMode: N`, written only when N ≠ 6)
and `Package.swift` gives the target `swiftSettings: [.swiftLanguageMode(.v5)]` where it is 5. In
SDK 27.2 that is every group but ObjectiveC and ArgumentParser. Built in Swift 6 instead, a
wrapper's `@MainActor () -> Void` parameter demanded a Sendable closure the original does not.

```swift
// one per group, in config order, plus the umbrella:
.target(name: "״יסוד", dependencies: ["<target of each re-exported group>"],
        path: "Sources/ביבליאָטעק/״יסוד"),
.target(name: "ביבליאָטעק", dependencies: [<every wrapper target>],
        path: "Sources/ביבליאָטעק/ביבליאָטעק"),
// the ArgumentParser group also depends on .product(name: "ArgumentParser", package: "swift-argument-parser")
products: [.library(name: "ביבליאָטעק", targets: ["ביבליאָטעק"])]
```

Wrapper targets use the package's default Swift 6 language mode. ביבליאטעק is part of the root
package, so `swift build` (W00.1) builds it. W07.2's check compares `Package.swift`'s wrapper
targets with the manifest's modules, so a hand edit cannot drift. The example apps (W09) depend
on the `ביבליאָטעק` product.

### 8.4 Embedded data for the `gikh` binary

The build plugin runs `gikh` inside other packages, where no `bibliotek/` directory exists. So
`gikh bridge --generate` also writes `Sources/GikhCore/Generated/CompiledBibliotek.swift`
(`BibliotekManifest.compiledSource`):

```swift
// GENERATED by `gikh bridge --generate`. Do not edit.

let compiledBibliotekManifestText = #"""
<manifest text, every line as is>
"""#

let compiledMacrosAndSelectorsText = #"""
<bibliotek/macros-and-selectors.yaml, every line as is>
"""#
```

(The texts end in `\n`; the raw-string body is the text without its final `\n`.) B→C and A↔B
load dictionary 2 and dictionary 5 from these constants with `BibliotekManifest.load` and
`MacroSelectorDictionary.load` (§16).

---

## 9. The manifest and dictionary 2

### 9.1 Text (byte for byte)

```yaml
# GENERATED by `gikh bridge --generate`. Do not edit.
format: 1
sdkVersion: "27.2"
inputs:
  - "usr/lib/swift/Swift.swiftmodule/arm64e-apple-macos.swiftinterface"
  - "clang:Foundation"
modules:
  - {english: "Foundation", yiddish: "״יסוד", compiled: "_יסוד", reexports: ["Swift", "Observation"]}
umbrella: "ביבליאָטעק"
fallbackTasks:
  - {class: requirement, task: "0050"}
entries:
  - {namespace: "SwiftUI", english: "View", yiddish: "״בליק", kind: type, generic: false}
  - {namespace: "SwiftUI.View", english: "body", yiddish: "גוף", kind: var, fallback: [requirement]}
  - {namespace: "SwiftUI.View", english: "padding(_:)", yiddish: "אויספילונג(_:)", kind: func}
unwrapped:
  - {namespace: "SwiftUI.View", english: "foo()", reason: missing-words, fallback: untranslated, words: ["foo"]}
  - {namespace: "Swift", english: "print(_:separator:terminator:)", reason: variadic, fallback: variadic}
```

Rules: one item per line, flow style; every string value is double-quoted (no name, label,
path or version can contain `"` or `\`); the enum-like values `kind`, `class`, `reason`,
`fallback` and the booleans are bare. Key order is as shown. `generic` only on `kind: type`;
`fallback` only when non-empty (in `FallbackClass` declaration order); `words` only for
`missing-words`/`ambiguous-words`. An empty list is `[]` on the key's line (`unwrapped: []`).
`inputs` are the interface labels: the SDK-relative path, `clang:<Module>`, or the repository
path. `sdkVersion` is the SDK's `SDKSettings.json` `Version` (`27.2`). A last key
`typeCorrections` (D-0074 item 5, §3.2) is written only when the generator applied a
correction (after the two optional sections below), one item per corrected declaration in the order of the wrapped entries:
`- {input: "clang:Foundation", namespace: "Foundation.CGPoint", english: "x", kind: var, type: "Swift.Double", cgfloat: [0]}`,
where `type` is the declaration's type text as synthesized (a property's type, or
`(P1, P2) -> R`, `-> Self` for an initializer) and `cgfloat` the 0-based, ascending indices of its
`Swift.Double` occurrences that are `CoreFoundation.CGFloat`. Items never start with
`{namespace:`, so readers of `entries` lines are not confused. Two more optional sections follow
`unwrapped`, each written only when non-empty (D-0084 item 3, §7.1a), sorted by namespace, English
signature, interface order and line:
`unwrappedOverloads:` with items `- {namespace: "…", english: "…", gap: disfavored-original, interface: "<inputs label>", line: N}`
and `incompleteFamilies:` with items
`- {namespace: "…", english: "…", gap: missing-words, words: ["…"], siblings: ["…"], shape: "cover(_:)", interface: "…", line: N}`
(`words` only for the word gaps; `shape` is one shared call shape written as a call, the first in
scalar order; `gap` is one of `missing-words`, `ambiguous-words`, `keyword-word`,
`disfavored-original`, `variadic`, `unsupported-feature`, `deprecated`). Their items do start
with `{namespace:` (the locked fixture pins it): a line reader of `entries` stops at `unwrapped:`.
The last section of all, after `typeCorrections`, is `anchors:` (D-0122, §16.1a), written only when
the generator found an affected original, one item per original in the order of `entries`:
`- {group: "SwiftUI", namespace: "SwiftUI.View", english: "tag(_:includeOptional:)", declaration: ["extension SwiftUICore::View {", "…", "}"]}`,
where `group` is the English name of the group whose wrapper module holds the wrapper
(`modules[].english`) and `declaration` is the anchor's Swift text line by line (§16.1a). In a
declaration line the writer escapes `\` and `"` with a `\`; no line of today's library has either.
`fallbackTasks` lists only
the classes used in `entries` or `unwrapped`, and `key-path` whenever the configuration names a
task for it (no entry carries that class), in `FallbackClass` order (`requirement`, `override`,
`enum-case-pattern`, `variadic`, `key-path`, `untranslated`, `unsupported`). `entries` and
`unwrapped` are each in the §7.4 order. The text ends with `\n`.

`BibliotekManifest.load` parses exactly this (it is also the format's reader for B→C):
`load(text).text == text`.

### 9.2 Entries

One entry per wrapped (namespace, English signature), whatever the number of overloads; this
is what `NameMap` needs (it rejects two entries with one English signature in a namespace).

### 9.2a `parents:` on protocol entries (W09 P7 b; plan Q9; D-0082)

The type entry of a protocol records the protocols its interface declaration inherits from, so
that B→C reaches a refined protocol's requirements (docs/b-to-c.md §4.8):
`…, kind: type, generic: false, parents: ["ArgumentParser.ParsableCommand"]}`.

- **Generator.** For each inherited type of the protocol's declaration that resolves (as extended
  and inherited types do, BG §6.2) to a module of a configured group: `<group>.<type path>`, in
  interface order, each once. Types outside every group and `AnyObject` are left out. Whether the
  parent is itself selected does not matter. Other kinds of type record none.
- **Text.** `parents: [...]` is the last key of the entry and is written only when the list is
  not empty, so a manifest without refinement is byte for byte what it was.
- **Reader.** The key is accepted on `kind: type` entries only; each item must be a namespace.
  `ManifestEntry.parents` is `[]` otherwise.

### 9.3 Dictionary 2 as `DictionaryEntry` values

`BibliotekManifest.dictionaryEntries`: first one entry per module, namespace `#module`, english
= the group's English name, yiddish = the Yiddish module name (plain signatures); then one per
manifest entry. All `dictionary: .bibliotek`, `location: nil`. `NameMap(entries:)` of them, plus
dictionaries 1, 3 and 5, is the merged strict map (docs/lexicon-format.md §7).

### 9.4 Derivation from the sources (W07.3)

`BibliotekDictionary.derive(from:config:)` reads ביבליאטעק Swift files and recovers dictionary 2
without the manifest (the design doc: "source files are the dictionary"; the same function
reads a project's own `ביבליאטעק/` folder later):

- a file `<target>/<name>.swift` whose `@_exported import`s include a group's first module gives
  the module entry `#module` *group* ↔ *target*;
- `public typealias Y… = M::E<…>` at top level: namespace *group(M)*, english `E`, yiddish `Y`;
  inside `extension M::T`: namespace *group(M).T*, english = the last path component;
- a forwarding member (§7.3) inside `extension M::T`: namespace *group(M).T*; the Yiddish
  signature from the declaration (name, external labels; `init` → empty base, `subscript` →
  `subscript`); the English signature **from the forwarding expression**: the called member's
  name and the call's labels (`self.count(of: item)` → `count(of:)`; `self.init(value: value)` →
  `init(value:)`; `self.value` → `value`; `self[slot: index]` → `subscript(slot:)`; `.leading` →
  `leading`; `.custom(p0)` → `custom(_:)`);
- top-level forwarding functions and properties: namespace *group(M)* from `M::E(…)`.

Overloads (same namespace, English and Yiddish signature) merge into the first; one English
signature with two Yiddish signatures in a namespace is `twoYiddishNames`. Anything that is not a
§7.3 form is `notAWrapperForm`. Each entry's location is its declaration's line.

**W07.3** holds when the derived entries, compared as (namespace, english, yiddish) triples by
Unicode scalars, equal `manifest.dictionaryEntries` in the same order, and `NameMap(entries:)`
accepts them.

---

## 10. Fallback classes

Every class is one `fallback` task (W04.2's fallback table and W07.5 reference it; W11 removes
them one at a time). Minimal reproducers and compiler errors are in the design report, §5.

| Class | What Mode C must do | Why (E…) |
|---|---|---|
| `requirement` | write the English name where a conforming type **declares** a requirement (`var body`, `var id`, `func run()`, `init(from:)`, `CodingKeys`, `makeNSView(context:)`, associated types) | a forwarding member does not satisfy a requirement: "type 'V' does not conform to protocol 'View'" (E11); worse, a requirement with a default implementation compiles silently with the Yiddish name and is never used: a Yiddish `CodingKeys` enum is ignored by `Codable` synthesis (E16), and `ParsableCommand` has a default `run()` that prints help (its interface, E4) |
| `override` | write the English name in an `override` of an `open` member (`loadView()`), and in `required init` | "method does not override any method from its superclass" (E16) |
| `enum-case-pattern` | write the English case in `case` patterns and in `switch` over the enum | static-var forwarding matches through `~=` only for `Equatable` enums and loses exhaustiveness: "switch must be exhaustive" (E8); a payload cannot be bound: "'let' binding pattern cannot appear in an expression" (E7) |
| `variadic` | write the English name of a variadic function (`print(_:separator:terminator:)`); write the English labels of an initializer call when a variadic overload has no wrapper beside wrapped ones (`ModelContainer(for:configurations:)`; task 0140, D-0111 item 3, docs/b-to-c.md §4.7) | Swift cannot forward a variadic argument list; the wrapper compiles but prints `[1, 2]` for `print(1, 2)` (E15); the Yiddish call finds only the array overloads' wrappers: "no exact matches in call to initializer" |
| `key-path` | write the English name of a library property as a component of a key-path literal, where the text tells the original (docs/b-to-c.md §4.17; task 0156, D-0127). No entry carries this class: it is applied by B→C alone, and its task is the manifest's `fallbackTasks` entry | a key path cannot be inlined: the wrapper's computed property is another key path, unequal to the original's, without a stored-property offset or a KVC string; a program prints `computed` where the English prints `stored at 8` |
| `untranslated` | (A→B leaves the English name; B→C passes it through) | a word is missing from the lexicon; cleared by a translation, not by code |
| `unsupported` | write the English name | the declaration uses a feature the generator does not copy (§6.3) |

Dictionary-5 classes (§12): `macro` (attached and freestanding macros, `@State` and `@Query` as
attributes) and `selector` (`#selector` of Apple methods), and `macro-argument` (member names
inside `#Predicate` / `#Expression`). Their tasks are named per entry in dictionary 5.

---

## 11. The form check (W07.1)

`BibliotekFormCheck.violations(in:)` parses one file and accepts only this grammar
(everything else is a `FormViolation`):

- `import` declarations (any attributes);
- top-level `public typealias`;
- top-level `public macro … = #externalMacro(module: "M", type: "T")` whose `M` and `T` are
  those of one of the five macros of §7.5 (task 0227); any other macro is a `type-declaration`;
  §9.4's derivation skips the five (they are no dictionary-2 entry);
- top-level `@_transparent public func` and `public var` with `@_transparent get` whose body is
  one forwarding expression (below);
- `extension <type> [where …] { … }` containing only `public typealias` and the member forms of
  §7.3: `@_transparent` on the function/initializer or on every accessor, `public`, and a body
  that is **one** expression statement of the forms `[try ][await ]<receiver>.<name>[(…)]`,
  `[try ][await ]self.init(…)`, `<receiver>[…]`, `<receiver>.<name> = newValue`,
  `<receiver>[…] = newValue`, `.<case>[(…)]`, with receiver `self`, `Self` or `<Module>::`.
- the call of a function, initializer, subscript accessor (get and set) or enum-case function
  passes exactly the wrapper's own parameters, in order (D-0074 item 2, task 0106 F6): one
  argument per parameter, whose value is written as the generator writes it (§7.3,
  `BibliotekEmitter.arguments`): the internal name (`p<i>` for `_`, backticks kept), `&name` for an
  `inout` parameter, `repeat each name` for a pack expansion, `name()` for an `@autoclosure`. A
  property's accessors pass no argument. Labels are not checked (they are English; the compiler
  checks them). Anything else is `not-forwarding`.

Kinds: `type-declaration` (any `struct`, `class`, `enum`, `actor` — the W07.1 list — and also
`protocol`, `macro`); `storage` (a stored property: a `var`/`let` without accessors, `deinit`,
`operator`, `precedencegroup`); `not-forwarding` (a body that is not exactly one forwarding
expression, or a missing `@_transparent`); `other` (`#if`, a non-`public` declaration, top-level
code, a file that does not parse). The excerpt is the declaration's first line, trimmed. W07.1's
script check runs it over every file in `Sources/ביבליאָטעק/`.

---

## 12. Dictionary 5: macros and selectors (W07.6)

### 12.1 Format, `bibliotek/macros-and-selectors.yaml`

```yaml
format: 1
macros:
  - {english: Model, yiddish: ״מאָדעל, module: SwiftData, task: "0055"}
  - {english: Observable, yiddish: ״באמערקבאר, module: Observation, task: "0055"}
  - {english: State, yiddish: ״צושטאַנד, module: SwiftUI, task: "0055"}
  - {english: "Query(sort:)", yiddish: "״פֿראַגע(סאָרטיר:)", module: SwiftData, task: "0055"}
  - {english: Predicate, yiddish: ״פּרעדיקאַט, module: Foundation, arguments: english, task: "0056"}
selectors:
  - {type: AppKit.NSApplication, english: "terminate(_:)", yiddish: "ענדיקן(_:)", task: "0057"}
```

| Key | Rule (first failure thrown, `invalidValue` problem in quotes) |
|---|---|
| `format` | `1` |
| top keys | `format`, `macros`, `selectors`; the last two required, may be `[]`; optional: the sections of §12.1a, §12.1b and §12.1c |
| `english` | a `Signature` whose base and labels are ASCII identifiers (`"not a signature"`) |
| `yiddish` | no forbidden format character (docs/lexicon-format.md §2.3, `"format character"`), stored form (`"not stored form"`), a `Signature` of the same shape as `english` (`"not a signature"`, `"shape differs"`) |
| `module` (macros) | a group's English name in `bibliotek/config.yaml` (checked by `gikh bridge`, not by the loader); an identifier |
| `type` (selectors) | a dictionary-2 namespace of a type (`"not a namespace"`) |
| `arguments` (macros, optional) | only the value `english` (`"not english"`) |
| `task` | four digits (`"not a task id"`) |

Entries become `DictionaryEntry(dictionary: .macrosAndSelectors, …)` with namespace `#macro`
for macros and `#selector.<type>` for selectors, location = the `-` line, macros first; then the
strict-map rules within the file (`NameMap(entries:)`; a failure is
`BibliotekError.nameMap(<the GikhError>)`). A selector's signature is written the way
`#selector` writes the member: `load` for a method with no parameters, `terminate(_:)` otherwise.
The same Yiddish word may be a macro and a type (`״צושטאַנד` is `State` the macro and `State` the struct): different namespaces. Every Yiddish word must be in
canonical or suggested (W07.4's check includes dictionary 5).

### 12.1a The sections W09 added (D-0073 Q5 to Q8; D-0082 items 6 and 8)

Four optional top-level lists after `selectors`, loaded in this fixed order after the macros and
selectors, each in file order, into the entry list `MacroSelectorDictionary.load` returns:

| Section | Namespace | Entry | B→C (docs/b-to-c.md) |
|---|---|---|---|
| `attributes:` | `#attribute` | `{english, yiddish, task}` | §4.14 |
| `builtin-labels:` | `#builtin-label` | `{english, yiddish, task}` | §4.15 |
| `tuple-labels:` | `#tuple-label` | `{english, yiddish, task}` | §4.16 |
| `implicit-names:` | `#implicit-name` | `{english, yiddish}` | §4.13 |

`english` must be a plain identifier (`not an identifier`), and `yiddish` a plain name in stored
form. `task` is required in the first three and refused in `implicit-names:` (those entries are
not fallbacks; they load with task `""`), whose `english` may only be `error`, `newValue` or
`oldValue` (`not an implicit name`). The strict name map applies per namespace. A file without
these sections loads as before.

The real file's entries are **generated, not typed**: each Yiddish name is what A→B writes for the
English name in that role with the compiled lexicon (`evidence/W09/btoc-dictionary5-gen.py`), so a
word that changes in the lexicon cannot silently disable a rule. A name the lexicon cannot convert
has no entry until it can. Today that is `autoclosure` and `unknown` (A→B leaves them English, so
Mode C is right without an entry) and `discardableResult` (A→B writes it half translated because
`discardable` has no word; such an attribute does not compile until the word exists).

### 12.1b `key-path-roots:` (task 0156; D-0127 item 4, tentative)

One more optional top-level list, loaded last, in file order:

```yaml
key-path-roots:
  - {type: SwiftUI.EnvironmentValues, english: Environment, yiddish: ״סביבה}
  - {type: SwiftUI.EnvironmentValues, english: "environment(_:_:)", yiddish: "סביבה(_:_:)"}
```

An entry says: the first argument of this attribute (a name without labels) or of this method (a
signature with labels) is a key path whose root is `type`. B→C uses it to know the root of a
key-path literal that has none written (docs/b-to-c.md §4.17, R1). Keys `type` (a dictionary-2
namespace of a type, `"not a namespace"`), `english` and `yiddish` (as in §12.1), all required;
no `task`: the entries are not fallbacks themselves and load with task `""`, in namespace
`#key-path-root.<type>` (`MacroSelectorDictionary.keyPathRootNamespace(of:)`). A→B and C→B do not
read them. A file without the section loads as before; B→C then knows no such root and three of
the apps' key paths (`@Environment(\.dismiss) private var dismiss` and the like) keep the wrapper.

The two rows are **written by hand**. Each Yiddish name must be the name dictionary 2 has for
that API (`SwiftUI.Environment`, `SwiftUI.View.environment(_:_:)` in `bibliotek/manifest.yaml`);
nothing checks that today, so a word that changes in the lexicon silently disables the row (the
component then falls under R2 or stays Yiddish; nothing is written wrongly). No word is added to
the lexicon for them. Deriving the table from the interfaces (parameters typed
`KeyPath<Concrete, …>`) is the better end state (D-0127 item 4).

### 12.1c `library-macros:` (task 0227)

One more optional top-level list: the macros ביבליאָטעק declares under their Yiddish name (§7.5).

```yaml
library-macros:
  - {english: Model, yiddish: ״מאָדעל, module: SwiftData}
  - {english: Predicate, yiddish: ״פּרעדיקאַט, module: Foundation, arguments: english, arguments-task: "0100"}
```

Keys `english` (a plain name, `"not a plain name"` for one with labels), `yiddish`, `module` (as in
§12.1), optional `arguments: english` and then its required `arguments-task` (four digits; refused
without `arguments`). No `task`: the name is never written in English, so these entries are not
fallbacks. They load into `#macro` like the macros (so A→B, C→B, the scan and the tooling read
them as before), with `keepsName` set and `task` = the `arguments-task` or `""`. The section is
written last in the real file. The real file's five: `Model`, `Observable`, `Predicate` (arguments
English, task 0100), `Query`, `State`. `Query(sort:)` stays in `macros:` with task 0098: it
applies only where the library cannot take the Yiddish labels (§12.3).

### 12.2 Why these are dictionary 5 and not wrappers

- A macro cannot be renamed by a `typealias`. A Yiddish macro **declaration** that points at
  Apple's implementation (`public macro ״באמערקבאר() = #externalMacro(module:
  "ObservationMacros", type: "ObservableMacro")`) compiles and works for `@Observable` and
  `#Predicate` (E9, E10) — but `@Model` ignores a Yiddish `@Attribute(.unique)` silently (the
  expansion's `metadata` becomes `nil`, E14), because macro implementations look sibling
  attributes up by name. Removing the macro fallback was therefore W11 work, macro by macro, with
  an expansion test each: task 0227 declares five of them (§7.5, §12.1c); `Attribute`,
  `Relationship`, `Transient` and `@main` (a built-in attribute) stay fallbacks.
- In SDK 27.2 `@State` and `@Query` are **macros** (SwiftUICore declares `macro State`,
  `_SwiftData_SwiftUI` declares `macro Query`) that shadow the property-wrapper structs of the
  same names. `@״צושטאנד` through the typealias reaches the struct, a different expansion
  (E17). So in attribute position they are dictionary-5 macros; in type position (`State<Int>`)
  the typealias is right.
- `#selector` needs the Objective-C method: "argument of '#selector' refers to instance method
  'ענדיקן' that is not exposed to Objective-C" (E18). The type part may stay Yiddish
  (`#selector(״אפליקאציע.terminate(_:))` compiles, E18).
- Inside `#Predicate`, the macro accepts only the functions it knows by name: "The
  הייבט־אן(מיט:) function is not supported in this predicate" (E14). A Yiddish property
  (`$0.name.צאל`) compiles, but SwiftData would get a key path to the wrapper. So
  `arguments: english`.

### 12.3 How B→C applies it

- **Macro use** (W03 role `attribute` or `macro`): the Yiddish signature of the use — the name,
  plus the labels of its argument list if it has one (`@״פֿראַגע(סאָרטיר: …)` →
  `״פֿראַגע(סאָרטיר:)`; `@״מאָדעל` and a trailing-closure `#״פּרעדיקאַט<…> { … }` → plain) — is
  looked up in `#macro`; if found, Mode C writes the English name and English labels. An
  `#macro` hit wins over a dictionary-2 type with the same Yiddish word in attribute position.
- **`library-macros:` (task 0227).** A hit on such an entry writes nothing: the name stays Yiddish
  and no `fallback` entry is made (a file that declares its own `״צושטאַנד` keeps it too). A
  labelled use whose `macros:` entry has the base name of a `library-macros:` entry
  (`@״אָנפֿרעג(סאָרטירן: …)`) also stays Yiddish when dictionary 2 has an initializer of the type
  `<module>.<english base>` (`SwiftData.Query`) whose Yiddish labels hold the use's labels in
  order (the others have defaults): the library then declares the macro of that shape (§7.5). Only
  where no such initializer exists does the `macros:` entry apply as before (`@Query(sort: …)`,
  rows `macro Query`, `macro sort`). The subsequence test does not know which labels have
  defaults; it reads the initializers, not the macro declarations, which the manifest does not
  record.
- **`arguments: english`:** inside that macro's argument list and trailing closures, every
  `member` name that is **not declared** in the Mode B sources being compiled (the project's own
  properties stay Yiddish) and whose Yiddish base name has exactly one English base name among
  all dictionary-2 entries is written in English (`$0.נאָמען.װערט` → `$0.נאָמען.value`); a name
  with several candidates stays Yiddish and B→C reports it. For a `library-macros:` entry
  (`#״פּרעדיקאַט`) the members are written in English with its `arguments-task` while the name
  stays Yiddish.
- **Selectors:** in `#selector(<type>.<member>)`, `<type>` is resolved through dictionary 2 to a
  type namespace *N*; `<member>`'s signature is looked up in `#selector.`*N*; Mode C keeps
  `<type>` as written and writes the English member.
- Every application is a fallback and is counted by kind (W09x.10).

### 12.4 Source-map entries for these rewrites (amendment 1)

Every token that §12.3 writes in English gets one source-map entry of the **existing** kind
`fallback` (docs/b-to-c.md §5.1, `SourceMapEntryKind.fallback`): `swiftText` = the English text
written, `gikhText` = the Mode B token's text, positions as for any entry (Mode B line *L* is
Mode C line *L* + 1). One entry per rewritten **word token**:

| Rewrite | Tokens with a `fallback` entry |
|---|---|
| macro name (`@״מאָדעל` → `@Model`, `#״פּרעדיקאַט` → `#Predicate`) | the name word (not the `@` or `#`, which are `text`) |
| macro argument labels (`סאָרטיר:` → `sort:`) | each label word that changes |
| `arguments: english` members (`װערט` → `value`) | each member word that changes |
| selector member (`לאָד` → `load`, `ענדיקן(_:)` → `terminate(_:)`) | the base-name word and each label word that changes (`_` does not change) |

A word that §12.3 leaves as it is gets the usual `name` entry. So no new entry kind is needed:
C→B (docs/fmt-and-verify.md §5.3 step 3.1) already replaces every `fallback` entry's
`swiftText` by its `gikhText`, and `gikh verify`'s B→C→B round trip restores these words byte
for byte. Module names in `import` keep W04's `module` kind. The implicit stdlib import (§16.1)
adds nothing to any Mode C file and so has no entry.

---

## 13. The SDK diff (W07.7)

`InterfaceDiff.diff(old:new:config:)` reads both sets of interfaces with `InterfaceReader` and
compares their **symbols**: (namespace, kind, English signature) of every counted declaration
whose `skip` is not `deprecated` or `unavailable` (§6). Overloads collapse into one symbol, so a
new overload of an existing signature is not a new symbol (it needs no new words); a symbol
that became deprecated counts as removed (ביבליאטעק stops wrapping it). `added` and `removed`
are sorted by namespace path, then signature text, then kind, by Unicode scalars. `text` is one
`+ <namespace> <kind> <signature>` line per added symbol, then one `- …` per removed one.

`gikh bridge --diff <old> <new>` takes two SDK paths (all configured interfaces) or two
interface files (with `--module M`); it prints `text` and exits 0 (a diff is not a failure).

---

## 14. `gikh bridge`

All paths are relative to the repository root (the current directory).

| Command | Does | Exit |
|---|---|---|
| `gikh bridge --generate [--sdk <path>]` | reads config, selection, lexicon, interfaces (§3); writes §2's generated files; prints a summary (`N wrapped, M unwrapped by reason`) and each missing word | 0; non-zero on any `BibliotekError` (nothing written) |
| `gikh bridge --generate --check [--sdk <path>]` | the same in memory; compares with the files on disk | 0 if byte-identical (W08.4); else names each differing file |
| `gikh bridge --missing-words [--sdk <path>]` | `BibliotekGenerator.missingWords` as one `english<TAB>usedBy…` line per word, for the translator; an ambiguous word's line ends with `<TAB>senses: <tag>, <tag>` (§5.1) | 0 |
| `gikh bridge --forms [<dir>]` | W07.1 form check over every `.swift` file under `<dir>` (default `Sources/ביבליאָטעק`) | 0 if no violation; prints `<file>:<line>: <kind>: <excerpt>` |
| `gikh bridge --families` | D-0084 item 4: one line per `incompleteFamilies` item of `bibliotek/manifest.yaml` (`<namespace> <english>: <gap>[ (<words>)]; shares <shape> with <siblings>`), then `<n> overloads in incomplete families[: <gap> <count>, …]` | 0 |
| `gikh bridge --verify-dictionary` | W07.3: derive from `Sources/ביבליאָטעק`, compare with `bibliotek/manifest.yaml`, build the `NameMap` | 0 if equal and no duplicate; prints the first difference |
| `gikh bridge --lexicon-check` | W07.4: `LexiconCheck.missingWords` over the manifest's dictionary entries and dictionary 5 with `lexicon/`; and `LexiconCheck.namesWithLatinLetters` (D-0074 item 1): a name with a Latin letter, printed `latin: <namespace> <english> -> <yiddish>` (two exceptions, neither a generated Yiddish name: the keyword `subscript` of a subscript, and the label `wrappedValue` of an initializer whose English label at that position is `wrappedValue`, which §7.1 keeps for a property wrapper because the compiler writes it; `LexiconCheck.withoutCompilerNamedLabels`, task 0139) | 0 if no word is missing and no name has a Latin letter |
| `gikh bridge --coverage` | W07.5: §15.2 | 0 if every selected symbol is covered |
| `gikh bridge --diff <old> <new> [--module M]` | §13 | 0 |
| `gikh bridge --package-interface ArgumentParser` | rebuilds `bibliotek/interfaces/ArgumentParser.swiftinterface` (§3.3) in `.build/` scratch space | 0 |

`--generate` (with or without `--check`) also type-checks the probes of §3.2 with
`xcrun swiftc` in a temporary directory, which it removes.

**Host and SDK.** `gikh bridge` reads one SDK: the one `--sdk <path>` names, or else the selected
Xcode's macOS SDK (`xcrun --sdk macosx --show-sdk-path`), and records its `Version` from
`SDKSettings.json` as the manifest's `sdkVersion` (`"27.3"` today, Xcode 27.3; D-0154). Whatever the host,
it reads the `arm64e-apple-macos` interface files that `bibliotek/config.yaml` names, and it
synthesizes the Clang modules and type-checks the `CGFloat` probes (§3.2) with
`-target arm64-apple-macos<deploymentTarget>`, so the generated files are the arm64 view of the SDK
on any Mac. On an Intel Mac they are the same bytes, but the library is then compiled against the
`x86_64-apple-macos` interfaces; in SDK 27.2 those differ from arm64e in one declaration (Charts
declares `Float16: PrimitivePlottableProtocol` only for arm64), which nothing wraps, and a wrapper
of such a declaration would fail to build there with the compiler's error on its line. With
another SDK the generator never succeeds silently: an interface the SDK lacks stops it with an
error naming the missing file's path (inside Foundation's error text), and a different version or
API makes `gikh bridge --generate --check` print `differs: <path>` for each generated file that
would change (always `bibliotek/manifest.yaml` and
`Sources/GikhCore/Generated/CompiledBibliotek.swift`, which carry `sdkVersion`) and exit 1. A
`CGFloat` probe that no assignment satisfies on that SDK also stops the run, naming the
declaration. To move to a new SDK, run `gikh bridge --generate` with it and review the change
(`gikh bridge --diff`, §13, lists added and removed symbols). Nothing else depends on the host:
every order is by Unicode scalars, no locale and no file-system order is read, and two runs on one
SDK are byte-identical (§17).

---

## 15. Words, missing words and coverage

### 15.1 Words

Names are translated only with `NameConverter` over the loaded lexicon (canonical, then
surviving suggested). **The generator never writes a word into any lexicon file** and never
guesses: a sense is used only where a selection item chooses it (§5.1); a missing or ambiguous
word leaves the symbol unwrapped (`missing-words` /
`ambiguous-words`, fallback class `untranslated`), recorded in the manifest with the lookup keys
(`frobnicate`; a capitalized `Foo` is reported as `foo`, an acronym as itself). The translator
lane runs `gikh bridge --missing-words`, drafts **suggested** entries with candidates (handover
"Translations"), and the next `--generate` wraps the symbol. W07.4 holds by construction and is
also checked (`--lexicon-check`).

### 15.2 Coverage (W07.5)

A selected symbol is **covered** when the manifest has it as an entry, or as unwrapped with
reason `no-rename-needed` (the original is used as is), or as unwrapped with a fallback class
whose task (from `fallbackTasks`) exists in `tasks/` with `kind = "fallback"`. Entries with
fallback contexts are covered as entries, and their classes' tasks must exist too.
`deprecated` and `unavailable` are **not** covered: an example must not use them (warnings are
errors). `gikh bridge --coverage` prints every uncovered symbol.

---

## 16. What other waypoints get

### 16.1 W04 (B→C)

B→C needs only `NameMap`s and two small lookups, all from texts:

1. `BibliotekManifest.load(SourceText(text: compiledBibliotekManifestText, file:
   "bibliotek/manifest.yaml"))` → `dictionaryEntries`, merged with dictionaries 1, 3 and 5 in one
   `NameMap(entries:)`.
2. **Imports:** a Mode B module name found in namespace `#module` is written as
   `BibliotekGenerator.compiledModuleName(ofTarget:)` of it (`״יסוד` → `_יסוד`, D-0022).
3. **Implicit stdlib import (amended):** Swift files import the `Swift` module implicitly; the
   Yiddish names of the `Swift` group (`״שטריקל` for `String`) need its wrapper. **No Mode C file
   changes for this.** The build plugin (and `gikh compile`) adds **one extra generated Swift
   file per target**, `_GikhImplicitImports.swift`, whose whole text is

   ```
   // GENERATED by gikh. Do not edit.
   @_exported import <compiled name of the Swift group's wrapper>
   ```

   (`@_exported import _גיך` with today's lexicon), followed by `\n`. An `@_exported import` in one
   file of a module makes the module's names visible in **every** file of that module, also with
   `MemberImportVisibility` on; a plain `import` does not (E-A2). So every Mode C file keeps
   W04's invariant "Mode B line *L* is Mode C line *L* + 1" (docs/b-to-c.md §1.1), its source map
   needs no entry for it, and C→B and `gikh verify` have nothing to undo. The file is written
   only when the manifest has a `Swift` module and the target depends (directly or through
   another target) on the `ביבליאָטעק` product. `gikh compile` adds it exactly when it links
   ביבליאטעק, which it does when the built library is next to the running `gikh` (symlinks
   resolved) or in the directory given with `--bibliotek` (D-0071, amending "always links";
   docs/b-to-c.md §8.2). With no library found it compiles without the file and, if the
   compiler fails, adds a note saying how to build the library. The file name is reserved: a `.gikh` file named `_GikhImplicitImports.gikh`
   is an error in the plugin and in `gikh compile`. Side effect, accepted: the target re-exports
   the stdlib wrapper to modules that import it, which only makes more Yiddish names visible
   there. Rejected placements (E-A2): on the directive line ("extra tokens at the end of
   #sourceLocation directive"); before the directive (moves every Mode C line by one); prefixed to
   Mode C line 2 or appended at the end of the file (both compile, but both add tokens that are
   not in Mode B, which source-map invariant 2 forbids and C→B would copy into Mode B).
   `gikh to-hybrid` prints the Mode C file alone; it is for reading, not for compiling.
   **Amended by D-0122 (tasks 0146, 0155):** the same file also carries the anchors of §16.1a, and
   an Xcode build gets it for every target with `.gikh` files, under the name
   `.GikhImplicitImports.swift` and with the import between `#if canImport(…)` and `#endif`
   (§16.1a has the command and the reasons).
4. **Fallback contexts:** `manifest.fallbackContexts(of:in:)` says whether a Yiddish name in a
   namespace must be English in conformance (`requirement`), `override` or pattern
   (`enum-case-pattern`) context. Deciding *which* namespace applies (the protocols a type
   conforms to, the superclass, the enum of a `switch`) is B→C's job.
5. Dictionary 5 as in §12.3, from `compiledMacrosAndSelectorsText`, with source-map entries as
   in §12.4.
6. **The built-in fallback table** (docs/b-to-c.md §4.4, `FallbackTable.builtIn`, "generated
   from ביבליאטעק in W07") is `manifest.requirementFallbacks`: one `requirement` row per manifest
   entry with the `requirement` context that is not an initializer (W04's row is keyed by a
   member's base name; requirement initializers such as `init(from:)` keep the manifest's
   context only and are matched by B→C from `fallbackContexts`). `FallbackTable.builtIn` is built
   from it at run time, from the embedded manifest; no second generated file.

### 16.1a Anchors: originals the app module must name itself (D-0120, D-0122; tasks 0146, 0155)

**The problem.** Some SDK functions are emitted into their client (the framework exports no symbol
for them) and return an opaque type whose underlying type depends on availability
(`if #available(…) { return A } return B`). Every module that uses such a function needs its
*opaque type descriptor*, and the compiler emits the descriptor only in a module whose own source
names the function. A call that arrives through an inlined wrapper of another module leaves an
undefined reference: `Undefined symbols: opaque type descriptor for <<opaque return type of
(extension in SwiftUI):SwiftUI.View.tag(_:includeOptional:)>>`. The wrapper module's own copy does
not help, because it is local to that module's object (evidence/W09/0146-diagnosis-report.md).
The wrappers stay `@_transparent` (§7.3); instead, the module that uses them names the originals
once, in a generated file.

**Which originals (the generator's rule).** A declaration is *affected* when all of these hold,
read from the interface's syntax:

1. it is a function (a `func`; a property of that kind cannot be used at all, even in English);
2. it has the attribute `@_alwaysEmitIntoClient` or `@export(implementation)`;
3. its result type contains `some`;
4. the body the interface prints contains `#available` or `#unavailable`, anywhere in it.

Only wrapped originals are recorded. The rule can name an original that does not need an anchor
(an availability condition that does not change the result's type); such an anchor costs one
unused internal function. It can miss one whose condition is hidden in a called inlinable
helper. The cross-check is exact: the library's objects define the opaque type descriptor of an
SDK declaration exactly when the library had to emit it itself (`nm` on the wrapper objects,
symbols ending in `QOMQ` that are not a wrapper's own; test `T0146_2`). With the SDK of Xcode 27.2
both the rule and `nm` give two: `SwiftUI.View.tag(_:includeOptional:)` and
`SwiftUI.View.task(name:priority:file:line:_:)`.

**The record.** One row of the manifest's `anchors:` per affected original (§9.1). When one
(namespace, signature) has several affected declarations, each gets a row; a declaration read from
two interfaces gets one. `declaration` is the wrapper's block of §7.3 with these differences: the
name is `_gikh_anchor_<n>` (n: the row's index from 0), the labels are the original's own, there
are no default values, no `@_transparent`, no `@_disfavoredOverload` and no access modifier. The
anchor is internal: a `private` one is removed unless the module is compiled as a whole.

```swift
extension SwiftUICore::View {
    @available(iOS 13.0, macOS 10.15, tvOS 13.0, watchOS 6.0, *)
    nonisolated func _gikh_anchor_0<V>(_ tag: V, includeOptional: Swift::Bool) -> some SwiftUICore::View where V : Swift::Hashable {
        self.tag(tag, includeOptional: includeOptional)
    }
}
```

**The file.** `gikh implicit-imports <output.swift> [--if-importable] [--manifest <file>]
[<file.gikh|dir>...]` writes the file of §16.1 item 3. The first argument that is not an option is
the output; the others are the target's `.gikh` files (a directory is searched as
`gikh target-facts` does). The text is:

1. `// GENERATED by gikh. Do not edit.`;
2. when the manifest has a `Swift` group: `@_exported import <its compiled wrapper module>`; with
   `--if-importable` that line stands between `#if canImport(<module>)` and `#endif`;
3. for the rows of `anchors:` whose group the files import: `import <the group's compiled wrapper
   module>` once per group, in the order of the first such row;
4. each such row's declaration after an empty line, in manifest order.

A row's group is imported when a file has an `import` of the group's Yiddish module name, of a
group that re-exports it (directly or not), or of the umbrella. The imports are read from the
parsed Mode B text, so a comment or a string is not an import; a file that cannot be lexed
contributes none (its own conversion reports the error). Without `.gikh` arguments, and for a
target that imports no such group, the text is items 1 and 2 only: no anchor, and no framework is
imported that the target did not import itself (the anchors import the wrapper module, never the
framework). The text depends on the manifest, the options and the set of imports only, so it is
the same for the files in any order. The file is written only when its text changes. `--manifest`
names a manifest to use in place of the compiled one. An unknown option exits 64; a path that does
not exist, or a file that is not `.gikh`, exits 1.

**Who writes it.** The build plugin (docs/b-to-c.md §9.1b) and `gikh compile` (docs/b-to-c.md
§8.2), with the same text for the same files.

**The limit.** Anchors come from Gikh's build. Someone who links ביבליאָטעק from plain Swift,
without the plugin and without `gikh compile`, and calls the Yiddish wrapper of an affected
original gets the link error above. The remedy is to add the anchors by hand: run
`gikh implicit-imports <file.swift> <the .gikh files or none>` or copy the rows' declarations from
`bibliotek/manifest.yaml` into one Swift file of the module (with `import` of the wrapper module),
or to call the English original once anywhere in the module.

### 16.2 W06 (A↔B) and W08 (tooling)

A→B uses the same entries in the English → Yiddish direction (and `#module` for `import`).
`gikh scan --format yaml` should print the selection format of §5 so its output can replace
the provisional selection. `gikh audit --compiled` compares the symbols a build uses with
`manifest.entries`. W08.4 is `gikh bridge --generate --check`.

---

## 17. Determinism (W08.4)

Given the same SDK (same `sdkVersion` and interface texts), the same config, selection, lexicon,
ArgumentParser interface and dictionary 5, `--generate` writes the same bytes: the core is a
pure function; every list is ordered by the rules above (config order for groups and modules,
§7.4 for declarations, manifest order = emission order); text is UTF-8, `\n` line ends, no
trailing spaces, no timestamps or absolute paths.

**Copying a fragment** (a type, a generic clause, a `where` clause, a default value, an
attribute): its tokens' texts in order; between two tokens nothing if the interface has no
trivia between them, otherwise exactly one space. So comments, doc comments and line breaks
inside a signature never reach the output, and `Swift::Int`, `(Value) throws -> T` and
`Edge.SwiftUICore::Set` come out as written.

---

## 18. What the implementation settled (W07)

Points this document left open, or that the real SDK showed to need a rule, as the code does them
(`evidence/W07/implementation-report.md` has the measurements):

1. **`#if` in interfaces.** Apple's interfaces hold `#if compiler(>=5.3) && $Feature … #else …
   #endif` blocks (742 `$TildeSendable`, 344 `$Lifetimes`, …) with the same declaration in both
   branches. The reader takes the clause the current compiler takes: `compiler(>=v)` and
   `swift(>=v)` true for v ≤ 6.4, every `$Feature` true except `$Embedded`, `hasFeature`,
   `hasAttribute`, `canImport` true, `os(macOS|OSX|anyAppleOS|Darwin)`, `arch(arm64)`,
   `_pointerBitWidth(_64)`, `_endian(little)`, `_runtime(_ObjC)` true, anything else false.
2. **The Clang synthesis of a module with a Swift overlay contains the overlay too** (Foundation:
   `struct URL`, `Data`). Declarations are therefore deduplicated by *shape* across all
   interfaces: kind, namespace, signature, `static`, generic and `where` clauses, the enclosing
   extension's `where`, and the parameter and result types with every module qualification
   (`M::`, and `M.` for a configured or imported module) removed. The first one read is kept.
3. **Parse diagnostics** (§6.3): a diagnostic inside a member declaration makes that member
   `unsupported-feature` (Foundation's `@abi`); any other diagnostic fails the interface
   (`interfaceDoesNotParse`).
4. **Attributes on types** are not checked against §7.2's lists (a type is only ever a
   `typealias`); their `@available` attributes are copied onto the type alias, as onto members.
5. **Modifiers** outside §7.2's lists make a member `unsupported-feature`; `weak`, `unowned`,
   `lazy`, `indirect` and `nonisolated(unsafe)` are dropped; `internal(set)` (and `private`,
   `fileprivate`, `package`) make a property read-only and are dropped.
6. **`@available(swift, deprecated: V)`** with V ≤ 6 is `deprecated`, like `obsoleted` is
   `unavailable`.
7. **Modules that can only be imported under another name.** SwiftUICore's interface says
   `-public-module-name SwiftUI`; `import SwiftUICore` is an error ("an implementation detail of
   'SwiftUI'"). A group module whose interface names another module of the same group as its
   public name is not `@_exported import`ed (the group's first module re-exports it), and an
   "other module" (§7.4) that belongs to some group is imported as that group's first module
   (`SwiftUICore` → `SwiftUI`, `CoreFoundation` → `Foundation`).
8. **Overloads that need a literal range cannot be forwarded and are `unsupported-feature`:**
   exactly those with the attribute `@_semantics("swiftui.requires_constant_range")`
   (`ForEach(0..<n)`, `List(0..<n)`): the compiler requires a literal range at the call
   ("non-constant range: not an integer range"), which a forwarded parameter is not. The
   attribute is the only marker, in every group (D-0074 item 3, task 0106 F9): an initializer
   over `Range<Int>` without it (the slider-tick and table-row `ForEach`) forwards its range like
   any other parameter.
9. **A keyword as a parameter's only name** (`as: P.Type`) is a label; as the wrapper's internal
   name it is written in backticks (`` אַלס `as`: P.Type ``).
10. **Wrapper names are never another keyword's word.** If the Yiddish of a symbol's base name or
    of a label is the word (or a variant) of a keyword whose English is not that name, the symbol
    is unwrapped with the new reason `keyword-word` (fallback `untranslated`, `words` the English
    names): Mode B would read the name as the keyword. The label `get:` → קריגן and `set:` →
    שטעלן (the words of `get` and `set`) are allowed, because their keywords are those names.
11. **`requirementFallbacks` reach B→C through `CompiledBibliotek.fallbacks`, not
    `FallbackTable.builtIn`**, which W04's locked test (`W04_2_Fallbacks`,
    `emptyTablesAndTheProjectFileName`) fixes as empty. The commands merge the compiled table in
    front of a project's `gikh-fallbacks.yaml`; an entry the project file restates is taken from
    the file.
12. **B→C's dictionaries** are `ModeCDictionaries(keywords:fallbacks:bibliotek:macros:)`; the
    commands use `CompiledBibliotek.modeCDictionaries`. `gikh verify`'s B→C→B round trip keeps
    W05's dictionaries (dictionary-5 rewrites are `fallback` entries that C→B restores anyway).
13. **The implicit import** (§16.1 item 3) is written by `gikh implicit-imports <file>`, which the
    build plugin runs for every target with `.gikh` files that depends (directly or through
    targets) on the `ביבליאָטעק` product. `gikh compile` does not link ביבליאטעק yet, so it does not
    add the file; it only rejects `_GikhImplicitImports.gikh`.
14. **`gikh bridge --diff a b --module M`** uses `bibliotek/config.yaml` when M is in one of its
    groups, and otherwise a one-group configuration named M.
15. **Re-export imports** are written in the order of the group's `reexports` list.
16. **Attributes found on the real SDK:** `@warn_unqualified_access` is copied (`Sequence.max()`);
    a result-builder attribute (`@ViewBuilder var body`, any custom attribute whose name ends in
    `Builder`) is dropped, as it shapes only the original's body; on a property, a property-wrapper
    attribute (`@Binding var document`, any other upper-case custom attribute except a global
    actor) and `@_projectedValueProperty` are dropped: the forwarding property reads and writes
    the wrapped value.
17. **`--verify-dictionary` compares in the manifest's order:** module entries in configuration
    order (files are read in the generator's file order), then the declaration entries sorted
    by namespace and English signature, because one namespace's wrappers can sit in several files
    (`Swift.String` members read from Foundation's interface go to Foundation's file).
18. **`@main`** is written in English by B→C through dictionary 5 (`{english: main, yiddish:
    הױפּט, module: Swift}`), like an attribute macro: A→B writes the attribute's name in Yiddish.
19. **`--lexicon <dir>` in `to-yiddish`/`to-english`** leaves dictionaries 2 and 5 out: they were
    generated with the compiled lexicon, and mixing them with another vocabulary writes names in
    two vocabularies (W06's fixtures use their own lexicon).
20. **Task 0105 (D-0057, D-0058), after the independent review.** The forms of §7.3 now carry
    `@_disfavoredOverload` and the class-static receiver; the 84 disfavored originals of SDK 27.2
    are no longer wrapped. Cross-interface de-duplication (item 2) also ignores the ownership words
    `__shared`, `__owned`, `borrowing`, `consuming` (six Foundation initializers were written twice);
    the emitter never writes the same block twice in a file, and `BibliotekDictionary.derive`
    refuses a declaration repeated in one namespace (`notAWrapperForm` at the repeat, "repeated
    declaration"; compared without `@available`, `@_disfavoredOverload`, ownership words and module
    selectors). The form check and the derivation accept wrappers with and without the attribute,
    and accept `M.T.<member>` as a receiver only where `M.T` is the enclosing extension's type. An
    `init`/`subscript` with only `_` labels stays `no-rename-needed` even when disfavored. Check
    W07.8 compiles and runs real calls through the built library.
21. **Task 0108 (D-0061, D-0062 item 4), after the second review.** Each wrapper module records and
    is built in its interfaces' language mode (§8.3; 10 groups in mode 5, ObjectiveC and
    ArgumentParser in 6). `@_disfavoredOverload` now mirrors the original or marks a wrapper an
    English call could reach (§7.3): 125 wrappers carry it (62 wrappers of disfavored originals, 63
    reachable without a Yiddish label), the rest none; the 62 disfavored originals that need a
    Yiddish label are wrapped again, and only those that are also label-free reachable stay
    unwrapped. Check W07.8 compares the resolved declarations of English code with and without the
    library and the ranking of 14 Yiddish calls with their English twins.
22. **Task 0106 (D-0074), after the W07 reviews.** `--forms` compares a forwarding call's arguments
    with the wrapper's own parameters (§11); `--lexicon-check` refuses a Latin letter in a name of
    dictionaries 2 and 5 (§14); the constant-range rule is the SDK's attribute alone (item 8); an
    `@autoclosure` last parameter is not a trailing closure (§7.3); the types of Clang-synthesized
    declarations are the compiler's, probed by `gikh bridge` and recorded in the manifest's
    `typeCorrections` (§3.2, §9.1); the host and SDK the generator assumes are stated in §14.
23. **Tasks 0138 to 0140 (D-0111).** The overlay module `_DarwinFoundation1` (ABI name `Darwin`,
    where `sin(Double)` is declared) is in the Foundation group (§4); members of an extension of
    an underscored type count under its public alias of the same interface (§6.1,
    `NSRange(_:in:)`); `wrappedValue` stays English also for an initializer in an extension of a
    property wrapper, the parameter is written once when its label is its internal name, and
    `--lexicon-check` does not read that label for Latin letters (§7.1, §7.3, §14); the `variadic`
    fallback class also covers an initializer whose variadic overload has no wrapper beside
    wrapped ones (§10, docs/b-to-c.md §4.7). The run reads 25 interfaces and gives 871 wrapped
    and 25 unwrapped symbols.
24. **Tasks 0146 and 0155 (D-0120, D-0122).** Originals that are emitted into the client and return
    an opaque type that depends on availability are recorded in the manifest's `anchors:` (§9.1),
    and the implicit-imports file names them in the app module (§16.1a); the wrappers and their
    form do not change. `gikh implicit-imports` takes the target's `.gikh` files,
    `--if-importable` and `--manifest`; the plugin runs it in every Xcode build of a target with
    `.gikh` files, because Xcode 27.2 does not tell a plugin which package products a target
    uses. The run records two anchors.
