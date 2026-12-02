# Tooling: `gikh scan`, `gikh audit`, `gikh lexicon --add/--scan/--suggest`, `gikh to-hybrid` (W08)

This document specifies the command-line tools of the design doc's "Tooling" section that no
earlier waypoint document specifies, and says which document owns every other `gikh` command
(§1). The Swift API is the skeleton in `Sources/GikhCore/{SymbolResolution,Scan,Audit,LexiconTools}.swift`
and `Sources/gikh/ToolingCommands.swift`; the tests are planned in
[`w08-test-plan.md`](w08-test-plan.md). The experiments behind every rule are in
`evidence/W08/design-report.md` (cited as **E***n*). Other documents are cited as LF
([`lexicon-format.md`](lexicon-format.md)), BG ([`bibliotek-generator.md`](bibliotek-generator.md)),
BC ([`b-to-c.md`](b-to-c.md)) and FV ([`fmt-and-verify.md`](fmt-and-verify.md)).

**About the Yiddish words in this document.** Every Yiddish word that is not in
`lexicon/canonical.yaml` is a placeholder that shows a rule. No tool here invents a word:
`--suggest` copies proposals from dictionary 4 into suggested and candidates (§5.4), and only the
user writes canonical.

---

## 1. Every `gikh` command and the document that owns it

| Command | What it does | Specified in |
|---|---|---|
| `gikh --version`, `gikh help` | version, usage | `Sources/gikh/main.swift` (W00/W01) |
| `gikh transpile-for-build` | B→C for the build plugin | BC §8.1; build-form check FV §7 |
| `gikh compile` | B→C→swiftc for one file, links ביבליאטעק | BC §8.2; FV §7; BG §16.1 (ביבליאטעק flags) |
| `gikh implicit-imports` | a target's generated file: the implicit import of the stdlib wrapper and the anchors | BG §16.1 item 3, §16.1a; the plugin's use BC §9.1b |
| `gikh fallbacks --check` | checks fallback tables and their tasks | BC §8.3 |
| `gikh fmt` | the official form | FV §10 |
| `gikh verify` | fmt-form check + byte-exact B→C→B | FV §6.5 |
| `gikh to-yiddish` (Mode C input) | C→B | FV §10 |
| `gikh to-yiddish` (Mode A input, directories) | A→B | the W06 document (written in parallel) |
| `gikh to-english` | any mode → Mode A | the W06 document |
| **`gikh to-hybrid`** | any mode → Mode C | **this document, §6** |
| `gikh lexicon --check` | loads the three tiers, reports conflicts | `Sources/gikh/LexiconCommand.swift` (W02) |
| `gikh lexicon --keyword-table` | prints the compiled keyword table | `docs/mode-b-lexer.md` §7.3 (W03) |
| `gikh lexicon --spelling-table` | prints the compiled spelling table | FV §9 |
| **`gikh lexicon --add`** | adds a name to `לעקסיקאן.yaml`, rejecting collisions | **§5.2** |
| **`gikh lexicon --scan`** | untranslated names in `.gikh` files | **§5.3** |
| **`gikh lexicon --suggest`** | proposals from dictionary 4 into suggested and candidates | **§5.4** |
| **`gikh scan`** | framework symbols a Mode A codebase uses, covered or untranslated | **§3** |
| **`gikh audit --compiled`** | framework symbols a Gikh build still uses in English | **§4** |
| `gikh bridge --generate [--check]`, `--missing-words`, `--forms`, `--verify-dictionary`, `--lexicon-check`, `--coverage`, `--package-interface` | the ביבליאטעק generator and its checks | BG §14 |
| `gikh bridge --diff` | the SDK diff ("compares `.swiftinterface` files between SDK versions") | BG §13, §14 |

The design doc's list (Transpilation, Lexicon and dictionaries, Scanning and auditing,
ביבליאטעק) has an owner for every line. W08.4 (`gikh bridge --generate` reproduces the committed
ביבליאטעק byte for byte) is `gikh bridge --generate --check` (BG §14, §17); §7 adds only its
check script.

---

## 2. Conventions for every command in this document

- **Hand-parsed arguments** (D-0015), in the style of `Sources/gikh/main.swift`: options are
  `--name value`; an unknown option, a missing value or a missing operand prints
  `gikh: <message>` and the usage to standard error and exits **64**.
- **Exit codes.** 0 = done and nothing to report as a failure; 1 = done, and the result is a
  failure the caller asked about (an uncovered symbol, an untranslated name, a rejected
  addition); 2 = could not do the job (an input missing or unreadable, no index store, a tool
  failed); 64 = usage. Each command lists its own.
- **Paths.** Relative paths are relative to the current directory. Defaults name files of the
  Gikh repository (`bibliotek/…`, `lexicon/…`), so the commands are run from the repository root.
  **No output contains an absolute path, a date, a time, a user name, an SDK build number or a
  tool version**, unless a path given on the command line was itself absolute and is echoed as
  given.
- **Determinism.** Every list in every output is sorted as its section says; all text
  comparisons for sorting are by **Unicode scalar values** (Swift: compare
  `Array(s.unicodeScalars)` lexicographically by `.value`; never `String <`, which is locale-free
  but compares by grapheme clusters and canonical equivalence). Output is UTF-8 with `\n` line
  ends, no trailing spaces, and ends in exactly one `\n`.
- **Messages** go to standard error, reports to standard output.

---

## 3. `gikh scan`

### 3.1 What it does, and its one dependency

`gikh scan` analyzes a Swift codebase in Mode A without changing it. For every **framework
symbol** the code uses (a type, initializer, method, property, enum case or static member,
property wrapper type, macro, or a protocol requirement or class member the code implements), it
reports the symbol's dictionary-2 namespace and English signature (LF §7, BG §6.2) and whether it
is **covered** (Mode B will have a Yiddish name for it) or **untranslated**, grouped by module
(§3.5–§3.6).

Its output feeds three consumers (§3.8): `bibliotek/selection.yaml` (W07.5), the translator's
missing-word list, and `gikh lexicon --suggest --from-scan`.

The only step that needs the compiler is **name resolution**, behind one protocol
(`FrameworkSymbolResolver`, `Sources/GikhCore/SymbolResolution.swift`):

> given a Mode A project and its build, list the framework symbols its sources use, with module,
> namespace and signature.

