# W07 test plan

For the test writer. For each acceptance criterion W07.1–W07.7 it says which tests prove it:
**locked Swift tests** (fixtures only; they never read `lexicon/`, `bibliotek/`, the SDK or the
network) and **script checks** `scripts/checks/W07.N.sh` (which run the real generator on the
real SDK and lexicon). The behaviour is specified in
[`bibliotek-generator.md`](bibliotek-generator.md) (cited as BG §N) and in the doc comments of
`Sources/GikhCore/{BibliotekError,BibliotekConfig,BibliotekGenerator,BibliotekManifest,BibliotekDictionary,InterfaceDiff,MacroSelectorDictionary}.swift`.
Tests use Swift Testing (D-0008); suites are named `W07_1_…` to `W07_7_…` plus `W07_0_` for the
loaders, so `swift test --filter '\.W07_N_'` selects them.

**Every Yiddish word in this plan is a placeholder** for testing only. Fixture YAML files carry a
trailing comment saying so; Swift and interface fixtures carry none where a comment would move
line numbers (the expected outputs are compared byte for byte).

**Every fixture below was checked before it was written down** (design report §6): the `Kit`
interface is real `swiftc` 6.4.2 output for a real module; the expected wrapper and umbrella were
compiled against that module with `-warnings-as-errors` and a client using every wrapper ran
(E20); every fixture parses with swift-syntax 604.0.0; the fixture lexicon passes `gikh lexicon
--check`; every YAML file parses.

---

## 0. Ground rules

1. **Escapes.** No fixture in this plan contains an invisible character, a pointed letter or a
   presentation form; they contain Hebrew letters, ״ (U+05F4) and ־ (U+05BE) only, written
   literally. Where a test needs an invisible or combining character it writes it in Swift as
   `\u{200F}` (braces, always) and in YAML as `"\U0000200F"` (eight digits, inside double quotes).
   **Never write `\u` followed by four hex digits without braces in any file**: the agent file
   tools in this repository silently replace that sequence with the literal character. After
   writing each fixture, check it with a byte dump (`xxd`), and check that `grep -c '\\u[0-9A-F]'`
   finds nothing.
2. **Compare scalars** for anything Yiddish (`Array(a.unicodeScalars) == Array(b.unicodeScalars)`),
   as in W02 and W03. Whole generated files and the manifest text are compared as **UTF-8 bytes**
   (`Array(a.utf8) == Array(b.utf8)`), never with `String ==`.
3. **Fixtures** live under `Tests/Fixtures/W07/` (D-0011: nothing compiled there; the `.swift`
   files there are data). Find them with
   `URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../Fixtures/W07/…")`
   and read them as UTF-8. `SourceText` labels are the bare file names given below
   (`"Kit.swiftinterface"`, `"config.yaml"`); the generated file paths and derivation labels are
   the relative paths given (`"״קיט/״קיט.swift"`).
4. **Loading the fixture lexicon:** `Lexicon.load(canonical:suggested:candidates:)` with labels
   `"canonical.yaml"`, `"suggested.yaml"`, `"candidates.yaml"`.
5. **The standard run** used by several suites:

   ```swift
   let config = try BibliotekConfig.load(SourceText(text: configText, file: "config.yaml"))
   let selection = try BibliotekSelection.load(SourceText(text: selectionText, file: "selection.yaml"))
   let kit = InterfaceText(module: "Kit", source: SourceText(text: kitText, file: "Kit.swiftinterface"))
   let generation = try BibliotekGenerator.generate(
       interfaces: [kit], config: config, selection: selection, lexicon: lexicon, sdkVersion: "fixture")
   ```
6. The script checks build with `swift build -Xswiftc -warnings-as-errors` and use the `gikh`
   binary, like `W02.10.sh`. They print one line saying what passed, and a reason on failure.

---

## 1. Fixtures (`Tests/Fixtures/W07/`)

### 1.1 `Kit.swiftinterface` — the fixture framework's interface

Real `swiftc` output (`-language-mode 6 -enable-library-evolution -emit-module-interface`) for a
module `Kit` made for these tests. 44 lines; line numbers matter (§3.3).

```swift
// swift-interface-format-version: 1.0
// swift-compiler-version: Apple Swift version 6.4.2 (swiftlang-6.4.2.1.9 clang-2100.4.1.1)
// swift-module-flags: -target arm64-apple-macos27.0 -enable-objc-interop -enable-library-evolution -language-mode 6 -module-name Kit
// swift-module-flags-ignorable:  -formal-cxx-interoperability-mode=off -interface-compiler-version 6.4.2
import Swift
import _Concurrency
import _StringProcessing
import _SwiftConcurrencyShims
public struct Box<Value> {
  public var value: Value
  public init(value: Value)
  public func map<T>(_ transform: (Value) throws -> T) rethrows -> Kit::Box<T>
  public mutating func reset(to value: Value)
  @discardableResult
  public func count(of item: Swift::Int) -> Swift::Int
  public subscript(slot index: Swift::Int) -> Value {
    get
    set
  }
  @available(*, deprecated, message: "use value")
  public var old: Value {
    get
  }
  public struct Label {
    public init()
  }
}
public enum Side {
  case leading, trailing, custom(Swift::Int)
}
public protocol Shape {
  var area: Swift::Double { get }
}
extension Kit::Shape {
  public func describe() -> Swift::String
}
open class Store {
  public init()
  open func load() async throws -> Swift::Int
  @objc deinit
}
public func makeBox(value: Swift::Int) -> Kit::Box<Swift::Int>
public func log(_ items: Any...)
public func frobnicate()
```

What it exercises: a generic struct with a stored `var`, an `init`, a generic `rethrows` method,
a `mutating` method, a `@discardableResult` method, a get/set subscript, a deprecated property,
a nested type (and its no-rename `init()`); an enum with payload-less cases and a payload case;
a protocol requirement and a protocol-extension method; an `open` class with a no-rename `init()`
and an `open async throws` method; top-level functions: one plain, one variadic, one whose word
`frobnicate` is in no lexicon.

### 1.2 `Kit-v2.swiftinterface` — the next "SDK version" (W07.7)

`Kit.swiftinterface` with these changes, and nothing else: in `Box`, after line 15, two lines
`  public func count(of item: Swift::Double) -> Swift::Int` (a new overload of an existing
signature) and `  public func shuffled() -> Kit::Box<Value>`; in `Side`, after the `case` line, a
line `  case center`; in `extension Kit::Shape`, the line `  @available(*, deprecated)` before
`describe()`; after that extension, a new type `public struct Grid {` / `  public init(rows:
Swift::Int)` / `}`; `load()` becomes `load(force: Swift::Bool)`; the last line (`frobnicate`)
removed. Complete file:

