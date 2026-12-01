# Tasks 0138, 0139, 0140: tests-first report (tests-gen2)

Workspace `.worktrees/gen2-tests` (base c24daea3). Scratch
`/Users/yankee/.claude/jobs/7b2fa5e1/tmp/tests-gen2/`. Nothing under `Sources/`, `bibliotek/` or
`lexicon/` is changed in the workspace; no existing file under `Tests/`, `scripts/` or `Spikes/` is
changed. Evidence files named below are in `evidence/W07/gen2-tests/`.

## 1. Summary

- All 18 errors have a measured cause and a fix that was built as a throwaway prototype in scratch
  (`prototype.diff`, 211 lines: two reader rules, one emitter line, one B→C rule, one manifest
  function, one configuration line pair, five selection items). With the prototype and one
  `gikh bridge --generate`: **the five apps go from 18 Mode C errors to 0** (§6), all 978 tests pass
  (941 + the 37 new), the new check W07.11 passes, and no word is missing.
- 37 new tests in 7 suites, all active (no new API or configuration key is needed, so nothing is
  held): at the head 20 fail and 17 pass (`new-tests-at-head.txt`); with the prototype all pass.
- One new check, `scripts/checks/W07.11.sh`: fails at the head on exactly the 18 errors' causes,
  passes on the prototype (11 of 11 calls reach the English call's declaration; the scan covers
  the three symbols).
- Missing words: **none** (`gikh bridge --missing-words` prints nothing with the five new
  selection items; `wrappedValue` needs no word, by rule).

## 2. Task 0138

### 2.1 `sin(Double)`: cause

The function the apps call is not a C function. `swiftc -dump-ast` gives
`_DarwinFoundation1.(file).sin`: a Swift function of the SDK's overlay module
`usr/lib/swift/_DarwinFoundation1.swiftmodule/arm64e-apple-macos.swiftinterface`, line 317,
`@_transparent public func sin(_ x: Swift::Double) -> Swift::Double` (the `Float` overload at 313;
72 top-level declarations in all, 663 lines). That interface is built with
`-module-abi-name Darwin`, so the index USR is `s:6Darwin3sinyS2dF`. `gikh scan` (TL §3.3 step 3c)
reads the module name out of the USR and extracts the symbol graph of `Darwin`, which does not list
the function; the graph of `_DarwinFoundation1` lists that very USR (measured with
`swift-symbolgraph-extract -module-name _DarwinFoundation1`). Hence `? sin(_:) unresolved`. The
library has `sin` only as `CoreGraphics sin(_:)` (the `CGFloat` overload) in ״קערן־גראַפֿיק, which a
file that imports ״יסוד alone does not see: `cannot find 'סינוס' in scope`. (`swift-synthesize-interface
-module-name Darwin -include-submodules` takes 53 s, prints 54 187 lines and has no `sin` at all.)

**Recommended fix (configuration and selection only, no new rule; plan Q13 as decided):**

```yaml
# bibliotek/config.yaml
  - {english: Foundation, modules: [Foundation, CoreFoundation, _DarwinFoundation1], reexports: […]}
  - {module: _DarwinFoundation1, sdk: usr/lib/swift/_DarwinFoundation1.swiftmodule/arm64e-apple-macos.swiftinterface}
# bibliotek/selection.yaml
  - {namespace: Foundation, english: "sin(_:)"}
```

Measured with the prototype: the generator reads the interface as it is, wraps both overloads in
״יסוד with the body `_DarwinFoundation1::sin(x)`, and the module file gains
`@_exported import _DarwinFoundation1`; the scan's first table then holds the overlay's graph and the
use resolves to `Foundation sin(_:)`, covered. The CoreGraphics entry keeps its own wrapper; the
Yiddish name is the same, and overload resolution between the two is the English one. The charts
type-checker timeout at `WeatherStore.gikh:34` goes with the four errors.

Ruled out: (a) a Darwin group of its own: a new Yiddish module name and an import the apps do not
write (Q13). (b) Teaching scan step 3c the ABI-name alias: the generator would still not read the
function. (c) The Clang-side Darwin interface: slow, and it does not contain the function.