W08 provides two implementations: **index resolution** (§3.2–§3.3, with a build: exact) and
**syntactic resolution** (§3.4, without a build: names only). Everything after resolution
(classification, formats) is pure and takes a `SymbolResolution` value. W06 (A↔B, which also
resolves names with the compiler's index) may supply its own resolver; nothing else changes.

### 3.2 Reading the compiler's index store

**Why the index store** (E1–E6; alternatives in the report, decision 1). The index store is what
the compiler writes while it builds (Xcode, `xcodebuild` and SwiftPM all write one); it records
every occurrence of every symbol with its USR, its Swift name (`fileExists(atPath:)`, also for
Objective-C declarations), its kind, its roles (reference, call, **implicit**, definition) and
its relations (**overrideOf**: the requirement a declaration implements). It needs no compiler
arguments from Gikh: `gikh scan` reads what the project's own build produced.

#### 3.2.1 The reader

`libIndexStore.dylib` ships in the toolchain (`$(dirname $(xcrun --find swift))/../lib/libIndexStore.dylib`;
Xcode 27.2: `…/XcodeDefault.xctoolchain/usr/lib/libIndexStore.dylib`) but no header. Gikh adds a
**C target `CIndexStore`** to `Package.swift` (§7): a header declaring the 25 functions it uses
with its own types, and a `.c` file that `dlopen`s the library at run time and calls through
`dlsym` pointers. No link-time dependency, no package dependency (IndexStoreDB was rejected:
a large C++ dependency with LMDB for a read Gikh does once). The exact source is
`evidence/W08/experiments/idxdump/` (built with `-warnings-as-errors`, E2), to be copied into
`Sources/CIndexStore/`.

`IndexStoreReader.occurrences(root:)`:

1. Every unit (`indexstore_store_units_apply_f`, sorted) that is **not a system unit**.
2. For each unit, its record dependencies (kind 2) in order; for each record, every occurrence
   (`indexstore_record_reader_occurrences_apply_f`), with the unit's module name, the record's
   file path, line, column, roles, symbol kind, subkind, name, USR, and relations (roles, USR).
3. A file path that starts with `<root>/` is given relative to `root`; any other path stays
   absolute. A relative path therefore means "inside the root".

The same occurrence may be recorded by several units (a file compiled for two targets); the
reader keeps every one, and §3.3 aggregates.

#### 3.2.2 Finding the store

`--built <dir>` names a build directory. The store root is `<dir>` if it contains `v5/units` and
`v5/records`; otherwise the unique directory at depth ≤ 6 below `<dir>` that does (symbolic
links are not followed). Measured: SwiftPM (Swift 6.4.2) writes `.build/out/Products/Debug/index/store`
(depth 5 below `.build`, 6 below the package, so `--built` may name either) or `.build/out/`
depending on the build; this text said depth ≤ 4 until the implementation measured it (§9); `xcodebuild -derivedDataPath <dd>` writes `<dd>/Index.noindex/DataStore` (E3). No
store: exit 2 with `gikh: no index store under <dir> (build with indexing: swift build
--enable-index-store, or xcodebuild with -derivedDataPath)`. Several: exit 2 listing them.

#### 3.2.3 The index dump format

`IndexDump` turns occurrences into text and back, so fixtures can hold an index and
`gikh scan --dump-index` can show one (debugging only):

```
# index-dump 1
<module>\t<file>\t<line>\t<column>\t<roles>\t<kind>\t<subkind>\t<name>\t<usr>\t<relations>
```

Ten tab-separated fields per line; integers in decimal; `<relations>` is empty or
`<roles>:<usr>` items joined by `;` (split each item at its first `:`). Example (from E7):

```
NoteTool	Sources/NoteTool/NoteTool.swift	15	35	65548	20	0	default	c:objc(cs)NSFileManager(cpy)defaultManager	65536:s:8NoteToolAAV4mainyyKFZ
```

#### 3.2.4 An incomplete store is refused (task 0130, D-0103)

A store that lacks a source file lacks that file's uses and its declarations: the report would
miss the first and place calls of the second at the framework type they extend (an own
`extension Sequence { func average(of:) }` called on an array showed as `Swift.Array
average(of:)`). So `gikh scan --built` checks the store before it reads any occurrence.

The store's **unit files** are the main files of its non-system units
(`indexstore_unit_reader_get_main_file`; `IndexStoreReader.unitFiles(root:)`), made relative to
the project as §3.2.1 item 3 does. A source file has a unit when the compiler produced output for
it, also when it holds no code (an empty or comment-only file gets a unit without a record), so
"has a unit" is never judged from occurrences. The **sources** are the project's `.swift` files
as the syntactic scan lists them (§3.4: no dot directories, no `.xcodeproj` directories, no
package manifests). A source's **top-level directory** is the first component of its path; a
file directly in the project directory has the project directory itself.

`IndexStoreCompleteness.missing(sources:unitFiles:)`:

- if no source has a unit, every source is missing;
- otherwise a source without a unit is missing when its top-level directory holds, at any
  depth, a source that has a unit (`Sources/App/Model.swift` is missing when only
  `Sources/App/Views/…` has units).

A source in a top-level directory none of whose sources has a unit is not missing: that is a
target the build did not compile (an unbuilt `Tests/`, a harness outside every target). With a
missing file the scan stops, exit 2, nothing on standard output:

```
gikh: scan: the index store under <--built as given> is incomplete: no unit for <files> (the store needs a unit for every source file: index with a build, or with swiftc -c; one swiftc -typecheck over several files records only the last)
```

`<files>` is the first three missing files (project-relative, sorted by path) joined by `, `,
then ` and <n> more` when there are more. With several projects each is checked against its own
`--built`, in order, before the symbol table is built. `--dump-index` does not check: it shows
whatever the store holds.

How a store gets one unit per file: `swift build`, `xcodebuild`, or `swiftc -c <files>
-index-store-path <store>` (one object file, so one unit, per source). `swiftc -typecheck <files>
-index-store-path <store>` writes a single unit that holds the last file only.

Known limit of the rule: two targets under one top-level directory (`Sources/A`, `Sources/B`) of
which the build compiled one are refused; scan the built target's directory, or build both.

### 3.3 Index resolution: from occurrences to symbols

Input: the occurrences, the project root (a file is a **project file** if its path is relative
and none of its components starts with `.`, which leaves out `.build/` and `.swiftpm/`), the
symbol table, and `bibliotek/config.yaml`'s groups.

**Step 1: uses.** For each occurrence in a project file, in order:

- a. **Skip** if roles has `implicit` (256): the code does not spell it (string interpolation,
  literal conversions, `Decodable` from `Codable`).
- b. **A reference**: roles has `reference` (4) and neither `declaration` (1) nor `definition`
  (2). Skip it if its USR is a project symbol (below), its kind is module (1) or parameter (25),
  its subkind is 1013 (a generic parameter), or its name starts with letters and a `:`
  (`getter:path`, `setter:x`: accessors; the property is recorded beside them). Skip it too if
  its kind is instance property (19) and its roles have neither `read` (8) nor `write` (16): that
  is an argument label of a memberwise initializer call (`CGPoint(x: …, y: …)` records `x` and `y`
  as references to the fields, roles 65540, on the line each label is written), not a use of the
  property; a real use, key paths included, always has `read` or `write` (D-0072 item 4, task
  0116). Otherwise it is a use with context *reference*.
- c. **An implementation**: roles has `declaration` or `definition`. For each relation with role
  `overrideOf` (2048) whose USR is not a project symbol: a use of that USR with context
  *requirement* if the symbol table marks it as a requirement or does not know it, otherwise
  *override*. (`var body` in a `View` → `SwiftUI.View` `body`, requirement; `func run()` →
  `ArgumentParser.AsyncParsableCommand` `run()`.)
- d. **Synthesized conformance members.** A reference whose USR is a project symbol but has no
  declaration occurrence in the project, and whose name is in this table, is a use of the
  table's requirement, context *requirement* (the compiler synthesizes these in the project's
  types; E8):

  | name | namespace | signature | kind |
  |---|---|---|---|
  | `allCases` | `Swift.CaseIterable` | `allCases` | var |
  | `rawValue` | `Swift.RawRepresentable` | `rawValue` | var |
  | `init(rawValue:)` | `Swift.RawRepresentable` | `init(rawValue:)` | init |
  | `hash(into:)` | `Swift.Hashable` | `hash(into:)` | func |
  | `encode(to:)` | `Swift.Encodable` | `encode(to:)` | func |
  | `init(from:)` | `Swift.Decodable` | `init(from:)` | init |

**Project symbols** are the USRs with a declaration or definition occurrence in a project file,
plus every USR that starts with `s:` + the decimal UTF-8 length + the name of a module of a
project file's unit (`s:8TextTool…`), for ASCII module names. Relation USRs count too.

**Step 2: kinds.** Index kinds used when the table does not know a symbol: 5 enum, 6 struct, 7
class, 8 protocol, 11 type alias → `type`; 12 function, 16 instance method, 17 class method, 18
static method → `func`; 13 variable, 19 instance property, 20 class property, 21 static property
→ `var`; 22 constructor → `init`; 15 enum constant → `case`; 4 macro → `macro`. Any other kind is
dropped.

**Step 3: the symbol table** (`SymbolGraphTable`). USR → (module, extended module,
`pathComponents`, kind, is-requirement), from **symbol graphs**:

```
xcrun swift-symbolgraph-extract -module-name <M> -target arm64-apple-macosx27.0 \
      -sdk <sdk> -output-dir <cache>/<sdkVersion>/<M> -minimum-access-level public \
      -skip-synthesized-members -skip-inherited-docs [-I <dir>]…
```