```swift
// swift-interface-format-version: 1.0
// swift-compiler-version: Apple Swift version 6.4.2 (swiftlang-6.4.2.1.9 clang-2100.4.1.1)
// swift-module-flags: -target arm64-apple-macos27.0 -enable-objc-interop -enable-library-evolution -language-mode 6 -module-name Kit
// swift-module-flags-ignorable:  -formal-cxx-interoperability-mode=off -interface-compiler-version 6.4.2
import Swift
import _Concurrency
import _StringProcessing
import _SwiftConcurrencyShims
public struct Box<Value> {
  public var value: Value
  public init(value: Value)
  public func map<T>(_ transform: (Value) throws -> T) rethrows -> Kit::Box<T>
  public mutating func reset(to value: Value)
  @discardableResult
  public func count(of item: Swift::Int) -> Swift::Int
  public func count(of item: Swift::Double) -> Swift::Int
  public func shuffled() -> Kit::Box<Value>
  public subscript(slot index: Swift::Int) -> Value {
    get
    set
  }
  @available(*, deprecated, message: "use value")
  public var old: Value {
    get
  }
  public struct Label {
    public init()
  }
}
public enum Side {
  case leading, trailing, custom(Swift::Int)
  case center
}
public protocol Shape {
  var area: Swift::Double { get }
}
extension Kit::Shape {
  @available(*, deprecated)
  public func describe() -> Swift::String
}
public struct Grid {
  public init(rows: Swift::Int)
}
open class Store {
  public init()
  open func load(force: Swift::Bool) async throws -> Swift::Int
  @objc deinit
}
public func makeBox(value: Swift::Int) -> Kit::Box<Swift::Int>
public func log(_ items: Any...)
```

### 1.3 `lexicon/` — the fixture lexicon

`canonical.yaml`:

```yaml
format: 1
tier: canonical
entries:
  - {yiddish: ביבליאטעק, sense: library-name, note: placeholder umbrella word}
# W07 fixture lexicon. Every word is a placeholder for testing only.
```

`suggested.yaml`:

```yaml
format: 1
tier: suggested
entries:
  - {yiddish: קיט, english: kit, note: placeholder}
  - {yiddish: קעסטל, english: box, note: placeholder}
  - {yiddish: ווערט, english: value, note: placeholder}
  - {yiddish: מאפע, english: map, note: placeholder}
  - {yiddish: אפשטעל, english: reset, sense: restore, note: placeholder}
  - {yiddish: נייסטארט, english: reset, sense: restart, note: placeholder}
  - {yiddish: צו, english: to, note: placeholder}
  - {yiddish: צאל, english: count, note: placeholder}
  - {yiddish: פון, english: of, note: placeholder}
  - {yiddish: זאך, english: item, note: placeholder}
  - {yiddish: שפאלט, english: slot, note: placeholder}
  - {yiddish: צעטל, english: label, note: placeholder}
  - {yiddish: זייט, english: side, note: placeholder}
  - {yiddish: פארנט, english: leading, note: placeholder}
  - {yiddish: הינטן, english: trailing, note: placeholder}
  - {yiddish: אייגן, english: custom, note: placeholder}
  - {yiddish: פארעם, english: shape, note: placeholder}
  - {yiddish: שטח, english: area, note: placeholder}
  - {yiddish: באשרייב, english: describe, note: placeholder}
  - {yiddish: קראם, english: store, note: placeholder}
  - {yiddish: לאד, english: load, note: placeholder}
  - {yiddish: מאך, english: make, note: placeholder}
  - {yiddish: לאג, english: log, note: placeholder}
  - {yiddish: אלט, english: old, note: placeholder}
  - {yiddish: מאדעל, english: model, note: placeholder}
  - {yiddish: פרעדיקאט, english: predicate, note: placeholder}
  - {yiddish: פראגע, english: query, note: placeholder}
  - {yiddish: סארטיר, english: sort, note: placeholder}
  - {yiddish: הויפן, english: pile, note: placeholder}
  - {yiddish: שטאפל, english: stack, note: placeholder}
  - {yiddish: שלאנג, english: queue, note: placeholder}
  - {yiddish: שפיץ, english: top, note: placeholder}
# W07 fixture lexicon. Every word is a placeholder for testing only.
```

`candidates.yaml`:

```yaml
format: 1
tier: candidates
entries: []
# W07 fixture lexicon.
```

### 1.4 `config.yaml`

```yaml
format: 1
deploymentTarget: "27.0"
umbrella: ביבליאטעק
groups:
  - {english: Kit, modules: [Kit], reexports: []}
interfaces:
  - {module: Kit, file: Kit.swiftinterface}
fallbackTasks:
  - {class: requirement, task: "0901"}
  - {class: override, task: "0902"}
  - {class: enum-case-pattern, task: "0903"}
  - {class: variadic, task: "0904"}
  - {class: untranslated, task: "0905"}
  - {class: unsupported, task: "0906"}
# W07 fixture configuration. Placeholder words and task ids.
```

### 1.5 `selection.yaml`

Every counted declaration of `Kit` except `Box.Label`'s `init()`, deliberately not in sorted
order (the output must be sorted, BG §7.4). Line 11 chooses the sense `restore` of the word
`reset`, which has two senses in §1.3 (amendment 1); with that choice the outputs of §1.6–§1.8
are what they were before the amendment, byte for byte.

```yaml
format: 1
symbols:
  - {namespace: Kit.Store, english: "load()"}
  - {namespace: Kit.Box, english: "map(_:)"}
  - {namespace: Kit, english: Box}
  - {namespace: Kit, english: "frobnicate()"}
  - {namespace: Kit.Box, english: value}
  - {namespace: Kit.Side, english: leading}
  - {namespace: Kit, english: "makeBox(value:)"}
  - {namespace: Kit.Box, english: "init(value:)"}
  - {namespace: Kit.Box, english: "reset(to:)", senses: {reset: restore}}
  - {namespace: Kit.Box, english: "count(of:)"}
  - {namespace: Kit.Box, english: "subscript(slot:)"}
  - {namespace: Kit.Box, english: old}
  - {namespace: Kit.Box, english: Label}
  - {namespace: Kit, english: Side}
  - {namespace: Kit.Side, english: trailing}
  - {namespace: Kit.Side, english: "custom(_:)"}
  - {namespace: Kit, english: Shape}
  - {namespace: Kit.Shape, english: area}
  - {namespace: Kit.Shape, english: "describe()"}
  - {namespace: Kit, english: Store}
  - {namespace: Kit.Store, english: "init()"}
  - {namespace: Kit, english: "log(_:)"}
# W07 fixture selection: every declaration of Kit except Box.Label's init(), in shuffled order.
```

### 1.6 `expected/״קיט/״קיט.swift` — the generated wrapper, byte for byte

110 lines, ending with `}` and one `\n`. Line numbers are used in §4.

```swift
// GENERATED by `gikh bridge --generate`. Do not edit.
// ״קיט: Yiddish names for Kit.

@_exported import Kit
import Swift

public typealias ״קעסטל<Value> = Kit::Box<Value>

public typealias ״פארעם = Kit::Shape

public typealias ״זייט = Kit::Side

public typealias ״קראם = Kit::Store

@_transparent public func מאך־קעסטל(ווערט value: Swift::Int) -> Kit::Box<Swift::Int> {
    Kit::makeBox(value: value)
}

extension Kit::Box {
    public typealias ״צעטל = Kit::Box<Value>.Label
}

extension Kit::Box {
    @discardableResult
    @_transparent public func צאל(פון item: Swift::Int) -> Swift::Int {
        self.count(of: item)
    }
}

extension Kit::Box {
    @_transparent public init(ווערט value: Value) {
        self.init(value: value)
    }
}

extension Kit::Box {
    @_transparent public func מאפע<T>(_ transform: (Value) throws -> T) rethrows -> Kit::Box<T> {
        try self.map(transform)
    }
}

extension Kit::Box {
    @_transparent public mutating func אפשטעל(צו value: Value) {
        self.reset(to: value)
    }
}

extension Kit::Box {
    public subscript(שפאלט index: Swift::Int) -> Value {
        @_transparent get {
            self[slot: index]
        }
        @_transparent set {
            self[slot: index] = newValue
        }
    }
}

extension Kit::Box {
    public var ווערט: Value {
        @_transparent get {
            self.value
        }
        @_transparent set {
            self.value = newValue
        }
    }
}

extension Kit::Shape {
    public var שטח: Swift::Double {
        @_transparent get {
            self.area
        }
    }
}

extension Kit::Shape {
    @_transparent public func באשרייב() -> Swift::String {
        self.describe()
    }
}

extension Kit::Side {
    @_transparent public static func אייגן(_ p0: Swift::Int) -> Self {
        .custom(p0)
    }
}

extension Kit::Side {
    public static var פארנט: Self {
        @_transparent get {
            .leading
        }
    }
}

extension Kit::Side {
    public static var הינטן: Self {
        @_transparent get {
            .trailing
        }
    }
}

extension Kit::Store {
    @_transparent public func לאד() async throws -> Swift::Int {
        try await self.load()
    }
}
```