### 2.2 `NSRange(_:in:)`: cause

The index resolves it correctly (`Foundation.NSRange init(_:in:)`, `not-selected`). It cannot simply
be selected: both Foundation interfaces declare it in `extension Foundation::_NSRange` (three
overloads), and the reader drops every extension whose type path has an underscored component
(`InterfaceReading.swift`, `readExtension`: first the hidden-protocol branch, which fires for any
underscored name and finds no conformer, then `guard !path.contains(where: { $0.hasPrefix("_") })`).
Selecting it at the head ends in `Foundation.NSRange init(_:in:) is in no interface`. The Clang-side
Foundation text holds `public typealias NSRange = Foundation._NSRange` and the extensions together.

**Recommended fix (one reader rule):** a public, non-generic, top-level `typealias A = M._T`, where
`_T` is an underscored type of the interface's own module, makes the members of every
`extension _T` of that interface count in the namespace of `A`, once per alias, exactly as the
members of a hidden protocol count for its conformers (BG §6.1). The wrapper is emitted in
`extension M::A`; everything else is copied as for any member. Then select
`{namespace: Foundation.NSRange, english: "init(_:in:)"}` (all three overloads are wrapped; their
label word `in` exists).

Ruled out: (a) a configuration key that maps `_NSRange` to `NSRange`: a second place to keep in step
with the SDK for something the interface states itself. (b) Counting underscored types under their
own name: the scan, the index and every program say `NSRange`; `_NSRange` would be a namespace no
selection could come from. (c) Resolving the alias across interfaces: not needed (the Clang-side
text has both) and it would make the result depend on interface order.
Left open on purpose: members declared in the hidden type's *body* (`location`, `length`,
`init(location:length:)`) are still not counted; no app needs them through a Yiddish name today
(memberwise labels aside), and the tests do not pin either way.

### 2.3 `SwiftUI.App init()`: cause

Nothing is wrong in the tools; the symbol is not in `bibliotek/selection.yaml`. Selected
(`{namespace: SwiftUI.App, english: "init()"}`), the reader gives it `no-rename-needed` (no labels),
the manifest records it under `unwrapped` with that reason, and the scan counts that reason as
covered: no `+` line.

## 3. Task 0139

Reproduced in a minimal file (`Tests/Fixtures/T0138/probes/Sources/Probe/Wrappers.swift`). What the
English attributes resolve to (index and JSON AST):

| Attribute | Declaration |
|---|---|
| `@Argument(help:) var files: [String]` | `Argument.init(parsing:help:completion:)` (wrapped, works) |
| `@Argument(help:) var x: String` | `Argument.init(help:completion:)` (wrapped, works) |
| `@Option(help:) var date: String?` | `Option.init(name:parsing:help:completion:)` (wrapped, works) |
| `@Option(name: .shortAndLong, help:) var top = 3`, `@Option(help:) var n = 120` | `Option.init(wrappedValue:name:parsing:help:completion:)`, **not selected** |
| `@Flag(name: .customLong("…"), help:) var j = false`, `@Flag(help:) var e = false` | `Flag.init(wrappedValue:name:help:)`, **not selected** |
| `.shortAndLong`, `.customLong(…)` | the static members of `NameSpecification` itself (wrapped); **not** of `NameSpecification.Element`, as the task file assumes |

Causes, each measured:

1. **The two `init(wrappedValue:…)` signatures were never selected**, and the scan could not have
   said so: the index gives the attribute's initializer call the `implicit` role when the property
   has an initial value (roles 65828), and TL §3.3 step 1a skips implicit occurrences. The cli's
   scan shows `ArgumentParser: 14 covered, 0 untranslated`.
2. **The `wrappedValue` rule exists but not for extensions.** `BibliotekGenerating.swift:204` and
   `InterfaceReading.swift:904` keep the label English when `parentIsPropertyWrapper` is set;
   `readExtension` passes `parentIsPropertyWrapper: false`. Every ArgumentParser initializer is
   declared in an `extension ArgumentParser::Option/Flag/Argument`. Selected at the head, the label
   comes out translated and the compiler cannot find `init(wrappedValue:)`.