The graphs give the Swift name path of every declaration, Objective-C ones included, under the
USR the index uses (`c:objc(cs)NSFileManager(cpy)defaultManager` → `["FileManager", "default"]`;
`c:@E@NSStringCompareOptions@NSCaseInsensitiveSearch` → `["NSString", "CompareOptions",
"caseInsensitive"]`), and for an extension member `swiftExtension.extendedModule`
(`String.init(data:encoding:)` in Foundation's graph → extended module `Swift`). Measured: the 16
modules of the examples' groups extract in 35 s into 112 MB (E5); they are cached per SDK
version under `--cache` (default `.build/gikh/symbolgraphs`), never in the source tree.

- a. **Which modules.** Every module of every group of `bibliotek/config.yaml`, in config order,
  each with `-I` for every directory under `--built` that contains a `<M>.swiftmodule` (package
  dependencies such as ArgumentParser), and each `--interface <file>` (a textual interface of a
  module that is not in the SDK: copied to `<cache>/interfaces/<M>.swiftmodule/arm64-apple-macos.swiftinterface`,
  `<M>` from its `-module-name` flag, and added with `-I`; E6).
- b. **Loading.** The graph files of all modules sorted by file name (Unicode scalars); the first
  graph that lists a USR wins. A symbol is a requirement if a `requirementOf` or
  `optionalRequirementOf` relationship has it as source.
- c. **On demand.** After the first pass, each still unknown `s:` USR whose mangling starts with
  `<length><identifier>` that is not a project module and not yet extracted (`s:7Symbols…`) has
  that module extracted too, once, and is looked up again.
- d. **Imported C types.** An unknown USR `s:So<n><Name>…` (a member the importer synthesizes on
  the C type `Name`, `CGPoint.init(x:y:)`) is resolved to the table's `c:` type whose
  `pathComponents` is exactly `[Name]`; the signature is the occurrence's name.
- e. Still unknown: the symbol is **unresolved**: namespace `?`, signature the occurrence's
  name, kind from step 2.

**Step 4: namespace and signature** (BG §6.2, so that they match dictionary 2 and the selection).
For a symbol with module *M*, extended module *X* and path *p₁…pₙ*: the **home module** is *X*
if present, else *M*; its **group** is the configuration group whose `modules` contain it. The
prefix is the group's English name, or the home module itself when it is in no group (the entry
is then `no-group`, §3.5). Namespace = prefix, followed by `.p₁…pₙ₋₁` when n > 1; signature =
*pₙ*. A macro (graph kind `swift.macro`) has namespace `#macro` and the macro's group. Graph kinds
map to scan kinds: `swift.struct|class|enum|protocol|typealias|associatedtype|actor` → `type`;
`swift.func|method|type.method` → `func`; `swift.property|type.property|var` → `var`;
`swift.init` → `init`; `swift.subscript|type.subscript` → `subscript`; `swift.enum.case` →
`case`; `swift.macro` → `macro`; any other kind (operators `swift.func.op`, `swift.deinit`) is
dropped, and so is a signature whose base name is not an identifier.

**Step 5: aggregate.** One `ResolvedSymbol` per (namespace, signature, kind): its uses (file,
line) sorted, its contexts (set of *requirement*, *override*), and whether it is unresolved.

### 3.4 Syntactic resolution: no build

Without `--built`, `gikh scan` parses the project's `.swift` files (project files as in §3.3,
sorted by path) with swift-syntax and reports **names**, not declarations. Precision
`syntactic`; every symbol is in group `?` and is never selectable. Collected, outside the
project's own declarations:

| Syntax | Symbol |
|---|---|
| a type name in a type position (`: String`, inheritance, generic arguments); each component of a member type `A.B` | `?` `A`, kind `type` (and `?.A` `B`) |
| a call whose callee is a capitalized name `T(…)` or `T.init(…)`, also through a generic specialization (`T<A, B>(…)`, `T<A>.init(…)`) | `?` `T` `type`, and `?.T` `init(<labels>)` `init` |
| a call whose callee is type sugar, `[T](…)`, `[K: V](…)`, `T?(…)`, or `.init` on it (`[T].init(…)`) (D-0083 item 2, D-0090 items 1–2) | `?.Array` / `?.Dictionary` / `?.Optional` `init(<labels>)` `init`, and each type name inside the sugar as a type (`?` `T` `type`; `?.A` `B` `type` for a member type `A.B`). No `?` `Array` `type` row: Mode B never spells that name |
| any other call `f(…)` / `x.f(…)` / `.f(…)` | `?` `f(<labels>)` `func` (a lower-case callee not declared in the project) |
| a member access that is not called, `x.p` / `.p` | `?` `p` `var` |
| a member access or call on a capitalized name not declared in the project, `T.p` / `T.f(…)`, also through a generic specialization (`T<A>.f(…)`) | `?` `T` `type`, and `?.T` `p` `var` / `?.T` `f(<labels>)` `func` |
| an attribute with a capitalized name `@State`, `@Argument(…)` | `?` `State` `type` |
| a freestanding macro `#Predicate` | `#macro` `Predicate` `macro` |

The generic arguments of a specialization are type names like any other (`?` `A` `type`).
Labels are the call's argument labels, `_` for an unlabeled argument, and `_` for an unlabeled
first trailing closure (`map { }` → `map(_:)`); later trailing closures add their labels. Left
out: names declared anywhere in the project (types, functions, properties, cases, parameters,
locals), keywords, `self`, `Self`, `super`, `$`-names, operators, attributes with a lower-case
name (`@main`, `@escaping`), `import` lines.

**The program's own members of a framework type** (task 0130, D-0103 item 4) are left out too,
although the type's name is not declared in the project:

- `T.f(…)` and `T.p` (also `T<A>.…`) give no `?.T` member row when the project declares a
  **static member** `f` or `p` (`static` or `class`, a function or a property) directly in an
  `extension` (also inside `#if`) of a type that is not a struct, enum, class or actor of the
  project: a framework type, or a protocol a framework type may be reached through (task 0141,
  D-0109 F1). A static property declared with a tuple pattern counts with every name of the
  pattern (`static let (dawn, (dusk, noon)) = …`), and so does a **type** the project declares
  directly in such an extension, also inside `#if`: a struct, enum, class, actor or typealias
  (`extension Color { enum Brand {} }` hides `Color.Brand` and `Color.Brand(…)`; task 0164).
  A stored property, a local, a parameter, an instance member, a member of a type
  nested in the extension, a type nested deeper or declared in a function, or a static member or
  nested type of one of the project's own types with the same
  name hides nothing: a model with `var title` leaves `Font.title` its row.
- **What the syntactic path cannot tell** (D-0110): the match is by name across such extensions,
  because syntax cannot say which type an extension reaches. An own static member of an
  extension of a protocol is found through a conforming type (`extension Collection { static
  var kind }` hides `Array<Int>.kind`, as it must), and for the same reason an own static member
  of an extension of one framework type hides a framework member of the same name on another
  framework type (`extension Color { static let title }` hides `Font.title`). The index path
  (§3.3) resolves every use to its declaration and has neither limit; use `gikh scan --built`
  when the count matters.
- `T(<labels>)`, `T.init(<labels>)` and the sugared forms give no `?.T` `init(<labels>)` row when
  an extension of `T` in the project declares an initializer with exactly those labels. This is
  by type and labels, since every type has initializers: `extension Array { init(minimumCapacity:) }`
  hides `Array<Int>(minimumCapacity:)` and leaves `Set<Int>(minimumCapacity:)` and
  `Array(repeating:count:)`. The extended type is read without module qualification or generic
  arguments, sugar as the type it stands for (`extension [Int]` is `Array`).

The `?` `T` `type` row stays in both cases (the type is used either way). Not covered: an own
initializer declared in an extension of a protocol and called through a conforming type, and an
own initializer called with fewer labels than it declares (defaulted parameters); both keep
their `?.T` `init(…)` row.

Sugar is read as a type only when every name inside it is spelled like a type (capitalized, also
specialized, a member of one, or a tuple of such), with one element (`[T]`) or one key and value
(`[K: V]`): `[one](…)`, `[one, two].count` and `[.red]` are array literals and give no sugar row.
Not seen: a member other than `.init` on sugar (`[T].self`, `[T].f(…)`), and a module-qualified
specialization (`Swift.Array<Int>(…)` is read as `?` `Swift` `type` and `?.Swift`
`Array(<labels>)` `func`; D-0081 item 6).

Known limits, by construction: call-site labels are not declaration labels (`write(to:)` for
`write(to:options:)`), defaulted arguments disappear, members are not attached to their
declaring type, and a project name that shadows a framework name hides it. The syntactic scan
answers "which names would stay English", nothing more; W08.1's goldens use the index.