### 1.7 `expected/ביבליאטעק/ביבליאטעק.swift` — the generated umbrella, byte for byte

```swift
// GENERATED by `gikh bridge --generate`. Do not edit.
// ביבליאטעק: every Yiddish wrapper module.

@_exported import _קיט
```

### 1.8 `expected/manifest.yaml` — the manifest, byte for byte

```yaml
# GENERATED by `gikh bridge --generate`. Do not edit.
format: 1
sdkVersion: "fixture"
inputs:
  - "Kit.swiftinterface"
modules:
  - {english: "Kit", yiddish: "״קיט", compiled: "_קיט", reexports: []}
umbrella: "ביבליאטעק"
fallbackTasks:
  - {class: requirement, task: "0901"}
  - {class: override, task: "0902"}
  - {class: enum-case-pattern, task: "0903"}
  - {class: variadic, task: "0904"}
  - {class: untranslated, task: "0905"}
entries:
  - {namespace: "Kit", english: "Box", yiddish: "״קעסטל", kind: type, generic: true}
  - {namespace: "Kit", english: "Shape", yiddish: "״פארעם", kind: type, generic: false}
  - {namespace: "Kit", english: "Side", yiddish: "״זייט", kind: type, generic: false}
  - {namespace: "Kit", english: "Store", yiddish: "״קראם", kind: type, generic: false}
  - {namespace: "Kit", english: "makeBox(value:)", yiddish: "מאך־קעסטל(ווערט:)", kind: func}
  - {namespace: "Kit.Box", english: "Label", yiddish: "״צעטל", kind: type, generic: false}
  - {namespace: "Kit.Box", english: "count(of:)", yiddish: "צאל(פון:)", kind: func}
  - {namespace: "Kit.Box", english: "init(value:)", yiddish: "(ווערט:)", kind: init}
  - {namespace: "Kit.Box", english: "map(_:)", yiddish: "מאפע(_:)", kind: func}
  - {namespace: "Kit.Box", english: "reset(to:)", yiddish: "אפשטעל(צו:)", kind: func}
  - {namespace: "Kit.Box", english: "subscript(slot:)", yiddish: "subscript(שפאלט:)", kind: subscript}
  - {namespace: "Kit.Box", english: "value", yiddish: "ווערט", kind: var}
  - {namespace: "Kit.Shape", english: "area", yiddish: "שטח", kind: var, fallback: [requirement]}
  - {namespace: "Kit.Shape", english: "describe()", yiddish: "באשרייב()", kind: func}
  - {namespace: "Kit.Side", english: "custom(_:)", yiddish: "אייגן(_:)", kind: case, fallback: [enum-case-pattern]}
  - {namespace: "Kit.Side", english: "leading", yiddish: "פארנט", kind: case, fallback: [enum-case-pattern]}
  - {namespace: "Kit.Side", english: "trailing", yiddish: "הינטן", kind: case, fallback: [enum-case-pattern]}
  - {namespace: "Kit.Store", english: "load()", yiddish: "לאד()", kind: func, fallback: [override]}
unwrapped:
  - {namespace: "Kit", english: "frobnicate()", reason: missing-words, fallback: untranslated, words: ["frobnicate"]}
  - {namespace: "Kit", english: "log(_:)", reason: variadic, fallback: variadic}
  - {namespace: "Kit.Box", english: "old", reason: deprecated}
  - {namespace: "Kit.Store", english: "init()", reason: no-rename-needed}
```

### 1.9 `forms-bad.swift` — one W07.1 violation of each kind

```swift
// W07.1 fixture: one violation of each kind. Placeholder words.
import Kit

public struct ״קעסטל {}

public class ״קראם {}

public enum ״זייט {}

public actor ״אקטיאר {}

public protocol ״פארעם {}

extension Kit::Box {
    public var ווערט2: Int = 0
}

extension Kit::Box {
    @_transparent public func צאל() -> Swift::Int {
        let x = 1
        return x
    }
}

extension Kit::Box {
    public func באשרייב() -> Swift::Int {
        self.count(of: 1)
    }
}

#if DEBUG
public typealias ״א = Kit::Shape
#endif

func לאד() {}
```

### 1.10 `macros-and-selectors.yaml` — fixture dictionary 5

```yaml
format: 1
macros:
  - {english: Model, yiddish: ״מאדעל, module: Kit, task: "0907"}
  - {english: Predicate, yiddish: ״פרעדיקאט, module: Kit, arguments: english, task: "0908"}
  - {english: "Query(sort:)", yiddish: "״פראגע(סארטיר:)", module: Kit, task: "0907"}
selectors:
  - {type: Kit.Store, english: load, yiddish: לאד, task: "0909"}
# W07 fixture dictionary 5. Placeholder words and task ids.
```

### 1.11 `w07-6.gikh` and `w07-6.expected` — dictionary 5 applied by B→C

`w07-6.gikh` (Mode B; keywords from the W03 fixture lexicon; no bidi markers, which B→C strips
anyway; `/` is the flipped key-path slash):

```
אימפארט ״קיט
@״מאדעל קלאס ״זאך {
    @״פראגע(סארטיר: /״זאך.נאמען) בייטל זאכן: [״זאך] = []
    בייטל נאמען: ״קעסטל<Int> = ״קעסטל(ווערט: 0)
}
לאז פ = #״פרעדיקאט<״זאך> { $0.נאמען.ווערט > 0 }
לאז ק = #selector(״קראם.לאד)
```

`w07-6.expected` (the Mode C **code lines** in order, without W04's `#sourceLocation` lines and
without any line W04 adds):

```
import _קיט
@Model class ״זאך {
    @Query(sort: \״זאך.נאמען) var זאכן: [״זאך] = []
    var נאמען: ״קעסטל<Int> = ״קעסטל(ווערט: 0)
}
let פ = #Predicate<״זאך> { $0.נאמען.value > 0 }
let ק = #selector(״קראם.load)
```

### 1.12 `pile/` — members of an underscored, internal protocol (amendment 1)

The shape of the stdlib's `_ArrayProtocol.filter`: a `@usableFromInline internal protocol` with
an underscored name, a public member in its extension, and two public conformers, one
conforming in its declaration and one in an extension. Real `swiftc` 6.4.2 output for this
source (kept here for reference only, not a fixture):