3. **Found by building the prototype library:** with the label kept and the original's internal
   name also `wrappedValue`, the emitter writes `init(wrappedValue wrappedValue: Value, …)`:
   "extraneous duplicate parameter name; 'wrappedValue' already has an argument label", a warning,
   and so an error in this package's build. The parameter must be written once.

**Can a wrapper stand in for a property-wrapper initializer? Yes.** The wrappers are initializers in
extensions of the original type and the Yiddish type name is a typealias of it, so the attribute
finds them by ordinary lookup: `@״אַרגומענט(הילף: …)` compiles at the head, and with the prototype all
seven attribute forms of the probe compile and each resolves to the wrapper of the declaration its
English twin uses (W07.11, 7 of 7). No B→C context and no English initializer is needed. The three
`does not conform to protocol 'Decodable'` errors follow from the others and go with them. The
remaining labels (`נאָמען:`, `הילף:`) are Yiddish; `wrappedValue` never appears in a `.gikh` file
unless someone writes the call out (Q12).

**Recommended fix:** (a) reader: `parentIsPropertyWrapper` is true for an extension of a type the
same interface declares `@propertyWrapper`; (b) emitter: when the label written equals the internal
name, write the name once; (c) selection: `ArgumentParser.Option
init(wrappedValue:name:parsing:help:completion:)` and `ArgumentParser.Flag
init(wrappedValue:name:help:)`. D-0084's completion then adds `Flag init(wrappedValue:help:)` and
`Flag init(wrappedValue:exclusivity:help:)` (same call shapes); one deprecated `Option` overload is
recorded in `unwrappedOverloads`/`incompleteFamilies` (`manifest.diff`). The `NameSpecification`
members need nothing.