**Status in syntactic mode:** *covered* if the manifest has a wrapped entry, or an unwrapped
`no-rename-needed` symbol, with the same signature (for `?.T`, also with a namespace whose last
component is `T`); otherwise *untranslated*. Reason `syntactic`; words as §3.5.2.

**`gikh audit` without an index store** does not fall back to syntax: it exits 2 (§4.5). Its
question ("which declarations does the build use in English") has no syntactic answer;
`gikh lexicon --scan` (§5.3) is the syntactic tool for `.gikh` files.

### 3.5 Classification

#### 3.5.1 Status and reason

Against `ScanDictionaries` (config, manifest = dictionary 2, dictionary 5, lexicon), first match:

| Symbol | Status | Reason |
|---|---|---|
| unresolved | untranslated | `unresolved` |
| kind `macro`, a dictionary-5 macro with the same base name | covered | `dictionary 5` |
| kind `macro`, none | untranslated | `not-in-dictionary-5` |
| home module in no group | untranslated | `no-group` |
| a manifest **entry** with this namespace and English signature | covered | `wrapped` (fallback = the entry's `fallback`) |
| a manifest **unwrapped** symbol, reason `no-rename-needed` | covered | `no-rename-needed` |
| a manifest unwrapped symbol, any other reason | untranslated | its reason (`missing-words`, `ambiguous-words`, `keyword-word` (D-0056 item 10, D-0064 item 1), `deprecated`, `unavailable`, `variadic`, `unsupported-feature`); fallback = its class; words = its `words` |
| anything else | untranslated | `not-selected` |

**Selectable** (may be an item of `bibliotek/selection.yaml`): not unresolved, not a macro, not
`no-group`, namespace does not start with `?` or `#`.

#### 3.5.2 Words

For reasons `not-selected`, `no-group`, `unresolved` and `syntactic` (untranslated only), when a
lexicon is loaded: the **missing lookup keys** of the signature (`ScanWords.missingWords`): the
base name unless it is `init` or `subscript`, then each label other than `_`; each split into
parts at `_` and into segments by LF §5.1 step 2; for each word segment the lookup key (lower
word as is, capitalized word lower-cased, acronym as is; digits skipped) that matches no
`english` of `Lexicon.entries`; each key once, in order of first appearance. For manifest
reasons the words are the manifest's `words`. Otherwise none.

#### 3.5.3 The NOTE text

`<reason>`, then, each only when non-empty and each preceded by `; `:
`fallback: <classes joined by ", ">`, `implements: <contexts joined by ", ">` (sorted:
`override`, `requirement`), `words: <words joined by ", ">`. Examples:
`wrapped; fallback: requirement; implements: requirement`,
`missing-words; fallback: untranslated; words: file, with`, `not-selected; words: JSON, encoder`.

#### 3.5.4 Order

Entries sorted by **group label** (the group's English name; the home module when it has no
group; `?` for unresolved and syntactic symbols), then namespace, then signature text, then kind
raw value, all by Unicode scalars.

### 3.6 The three formats, byte for byte

Golden examples of all three are in `w08-test-plan.md` §2.

#### 3.6.1 `--format table` (the default)

```
gikh scan: <label>: <N> symbols, <C> covered, <U> untranslated (resolution: <index|syntactic>)

<group label>: <c> covered, <u> untranslated
<row>
<row>

<next group label>: …
```

- `<label>`: the last path component of each project directory, joined by `, `, in argument
  order.
- Before each group heading one empty line.
- `<row>`: six columns STATUS (`covered`/`untranslated`), NAMESPACE, SIGNATURE, KIND, USES
  (decimal count of uses), NOTE. The first five are each padded on the right with spaces to the
  widest value of that column **in the whole report** (widths in Unicode scalars), columns are
  joined by two spaces, NOTE is not padded, and trailing spaces are removed from the line.
- With no symbol: the first line only.

#### 3.6.2 `--format yaml`: a selection file with status comments

```
# GENERATED by `gikh scan`: <label> (resolution: <r>). Loads as bibliotek/selection.yaml.
format: 1
symbols:
  # <group label>: <c> covered, <u> untranslated
  - {namespace: <namespace>, english: "<signature>"}  # <status>: <kind>, uses: <n>; <note>
  # <status>: <namespace> <signature>: <kind>, uses: <n>; <note>
```

- Entries in §3.5.4 order, a `  # <group heading>` line before each group.
- A **selectable** entry is an item line, unless an earlier entry already wrote an item with the
  same namespace and signature (two kinds), in which case it is a comment line like the others.
  Non-selectable entries (macros, `no-group`, unresolved, syntactic) are comment lines.
- `symbols:` is written `symbols: []` when there is no item line; the comment lines still follow.
- The text loads with `BibliotekSelection.load` (BG §5): items have exactly `namespace` and
  `english`, signatures are double-quoted, no item repeats.
- **Senses (D-0064 item 2).** With `--selection <file>` given, an item line whose (namespace,
  signature) is an item of that selection with `senses` carries them over:
  `  - {namespace: <namespace>, english: "<signature>", senses: {<key>: <tag>, …}}` (keys sorted by
  Unicode scalars). Without `--selection` nothing is read and nothing is carried. API:
  `ScanReport.yamlText(selection:)`.

#### 3.6.3 `--format diff`: against the selection

```
--- <selection path as given>
+++ gikh scan: <label>
+  - {namespace: <namespace>, english: "<signature>"}
-  - {namespace: <namespace>, english: "<signature>"}
```

The union of the selectable (namespace, signature) pairs of the scan and the items of the
selection file (`--selection`, default `bibliotek/selection.yaml`), sorted by namespace then
signature (Unicode scalars). A `+` line for a pair the scan uses and the selection lacks; a `-`
line for a pair the selection has and the scan does not use; nothing for a pair in both. The
text after the first character of a `+` line is a valid selection item line. With no
difference, only the two header lines. The diff compares namespace and signature only; `senses`
play no part (D-0064 item 2).

The diff is against the selection because that is what the scan changes (§3.8). A `-` line
means "no scanned project uses this"; it is meaningful when every project that feeds the
selection is scanned in one run (§3.7).

### 3.7 Command line

```
gikh scan <project> [--built <dir>] [<project> [--built <dir>]]...
          [--interface <file.swiftinterface>]... [--format table|yaml|diff]
          [--config <file>] [--manifest <file>] [--macros <file>] [--selection <file>]
          [--lexicon <dir>] [--cache <dir>] [--dump-index]
```

- Each `--built` applies to the project before it. Either every project has `--built`
  (resolution `index`) or none has (resolution `syntactic`); a mix is a usage error. Several
  projects are scanned one by one and merged (`ScanReport.merge`): uses and contexts combined per
  (namespace, signature, kind).
- Defaults: `--config bibliotek/config.yaml`, `--manifest bibliotek/manifest.yaml`,
  `--macros bibliotek/macros-and-selectors.yaml`, `--selection bibliotek/selection.yaml` (read
  only for `diff`), `--lexicon lexicon` (words are computed only if the directory exists),
  `--cache .build/gikh/symbolgraphs`, `--format table`.
- `--interface`: §3.3 step 3a. `--dump-index`: prints the index dump of the first project's
  build (§3.2.3) instead of a report.
- Reads: the build's index store, the source files (syntactic), the YAML inputs, the symbol-graph
  cache. Writes: only the cache. Never writes in a project.
- SDK: `xcrun --sdk macosx --show-sdk-path` and the `Version` of its `SDKSettings.json` (as BG
  §3.1, §9.1) name the cache directory.
- Exit 0 with the report on standard output; 2 if an input cannot be read, no index store is
  found, the store is incomplete (§3.2.4), or `swift-symbolgraph-extract` fails for a configured module (its standard error is
  passed on); 64 for usage.

### 3.8 How the output is used

1. **`bibliotek/selection.yaml` (W07.5).** From W08 on the selection is generated:

   ```
   gikh scan .mode-a/cli --built <dd-cli> .mode-a/swiftui --built <dd-swiftui> \
             .mode-a/charts --built <dd-charts> .mode-a/swiftdata --built <dd-swiftdata> \
             .mode-a/viewer --built <dd-viewer> --format yaml > bibliotek/selection.yaml
   gikh bridge --generate
   ```

   where each `<dd-…>` is the `-derivedDataPath` of an `xcodebuild` of that Mode A app. The
   comments are informative and may go stale after `--generate` (they describe the manifest the
   scan saw); the items are what the generator reads. **W07.5.sh's step 2** ("provisional
   cross-check until W08") becomes: the same `gikh scan` of the five apps with `--format diff`
   prints no `+` line (every symbol the examples use is selected). Unresolved, `no-group` and
   macro symbols are reported in the table and are W07's to classify (a config group, a
   dictionary-5 entry, or a fallback task).