```swift
@usableFromInline protocol _PileProtocol { var items: [Int] { get } }
extension _PileProtocol { @_alwaysEmitIntoClient public func top() -> Int? { items.last } }
public struct Stack: _PileProtocol { public var items: [Int]; public init(items: [Int]) { self.items = items } }
public struct Queue { public var items: [Int]; public init(items: [Int]) { self.items = items } }
extension Queue: _PileProtocol {}
```

`pile/Pile.swiftinterface` (25 lines):

```swift
// swift-interface-format-version: 1.0
// swift-compiler-version: Apple Swift version 6.4.2 (swiftlang-6.4.2.1.9 clang-2100.4.1.1)
// swift-module-flags: -target arm64-apple-macos27.0 -enable-objc-interop -enable-library-evolution -language-mode 6 -module-name Pile
// swift-module-flags-ignorable:  -formal-cxx-interoperability-mode=off -interface-compiler-version 6.4.2
import Swift
import _Concurrency
import _StringProcessing
import _SwiftConcurrencyShims
@usableFromInline
internal protocol _PileProtocol {
  var items: [Swift::Int] { get }
}
extension Pile::_PileProtocol {
  @_alwaysEmitIntoClient public func top() -> Swift::Int? { items.last }
}
public struct Stack : Pile::_PileProtocol {
  public var items: [Swift::Int]
  public init(items: [Swift::Int])
}
public struct Queue {
  public var items: [Swift::Int]
  public init(items: [Swift::Int])
}
extension Pile::Queue : Pile::_PileProtocol {
}
```

`pile/config.yaml`:

```yaml
format: 1
deploymentTarget: "27.0"
umbrella: ביבליאטעק
groups:
  - {english: Pile, modules: [Pile], reexports: []}
interfaces:
  - {module: Pile, file: Pile.swiftinterface}
fallbackTasks:
  - {class: requirement, task: "0901"}
  - {class: override, task: "0902"}
  - {class: enum-case-pattern, task: "0903"}
  - {class: variadic, task: "0904"}
  - {class: untranslated, task: "0905"}
  - {class: unsupported, task: "0906"}
# W07 fixture configuration for members of an underscored protocol. Placeholder words and task ids.
```

`pile/selection.yaml`:

```yaml
format: 1
symbols:
  - {namespace: Pile.Stack, english: "top()"}
  - {namespace: Pile, english: Stack}
  - {namespace: Pile.Queue, english: "top()"}
  - {namespace: Pile, english: Queue}
# W07 fixture selection: _PileProtocol.top() selected on each conformer.
```

`pile/expected/״הויפן/״הויפן.swift` (byte for byte; compiled against the real `Pile` module and
used by a client through `import ביבליאטעק` only, which printed `Optional(2) Optional(3)`;
the client binary references no wrapper symbol, amendment E-A4):

```swift
// GENERATED by `gikh bridge --generate`. Do not edit.
// ״הויפן: Yiddish names for Pile.

@_exported import Pile
import Swift

public typealias ״שלאנג = Pile::Queue

public typealias ״שטאפל = Pile::Stack

extension Pile::Queue {
    @_transparent public func שפיץ() -> Swift::Int? {
        self.top()
    }
}

extension Pile::Stack {
    @_transparent public func שפיץ() -> Swift::Int? {
        self.top()
    }
}
```

`pile/expected/ביבליאטעק/ביבליאטעק.swift`:

```swift
// GENERATED by `gikh bridge --generate`. Do not edit.
// ביבליאטעק: every Yiddish wrapper module.

@_exported import _הויפן
```

`pile/expected/manifest.yaml`:

```yaml
# GENERATED by `gikh bridge --generate`. Do not edit.
format: 1
sdkVersion: "fixture"
inputs:
  - "Pile.swiftinterface"
modules:
  - {english: "Pile", yiddish: "״הויפן", compiled: "_הויפן", reexports: []}
umbrella: "ביבליאטעק"
fallbackTasks: []
entries:
  - {namespace: "Pile", english: "Queue", yiddish: "״שלאנג", kind: type, generic: false}
  - {namespace: "Pile", english: "Stack", yiddish: "״שטאפל", kind: type, generic: false}
  - {namespace: "Pile.Queue", english: "top()", yiddish: "שפיץ()", kind: func}
  - {namespace: "Pile.Stack", english: "top()", yiddish: "שפיץ()", kind: func}
unwrapped: []
```

---

## 2. Loaders (`W07_0_Loaders`)

Not a criterion of their own; every other suite depends on them.

- `BibliotekConfig.load` of `config.yaml` gives: `groups == [WrapperGroup(english: "Kit", modules:
  ["Kit"], reexports: [])]`; `interfaces == [InterfaceLocation(module: "Kit", source:
  .file(path: "Kit.swiftinterface"))]`; `umbrella` scalars == `ביבליאטעק`;
  `deploymentTarget == "27.0"`; `fallbackTasks == [.requirement: "0901", .override: "0902",
  .enumCasePattern: "0903", .variadic: "0904", .untranslated: "0905", .unsupported: "0906"]`.
- `BibliotekSelection.load` of `selection.yaml` gives 22 symbols in file order; the first is
  `SelectedSymbol(namespace: Namespace("Kit.Store"), english: Signature(baseName: "load",
  argumentLabels: []), location: SourceLocation(file: "selection.yaml", line: 3))`, the last
  `(Kit, log(_:), line 24)`.
- Errors, each from a YAML string literal labelled `"t.yaml"`:

  | Input | Error |
  |---|---|
  | `format: 2\nsymbols: []\n` | `.unsupportedFormat(file: "t.yaml", found: "2")` |
  | `format: 1\nsymbols: []\nextra: 1\n` | `.unknownKey(t.yaml:3, key: "extra")` |
  | `format: 1\n` | `.missingKey(t.yaml:1, key: "symbols")` |
  | `format: 1\nsymbols:\n  - {namespace: "#x", english: a}\n` | `.invalidValue(t.yaml:3, key: "namespace", problem: "not a namespace")` |
  | `format: 1\nsymbols:\n  - {namespace: Kit, english: "a(b"}\n` | `.invalidValue(t.yaml:3, key: "english", problem: "not a signature")` |
  | `format: 1\nsymbols:\n  - {namespace: Kit, english: a}\n  - {namespace: Kit, english: a}\n` | `.selectedTwice(namespace: Kit, english: a, first: t.yaml:3, second: t.yaml:4)` |
  | config: the fixture with a second group `{english: Kat, modules: [Kit], reexports: []}` | `.moduleInTwoGroups(module: "Kit", first: "Kit", second: "Kat")` |
  | config: the fixture with `reexports: [Kit]` | `.unknownReexport(group: "Kit", reexport: "Kit")` |
  | config: the fixture with `task: "12"` in the first fallback item | `.invalidValue(config.yaml:9, key: "task", problem: "not a task id")` |