Ruled out: a fallback context for attribute arguments in B→C, and English initializers with a
fallback task: both put English into Mode C for something a wrapper does, measured.
Left open: a property-wrapper type declared in *another* interface than the extension (no case in
the configured modules' selected symbols today); the scan's blindness to implicit attribute
initializers (cause 1) is a scan defect of its own and deserves a task: it will hide the same gap
for any `@Wrapper(args) var x = value` of a framework type.

## 4. Task 0140

Measured: the English call `ModelContainer(for: schema, configurations: configuration)` (one
`ModelConfiguration`, not an array) resolves to the **variadic** initializer, interface line 181,
`init(for: Schema, migrationPlan: … = nil, configurations: ModelConfiguration...)`
(`s:9SwiftData14ModelContainerC3for13migrationPlan14configurations…Vdt Kcfc`). The library wraps the
two array overloads (lines 182 and 188) of the same two signatures; the three variadic ones (180,
181, 185) are in `unwrappedOverloads` with `gap: variadic`. No wrapper is disfavored. The Yiddish
call finds only the array wrappers: `candidate expects value of type '[any DataStoreConfiguration]'`.
Swift cannot forward a variadic argument list (BG §10), so no generator rule can produce a wrapper
that is the declaration English uses.

Measured remedy: the same Mode C line with English labels on the Yiddish type name,
`״מאָדעל־באַהעלטער(for: סכעמע, configurations: קאָנפֿיגוראַציע)`, compiles and resolves to the same USR as
the English call.

**Recommended fix: B→C's `variadic` fallback context (D-0071 item 6, task 0095), extended.**

- A. `BibliotekManifest.variadicEntries(converter:)` also gives one entry per distinct (namespace,
  English signature) of `unwrappedOverloads` items with `gap: variadic`, with the Yiddish signature
  of the wrapped manifest entry of that signature (the labels A→B wrote, sense choices included);
  then one per `incompleteFamilies` item with `gap: variadic` not yet listed, its labels through the
  converter (as for `unwrapped` items today; an initializer's Yiddish base name is empty, as in the
  manifest).
- B. B→C applies an entry of a type namespace with base name `init` to a call whose callee is that
  type's Yiddish name when the call writes at least one label and every label is one of the
  entry's: the labels are written in English, the type name stays. First entry in order wins.
  Fallback source-map entries as for every rewrite; C→B gives Mode B back.

Why every call with those labels and not only the variadic ones: B→C has no types. English labels
reach every original overload, so the call resolves exactly as its English twin does, by
construction (W07.11: the array call of the same signature also resolves alike). Cost: such calls
show English labels in Mode C and in the fallback report under class `variadic`, also where a
wrapper would have served. In the library today the rule can touch: `ModelContainer(for:…)`,
`ModelConfiguration(for:isStoredInMemoryOnly:)` and `(isStoredInMemoryOnly:)` alone,
`Schema(_:version:)` when `version:` is written.

Ruled out: (a) a generator rule that forwards the variadic parameter to the array sibling: the
generator cannot know the two mean the same, and the call would resolve to another declaration than
its English twin (check W09x.11 would be false by design). (b) Withholding the whole family when a
member is variadic (D-0084 item 2 extended): Mode B would lose the Yiddish labels unless A→B gets
its own table, and it is a bigger change for the same Mode C. (c) Parameter packs: a pack cannot be
expanded into a variadic parameter.
Left open: `״ט.init(…)`, a generic `״ט<…>(…)` and an implicit `.init(…)` are not pinned (the first two
could be added later; the third cannot be decided without types).

## 5. New files

Tests and fixtures (hashes: `evidence/W07/gen2-tests-before-lock.sha256`):

- `Tests/GikhCoreTests/T0138Support.swift` (the fixture runner for the three tasks)
- `Tests/GikhCoreTests/T0138_1_HiddenTypeAlias.swift`, `T0138_2_OverlayModule.swift`,
  `T0138_3_Library.swift`
- `Tests/GikhCoreTests/T0139_1_PropertyWrapperExtensions.swift`,
  `T0139_2_PropertyWrapperFamilies.swift`, `T0139_3_Library.swift`
- `Tests/GikhCoreTests/T0140_VariadicInitializer.swift`
- `Tests/Fixtures/T0138/lexicon/{canonical,suggested,candidates}.yaml`
- `Tests/Fixtures/T0138/alias/{config.yaml,Kit.swiftinterface,selection.yaml,selection-hidden.yaml,selection-other.yaml,selection-underscored.yaml}`
- `Tests/Fixtures/T0138/overlay/{config.yaml,Base.swiftinterface,_BaseOverlay.swiftinterface,Graphics.swiftinterface,selection.yaml}`
- `Tests/Fixtures/T0138/probes/expected.tsv`,
  `Tests/Fixtures/T0138/probes/Sources/Probe/{Math,Range,AppInit,Wrappers,Container}.swift`
- `Tests/Fixtures/T0139/lexicon/…` (three files), `Tests/Fixtures/T0139/wrappers/{config.yaml,Kit.swiftinterface,selection.yaml}`
- `Tests/Fixtures/T0140/lexicon/…` (three files), `Tests/Fixtures/T0140/{manifest.yaml,variadic-init.gikh,variadic-init.expected}`
- `scripts/checks/W07.11.sh`
- `scripts/test-counts/T0138` (17), `T0139` (10), `T0140` (10)

Evidence: `evidence/W07/gen2-tests-report.md`, `evidence/W07/gen2-tests-before-lock.sha256`,
`evidence/W07/gen2-tests/` (`prototype.diff`, `manifest.diff`, `wrappers.diff`,
`apps-errors-prototype.txt`, `new-tests-at-head.txt`, `all-tests-at-head.txt`,
`all-tests-prototype.txt`, `W07.11-head.log`, `W07.11-prototype.log`, `W07.11-prototype-pairs.tsv`,
`prototype-checks.txt`).

No test is held; there is no `held/` folder. The fixture interfaces are written by hand in the form
swiftc 6.4.2 prints (they are parsed, not compiled); the fixture manifest of 0140 is written by hand
in the manifest's format and loads with `BibliotekManifest.load`.

## 6. The tests: what each pins and its state at the head

State: F = fails at the head, P = passes at the head. All pass with the prototype.

**T0138_1_HiddenTypeAlias (8)**, fixture `T0138/alias`. At the head the generator throws
`selectedSymbolNotFound` for the `Kit.Span` members.

| Test | Pins | Head |
|---|---|---|
| theMembersOfTheHiddenTypesExtensionsAreEntriesOfTheAlias | the four manifest entries in `Kit.Span` | F |
| everyOverloadOfTheSignatureIsWrappedInAnExtensionOfTheAlias | both `init(_:in:)` wrappers, exact text, `extension Kit::Span`, availability and `where` copied | F |
| aMethodAStaticMethodAndAPropertyForwardAsOnAnyType | method, static method, property; the extension written `Kit._Span` counts too | F |
| theUnderscoredNameIsWrittenNowhere | `_Span` in no generated file and not in the manifest | F |
| anInitializerWithoutLabelsOnTheAliasNeedsNoRename | `Kit.Span init(_:)` and the protocol requirement `Kit.App init()` are `no-rename-needed` | F (the `App` half holds at the head already) |
| aHiddenTypeWithoutAPublicAliasStaysUncounted | guard | P |
| anAliasOfAPublicTypeDuplicatesNothing | guard | P |
| theUnderscoredTypeIsNoNamespace | guard | P |

**T0138_2_OverlayModule (5)**, fixture `T0138/overlay`: guards for what the configuration fix relies
on. All P: an underscored overlay module in a group gives entries in the group's namespace; both
overloads are wrapped in the group's module and forward through the module's real name (never the
ABI name); the later group's own overload stays in its module; the scan resolves a USR mangled with
the ABI name when the overlay's graph is in the table; `modulesToExtract` asks for the ABI name
(the cause, written down as a test) and for nothing once the graph is there.

**T0138_3_Library (4)**, on `CompiledBibliotek.manifest`: `Foundation sin(_:)` wrapped with the
CoreGraphics entry's Yiddish name (F); the `_DarwinFoundation1` interface among the inputs (F);
`Foundation.NSRange init(_:in:)` wrapped, last label not `in` (F); `SwiftUI.App init()` unwrapped
with `no-rename-needed` (F). Green only after configuration, selection and regeneration.

**T0139_1_PropertyWrapperExtensions (5)**, fixture `T0139/wrappers`:

| Test | Pins | Head |
|---|---|---|
| theManifestKeepsTheLabelEnglishInEveryExtensionInitializer | Yiddish signatures `(wrappedValue:…)` for `Option` and `Flag`; nothing unwrapped | F |
| theParameterIsWrittenOnceWhenItsInternalNameIsTheLabel | exact wrapper text, constrained extensions; `wrappedValue wrappedValue` nowhere | F |
| aDifferentInternalNameIsKeptAndForwarded | `wrappedValue _wrappedValue: T?` and the body forwards `_wrappedValue` | F |
| theWrapperIsDisfavoredExactlyWhenEveryOtherLabelHasADefault | D-0061 item 2(b) with the English label: three with the attribute (leading), one without | F |
| aTypeThatIsNoPropertyWrapperHasItsLabelTranslated | `Kit.Box`: label translated, `label internal:` form | P |

**T0139_2_PropertyWrapperFamilies (2)**: completion adds `Flag init(wrappedValue:help:)` beside the
selected `init(wrappedValue:name:help:)`, label English, exact text (F); `Flag init(count:)` is not
added (P).

**T0139_3_Library (3)**: the two initializers are entries whose first Yiddish label is
`wrappedValue` and whose other labels are not ASCII (F); no ArgumentParser entry translates the
label (P, vacuous at the head); the two `NameSpecification` members stay wrapped (P).

**T0140_VariadicInitializer (10)**, fixtures `T0140/`:

| Test | Pins | Head |
|---|---|---|
| theManifestGivesAnEntryPerVariadicOverloadBesideAWrappedOne | rule A: the four entries, order, Yiddish from the wrapped entry (the lexicon lacks those words on purpose) or the converter | F |
| aGapThatIsNotVariadicGivesNoEntry | a deprecated gap gives none | P |
| theFixtureGivesTheExpectedModeC | rule B on eight calls: two rewritten (one with a label that is also a keyword's word, `פאר`), a signature without wrapped overload, a label subset, three left alone (other label, other type, the program's own type) | F |
| everyRewrittenLabelHasAFallbackEntryAndTheTypeNameHasNone | two `fallback` source-map rows, positions | F |
| cToBGivesBackTheModeBText | round trip | P (nothing is rewritten yet) |
| aCallWithALabelNoVariadicEntryHasStaysYiddish | all or nothing per call | P |
| aCallWithoutLabelsIsLeftAlone | no rewrite | P |
| withoutTheEntriesNothingIsRewritten | the rule lives in the table | P |
| theFunctionRuleIsUnchangedBesideIt | task 0095's function rule and the new one in one file | F |
| theCompiledTableHasModelContainersVariadicInitializers | `CompiledBibliotek.variadics` has both signatures with the wrapped entries' Yiddish; needs no regeneration | F |

**Check W07.11** (`scripts/checks/W07.11.sh`; about 2 minutes warm, 4 cold): English probes through
`gikh to-yiddish`, `verify`, `target-facts`, `to-hybrid`; (1) each Mode C file type-checks alone
against the built library; (2) 11 calls: the declaration the English line resolves to (JSON AST
`decl_usr`, the method of W07.9) is reached by the Mode C line through a wrapper (sin, NSRange, the
seven attributes) or directly (the variadic call), `expected.tsv`; (3) `gikh scan --built` with a
complete store lists `Foundation sin(_:)`, `Foundation.NSRange init(_:in:)`, `SwiftUI.App init()`
as covered, nothing unresolved, no `+` line for them. At the head it fails on all three steps
(`W07.11-head.log`: the four files' errors are the apps' errors; 4 of 11 calls alike); on the
prototype it passes (`W07.11-prototype.log`). It contains no Yiddish word.

Counts: `swift test` at the head with the new files: `Test run with 978 tests in 139 suites failed
… with 32 issues` (20 tests); with the prototype: `✔ Test run with 978 tests in 139 suites passed`.
`swift build --build-tests -Xswiftc -warnings-as-errors` is clean with the new files.

## 7. The apps with the prototype

`evidence/W09/btoc-implementation/run.sh` (scratch path changed), target facts, `.mode-a` read only.
Head: 18 (cli 11, swiftui 0, charts 5, swiftdata 1, viewer 1). With the generator part of the
prototype: 1 (the swiftdata call). With the whole prototype: **0** (cli 0, swiftui 0, charts 0,
swiftdata 0, viewer 0; `apps-errors-prototype.txt`). All five round-trip exactly and verify. No new
error site appeared.

## 8. Locked files that would change (not touched)

Measured: all 941 existing tests pass on the prototype tree, so no locked unit test or fixture
changes. `python3 -I scripts/testlock.py verify` in the workspace reports 88 problems, all for the
44 new files (each "not locked" and "uncommitted new file"); no existing file differs.

Predicted from the manifest and scan changes, not regenerated (the main line's goldens and W07.9
changed under D-0104, D-0105 and D-0108 after my base, so the exact line counts are for whoever
regenerates):

- **W08 goldens** `Tests/Fixtures/W08/apps/<app>/`: the copied inputs (`config.yaml`: the Foundation
  group line and one interface line; `selection.yaml` +5; `manifest.yaml` as `manifest.diff`, +11
  lines); scan outputs: charts `? sin(_:) unresolved` becomes `covered Foundation sin(_:) … wrapped`
  (the `?` group goes, Foundation +1, summary line); viewer `Foundation.NSRange init(_:in:)`
  becomes `wrapped`; the four windowed apps' `SwiftUI.App init()` becomes `covered …
  no-rename-needed`; each `scan.diff` loses the matching `+` lines and gains `-` lines for new
  selection items the app does not use (in every app the two ArgumentParser initializers, the cli
  included: the scan does not see them, §3 cause 1).
- **W07.9** step 4 counts only `disfavored-original` overloads by type; the new
  `unwrappedOverloads` item is `gap: deprecated` (`ArgumentParser.Option`), so its count should
  not move. Not run.
- **W07.7 / W08.4 or any check that pins the number of interfaces or modules**: the run now reads
  25 interfaces (was 24). Not run.
- `docs/bibliotek-generator.md` (not locked; the implementer's): §4 example, §6.1 (the alias rule),
  §7.1/§7.3 (`wrappedValue` in extensions, the single name), §10 and §16.1 (the variadic context for
  initializers); `docs/b-to-c.md` §8.2.

## 9. Checks on the prototype tree

`prototype-checks.txt`. Run: **W07.1 PASS** (it includes `gikh bridge --generate --check`, so the
regenerated library is stable and holds only aliases and forwarding members) and **W07.11 PASS**.
Generation summary: `871 wrapped, 25 unwrapped (24 no-rename-needed, 1 variadic); 12 modules, 25
interfaces`. The library builds with warnings as errors. The other W07, W04, W06 and W08 checks
were started and stopped before they ran, to save the usage allowance (each W07 check regenerates
for about four minutes); the implementer runs them.

## 10. What a wrong implementation could still pass

- 0138 alias: an implementation that projects by *any* alias in any interface of the group, or
  only for extensions written with `::`, or that also counts the hidden type's body members, passes.
  One that hard-codes `_NSRange` fails the fixture but one that special-cases "struct" kinds would
  pass. Nothing pins two aliases of one hidden type.
- 0138 sin: the fixture tests pass at the head; only T0138_3 and W07.11 show the fix. A regeneration
  that put the overlay in another group that ״יסוד re-exports would pass T0138_3's first test and
  W07.11 but fail its inputs test only if the interface were missing.
- 0139: a rule keyed on the label alone ("every `init(wrappedValue:…)` keeps it") fails
  `aTypeThatIsNoPropertyWrapperHasItsLabelTranslated`; a rule that looks the wrapper type up across
  interfaces passes. Nothing pins `projectedValue`, or `init(wrappedValue:)` reached through a
  typealias of a property wrapper.
- 0140: an implementation that rewrites the labels of *every* initializer call of a type that has
  any variadic entry fails `aCallWithALabelNoVariadicEntryHasStaysYiddish`; one that matches label
  sets without order, or that also rewrites `״ט.init(…)`, passes. The unit tests cannot show that the
  English labels resolve correctly; W07.11 shows it for `ModelContainer` only.
- W07.11 compares by line: a probe line with two calls of the same base name would be ambiguous
  (the probes have none; 11 rows are required).

## 11. Choices no decision settles (for the orchestrator)

1. `_DarwinFoundation1` joins the Foundation group (Q13 says "Foundation group"; which module
   declares the functions is new information).
2. The alias rule of §2.2 and its limits (same interface, extensions only, public non-generic alias).
3. `wrappedValue` stays English for extension initializers of a property wrapper of the same
   interface; the parameter name is written once when label and internal name are equal.
4. The variadic context covers `gap: variadic` overloads (rules A and B of §4), all calls with
   those labels.
5. The new check is numbered W07.11 and the suites `T0138_`, `T0139_`, `T0140_` as the brief asked.
6. Active red tests instead of held ones, because no new declaration is needed: until the fix lands
   `swift test` has 20 failing tests (listed in `new-tests-at-head.txt`). If a green `main` is needed
   in between, hold the seven suite files; the support file and fixtures can stay.
7. A scan task is suggested for the implicit attribute initializers (§3 cause 1).

## 12. Permission refusals, spurious failures

None.

## 13. Cleanup

Deleted: the workspace's `.build` and `.swiftpm`; in scratch the prototype copy with its build, the
symbol graph cache, the app measurement outputs and the probes. Kept in scratch: logs only. `du -sh`:
workspace 24M, scratch 1.0M. The prototype itself survives as `evidence/W07/gen2-tests/prototype.diff`
(against c24daea3; apply, then `gikh bridge --generate`).

VERDICT: DONE