2. **The translator's missing-word list.** `gikh bridge --missing-words` (BG §14) lists the
   words of selected symbols. The scan adds the words of symbols not selected yet (`words:` in
   the NOTE), so translation can start before the selection is regenerated.
3. **`gikh lexicon --suggest --from-scan <scan.yaml>`** reads the words of a `--format yaml`
   output (§5.4.2).

---

## 4. `gikh audit --compiled`

### 4.1 What "a build uses" means (decision 6)

The **index store of the Mode C build**. Measured on a Mode C client of a wrapper module (E9):
a use of a ביבליאטעק name records the wrapper's own symbol (the `typealias`, the forwarding
member), defined in a unit of the wrapper module; a name that Mode C still writes in English
records the framework's symbol. So "symbols a build uses that ביבליאטעק does not cover" =
occurrences in Mode C files whose symbol is declared neither in the project nor in ביבליאטעק.
Rejected:

- **The binary's undefined symbols** (`nm -u`, demangled): Objective-C methods are not symbols
  (only selector strings: `fileExistsAtPath:`), `@_transparent`/`@inlinable` code leaves no
  reference, and the list is full of runtime internals (`__DataStorage._bytes.getter`, type
  metadata accessors). Not declaration-level. (E10: 1 098 undefined symbols for the CLI app,
  `fileExists` not among them.)
- **The Mode C text alone**: it shows English words, not which declaration they name; that is
  `gikh lexicon --scan`'s syntactic job on Mode B, and W09x.10's fallback count.

### 4.2 Inputs

- The occurrences of every non-system unit of the store under `--compiled <dir>` (§3.2.2),
  files relative to `<dir>`.
- **Mode C files**: every occurrence file inside `<dir>` that ends in `.swift` and whose first
  line is `#sourceLocation(file: "<path>", line: 1)` (BC §2). Its `.gikh` file is `<path>` made
  relative to `--project` (default: the current directory); a path outside it stays as written.
  Mode C line L is `.gikh` line L − 1 (BC §1.1).