- **Senses (amendment 1).** The fixture selection's item 9 (line 11) has `senses == ["reset":
  "restore"]`; every other item has `senses == [:]`. `BibliotekSelection.load` of
  `format: 1\nsymbols:\n  - {namespace: Kit, english: a, senses: {set: collection, URL: web}}\n`
  gives one symbol with `senses == ["set": "collection", "URL": "web"]`; with `senses: {}` it gives
  `[:]`. Errors (label `"t.yaml"`, the item on line 3):

  | Item | Error |
  |---|---|
  | `{namespace: Kit, english: a, senses: [set]}` | `.malformed(t.yaml:3, key: "senses", expected: "mapping")` |
  | `{namespace: Kit, english: a, senses: {Set: collection}}` | `.invalidValue(t.yaml:3, key: "senses", problem: "not an English word")` |
  | `{namespace: Kit, english: a, senses: {set: ""}}` | `.invalidValue(t.yaml:3, key: "senses", problem: "empty")` |
  | `{namespace: Kit, english: a, extra: 1}` | `.unknownKey(t.yaml:3, key: "extra")` (an item has `namespace`, `english` and optionally `senses`; nothing else) |
- `BibliotekManifest.load` of `expected/manifest.yaml` gives a value whose `text` is the file's
  bytes exactly (round trip), with 1 module, 18 entries and 4 unwrapped.

## 3. W07.1 — reads every interface; only `typealias` and forwarding members

### 3.1 Swift tests (`W07_1_Forms`, `W07_1_Reader`, `W07_1_Generate`)

**Reader** (`InterfaceReader.declarations(in: kit, config:)`) returns exactly these 23
declarations, in this order (kind, namespace, english, contexts, skip, line):

| # | kind | namespace | english | contexts | skip | line |
|---|---|---|---|---|---|---|
| 1 | type | Kit | Box | | | 9 |
| 2 | var | Kit.Box | value | | | 10 |
| 3 | init | Kit.Box | init(value:) | | | 11 |
| 4 | func | Kit.Box | map(_:) | | | 12 |
| 5 | func | Kit.Box | reset(to:) | | | 13 |
| 6 | func | Kit.Box | count(of:) | | | 14 |
| 7 | subscript | Kit.Box | subscript(slot:) | | | 16 |
| 8 | var | Kit.Box | old | | deprecated | 20 |
| 9 | type | Kit.Box | Label | | | 24 |
| 10 | init | Kit.Box.Label | init() | | no-rename-needed | 25 |
| 11 | type | Kit | Side | | | 28 |
| 12 | case | Kit.Side | leading | enum-case-pattern | | 29 |
| 13 | case | Kit.Side | trailing | enum-case-pattern | | 29 |
| 14 | case | Kit.Side | custom(_:) | enum-case-pattern | | 29 |
| 15 | type | Kit | Shape | | | 31 |
| 16 | var | Kit.Shape | area | requirement | | 32 |
| 17 | func | Kit.Shape | describe() | | | 35 |
| 18 | type | Kit | Store | | | 37 |
| 19 | init | Kit.Store | init() | | no-rename-needed | 38 |
| 20 | func | Kit.Store | load() | override | | 39 |
| 21 | func | Kit | makeBox(value:) | | | 42 |
| 22 | func | Kit | log(_:) | | variadic | 43 |
| 23 | func | Kit | frobnicate() | | | 44 |

(`deinit` and the import lines produce nothing. `module` is `"Kit"` for all.) Also:
`InterfaceReader.declarations` of an `InterfaceText(module: "Other", …)` throws
`.interfaceOutsideGroups(module: "Other")`; of `"public struct {"` (module Kit) throws
`.interfaceDoesNotParse(file: <label>, line: 1)`.

**Generation:** with the standard run, `generation.files.count == 2`;
`files[0].path` scalars == `״קיט/״קיט.swift` and its text's UTF-8 bytes equal
`expected/״קיט/״קיט.swift`; `files[1].path` == `ביבליאטעק/ביבליאטעק.swift`, bytes equal
`expected/ביבליאטעק/ביבליאטעק.swift`. Run it twice: identical (determinism, W08.4 in small).
Run it with the selection's symbols reversed: identical output (order comes from §7.4, not the
selection).

**Members of an underscored protocol (amendment 1).** `InterfaceReader.declarations` of
`pile/Pile.swiftinterface` (module `Pile`, config `pile/config.yaml`) returns exactly, in order
(kind, namespace, english, contexts, skip, line): `(func, Pile.Stack, top(), –, –, 14)`,
`(func, Pile.Queue, top(), –, –, 14)`, `(type, Pile, Stack, –, –, 16)`,
`(var, Pile.Stack, items, –, –, 17)`, `(init, Pile.Stack, init(items:), –, –, 18)`,
`(type, Pile, Queue, –, –, 20)`, `(var, Pile.Queue, items, –, –, 21)`,
`(init, Pile.Queue, init(items:), –, –, 22)`. (The protocol, its requirement `items` and the
extension produce nothing of their own; the projected members are ordered by line, then by
conformer order: `Stack` conforms on line 16, `Queue` on line 24.) The standard run with the
`pile/` config, selection and interface (and the shared fixture lexicon) gives two files whose
bytes equal `pile/expected/״הויפן/״הויפן.swift` and `pile/expected/ביבליאטעק/ביבליאטעק.swift`,
and a manifest whose `text` equals `pile/expected/manifest.yaml`. `BibliotekFormCheck` finds no
violation in either expected file, and `BibliotekDictionary.derive` of them gives the manifest's
5 dictionary entries (`#module Pile ↔ ״הויפן` at line 4, then lines 7, 9, 12, 18).

**Form check:** `BibliotekFormCheck.violations(in:)`:

- of `expected/״קיט/״קיט.swift` and of `expected/ביבליאטעק/ביבליאטעק.swift`: `[]`;
- of every `GeneratedFile` of the standard run: `[]`;
- of `forms-bad.swift` (label `"forms-bad.swift"`), exactly, in order:

  | kind | line | excerpt |
  |---|---|---|
  | type-declaration | 4 | `public struct ״קעסטל {}` |
  | type-declaration | 6 | `public class ״קראם {}` |
  | type-declaration | 8 | `public enum ״זייט {}` |
  | type-declaration | 10 | `public actor ״אקטיאר {}` |
  | type-declaration | 12 | `public protocol ״פארעם {}` |
  | storage | 15 | `public var ווערט2: Int = 0` |
  | not-forwarding | 19 | `@_transparent public func צאל() -> Swift::Int {` |
  | not-forwarding | 26 | `public func באשרייב() -> Swift::Int {` |
  | other | 31 | `#if DEBUG` |
  | other | 35 | `func לאד() {}` |
- each of these one-declaration texts (label `"t.swift"`, `import Kit` on line 1, the declaration
  on line 2) gives exactly one violation of the kind shown at line 2:
  `struct S {}` → type-declaration; `public macro M() = #externalMacro(module: "A", type: "B")`
  → type-declaration; `extension Kit::Box { @_transparent public func א() -> Swift::Int { 1 } }`
  → not-forwarding (a literal is not a forwarding call); `public let א = 1` → storage.

### 3.2 Script check `W07.1.sh`

1. `swift build -Xswiftc -warnings-as-errors`.
2. `gikh bridge --generate --check` exits 0 (the committed ביבליאטעק is what the real inputs
   generate; this also proves every configured interface was read, since generation reads them
   all and fails on any it cannot read or parse).
3. `bibliotek/manifest.yaml`'s `inputs` contains, for each framework the examples need — Swift,
   Foundation, SwiftUI, SwiftUICore, Charts, SwiftData, AppKit, Observation, ArgumentParser,
   UniformTypeIdentifiers — at least one label (grep the labels for the module name).