- **Excluded USRs**: those declared (declaration or definition role) in a Mode C file, and those
  declared in a unit whose module is a ביבליאטעק module (the manifest's `modules[].compiled`).
- Symbol table, config, manifest, dictionary 5: as `gikh scan` (§3.3, §3.7 defaults).

If no occurrence file inside `<dir>` is a Mode C file, the audit stops with exit 2 (D-0072
item 3): `gikh: audit: no Mode C file (first line #sourceLocation(file: "…", line: 1)) among the
files the index records inside <dir>; --compiled must name the directory that holds the Mode C
sources, not the build directory or the index store`. This happens when `--compiled` names a
build directory that lies beside the Mode C sources, or the store root (the Mode C files lie
outside it, so their paths stay absolute; §4.5 says what to name), or when the build is plain Mode A. A report of "0 symbols" over no file is not a pass.

**An incomplete store is refused** (task 0130, D-0103; §3.2.4 says why). Before the occurrences
are read, every `.swift` file under `<dir>` (walked as §3.4: no dot directories below `<dir>`, no
`.xcodeproj` directories, no package manifests) whose first line is the `#sourceLocation` line
above must have a unit in the store (§3.2.4's unit files, relative to `<dir>`). If one has none,
the audit stops with exit 2 and nothing on standard output:
`gikh: audit: the index store under <dir> is incomplete: no unit for the Mode C file <file>`
(`files <a>, <b>, <c> and <n> more` for several), followed by the same parenthesis as §3.2.4's
message. Only Mode C files count; another `.swift` file under `<dir>` without a unit (a
dependency's checkout, a file of another target) is no reason to refuse. A Mode C file below a
dot directory of `<dir>` is not checked (with `--compiled <package>` the plugin outputs lie in
`.build`; name `.build` itself, as W08.3 does, to have them checked).

Uses are collected as §3.3 step 1 (a–c) over Mode C files only, and resolved as steps 2–5.
Initializers whose labels are all `_` (`init()`, `init(_:)`) are left out: Mode C spells only
the type's Yiddish name for them. So is an initializer call that spells none of the
initializer's English labels (§9 item 7; D-0072 item 2). A call keeps its row when it spells one
in one of these places:

- inside its argument list. The callee before it may be a name, a name with a generic argument
  list (`T<A, B>(…)`), or type sugar (`[T](…)`, `[K: V](…)`, `T?(…)`, D-0083 item 2; the index
  records a sugared call at the `[`), each also with an explicit `.init`. The `(` must follow on
  the callee's line, as in Swift;
- as the label of a trailing closure after the first (`Button { } label: { }`). The first
  trailing closure may start on the callee's line or on a later one (`Button` / `{ … }` /
  `label: { … }`, D-0083 item 1), with comments and blank lines between; so may each labelled
  closure, and the `{` after its `label:`.

Comments, string literals (raw, multi-line, with interpolations) and nested brackets are read as
units, so a `)` or a `label:` inside them does not count; neither do a tuple type's element
labels inside sugar (`[(count: Int, size: Int)](xs)`). A label written inside a trailing closure
by another call (`VStack { Text("a").frame(alignment: …) }`), by the next statement, or as a
statement label (`spacing: while …`) does not count either. What the reader does not handle is
listed in §9 item 7.

### 4.3 Status, first match

| Symbol | Status | NOTE |
|---|---|---|
| unresolved | uncovered | `unresolved` |
| macro with a dictionary-5 entry (same base name) | fallback | `dictionary 5; fallback: macro (task <its task>)` |
| macro without | uncovered | `not-in-dictionary-5` |
| home module in no group | uncovered | `no-group` |
| has a context (*requirement* or *override*), and the manifest's `fallbackTasks` has a task for that class (the first context in sorted order) | fallback | `wrapped` or `not-selected`, then `; fallback: <class> (task <id>)` |
| has a context, no task | uncovered | `fallback: <class> (no task)` |
| a manifest entry | wrapped | `wrapped` |
| manifest unwrapped `no-rename-needed` | left out | |
| manifest unwrapped with a class that has a task | fallback | `<reason>; fallback: <class> (task <id>)` (reasons as §3.5.1, `keyword-word` included) |
| manifest unwrapped otherwise | uncovered | `<reason>` |
| anything else | uncovered | `not-selected` |

### 4.4 Format, byte for byte

```
gikh audit: <label>: <N> symbols used in English in Mode C: <F> fallback, <W> wrapped, <U> uncovered

<row>
```

`<label>`: the last path component of `--project`. Rows sorted by namespace, signature, kind
(Unicode scalars), seven columns STATUS, NAMESPACE, SIGNATURE, KIND, USES, FIRST
(`<.gikh path>:<line>` of the earliest use by (path, line)), NOTE; padding and trailing-space
rules as §3.6.1 (widths over all rows). With no row: the first line only, no empty line.

### 4.5 Command line

```
gikh audit --compiled <dir holding the Mode C sources and their index store> [--project <dir>]
           [--config <file>] [--manifest <file>] [--macros <file>] [--cache <dir>]
```

`--compiled` names a directory that holds both the Mode C sources and, at any depth up to
§3.2.2's limit, their index store. For a package built through the Gikh plugin the Mode C files
are plugin outputs inside `.build`, so `.build` or the package directory serves (W08.3 passes
`.build`). For Mode C written by `gikh to-hybrid -o <dir>`, it is a directory that contains
`<dir>` and the store. A build directory that lies beside the Mode C sources, or the store root
itself, does not hold them: the audit then exits 2 with §4.2's message. Without the option:
`gikh: audit needs --compiled <dir holding the Mode C sources and their index store>` (64).

Defaults as §3.7. Exit 0 if no row is `uncovered`, 1 if one is, 2 if the store or an input
cannot be read, no Mode C file is found or the store has no unit for a Mode C file (§4.2), 64 for usage. Writes only the symbol-graph cache.

---

## 5. `gikh lexicon --add`, `--scan`, `--suggest`

### 5.1 Editing hand-reviewed YAML: append, never re-serialize (decision 9)

The lexicon files and `לעקסיקאן.yaml` carry comments, blank lines and hand-chosen layout, and are
reviewed as diffs. Yams cannot write a document back with its comments, so no tool re-serializes
them. `YAMLAppend.appending(items:toList:in:)`:

1. The list key must be the **last top-level key** of the file: a line `<key>:` or `<key>: []`
   (nothing else on the line) after which every line is empty, a comment, or starts with a
   space. Otherwise `listNotLast(key)`.
2. If the line is `<key>: []`, it becomes `<key>:` (the only existing byte that changes).
3. If the text does not end in `\n`, one is added.
4. Each item is appended: `\n` first (one empty line) unless it is the first item of the list,
   then the item text.

The new text is then loaded with the normal loader and compared with the old entries plus the
new ones; any difference is a bug and nothing is written. Files are written atomically.

### 5.2 `gikh lexicon --add <english> <yiddish>`

Adds one **name** to the project dictionary `<project>/לעקסיקאן.yaml` (dictionary 3, LF §8; LF
§1 already names `--add` as its writer). The design doc's collision rule ("rejects an entry that
collides") is about names: merging is "per namespace and per declaration signature".

- `<english>` is qualified: `<namespace>.<signature>`, split at the last `.` that is not inside
  parentheses (`ReiseApp.TripStore.add(trip:)` → `ReiseApp.TripStore` + `add(trip:)`).
- `<yiddish>` is a signature of the same shape (`צולייגן(רייזע:)`); it is normalized
  (`Orthography.normalize`) before anything else.

#### 5.2.1 What is written

The item, appended by §5.1 to the list `names`:

```
  - namespace: <namespace>
    english: "<english signature>"
    yiddish: "<yiddish signature>"
    note: "<note>"
```

(`note` only with `--note`; values through `YAMLAppend.quoted`.) If the file does not exist it is
created as `format: 1\nnames:\n` followed by the item.

#### 5.2.2 Checks, in order, and their exact messages

The CLI prints `gikh: lexicon --add: <message>` to standard error and exits 1.

1. `<english>` has no `.` outside parentheses → `<english> is not qualified: write <namespace>.<signature>`
2. the namespace is not valid namespace text (LF §7) → `invalid namespace '<namespace>'`
3. a signature does not parse, or the two differ in shape → `invalid signature '<text>'` /
   `the signatures differ in shape: <english signature> / <yiddish signature>`
3a. **the base name is a keyword's word** (D-0072 item 1, D-0077 item 2, D-0083 item 3): the
   check is A→B's own (AB step 4), so `--add` refuses exactly the names A→B does not write. Two
   rules, both on the Yiddish base name, whole and in official spelling (every variant the
   compiled spelling table records rewritten, as A→B checks a name, D-0051 item 1):
   - **a keyword's word.** The base name is the Yiddish word of a row of the compiled keyword
     table, contextual keywords included (`פֿונקציע` func, `לאָז` let, `אויב` if, `שאַפֿן` and its
     variant `שאפן` init, `קריגן` get), **unless the English base name is that keyword itself**:
     `get()` = `קריגן()` is accepted, because A→B writes a name that is the keyword in English
     with the keyword's word; `fetch()` = `קריגן()`, `Get()` = `קריגן()` and `set()` = `קריגן()`
     are refused (the comparison is exact) →
     `` <english> = <yiddish>: Mode B reads <base name> as the keyword `<keyword>` (its word <keyword's word>), so A→B never writes it as a name (D-0072) ``.
   - **a `#` keyword's text, for a project macro's name only** (D-0090 item 3). `#` + the base
     name is the text of a `#` row of the table (`#פֿאַראַן` is `#available`), unless that row's
     English is `#` + the English base name →
     `` <english> = <yiddish>: <english base name> is a macro of the project, and after `#` Mode B reads <base name> as the keyword `<#keyword>` (its text <#keyword's text>), so A→B never writes it as the macro's name (D-0083) ``.
     Only a macro's name is written directly after `#`, so the rule applies only when the
     namespace has one component (a macro is declared at file scope) and the project's sources
     declare a file-scope macro of that name. **The sources read** are the files under
     `--project` (dot directories and `.xcodeproj` directories skipped, as §3.4 walks a
     project): every `.swift` file except package manifests, parsed as Mode A, where a
     file-scope `macro <english base name>` counts, also inside `#if` at file scope; and every
     `.gikh` file, lexed as Mode B, where the keyword `macro` outside every bracket followed by
     the English base name, or by the Yiddish base name in official spelling, counts. They are
     read only when the rule would refuse the name at all. A member (`App.Store.check()`), and
     a file-scope function or property where no such macro is declared (`App.check()` =
     `פֿאַראַן()`), are accepted, as A→B writes them.
     **With no source, the rule refuses nothing**: a project directory that holds only
     `לעקסיקאן.yaml`, a file that is not UTF-8 and a `.gikh` file that does not lex contribute no
     macro, and nothing is printed about it. A macro whose declaration a `.gikh` file already
     names with other Yiddish words is recognized only from its Mode A source. In those cases
     the entry is written and A→B keeps the English name at each `#` use, with its
     `keywordCollision` warning.

   Nothing is written on a refusal. Argument labels are not checked: a label may be a keyword's
   word (`in:`, `for:`, `where:`), and A→B writes labels by another path. A compound that only
   contains a keyword's word (`פֿונקציע־צאל`) is accepted, since A→B compares whole names.
4. the existing file does not load → `<the loader error, as gikh lexicon --check prints it>`
5. the new entry breaks an LF §8 value rule (Latin in the Yiddish, a format character, …) →
   the same loader message
6. a Yiddish word is in neither canonical nor suggested →
   `<yiddish signature> uses words in neither canonical nor suggested: <words joined by ", ">`
7. dictionaries 1, 2, 5 and the existing names already collide → `the dictionaries already collide before this addition: <message 8 or 9 for that pair>; run gikh verify`
8. **collision, same Yiddish signature** (`NameMap` `duplicateYiddishName`) →
   `collision in <namespace>: <english> = <yiddish> has the Yiddish signature of <english₁> = <yiddish₁> in <source₁>`
9. **collision, same English signature** (`duplicateEnglishName`) →
   `collision in <namespace>: <english> is already mapped to <yiddish₁> in <source₁>`

where `<english>`/`<yiddish>` are the new entry's signatures, index 1 marks the earlier entry,
and `<source₁>` is `the keyword table (dictionary 1)`, `ביבליאטעק (dictionary 2)`,
`macros and selectors (dictionary 5)`, or `<file label>:<line>` for a project entry (the line of
its `-`). The order of the merged list is dictionary 1, 2, 5, the existing names in file order,
the new name last, so the new name is always the second of a pair. Examples (fixtures of
`w08-test-plan.md` §3):

```
collision in ReiseApp.TripStore: insert(trip:) = צולייגן(רייזע:) has the Yiddish signature of add(trip:) = צולייגן(רייזע:) in לעקסיקאן.yaml:9
collision in ReiseApp.TripStore: add(trip:) is already mapped to צולייגן(רייזע:) in לעקסיקאן.yaml:9
collision in Swift.String: shout() = גרויסע־אותיות() has the Yiddish signature of uppercased() = גרויסע־אותיות() in ביבליאטעק (dictionary 2)
```

#### 5.2.3 Command line

```
gikh lexicon --add <english> <yiddish> [--note <text>] [--project <dir>] [--lexicon <dir>]
             [--manifest <file>] [--macros <file>]
```

**Spelling.** The Yiddish is stored as written, after normalization (D-0047). There is no
respelling note and no respelling refusal (D-0077 item 1, withdrawing D-0064 item 4): check 6
admits only lexicon words, and no lexicon word is a variant the compiled spelling table records
(the loader refuses a variant that is another entry's word), so with the lexicon the table was
generated from `gikh fmt` writes every admitted name as written, and no two names can merge
after respelling.

Defaults: `--project .`, `--lexicon lexicon`; dictionary 1 is `KeywordTable.compiled`; dictionaries
2 and 5 are the compiled ones B→C uses (`compiledBibliotekManifestText`,
`compiledMacrosAndSelectorsText`, BG §8.4) unless `--manifest`/`--macros` name files. Success:
prints `added <namespace>.<english> = <yiddish> to <file>` and exits 0; rejection 1; unreadable
input or unwritable file 2; usage 64. Writes only `לעקסיקאן.yaml`.

### 5.3 `gikh lexicon --scan <path>...`

Lists the untranslated names in `.gikh` files: every token of kind `word` or `poundKeyword`
(W03 lexer, `ModeBLexer` with `KeywordTable.compiled`) that contains a **Latin letter** (an
ASCII letter, or a letter of any Latin Unicode block: the W02.12 rule). String text, comments and
regex literals are never looked at, so the allowed exceptions of W09x.5 (string-literal text,
SF Symbol name strings, `MARK:`/`TODO:` in comments) never appear. English keywords appear
(`func` is a word with Latin letters), and so does a half-translated name (`foo־זיצונג`).

- Paths: as `gikh verify` (FV §6.5): files, or directories searched recursively for `*.gikh`,
  skipping `.build` and directories starting with `.`; files in Unicode-scalar order of the path
  as printed (`<the path as given>/<relative path>`).
- Output: one line per name, `<file>:<line>:<column>: <name>` (column in Unicode scalars, as
  `TextPosition`), in file order then position; then the summary
  `<n> untranslated names (<d> distinct) in <k> of <m> files` (`d` = distinct texts).
- A file that is not UTF-8 or does not lex: `<file>:<line>:<column>: error: <message>` (FV §6.3)
  on standard error; the other files are still scanned.
- Exit 0 if no name was found and every file was read; 1 if a name was found; 2 if a file could
  not be read or lexed (2 wins); 64 for usage (no path, a non-`.gikh` file argument).

This is the check W09x.5 needs ("finds zero Latin-letter keywords or names … every hit listed
with `file:line`").

### 5.4 `gikh lexicon --suggest` and dictionary 4

#### 5.4.1 Dictionary 4: `lexicon/common-words.yaml`

The design doc's "bundled reference list" of common words, read only by `--suggest`, never by
the transpiler. Written by the translator lane (agents); its proposals are data, not approvals.

```yaml
format: 1
words:
  - english: encode
    proposals:
      - yiddish: קאדירן
        note: To convert into a coded form.
        origin: loanword
        register: technical
        etymology: From German kodieren.
```

Rules (`CommonWords.load`, errors as `GikhError` with LF §6 locations): top keys exactly `format`
(`1`) and `words` (a list); each word exactly `english` (LF §3.3 English word rule) and
`proposals` (a non-empty list); each proposal exactly `yiddish` (Y1–Y4, LF §6.2), `note`,
`register`, `etymology` (non-empty) and `origin` (one of the five origins); one item per
`english` (a second is `duplicateSense`). Until the translator fills it, the file is
`format: 1\nwords: []\n`.

#### 5.4.2 What `--suggest` does

1. **Words.** With `--from-scan <file>`: every line of a `gikh scan --format yaml` text that
   contains `; words: ` contributes the comma-and-space separated list after the last
   `; words: ` (to the end of the line). Without it: the `words` of every manifest unwrapped
   symbol with reason `missing-words`. Each word once; then sorted by Unicode scalars.
2. **For each word** *w*:
   - an entry of `Lexicon.entries` has `english` == *w* → `known`, nothing written;
   - dictionary 4 has no proposal for *w* → `no proposal`, nothing written;
   - otherwise the **first** proposal becomes a suggested entry, and **every** proposal a
     candidates entry (skipping one whose `english` and `yiddish` a candidates entry already
     has).
3. **Texts appended** (§5.1), to `entries` of `suggested.yaml`:

   ```
     - yiddish: <yiddish>
       english: <w>
       note: "<note> Proposed by `gikh lexicon --suggest` from the common-words list, for the user to review."
   ```

   and of `candidates.yaml`, one per proposal in dictionary-4 order:

   ```
     - yiddish: <yiddish>
       english: <w>
       note: "<note>"
       origin: <origin>
       register: "<register>"
       etymology: "<etymology>"
       alternatives: [<the other proposals' yiddish, joined by ", ">]
   ```

   (`alternatives` only when there are others.)
4. **Check.** `Lexicon.load(canonical:suggested:candidates:)` with the **unchanged canonical
   text** and the two new texts must succeed with no more tier conflicts than before;
   otherwise nothing is written and the command exits 1 with the load error.

#### 5.4.3 Command line and output

```
gikh lexicon --suggest [--from-scan <scan.yaml>] [--lexicon <dir>] [--common-words <file>]
                       [--manifest <file>]
```

Defaults: `--lexicon lexicon`, `--common-words lexicon/common-words.yaml`,
`--manifest bibliotek/manifest.yaml`. Standard output, one line per word in order:
`suggested: <w> = <yiddish> (candidates: <n>)`, `known: <w>`, `no proposal: <w>`; then
`<s> suggested, <c> candidates, <k> known, <n> without a proposal`. Exit 0 (also when some words
have no proposal), 1 if the check fails, 2 if an input is unreadable, 64 for usage.

#### 5.4.4 The canonical guarantee

`--suggest` never writes `canonical.yaml`: the code path has no canonical output
(`SuggestionPlan` has no canonical field), the file is only read, and W08.2's check compares its
SHA-256 before and after. The same holds for `--add` (it writes only `לעקסיקאן.yaml`) and for
`--scan` (writes nothing).

---

## 6. `gikh to-hybrid`

The design doc: "any mode → Mode C". A rendering for people; the build path is
`transpile-for-build`.

```
gikh to-hybrid <file>
```

- `.gikh` input (Mode B): `BToC.transpile` (BC §8.1, with `KeywordTable.compiled`, the built-in
  fallback table merged with the nearest `gikh-fallbacks.yaml`, and the compiled dictionaries),
  written to standard output **without** the `#sourceLocation` header line and with the source
  map discarded: a reader's copy, line L = `.gikh` line L. Since D-0116 (task 0145) the file is
  converted with its own target facts (BC §8.5); this form takes no option, so the opt-out
  `--no-target-facts` needs the `-o <dir>` form.
- `.swift` input whose first line starts with `#sourceLocation(file: "` (Mode C): the rest of
  the file after the first line, unchanged.
- Other `.swift` input (Mode A): A→B (the W06 API) then B→C as above. Until W06 is implemented:
  exit 1 with `gikh: not Mode B or Mode C (Mode A input arrives with W06)`.
- Errors as `transpile-for-build` (BC §8.1); exit 0, 1 on a transpiler error, 64 for usage. No
  directories in this round (the design doc's `src/` examples are illustrative; one file at a
  time keeps it standard-output only). Not part of W08's acceptance criteria; no locked test
  beyond a smoke check in W08.1's script.

---

## 7. Changes to existing files (made by the implementer)

- **`Package.swift`**: a new target `.target(name: "CIndexStore")` (path `Sources/CIndexStore`,
  C, no dependencies, no linker settings: the library is `dlopen`ed), and `"CIndexStore"` added
  to `GikhCore`'s dependencies. No package dependency is added (IndexStoreDB, decision 2).
- **`Sources/gikh/main.swift`**: usage lines for the new commands; cases `"scan"` →
  `exit(scanCommand(Array(arguments.dropFirst())))`, `"audit"` → `auditCommand`, `"to-hybrid"`.
- **`Sources/gikh/LexiconCommand.swift`**: `lexiconCommand` dispatches `--add`, `--scan`,
  `--suggest` to `lexiconAddCommand`, `lexiconScanCommand`, `lexiconSuggestCommand` before its
  current two-argument check.
- **`lexicon/common-words.yaml`**: new, `format: 1\nwords: []\n` until the translator fills it.
- **`scripts/checks/W08.1.sh` … `W08.4.sh`**: new (`w08-test-plan.md`). `W07.5.sh` step 2 changes
  as §3.8 says (a reviewed change if it is locked by then).
- **`.gitignore`**: nothing (the cache is under `.build/`).

---

## 8. Questions for the user (each answered tentatively; nothing waits)

Listed with reasons in `evidence/W08/design-report.md` §5: whether `--add` writes names
(dictionary 3) or words (Q1; names); whether `gikh scan` groups by wrapper group or by declaring
module (Q2; group); whether `--suggest` may write a suggested entry without a person choosing
among proposals (Q3; yes, the first proposal, all as candidates); `Array.filter` and other
members of underscored protocols (Q4; reported `unresolved`, W07's to decide); `to-hybrid` on
directories (Q5; single files).

---

## 9. What the implementation settled

The implementation (task 0109) had to settle points this document left open, or got wrong. Each
one is listed here with its reason. Decisions are recorded in `DECISIONS.md`.

1. **Store depth 6** (§3.2.2). SwiftPM's store is 5 levels below `.build` and 6 below the
   package. The depth ≤ 4 first written here was wrong. Symbolic links are not followed, and
   `/var` and `/private/var` prefixes count as the same path.
2. **Home module through the enclosing extension** (§3.3 step 4). A member declared inside
   `extension String { … }` in Foundation (`String.Encoding.utf8`) has no `swiftExtension` of its
   own. Its extended module is the one of the nearest enclosing declaration (by path, in the same
   graph module) that has one, so it gets `Swift.String.Encoding`, as BG §6.2 and the manifest do.
3. **Host-type fallback for USRs no graph lists** (§3.3 step 3, before 3e). This covers members of
   underscored protocols (`_ArrayProtocol.filter`, the Q4 of §8) and Clang-imported members
   (`NSRange.init(_:in:)`). For an initializer, the type the index records at the same position
   is used. Otherwise the type from the `receivedBy` relation is used. Only when neither is known
   is the symbol `unresolved`. This makes `Swift.Array filter(_:)` covered, as the manifest wraps
   it.
4. **Identical occurrences recorded by several units are counted once** (§3.2.1, §3.3 step 5).
   Occurrences are compared by everything except the unit's module, so a file compiled for two
   targets is not counted twice.
5. **The syntactic scan skips package manifests** (`Package.swift`, `Package@swift-*.swift`).
   It also skips directories ending in `.xcodeproj`, as well as dot directories (§3.4). A
   manifest is not project code (W08.1's NoteTool fixture has one).
6. **A committed interface file stands in for a build** (§3.3 step 3a). A configured module whose
   config entry names a committed textual interface (`file:`, e.g. ArgumentParser) and that no
   `--built` directory provides is extracted from that file, with the path resolved from the
   current directory. When neither the build nor the file has it, the module is skipped with a
   note on standard error instead of exit 2, because otherwise every app that does not use
   ArgumentParser would fail.
7. **Audit leaves out initializer calls that spell no label in Mode C** (§4.2), not only
   `init()`/`init(_:)` by declaration. A call such as `״קאַפּסל()` or a trailing-closure
   `״האַ־קופּע { }` spells only the type's Yiddish name, so it is not English in Mode C. API:
   `AuditReport.droppingUnspelledInitializers(_:modeCTexts:)`. Narrowed by D-0072 item 2 (task
   0116): the call is read with a small lexer (comments, strings, interpolations and brackets as
   units) through a generic argument list and `.init`, and the labels of the later trailing
   closures count. Widened by D-0083 items 1 and 2 (task 0121): the first trailing closure may
   start on a later line, and the callee may be type sugar. Not handled:
   - a call longer than 20 000 scalars from its callee is read only that far;
   - a regex literal in the argument list (`#/"/#`, `/…/`) is not read as a unit: a `"`, a
     bracket or a `:` inside it is read as code, which can hide a label written after it on the
     same call (the row is then dropped);
   - `[T].init(…)` is recorded twice by the index, at the `[` and at `init`; both are kept, so
     USES counts that call twice (D-0090 item 4);
   - `T?(…)` records no initializer occurrence in Swift 6.4.2, so the reader's handling of it is
     tested only on constructed occurrences (D-0090 item 5).
8. **Dictionary 4 duplicate word** (§5.4.1): `duplicateSense` with
   `EntryReference(tier: .candidates, …)`, because there is no dictionary-4 tier in
   `EntryReference`.
9. **`--suggest` failures** (§5.4.2 step 4). A tier file whose `entries` cannot be appended to is
   reported as `wrongType(<file>:1, entries, list)`. A new tier conflict is reported as
   `duplicateSense(first: canonical, second: suggested)`.
10. **`--add` messages the text did not fix** (§5.2):
    - `cannotAppend` → `<file> cannot be appended to: names is not its last top-level key`.
    - The project-file label is `<--project as given>/לעקסיקאן.yaml` (the bare file name for `.`).
    - The respelling note and the respelling refusal of D-0064 item 4 were removed in task
      0116 (D-0077 item 1, §5.2.3).
    - The keyword-word refusal (check 3a, task 0116) runs right after the signatures parse,
      before checks 4–9, and its text is the implementation's
      (D-0077 item 3 leaves the wording open). Task 0121 added A→B's exception for a name whose
      English is the keyword itself and the `#` rule for project macro names (D-0083 item 3,
      D-0090 item 3); the second message's text is the implementation's too.
    - Dictionary 2's source is the literal text `ביבליאטעק (dictionary 2)`, unpointed, as the
      locked test requires.
11. **Syntactic macros** (`#Predicate`) are covered when dictionary 5 has the base name. The
    reason stays `syntactic` (§3.4).
12. **`to-hybrid <file>`** (§6) runs the W06 `to-hybrid … -o` path into a temporary directory and
    prints the one output file without its first line. The W06 multi-file form with `-o` is
    unchanged. Mode A input therefore works (A→B→C through W06), and the "until W06" error of §6
    does not occur.
13. **`--format yaml` reads `--selection` only when it is given** (D-0064 item 2). The default
    `bibliotek/selection.yaml` is read only for `--format diff`.
14. **D-0064 item 3**: check W08.3's fixture wrapper is spelled `אַדרעס`, as `gikh fmt` writes it.
    This needs no code change.
15. **Task 0116 (the W08 review's follow-ups).** The audit over no Mode C file exits 2 (§4.2,
    D-0072 item 3); the syntactic scan reads through generic specializations (§3.4); an
    instance property referenced with neither `read` nor `write` is an argument label, not a use
    (§3.3 step 1b, D-0072 item 4). That last rule is limited to instance properties (kind 19):
    an enum case or a static property is never an argument label of a memberwise initializer.
16. **Task 0121 (the follow-ups of the review of task 0116).** The audit reads a first trailing
    closure on a later line and a sugared callee (§4.2, §9 item 7); the syntactic scan reports a
    sugared callee under the spelled-out type (§3.4); `--add`'s check 3a is A→B's rule with its
    exception, and its `#` rule finds project macros by reading the sources under `--project`
    (§5.2.2); `--compiled` is described as what it must name (§4.5). API: the parameter
    `canFollowPound:` of `ProjectDictionaryEditor.refuseKeywordWord`, and
    `ProjectDictionaryEditor.namesProjectMacro(_:modeA:modeB:spellings:keywords:)`.
17. **Task 0130 (finding F2, D-0103).** `gikh scan --built` and `gikh audit` refuse an index
    store without a unit for a source they read (§3.2.4, §4.2); the syntactic scan leaves out
    the program's own static members and initializers of a framework type (§3.4). API:
    `IndexStoreReader.unitFiles(root:)`, `IndexStoreCompleteness.missing(sources:unitFiles:)` and
    `IndexStoreCompleteness.list(_:)`. Settled by the implementation: the wording of both
    messages and their limit of three named files; the scan checks every project before it
    extracts a symbol graph; `--dump-index` does not check; the audit's walk skips dot
    directories below `--compiled`, because a project directory may hold other checkouts with
    their own Mode C files in one (`.worktrees/…/.build`), which would be refused without reason.

**What `--format yaml` does not do yet.** A merged scan of the five example apps differs from the
hand-made `bibliotek/selection.yaml`, so the selection cannot yet be regenerated by §3.8 step 1
alone. The differences are in `evidence/W08/implementation-report.md` §6, and so is the open
question of whether to add the enclosing types of used members.