4. `gikh bridge --forms Sources/ביבליאָטעק` exits 0.
5. Independently of the Swift code, a grep: no line of any file under `Sources/ביבליאָטעק/`
   matches `^\s*(public |open |internal |fileprivate |private |final |indirect )*(struct|class|enum|actor)\s`
   (W07.1's literal list).

## 4. W07.2 — the generated ביבליאטעק builds warning-free; names and re-exports

### 4.1 Swift tests (`W07_2_ModuleNames`)

`BibliotekGenerator.compiledModuleName(ofTarget:)` (compare scalars):

| Target | Compiled |
|---|---|
| `״יסוד` | `_יסוד` |
| `״קיט` | `_קיט` |
| `״סוויפט־ו״י` | `_סוויפט_ו_י` |
| `ביבליאטעק` | `ביבליאטעק` |
| `״פ\u{05BC}פ\u{05BF}א\u{05B7}ב\u{05BC}י\u{05B4}ש\u{05C2}־טעסט` | `_פ\u{05BC}פ\u{05BF}א\u{05B7}ב\u{05BC}י\u{05B4}ש\u{05C2}_טעסט` (measured with SwiftPM, E21) |
| `Kit` | `Kit` |
| `9א` | `_9א` |

And from the standard run: `manifest.modules == [WrapperModule(english: "Kit", yiddish: "״קיט",
compiled: "_קיט", reexports: [])]`, `manifest.umbrella` == `ביבליאטעק`.
A config whose group is `{english: Kot, …}` (no lexicon word `kot`) makes `generate` throw
`.moduleNameUntranslatable(group: "Kot", words: ["kot"])`.

### 4.2 Script check `W07.2.sh` (the real library)

1. `swift build -Xswiftc -warnings-as-errors` succeeds (this builds every wrapper module and the
   umbrella, since they are targets of the root package).
2. For each `modules` item of `bibliotek/manifest.yaml`: `Package.swift` has a target named its
   `yiddish` value with path `Sources/ביבליאָטעק/<yiddish>`; `<bin-path>/Modules/<compiled>.swiftmodule`
   (or the build's equivalent) exists after the build; its source file's first non-comment lines
   are `@_exported import <each module of the group>` (compare with `bibliotek/config.yaml`).
3. **Client package** `Spikes/bibliotek-client/` (a SwiftPM package that depends on the root
   package by path and has one executable target with warnings as errors). The check
   *writes* its `main.swift` into `.build/` scratch space from the manifest, then builds it:
   - `import ביבליאָטעק` only;
   - for each module, one English symbol of its framework qualified by framework module name
     (a fixed table in the script: `Swift.Int`, `Foundation.Date`, `SwiftUI.Text`,
     `Charts.BarMark`, `SwiftData.ModelContainer`, `AppKit.NSView`, `Observation.ObservationRegistrar`,
     `CoreGraphics.CGFloat`, `UniformTypeIdentifiers.UTType`, `ArgumentParser.ArgumentHelp`),
     written as `_ = <symbol>.self` — proves umbrella → wrapper → framework `@_exported`;
   - for each module, the first `kind: type, generic: false` entry in its top-level namespace,
     written as `_ = <yiddish>.self` — proves the umbrella re-exports every wrapper;
   - for each `reexports` item R of module M, a second file that imports only M's compiled name
     and uses R's first non-generic Yiddish type — proves the declared re-exports.
   The build must succeed with no warning. The script prints the module table (english, yiddish,
   compiled) so the log shows the real names.
4. **Implicit stdlib import (amendment 1, BG §16.1 item 3).** A plugin package
   `Spikes/bibliotek-implicit/` (new; its `.gikh` file in fmt form) whose only source uses the
   `Swift` group's Yiddish name for `String` and has no `import` line builds with warnings as
   errors and runs; its build directory contains `_GikhImplicitImports.swift` with exactly the
   two lines of BG §16.1; its Mode C file's line 2 is its `.gikh` file's line 1 (the directive is
   line 1). This step needs W04's plugin change; until it lands the step prints `SKIP` with the
   reason and the check fails, so W07 cannot be tagged without it.
5. A run check: the client prints nothing GUI-related; it is only built, never launched with a
   window (it has no `App`).

## 5. W07.3 — dictionary 2 from the sources equals the manifest

### 5.1 Swift tests (`W07_3_Derivation`)

- `BibliotekDictionary.derive(from: [wrapper, umbrella], config:)`, with `wrapper` =
  `SourceText(text: <expected/״קיט/״קיט.swift>, file: "״קיט/״קיט.swift")` and `umbrella` =
  `SourceText(text: <expected/ביבליאטעק/ביבליאטעק.swift>, file: "ביבליאטעק/ביבליאטעק.swift")`,
  returns 19 entries, all `dictionary: .bibliotek`, whose (namespace, english, yiddish) triples
  equal, in order, those of `BibliotekManifest.load(<expected/manifest.yaml>).dictionaryEntries`:
  first `(#module, Kit, ״קיט)` at line 4, then the 18 manifest entries at these lines of the
  wrapper: 7, 9, 11, 13, 15, 20, 24, 31, 37, 43, 49, 60, 71, 79, 85, 91, 99, 107 (locations
  `SourceLocation(file: "״קיט/״קיט.swift", line: N)`).
- `dictionaryEntries` of the manifest: the same 19 triples, `location == nil`.
- `NameMap(entries:)` of the derived entries does not throw; `yiddish(for: Signature(parsing:
  "count(of:)"), in: Namespace("Kit.Box"))` scalars == `צאל(פון:)`; `english(for:
  Signature(parsing: "(ווערט:)"), in: Namespace("Kit.Box"))` == `init(value:)`;
  `english(for: Signature(parsing: "״קיט"), in: BibliotekDictionary.moduleNamespace)` == `Kit`.
- **Overloads merge:** a source with two forwarding members `count(of:)` (one `Swift::Int`, one
  `Swift::Double`), both `צאל(פון:)`, in one `extension Kit::Box`, derives one entry.
- **Duplicates fail** (sources labelled `"״קיט/a.swift"`, `import Kit` then one
  `extension Kit::Box { … }` holding the two members):
  1. `@_transparent public func צאל(פון item: Swift::Int) -> Swift::Int { self.count(of: item) }`
     and `@_transparent public mutating func צאל(פון value: Value) { self.reset(to: value) }`
     (one Yiddish signature for `count(of:)` and `reset(to:)`) →
     `derive` succeeds and `NameMap(entries:)` throws `GikhError.duplicateYiddishName` with
     namespace `Kit.Box` (the duplicate goes to the strict map, never deduplicated);
  2. the first member above and `@_transparent public func זאך(פון item: Swift::Int) ->
     Swift::Int { self.count(of: item) }` (one English signature, two Yiddish ones) →
     `derive` throws `.twoYiddishNames(namespace: Kit.Box, english: count(of:), first: צאל(פון:),
     second: זאך(פון:))`.
- **Not a wrapper:** `derive` of `forms-bad.swift` (label `"״קיט/forms-bad.swift"`) throws
  `.notAWrapperForm` at `forms-bad.swift`'s line 4.
- **Collision in generation:** the standard run with a lexicon whose `trailing` entry is changed
  to `yiddish: פארנט` (two English words, one Yiddish word: allowed in the lexicon) throws
  `.collision(namespace: Kit.Side, yiddish: פארנט, first: leading, second: trailing)` and returns
  no files.

### 5.2 Script check `W07.3.sh`

`gikh bridge --verify-dictionary` exits 0 (derives from `Sources/ביבליאָטעק/`, compares with
`bibliotek/manifest.yaml` triple by triple, builds the `NameMap`); on failure it prints the first
differing position and both triples. The script also confirms the manifest has at least one
entry (an empty library must not pass).

## 6. W07.4 — every Yiddish word of generated names is in canonical or suggested

### 6.1 Swift tests (`W07_4_Words`)

- `LexiconCheck.missingWords(in: manifest.dictionaryEntries, lexicon: fixtureLexicon)` is `[]`
  for the standard run's manifest.
- The same over `MacroSelectorDictionary.load(<macros-and-selectors.yaml>).map(\.entry)`: `[]`.
- With the fixture lexicon minus the `slot` entry, the standard run still succeeds, `entries`
  has no `subscript(slot:)`, and `unwrapped` has `(Kit.Box, subscript(slot:), missing-words,
  untranslated, words: ["slot"])` in its sorted place (after `old`); the generated wrapper has
  no `subscript`: it is §1.6 without lines 48–58 (the subscript's `extension` block and the empty
  line after it).
- With the fixture lexicon's `value` entry given `sense: worth` and a second suggested entry
  `{yiddish: ווערד, english: value, sense: amount, note: placeholder}` (two senses of one English
  word; both need a `sense` tag, docs/lexicon-format.md §3.4), every symbol whose name uses `value` (`init(value:)`, `value`,
  `makeBox(value:)`) is unwrapped with `ambiguous-words`, `words: ["value"]`.
- `BibliotekGenerator.missingWords` for the standard run returns exactly
  `[BibliotekMissingWord(english: "frobnicate", ambiguous: false, usedBy: ["Kit frobnicate()"])]`.
- A manifest text edited so one entry's `yiddish` is `"זאכן"` (not in the fixture lexicon)
  gives `missingWords` == exactly `זאכן`, used by that entry (W02.8's machinery on dictionary 2).

**Sense choice (amendment 1; suite `W07_4_Senses`).** All with the fixture lexicon of §1.3, in
which `reset` has the senses `restore` (אפשטעל) and `restart` (נייסטארט):

- the standard run (selection line 11: `senses: {reset: restore}`) gives exactly §1.6–§1.8:
  the choice is applied (without it the symbol would be unwrapped);
- the selection with line 11 changed to `senses: {reset: restart}` gives §1.6 with line 43
  changed to `    @_transparent public mutating func נייסטארט(צו value: Value) {` and §1.8 with
  line 25 changed to `  - {namespace: "Kit.Box", english: "reset(to:)", yiddish: "נייסטארט(צו:)", kind: func}`;
  nothing else changes;
- the selection with line 11's `senses` removed: `reset(to:)` is not in `entries`; `unwrapped`
  has `{namespace: "Kit.Box", english: "reset(to:)", reason: ambiguous-words, fallback:
  untranslated, words: ["reset"]}` after the `old` item; the wrapper has no `אפשטעל` block
  (§1.6 without lines 42–47); and `BibliotekGenerator.missingWords` returns exactly two items, in first-use order
  (the sorted symbols: `Kit frobnicate()` comes before `Kit.Box reset(to:)`): the `frobnicate`
  item of §6.1, then `BibliotekMissingWord(english: "reset", ambiguous: true, usedBy: ["Kit.Box
  reset(to:)"], senses: ["restore", "restart"])`;
- line 11 as `senses: {reset: rewind}` → `generate` throws
  `.unknownSense(selection.yaml:11, word: "reset", sense: "rewind")`;
- line 11 as `senses: {reset: restore, frob: x}` → `.senseForUnusedWord(selection.yaml:11, word:
  "frob")`;
- line 11 as `senses: {to: restore}` → `.unknownSense(selection.yaml:11, word: "to", sense:
  "restore")` (`to` is a word of the name, with one entry and no sense);
- the `value` test above is unchanged by the amendment and still applies.

### 6.2 Script check `W07.4.sh`

`gikh bridge --lexicon-check` exits 0: `LexiconCheck.missingWords` over the real manifest's
dictionary entries and the real dictionary 5, against `lexicon/`, is empty. It prints the number
of distinct Yiddish words checked.

## 7. W07.5 — every symbol the examples use is wrapped or has a fallback task

### 7.1 Swift tests (`W07_5_Coverage`)

From the standard run's manifest: every one of the 22 selected symbols appears exactly once,
either in `entries` or in `unwrapped`; `unwrapped` reasons are exactly
`frobnicate() → missing-words/untranslated`, `log(_:) → variadic/variadic`,
`old → deprecated/nil`, `Store init() → no-rename-needed/nil`; `fallbackTasks` lists exactly
requirement, override, enum-case-pattern, variadic, untranslated (not unsupported, which is
unused). With a config lacking the `variadic` task item, `generate` throws
`.fallbackClassWithoutTask(.variadic)`. A selection with `{namespace: Kit.Box, english:
"frob()"}` makes `generate` throw `.selectedSymbolNotFound(namespace: Kit.Box, english: frob(),
location: selection.yaml:<line>)`.

`manifest.requirementFallbacks` of the standard run is exactly one entry:
`FallbackEntry(kind: .requirement, protocolName: "״פארעם", englishProtocol: "Kit.Shape",
member: "שטח", englishMember: "area", task: "0901", location: nil)` (amendment 1; BG §16.1
item 6). For the `pile/` run it is `[]`.

### 7.2 Script check `W07.5.sh`

1. `bibliotek/selection.yaml` is non-empty and contains at least one symbol of each example
   framework group (Swift, Foundation, SwiftUI, Charts, SwiftData, AppKit, Observation,
   ArgumentParser).
2. Provisional cross-check until W08: every identifier that appears in backticks in
   `.mode-a/*/SYMBOLS.md` and is a type name (starts with an upper-case letter, no `(`) appears
   as some selection `english` (the selection may contain more). Skipped with a printed notice
   if `.mode-a/` is absent (it is gitignored); from W08 on, replaced by `gikh scan --format yaml`
   of the examples compared with the selection.
3. `gikh bridge --coverage` exits 0: every selected symbol is covered (BG §15.2) — wrapped, or
   `no-rename-needed`, or unwrapped with a fallback class whose task file `tasks/<id>-*.md`
   exists with `kind = "fallback"` — and every class used in entries' `fallback` has such a task.
   It prints counts per reason and per class.

## 8. W07.6 — dictionary 5: documented, loads, applied by B→C

### 8.1 Swift tests (`W07_6_MacrosAndSelectors`)

- `MacroSelectorDictionary.load(SourceText(text: <macros-and-selectors.yaml>, file:
  "macros-and-selectors.yaml"))` returns 4 entries, in order:

  | namespace | english | yiddish | line | task | argumentsInEnglish |
  |---|---|---|---|---|---|
  | `#macro` | `Model` | `״מאדעל` | 3 | 0907 | false |
  | `#macro` | `Predicate` | `״פרעדיקאט` | 4 | 0908 | true |
  | `#macro` | `Query(sort:)` | `״פראגע(סארטיר:)` | 5 | 0907 | false |
  | `#selector.Kit.Store` | `load` | `לאד` | 7 | 0909 | false |

  all `dictionary: .macrosAndSelectors`. `selectorNamespace(of: Namespace("AppKit.NSApplication"))
  == Namespace("#selector.AppKit.NSApplication")`.
- Merging: `NameMap(entries: manifest.dictionaryEntries + d5.map(\.entry))` does not throw
  (the macro `״מאדעל` and any type of the same word are in different namespaces).
- Errors (YAML literals labelled `"t.yaml"`; the first entry is on line 3):

  | Change to a one-macro file `format: 1\nmacros:\n  - {english: Model, yiddish: ״מאדעל, module: Kit, task: "0907"}\nselectors: []\n` | Error |
  |---|---|
  | `format: 2` | `.unsupportedFormat(file: "t.yaml", found: "2")` |
  | add `, extra: 1` to the entry | `.unknownKey(t.yaml:3, key: "extra")` |
  | remove `selectors: []` | `.missingKey(t.yaml:1, key: "selectors")` |
  | `english: "Query(sort:)"` with `yiddish: ״פראגע` | `.invalidValue(t.yaml:3, key: "yiddish", problem: "shape differs")` |
  | `yiddish: "\U0000200F״מאדעל"` | `.invalidValue(t.yaml:3, key: "yiddish", problem: "format character")` |
  | `task: "12"` | `.invalidValue(t.yaml:3, key: "task", problem: "not a task id")` |
  | `arguments: yiddish` | `.invalidValue(t.yaml:3, key: "arguments", problem: "not english")` |
  | a second macro line `  - {english: Observable, yiddish: ״מאדעל, module: Kit, task: "0907"}` | `.nameMap(.duplicateYiddishName(namespace: #macro, first: <Model entry>, second: <Observable entry>))` |

- **B→C applies it.** Lex and parse `w07-6.gikh` with the keyword table generated from
  `Tests/Fixtures/W03/lexicon/` (W03), and convert it with W04's public B→C entry point, giving
  it `NameMap(entries: manifest.dictionaryEntries + d5.map(\.entry))` (manifest =
  `expected/manifest.yaml`), the dictionary-5 entries (for `argumentsInEnglish`) and the manifest
  (for fallback contexts), as W04's design specifies. The Mode C code lines (W04's output with its
  `#sourceLocation` lines removed) equal `w07-6.expected`, scalar for scalar. What each line
  proves: line 1, `#module` and D-0022; line 2, an attached macro (`#macro`, plain); line 3, a
  labelled macro with a key path; line 4, the label `ווערט` *outside* a macro argument stays
  Yiddish; line 6,
  a freestanding macro with `arguments: english` (`ווערט` → `value`; the project's own `נאמען`
  stays); line 7, a selector (`״קראם` stays, `לאד` → `load`). **This test needs W04's B→C; if
  W04's API differs from what is described here, the test writer follows W04's design and
  records the adaptation.**
- **Source map of that run (amendment 1, BG §12.4).** Its entries of kind `module` and
  `fallback` are exactly these, in order (`swiftLine`, `swiftColumn`, `gikhLine`, `gikhColumn`,
  kind, `swiftText`, `gikhText`; columns as in docs/b-to-c.md §5.1, UTF-8 bytes for Mode C and
  scalars for Mode B):

  | | | | | | | |
  |---|---|---|---|---|---|---|
  | 2 | 8 | 1 | 9 | module | `_קיט` | `״קיט` |
  | 3 | 2 | 2 | 2 | fallback | `Model` | `״מאדעל` |
  | 4 | 6 | 3 | 6 | fallback | `Query` | `״פראגע` |
  | 4 | 12 | 3 | 13 | fallback | `sort` | `סארטיר` |
  | 7 | 11 | 6 | 10 | fallback | `Predicate` | `״פרעדיקאט` |
  | 7 | 47 | 6 | 37 | fallback | `value` | `ווערט` |
  | 8 | 31 | 7 | 25 | fallback | `load` | `לאד` |

  and C→B (W05's `CToB.transpile`) of that Mode C with that map gives back `w07-6.gikh`'s tokens
  (compare after both are put through `gikh fmt`'s annotator, since the fixture has no markers).

### 8.2 Script check `W07.6.sh`

1. Runs the locked suite `W07_6_` (at least one test, all pass), like `W02.1.sh`.
2. `docs/bibliotek-generator.md` has a section titled `Dictionary 5: macros and selectors`.
3. `bibliotek/macros-and-selectors.yaml` loads (`gikh bridge --lexicon-check` loads it) and every
   `task` in it names an existing `tasks/<id>-*.md` of kind `fallback`.

## 9. W07.7 — the SDK diff lists exactly the added and removed symbols

### 9.1 Swift tests (`W07_7_SDKDiff`)

`InterfaceDiff.diff(old: [kit], new: [kitV2], config:)` (labels `"Kit.swiftinterface"`,
`"Kit-v2.swiftinterface"`, both module `Kit`):

- `added` == `[(Kit, type, Grid), (Kit.Box, func, shuffled()), (Kit.Grid, init, init(rows:)),
  (Kit.Side, case, center), (Kit.Store, func, load(force:))]`;
- `removed` == `[(Kit, func, frobnicate()), (Kit.Shape, func, describe()), (Kit.Store, func,
  load())]`;
- `text` is exactly:

  ```
  + Kit type Grid
  + Kit.Box func shuffled()
  + Kit.Grid init init(rows:)
  + Kit.Side case center
  + Kit.Store func load(force:)
  - Kit func frobnicate()
  - Kit.Shape func describe()
  - Kit.Store func load()
  ```

  (eight lines, each ending in `\n`). What it proves: the new overload `count(of:)` with
  `Double` is not a new symbol; the newly deprecated `describe()` counts as removed; the
  already-deprecated `old` is in neither list; a changed signature is one removal and one
  addition.
- `diff(old: [kit], new: [kit])`: both lists empty, `text == ""`.
- `InterfaceDiff.symbols(in: [kit], config:)` has 22 members (the 23 declarations of §3.1 minus
  the deprecated `old`).
- `InterfaceSymbol.description` of `(Kit.Box, func, map(_:))` is `Kit.Box func map(_:)`.

### 9.2 Script check `W07.7.sh`

Runs the locked suite `W07_7_` (at least one test, all pass). Then, as evidence (not a pass
condition beyond exit 0): `gikh bridge --diff Tests/Fixtures/W07/Kit.swiftinterface
Tests/Fixtures/W07/Kit-v2.swiftinterface --module Kit` prints the same eight lines as §9.1
(`cmp` with a here-document in the script).

---

## 10. What the test writer must know

- **Write the fixtures from this plan, then check them:** byte dumps: ״ U+05F4 is `d7 b4` in UTF-8 and ־ U+05BE is `d6 be`; `swift-syntax` must parse every `.swift` and
  `.swiftinterface` fixture with no diagnostics (§1 says they do); the fixture lexicon must pass
  `gikh lexicon --check Tests/Fixtures/W07/lexicon`.
- The expected generated files are long; copy them exactly, including the blank lines between
  declarations and the single `\n` at the end. Do not let an editor add a final blank line.
- `expected/` contains directory names with ״ (`״קיט`). jj and git handle them; SwiftPM does not
  compile anything under `Tests/Fixtures/`.
- Nothing in these tests reads the real `lexicon/`, `bibliotek/`, the SDK, `tasks/` or runs a
  subprocess. The script checks do all of that.
- The tests in `W07_6_` that run B→C depend on W04's code and must be written after W04's API is
  final; everything else depends only on the W07 skeleton.
- Known risk: the exact `problem` strings are part of the API (they are listed in BG §4, §5, §12);
  assert them.
