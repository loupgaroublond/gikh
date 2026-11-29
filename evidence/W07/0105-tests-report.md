# Task 0105: tests written before the fix (tests-w07)

Author: tests-w07 (claude-opus-5-5), 2026-11-29. Second round, the same day: D-0058 tests, the attribute's
placement fixed on the declaration line (orchestrator's decision), and the prepared lock change. Workspace `.worktrees/t0105` (jj workspace at the branch head).
Scratch: `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/t0105/`. I ran no jj or git command that writes. I changed no
existing file. No GUI app was launched. I spawned no helper agent.

## Summary

- **Unit tests.** 20 new test functions in six `W07_8_` suites cover D-0057 items 1–4 and D-0058. 12 fail
  today, for the reviewer's reasons and for the compiler crash's; the other 8 are guards and pass.
- **The deferred dictionary-5 test.** `W07_6_BToC.swift` (4 tests) is added verbatim and passes.
- **The new check.** `scripts/checks/W07.8.sh` uses the new client fixture `Spikes/bibliotek-calls/`. It fails
  today with the review's errors **and with the compiler crash, reported as a failure of its own**. It passes
  against a prototype of the fix built in a scratch copy.
- **The prototype answered the open question.** `@_disfavoredOverload` on every wrapper does not settle
  `Button(title) { }`: that needs D-0057 item 1's second half. It does not settle the class-static compiler
  crash either: that is D-0058.
- **The lock change is prepared and not applied.** D-0057 item 1 forces a lock change on three locked W07 files.
  It is in `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/t0105/lockchange/`, generated from the locked files and the
  rule, byte-identical to the prototype's output. The section "The lock change" below has the details.
- **Full suite.** Rebuilt with `-warnings-as-errors`: clean. `swift test`: **551 tests**. The 12 new tests
  listed in "Runs" fail; all 539 others pass, which is the 527 existing tests, the 4 of W07_6_BToC and the 8
  new guards.

## Tests → D-0057 item → what they assert → status today

Fixtures are under `Tests/Fixtures/W07/review/`, with a lexicon of their own (35 entries; `gikh lexicon --check`:
"no conflicts"). The four directories `disfavored/`, `ownership/`, `mutable/` and `aliases/` each hold a
`Kit.swiftinterface`: real `swiftc` 6.4.2 output (`-enable-library-evolution -emit-module-interface`) of the
`Kit.swift` stored beside it. `mutable/Kit-coroutine.swiftinterface` is real output of `Cell.swift` with
`-enable-experimental-feature CoroutineAccessors`. `ownership/Kit-second.swiftinterface` is written by hand: the
same members without ownership words, as a Clang part adds them. Every interface parses with swift-syntax 604
with 0 diagnostics.

The helpers are in `Tests/GikhCoreTests/W07ReviewSupport.swift`: the generator run per directory, and a plain
reader of the generated text that splits it into blocks at empty lines. The tests use the public API only
(`BibliotekConfig`, `BibliotekSelection`, `BibliotekGenerator.generate`, `BibliotekFormCheck`,
`BibliotekDictionary.derive`, `NameMap`).

| Suite / test | Item | Asserts | Today |
|---|---|---|---|
| `W07_8_Disfavored.everyForwardingWrapperCarriesTheAttributeExactlyOnceInItsAttributeList` | 1 | the run writes exactly 10 forwarding wrappers: top-level func, method with copied `@available`/`@discardableResult`, two inits, static func, get-only var, subscript, settable var, payload case, plain case. Each has `@_disfavoredOverload ` exactly once, **on its declaration line**, and on no other line (the decided placement) | **FAIL**: `members.count == Self.forwardingMarkers.count` (11, because the disfavored original is wrapped); `W07Review.count("@_disfavoredOverload", in: head) == 1` ×10 |
| `…copiedAttributesStayBesideTheAddedOne` | 1 | the `count(of:)` block, with the added attribute removed, is exactly the copied-attribute form; the attribute appears once, as `    @_disfavoredOverload @_transparent public func צאל(פון item…` after the copied attribute lines | **FAIL**: `W07Review.count("@_disfavoredOverload", in: block) == 1` |
| `…anOriginalThatIsItselfDisfavoredIsNotWrapped` | 1 | no wrapper for `make(value:)` (original `@_disfavoredOverload`); not an entry; `unwrapped == [init() no-rename-needed, make(value:) unsupported-feature / unsupported]` | **FAIL**: 3 expectations (the wrapper exists, the entry exists, `unwrapped` differs) |
| `…typeAliasesAndImportsCarryNoSuchAttribute` | 1 (guard) | the 2 type aliases, the header and import blocks, and the umbrella carry no `_disfavoredOverload` | pass |
| `W07_8_Ownership.aMemberDifferingOnlyInAnOwnershipWordIsWrappedOnce` (×4: `__shared`, `__owned`, `borrowing`, `consuming`) | 2 | one wrapper block for each of `init(name:)`, `put(_:)`, `take(_:)`, `give(_:)` across the two interfaces | **FAIL** ×4: e.g. `↳ __owned: 2 wrappers for «func לייג(_ value»` |
| `…aMemberDifferingInItsParameterTypeStillGetsTwoWrappers` | 2 (guard) | `other(_:)` Int and Double: two wrappers | pass |
| `…theManifestHasOneEntryPerSelectedSymbol` | 2 (guard) | 6 entries | pass |
| `…derivingFromSourcesThatRepeatADeclarationIsRefused` (×2: the repeat with `__owned` and without it) | 2 | `derive` throws `.notAWrapperForm` at the repeat's first line (`״קיט/״קיט.swift:12`) | **FAIL** ×2: `↳ expected notAWrapperForm at line 12, got no error` |
| `…overloadsThatDifferInTypeStillMergeIntoOneEntry` | 2 (guard) | two `לייג(_:)` wrappers over Int and Double derive one entry | pass |
| `W07_8_FormsAndDerivation.generatedSourcesPassTheFormCheckAndDeriveTheManifest` (×4 directories) | 1–4 | the generated sources of each fixture pass `BibliotekFormCheck`, and `derive` gives the manifest's dictionary-2 triples (that is, the form check and derivation accept the new forms) | **FAIL** for `aliases` (`selectedSymbolNotFound(Kit.Document, ReadConfiguration)`); the other three pass |
| `W07_8_Mutability.anOriginalMutableThroughAnotherAccessorGetsAForwardingSetter` (×5) | 3 | the exact block, `@_disfavoredOverload` removed, with `get` and `set` forwarding for `var {get _modify}`, `subscript {get _modify}`, `var {get yielding mutate}`, and with `nonmutating set` for `var`/`subscript {unsafeAddress nonmutating unsafeMutableAddress}` | **FAIL** ×5: `scalars differ` (no setter generated) |
| `…setAndGetOnlyOriginalsKeepTheirAccessors` (×5) | 3 (guard) | `{get set}`, a stored var, `subscript {get set}` keep get+set; `{get}` var and subscript stay get-only | pass |
| `W07_8_ProtocolAliases.protocolMemberAliasesAreWrappedAsTypeAliasesOnSelf` | 4 | `extension Kit::Document { public typealias ״… = Self.ReadConfiguration }` (and `Context`, `Item`, `Snapshot`), exact blocks | **FAIL**: `Caught error: .selectedSymbolNotFound(namespace: Kit.Document, english: ReadConfiguration, location: selection.yaml:4)` |
| `…theManifestHasTheAliasesAsTypeEntries` | 4 | entries: `Document`, then the `Context`, `Item`, `ReadConfiguration` type entries, `generic: false`, no fallback, then `Snapshot` (the associated type) with `fallback: [requirement]`; nothing unwrapped | **FAIL** (same error) |
| `…anAssociatedTypeIsWrappedOnSelf` | 4 (guard) | an associated type alone is wrapped as `public typealias ״בילד = Self.Snapshot` | pass |
| `W07_8_StaticReceivers.aStaticWrapperOfAClassForwardsThroughTheModuleQualifiedType` (×5) | D-0058 | exact blocks: an open class's static var, static func and `class var`, and a final class's static var and static func forward through `Kit.Gadget.` / `Kit.Tool.` (for example `Kit.Gadget.make(count: count)`) | **FAIL** ×5: `scalars differ` (the generator writes `Self.`) |
| `…aStaticWrapperOfAStructEnumOrProtocolForwardsThroughSelf` (×6) | D-0058 (guard) | the struct's, the enum's and the protocol extension's static var and static func keep `Self.` | pass |
| `…theFormCheckAndDerivationAcceptTheTypeAndSelfAsAStaticReceiver` (×2: `Kit.Gadget.shared`, `Self.shared`) | D-0058 | no form violation; `derive` gives `(#module Kit ״קיט), (Kit.Gadget, shared, געטיילט)` | **FAIL** for `Kit.Gadget.shared`: `BibliotekFormCheck.violations(in: source).map { fp($0) } == []` and `Caught error: .notAWrapperForm(״קיט/״קיט.swift:5, description: "not-forwarding: …")`; `Self.shared` passes |
| `…theFormCheckAcceptsTheTypeAndSelfAsAStaticFunctionsReceiver` (×2: `Kit.Gadget.make`, `Self.make`) | D-0058 | the same for a static func (`make(count:)` ↔ `מאך(צאל:)`) | **FAIL** for `Kit.Gadget.make` (same messages); `Self.make` passes |
| `…anyOtherStaticReceiverIsStillRefused` (×4: `Kit.Tool.shared` in `extension Kit::Gadget`, the instance `Kit.Gadget().shared`, `Swift.Int.shared`, the unqualified `Gadget.shared`) | D-0058 (guard) | exactly one violation, `not-forwarding`, at the member's line 5 | pass |
| `W07_6_BToC` (4 tests, verbatim from `tests-amendment-report.md`, byte-identical to the reviewer's copy) | F8 | the strict-map merge; the B→C code lines; the seven `module`/`fallback` source-map entries; C→B byte-exact after fmt | **pass** (4/4) |

Runs at the branch head with my files (second round):
- `NO_COLOR=1 swift build --build-tests -Xswiftc -warnings-as-errors`: `Build complete!`, no warning.
- `swift test`: 551 tests. **Exactly these 12 test functions fail, all new:**
  - `everyForwardingWrapperCarriesTheAttributeExactlyOnceInItsAttributeList`;
  - `copiedAttributesStayBesideTheAddedOne`;
  - `anOriginalThatIsItselfDisfavoredIsNotWrapped`;
  - `aMemberDifferingOnlyInAnOwnershipWordIsWrappedOnce` (4 cases);
  - `derivingFromSourcesThatRepeatADeclarationIsRefused` (2 cases);
  - `generatedSourcesPassTheFormCheckAndDeriveTheManifest` (the `aliases` case);
  - `anOriginalMutableThroughAnotherAccessorGetsAForwardingSetter` (5 cases);
  - `protocolMemberAliasesAreWrappedAsTypeAliasesOnSelf`;
  - `theManifestHasTheAliasesAsTypeEntries`;
  - `aStaticWrapperOfAClassForwardsThroughTheModuleQualifiedType` (5 cases);
  - `theFormCheckAndDerivationAcceptTheTypeAndSelfAsAStaticReceiver` (the `Kit.Gadget.shared` case);
  - `theFormCheckAcceptsTheTypeAndSelfAsAStaticFunctionsReceiver` (the `Kit.Gadget.make` case).
- Every locked test passes: 527, plus the 4 of W07_6_BToC and the 8 new guards, 539 in all.

**Validated against a generator prototype** in a scratch copy (`tmp/t0105/gproto`, not in the repository). The
prototype makes five changes:
1. `@_disfavoredOverload` on every func, init, var/subscript and enum-case wrapper;
2. an original with `_disfavoredOverload` becomes `unsupported-feature`;
3. `normalize` drops `__shared`/`__owned`/`borrowing`/`consuming`;
4. `accessors()` counts `_modify`/`modify`/`mutate`/`unsafeMutableAddress` as settable, honouring `nonmutating`;
5. a protocol-body `typealias` is read like an associated type with no context, and `derive` refuses a repeated
   declaration as `notAWrapperForm` at its line;
6. second round: the attribute on the declaration line; D-0058's class receiver `M.T.` in the generator
   (instance members and non-class types unchanged); and the form check and derivation accepting `M.T` when it
   is the extended type written with a dot.

The patch script is `tmp/t0105/gproto-patch.py`. With it, all 20 W07_8 tests and the 4 W07_6_BToC tests pass.
With the prepared lock change also applied, **all 551 tests pass**.

## The lock change (prepared in `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/t0105/lockchange/`, not applied)

The directory holds:
- `lockchange.patch`: a unified diff, applied with `patch -p1` from the root; checked on a copy, where the
  results equal the replacement copies;
- full replacement copies at the repository paths;
- `make-lockchange.py`: the script that wrote them;
- `summary.tsv`;
- `README.md`: the rule.

The script works from the locked files and the rule only. Its output was then compared with the prototype
generator's output for the standard run (`W07.generate()`) and the pile run: **byte-identical (`cmp`), no
difference**. The prototype's wrapper for the `restart` sense has exactly the `נייסטארט` line the new
`W07_4_Senses` literal names.

**Why these files change, and nothing else in them.** I checked each fixture for every rule of task 0105:
- D-0057 item 1, the attribute: every forwarding wrapper gets it. That is the only change.
- D-0057 item 1's second half: there is no disfavored original in `Kit.swiftinterface` or
  `pile/Pile.swiftinterface`.
- D-0057 item 2: each fixture is one interface, so there is no doubled declaration.
- D-0057 item 3: no `_modify`, `modify` or `unsafeMutableAddress` original. `value` is a stored `var` and
  `subscript(slot:)` is `get set`; both already forward `set`.
- D-0057 item 4: `Shape` has no member alias.
- D-0058: `Store` is the only class, and it has no static member (its wrapper is the instance `load()`). `Side`
  is an enum and its static wrappers forward `.leading`, `.trailing`, `.custom(p0)` with no receiver. The
  pile's types are structs.

So **no line changes for any reason other than the attribute**.

| File | Lines changed | Lines before / after | SHA-256 before | SHA-256 after |
|---|---|---|---|---|
| `Tests/Fixtures/W07/expected/״קיט/״קיט.swift` | 13: lines 15, 25, 31, 37, 43, 49, 60, 71, 79, 85, 91, 99, 107 | 110 / 110 | `277bf165dace6f5223b61adb360b6663164d2e74eff0429fed85299a83be6f6a` | `aca8ee88eda48f5931dad7cb94c61a8d19d18c11204ec5ac4dbf12906e0bcce9` |
| `Tests/Fixtures/W07/pile/expected/״הויפן/״הויפן.swift` | 2: lines 12, 18 | 21 / 21 | `9229fc538daa0b0ee3ec3ac3a3944600e6c45412c49be63111f85228dd11dd34` | `851078329da916f6fdaee05e6846e7ca56d95ef1dc435c93db8da2980397277c` |
| `Tests/GikhCoreTests/W07_4_Senses.swift` | 2: lines 32, 33 (the brief said one line; it is two, the line looked up and its replacement) | 99 / 99 | `21e1fb02ab59ba6536131e361cb8e36ee6576871a7b5c87c74b6a2bb91efa7d0` | `616aecd5cf3cd11c9206892046ee6dd496304274931fe5cc5c1ff42ea0b73993` |

Every changed line gains exactly the prefix `@_disfavoredOverload ` after its indentation and is otherwise
byte-identical. **No line is added or removed** in any file (line counts above), so every line number that a
locked test uses stays valid:
- `W07_3_Derivation`'s 19 wrapper lines and the pile's 4, 7, 9, 12, 18;
- `W07_4_Words`' lines 48–58;
- `W07_4_Senses`' lines 42–47 and line 43.

The patch, in short (the full diff is `lockchange.patch`; 17 lines out, 17 in):

```
-@_transparent public func מאך־קעסטל(ווערט value: Swift::Int) -> Kit::Box<Swift::Int> {
+@_disfavoredOverload @_transparent public func מאך־קעסטל(ווערט value: Swift::Int) -> Kit::Box<Swift::Int> {
-    @_transparent public func צאל(פון item: Swift::Int) -> Swift::Int {        (after the kept @discardableResult line)
+    @_disfavoredOverload @_transparent public func צאל(פון item: Swift::Int) -> Swift::Int {
-    public subscript(שפאלט index: Swift::Int) -> Value {
+    @_disfavoredOverload public subscript(שפאלט index: Swift::Int) -> Value {
-    public var ווערט: Value {
+    @_disfavoredOverload public var ווערט: Value {
-    public static var פארנט: Self {
+    @_disfavoredOverload public static var פארנט: Self {
     … (and init(ווערט:), מאפע, אפשטעל, שטח, באשרייב, אייגן, הינטן, לאד; in the pile: the two שפיץ())
-            "    @_transparent public mutating func אפשטעל(צו value: Value) {",
-            with: ["    @_transparent public mutating func נייסטארט(צו value: Value) {"],
+            "    @_disfavoredOverload @_transparent public mutating func אפשטעל(צו value: Value) {",
+            with: ["    @_disfavoredOverload @_transparent public mutating func נייסטארט(צו value: Value) {"],
```

**No assertion is weakened.** What the 6 affected tests prove afterwards:
- `W07_1_Generate.theStandardRunWritesTheExpectedWrapperAndUmbrellaByteForByte` and
  `W07_1_Generate.thePileRunWritesTheExpectedFilesAndManifestByteForByte`: still byte for byte, now including
  the attribute on every forwarding declaration line and on none of the 5 + 2 type-alias lines. The manifests
  and umbrellas are unchanged.
- `W07_4_Words.aMissingWordLeavesItsSymbolUnwrapped`: the run without `slot` still equals the expected wrapper
  minus lines 48–58, byte for byte.
- `W07_4_Senses.theStandardRunAppliesTheChosenSense`, `theOtherSenseGivesTheOtherWordAndNothingElseChanges`
  and `noChoiceLeavesTheSymbolUnwrappedAsAmbiguous`: the same three outcomes, byte for byte. In the second,
  "nothing else changes" now also covers the attribute on line 43.

The expected files keep being compared whole. The test code changes only in the two literals that quote line 43.

**One constraint on the fix that the lock change does not cover.** The locked `W07_3_Derivation` tests and
`W07_1_Forms` hand-write wrapper sources **without** `@_disfavoredOverload`:
- the overload, duplicate-signature and two-Yiddish-names cases, which must still derive (or fail for their
  own reason);
- the one-declaration form cases.

So the form check and derivation **must accept a wrapper with or without the attribute**. Requiring it would
break those locked tests. The prototype accepts both, and every locked test then passes.

## The check `scripts/checks/W07.8.sh` and `Spikes/bibliotek-calls/`

The check follows the conventions of the W07 scripts:
- line 2 is `# name:`;
- it honours `GIKH_ROOT`, and `GIKH_SPIKES_DIR` as `W07.2.sh` does;
- it builds a copy of the fixture in a `mktemp -d` directory, with the path dependency rewritten to the checked
  root, and removes it on exit (nothing is built or written under `Tests/`, `Spikes/`, `scripts/`);
- the optional `GIKH_W078_LOGS` keeps the logs for diagnosis.

It runs every step and then fails with the first failure.

1. `Spikes/bibliotek-calls/Sources/englishcalls/English.swift` is a library target of its own, so that its
   errors are reported even when the Yiddish calls fail too. It holds English calls that must compile with
   `import ביבליאָטעק`, warnings as errors:
   - `Text("a")`, `Spacer()`, `Capsule()`, `HStack { }`, `VStack { }`, `List { }`, `Button("a") { }`,
     `Button("a", action:)`;
   - **a title in a String variable: `Button(title) { }`, `Text(title)`**;
   - `ForEach`, `List(items)`, `ScrollView`, `NavigationStack`, `Section`, `Form`, `ZStack`, `GeometryReader`,
     `Toggle`, `Label`, `Chart { BarMark }`, `AxisGridLine()`, `Binding(get:set:)`;
   - `URL(fileURLWithPath:)`, `URL(fileURLWithPath:isDirectory:)`, `URL(string:)`, `Data(contentsOf:)`,
     `String(contentsOf:encoding:)`, `String(data:encoding:)`, `d["a", default: 0] += 1`, `filter`, `max`,
     `SortDescriptor`;
   - one symbol per wrapper module: `ObjCBool.boolValue`, `sin(CGFloat)`, `UTType.folder`,
     `BounceSymbolEffect.bounce`, `ObservationRegistrar()`, `AnnotationPosition.bottom`,
     `Schema.Relationship.DeleteRule.cascade`, `NSColor.clear`, `FileManager.default`,
     `NameSpecification.shortAndLong`.
2. `templates/Yiddish.swift.in` holds the same calls with the Yiddish names and labels. Among them are
   `d[k, געוויינטלעך: 0] += 1`, the six doubled Foundation initializers of F3, one call per wrapper module, and
   for each view both the label-free form and a form with a Yiddish label.
   - **The names are read from the manifest at check time, not written literally.** Each name is a token
     (`{{T namespace Type}}`, `{{N namespace signature}}`, `{{L namespace signature index}}`) that the check
     resolves from `bibliotek/manifest.yaml`, with exact scalars; 64 tokens. Why: the Yiddish spellings carry
     points and change with the lexicon, and the manifest is their only source of truth. Hand-written spellings
     would make a mistyped point a test bug. The template still fixes which symbols and labels are called, and a
     symbol that leaves the manifest fails the check by name.
   - `calls` (main.swift plus the resolved Yiddish.swift) is built with warnings as errors and **run**. It is a
     command-line program: no window, no `App`. It exits 1 unless the 16 non-UI values are equal in English and
     Yiddish: URLs, Data, String, the dictionary count, filter, max, SortDescriptor, ObjCBool, sin, UTType,
     DeleteRule, NSColor, FileManager.
2c. **Static members of classes** (D-0058): `templates/ClassStatics.swift.in` becomes the library target
   `classstatics`, built and reported on its own. It calls seven of the 16 wrappers that crash the compiler today:
   - line 9 `NSColor.דורכזיכטיק` (`clear`);
   - line 10 `NSColor.צעטל־קאָליר` (`labelColor`);
   - line 11 `Bundle.הויפּט` (`main`);
   - line 12 `FileManager.געוויינטלעך` (`default`);
   - line 13 `ProcessInfo.פּראָצעס־אינפֿאָ` (`processInfo`);
   - line 14 `URLSession.געמײנזאַם` (`shared`);
   - line 15 `NSFont.גלײַכברײט־סיסטעם־שריפֿט(פֿונעם־גרײס:געוויכט:)` (`monospacedSystemFont(ofSize:weight:)`).

   Their values are compared at run time with the English `englishClassStatics()`. A compiler crash is never a
   pass: `swift build` exits non-zero. It is never taken for an ordinary diagnostic either: the check detects
   swift-frontend's "Please submit a bug report" and reports `the compiler crashes on calls to static members of
   classes through their wrappers (D-0058): swift-frontend crashed: <the inlining step and the function it was
   compiling>`.
3. **The sweep.** The check derives the list with its own code from `Sources/<umbrella>/**`. It takes every
   `init` wrapper (also `nonisolated` and `convenience`) that can be called without a Yiddish label: every
   labelled parameter has a default, except that a last function-typed one may be a trailing closure. That gives
   **87 today**, the reviewer's number.
   - It synthesises a label-free English call where it can mechanically: literal unlabelled arguments (`"a"`,
     `1`, `1.0`, `true`, also for generic parameters constrained to `StringProtocol`/`BinaryInteger`/
     `BinaryFloatingPoint`), a `{ }` trailing closure for `() -> Void`, and `{ EmptyView() }` for a
     no-argument view builder.
   - Each call is compiled twice: with `import ביבליאָטעק` (target `sweep`), and with the English frameworks
     only (target `sweepcontrol`, the control). A call that fails in the control is a synthesis failure and is
     excluded. A call that fails only with the library fails the check, and an "ambiguous use" is named as such.
   - It prints how many were swept and why the rest could not be synthesised.

### Today (branch head), exit 1 (second round)

```
calls: templates/Yiddish.swift.in: 60 tokens resolved from bibliotek/manifest.yaml
calls: templates/ClassStatics.swift.in: 16 tokens resolved from bibliotek/manifest.yaml
sweep: 87 initializer wrappers can be called without a Yiddish label; 11 calls synthesised; 76 could not be (42 trailing closure, 34 unsynthesisable argument)
FAIL: the English calls do not compile with import ביבליאָטעק: Sources/englishcalls/English.swift:7:9: error: ambiguous use of 'init'
FAIL: the compiler crashes on calls to static members of classes through their wrappers (D-0058): swift-frontend crashed: While inlining SIL function "@$sSo6NSFontC…". While ...into SIL function "@$s12classstatics19yiddishClassStaticsSaySSGyF".  for 'גלײַכברײט־סיסטעם־שריפֿט(פֿונעם־גרײס:געוויכט:)' (in module '_אַפּ_כּלים') …
FAIL: the Yiddish calls (or the program) do not compile: swift-frontend crashed: … (the same crash, through classstatics)
sweep: 11 calls; 3 fail without the library too (synthesis, excluded); 8 fail only with the library, 8 of them ambiguous
  Button("a") { } (״גיך־ו״י.swift:512 and :521), Capsule(), Spacer(), Text("a"), AnnotationOverflowResolution(), AxisGridLine(), AxisTick()
W07.8 failed (4 failures); first failure: the English calls do not compile with import ביבליאָטעק: Sources/englishcalls/English.swift:7:9: error: ambiguous use of 'init'
```

**The exact first failure:** `the English calls do not compile with import ביבליאָטעק:
Sources/englishcalls/English.swift:7:9: error: ambiguous use of 'init'` (that is `Text("a")`). The English calls
fail at lines 7–13, 18, 22, 24–29, 32 and 33.

The Yiddish file's own errors are hidden today behind the English target it depends on. In the first version of
the check, both files were in one target, and the Yiddish file reported:
- `ambiguous use of 'init'` on every label-free view call;
- `ambiguous use of 'init(טעקע־ור״ל־מיט־וועג:)'`, `…(טעקע־ור״ל־מיט־וועג:איז־אָרדנער:)`, `…(שטריקל:)`,
  `…(אינהאַלטן־פֿונעם:אָפּציעס:)` and `…(אינהאַלטן־פֿונעם:קאָדירונג:)` (F3);
- `left side of mutating operator isn't mutable: subscript is get-only` (F4).

### Against the prototype: exit 0

The prototype is a scratch copy of the whole tree, `tmp/t0105/proto`, made with `rsync` and without `.build`.
Text substitutions (`tmp/t0105/proto.py`) are applied to the copy of the generated sources:
- `@_disfavoredOverload` before each of 625 forwarding declarations;
- the 84 wrappers whose original is itself disfavored are removed;
- the 6 F3 duplicate blocks are removed;
- the Dictionary default subscript gets its `set`;
- D-0058: in the 16 class-static wrappers, `Self.` becomes the module-qualified type with a dot
  (`Foundation.Bundle.main`).

```
calls: the English calls compile with import ביבליאָטעק (warnings as errors)
calls: the static members of classes compile through their Yiddish names
calls: 21 values equal in English and Yiddish
sweep: 65 initializer wrappers can be called without a Yiddish label; 9 calls synthesised; 56 could not be (22 trailing closure, 34 unsynthesisable argument)
sweep: 9 calls; 3 fail without the library too (synthesis, excluded); 0 fail only with the library, 0 of them ambiguous
W07.8: ... (exit 0)
```

### What `@_disfavoredOverload` alone does not settle (the question asked)

I took the prototype apart to see what each part does:
- **Only the attribute added; disfavored originals still wrapped; `Self.` fix applied:** exit 1, `English.swift:18:9:
  error: ambiguous use of 'init'`, that is **`Button(title) { }` with `title: String`**. SwiftUI's own
  `init<S: StringProtocol>(_:action:)` is `@_disfavoredOverload`, and its wrapper, copied with the attribute, is
  disfavored too, so the two tie. **Settled by D-0057 item 1's second half** (an original that is itself
  disfavored is not wrapped). The 84 such wrappers today are in `״גיך־ו״י` (69), `״דיאַגראַמען` (12) and
  `״יסוד` (3).
- **Everything but the `Self.` fix:** exit 1. **swift-frontend 6.4.2 crashes**:
  - in mandatory inlining or IRGen (`getDynamicSelfMetadata`), `While inlining SIL function … getter for
    דורכזיכטיק (in module '_אַפּ_כּלים')`;
  - reproduced on the unmodified branch with a two-line client `print(NSColor.דורכזיכטיק)`;
  - reproduced on a standalone module: `extension NSColor { public static var x: NSColor { @_transparent get {
    Self.clear } } }`, and the same for a static func and for a plain `open class`;
  - writing the type (`AppKit.NSColor.clear`) compiles and runs.

  **Not settled by D-0057 at all; now settled by D-0058**, which the prototype implements and checks. The wrappers it hits are the static members of class extensions whose body
  reads `Self.<member>`: NSColor ×10, NSFont, NSTextView, Bundle, FileManager, ProcessInfo, URLSession, 16 in
  all. It went unseen for the same reason as F2: no check called a wrapper. **What would settle it:** the
  generator writes the receiver as the type (`M::T.member`) for static members of classes, instead of `Self.`.
  It needs a decision and a task (the generator's code; BG §7.3 says "`Self` for static ones").
- **A broader hand probe against the full prototype** (`tmp/t0105/probe`, not in the repository) of about 100
  English calls compiled with no error and ran:
  - SwiftUI: `ForEach` (data, binding, range, `id:`), `List`, `ScrollView(.horizontal)`, `NavigationStack`,
    `NavigationSplitView` (two and three columns), `Section` with and without a title, `Form`, `Group`,
    `ZStack(alignment:)`, `GeometryReader`, `Menu`, `Text` (literal, `String`, `Substring`, `verbatim:`,
    `Date` with a style), `Button` (title, role, `systemImage`, label closure), `Label`, `Toggle`,
    `TextField`, `Image`, `Color`, `ContentUnavailableView`, `ToolbarItem`, `DisclosureGroup`, `Picker`,
    `WindowGroup`;
  - Charts: `Chart` and `Chart(items)`, `AxisGridLine`/`AxisTick`/`AxisValueLabel`,
    `AnnotationOverflowResolution()`;
  - Foundation and SwiftData: `SortDescriptor` key-path overloads, `FetchDescriptor<Model>()`, `Schema([…])`;
  - ArgumentParser: `@Option`, `@Option(help:)`, `@Flag`, `@Argument`;
  - stdlib collection methods, the Foundation initializers, `FileManager.default`, `NSColor.clear`, and
    `d[k, default:] += 1`.

  The same file compiled under English imports only, as the control.

  **With item 1 complete (both halves), I found no further label-free call it does not settle.** The sweep still
  cannot synthesise 56 of the 65 wrappers that are label-free once the prototype is applied: 22 need a trailing
  closure with arguments or of another builder type, and 34 need key-path or other non-literal arguments (30 of
  them are `SortDescriptor`'s key-path overloads). My hand probe covers the common ones among them by hand
  (`SortDescriptor(\Item.name)`, `ForEach`, `List(items)`, `ToolbarItem`, …).

## Assumed API

- **No new declaration** is needed. Every test compiles today.
- **The repeated-declaration error is the existing `BibliotekError.notAWrapperForm(<the repeat's first line>,
  description: <not asserted>)`.** A new case would break `W07Support.swift`'s locked, exhaustive
  `fp(_: BibliotekError)` switch: that is the 0085 pattern.
- **Wrapping a protocol's member alias needs no API**, only the reader counting a protocol-body `typealias`.

## Held files

None. Counts: **active 24** (W07_8: 20, W07_6_BToC: 4); **held 0**; **total 24, including the formerly deferred
test**. `swift test list`: W07_8_Disfavored 4, W07_8_FormsAndDerivation 1, W07_8_Mutability 2,
W07_8_Ownership 5, W07_8_ProtocolAliases 3, W07_8_StaticReceivers 5, W07_6_BToC 4. The whole suite has 551.

## Decisions I had to make

1. **D-0057 item 1, the rule tested.** `@_disfavoredOverload ` exactly once in each forwarding wrapper, on its
   declaration line (the orchestrator's decision), on func, init, var, subscript, and both enum-case forms; never on
   type aliases, imports or the umbrella. Swift 6.4.2 accepts it on `var` and `subscript` with
   `-warnings-as-errors`. It is almost meaningless on a property (a Yiddish name never equals the original's),
   but D-0057 names properties, so the test requires it there too.
2. **An original that is itself disfavored** → unwrapped, `unsupported-feature`, fallback class `unsupported`
   (D-0057 item 1's words).
3. **D-0057 item 2's fixture isolates ownership words.** Both interfaces of the fixture write `Swift::`, so a
   pass cannot come from qualification normalisation. A different parameter type keeps two wrappers. A
   different label is a different selected symbol, so it is not tested separately.
4. **Repeated declaration in derivation:** one with the same namespace and signatures whose declaration text is
   equal once ownership words and module qualification are ignored. Overloads that differ in type still merge
   (guard).
5. **D-0057 item 3, `modify`.** swiftc 6.4.2 prints a `modify` coroutine as `yielding mutate`, inside
   `#if compiler(>=5.3) && $CoroutineAccessors` (the reader takes that branch), so the fixture is real output of
   that form. It does not print a bare `modify`, so I wrote no hand-made interface line for it.
   `unsafeMutableAddress` is tested in its real `nonmutating` form (as on `UnsafeMutablePointer.pointee`), which
   requires a `nonmutating set`. Expected texts follow BG §7.3's accessor form exactly.
6. **D-0057 item 4.** I read the SDK 27.2 SwiftUI interface. `FileDocument.ReadConfiguration =
   SwiftUI.FileDocumentReadConfiguration` and `WriteConfiguration` (line 23894ff), and
   `NSViewRepresentable.Context = SwiftUI.NSViewRepresentableContext<Self>` (line 9594), are plain `typealias`
   lines in the protocol body. The reader skips them today (`readMember`: `if context.isProtocolBody { return }`
   for every type declaration), so selecting them gives `selectedSymbolNotFound`.
   - A wrapper can always express them: `extension M::P { public typealias Y = Self.E }` compiles, and a
     conforming type can write `Y` in a requirement's signature. I verified this with swiftc for a plain alias, a
     `Self`-generic alias and an alias of an associated type.
   - So the tested behaviour is: wrapped, kind `type`, `generic: false`, no fallback context (a conformer never
     declares the alias, so it is not a requirement). The associated type keeps `requirement`.
   - A generic member alias (`typealias A<T> = …`) is not in the fixture: none is needed by the examples, and
     its form would be `Y<T> = Self.E<T>`.
7. **The calls compare values, not overload choice.** At run time the check proves that the English and Yiddish
   calls agree, and at compile time that the English calls are unambiguous. A wrapper is `@_transparent` and
   forwards, so whether an English call took the original or the wrapper cannot be seen in the binary.
   D-0057 item 1 makes it the original by the language's rule.
8. **`Package.resolved`.** None is committed in `Spikes/bibliotek-calls/`, as in `Spikes/bibliotek-client`: the
   temporary copy resolves for itself (the root's `swift-argument-parser` URL dependency comes from SwiftPM's
   cache). Nothing is ever built in the fixture directory. No `.build` or `.swiftpm` exists under `Tests/`,
   `scripts/` or `Spikes/` (checked with `find`).
9. **One test helper changed during the work.** `W07ReviewSupport.headerBlocks` first counted the file's last
   declaration block as a header block. That was harmless today, but it showed up against the prototype as a
   false failure of the guard, so I fixed it before writing this report.
10. **D-0058, the receiver text.** I follow D-0058's example: `Kit.Gadget.member`, the module and the type
    joined with a dot, not the `Kit::` module selector. A class's `class var` is a static wrapper too.
    - The form check accepts `M.T` only where it names the extended type itself. These are refused, as guards:
      another type of the module, another module's type, an unqualified type name, an instance.
    - A static member of a protocol extension keeps `Self` (that `Self` is the conforming type, not a dynamic
      class `Self`).
    - The fixture `review/statics/Kit.swiftinterface` is real swiftc output of `Kit.swift`.

## Files and SHA-256

44 new files:
- `Tests/` 33: 26 fixture files under `Tests/Fixtures/W07/review/`, of which 6 are the `Kit.swift`/`Cell.swift`
  sources of the interfaces, and 7 Swift files in the test target: `W07ReviewSupport.swift`, five
  `W07_8_*.swift` files holding six suites, and `W07_6_BToC.swift`;
- `scripts/` 1;
- `Spikes/` 10.
`python3 -I scripts/testlock.py verify --tree-only` lists exactly these 44 as "file is not locked" and nothing
else. The same list is in `evidence/W07/0105-tests-before-lock.sha256` (`shasum -c`: 44 OK).

```
d7539e22b2acb186b5f18b738a6f7dc8ea8845bd52b6991641748a3f1305937b  Spikes/bibliotek-calls/Package.swift
0dc5b11a6f22688b20002c35d88f9cb0acb1cb314ce3d7e0b8f7df46cc1ca687  Spikes/bibliotek-calls/README.md
dae88a3498ab6870a46e51e5b6688c36f796e502d230019735df3d94b3681fc5  Spikes/bibliotek-calls/Sources/calls/Yiddish.swift
2811db17eb1aa8e790cad858ed699dbe79ee39def1ed032d5cd9fc151cbea446  Spikes/bibliotek-calls/Sources/calls/main.swift
8cae56cbcdb3d719a54c3b9c2bce9b9eeb00e13672fa25907700112b075b12af  Spikes/bibliotek-calls/Sources/classstatics/ClassStatics.swift
9acce585d5fd09f1197b93fee3927722d848abb1c8585e6a527620870fd44fe2  Spikes/bibliotek-calls/Sources/englishcalls/English.swift
f14071a5d35aa25def6762088a85922c8d1cc5caf0af37c4b0a8dbe163761bb4  Spikes/bibliotek-calls/Sources/sweep/main.swift
4dd2f07fe26377fe8ba780ba3936259dbc1d5e8d563df1cec9a0f3a912735d39  Spikes/bibliotek-calls/Sources/sweepcontrol/main.swift
9c714ffaeeba7a85c33a98dc9a4d289bbe7a12b22ed2ba83fa62688ac5289860  Spikes/bibliotek-calls/templates/ClassStatics.swift.in
e7fff4d30e1680ed6ce0df473e811b5f695fce9cda4e0cc54609fc76a814aa18  Spikes/bibliotek-calls/templates/Yiddish.swift.in
512e67a9ae9baf0c8aa43b052406143901c431243a2b3573adfd0d6a4137edc3  Tests/Fixtures/W07/review/aliases/Kit.swift
0cd85064ea1ef54dc54d65d75150de88e531b3bf8ddd577aac6d30a73195404f  Tests/Fixtures/W07/review/aliases/Kit.swiftinterface
7a8cf1caf4fbf76d58e9631a34db83d391d518499b58dd6a1def2a7a10354aa5  Tests/Fixtures/W07/review/aliases/config.yaml
26b54c40b01632463f2a8e1b2e630718816948aad9c781433f00aa5a18b40aac  Tests/Fixtures/W07/review/aliases/selection.yaml
87d8c115e16a7d1d06b32f1606a7ee2255508362ee2a04dc47a0e5a043cdefcc  Tests/Fixtures/W07/review/disfavored/Kit.swift
8bcbdf79f3f5926c01fadeec76cae5ec9a99a925fccaf759dd5bd3e77233c585  Tests/Fixtures/W07/review/disfavored/Kit.swiftinterface
fd50bcb775f061e84d2444cf86951b3ff75a452b746d11e5e1201e92760ecad6  Tests/Fixtures/W07/review/disfavored/config.yaml
1232f337aad9095991521cec9b5c34566d20b26b641077f8eed28de22de039a9  Tests/Fixtures/W07/review/disfavored/selection.yaml
f814295502b89bcdb088fa8474119488a317c049b44535b3d168373ea312c88f  Tests/Fixtures/W07/review/lexicon/candidates.yaml
b151a7d68c293d14af7eb0a857fd87ec675e4171918d5a7c8d9c3927fbaa49ef  Tests/Fixtures/W07/review/lexicon/canonical.yaml
8d7cd0c40ff672a435930d40f6fe43548a0b7e0f60171f27221e7f9643a32505  Tests/Fixtures/W07/review/lexicon/suggested.yaml
0f495058e33c0e81b74850f40a82715604fd459c593e6391b627b2b2b24095df  Tests/Fixtures/W07/review/mutable/Cell.swift
f675e9aa8924ce2d9c3af55a311c885b3491ac9fc99bee44bfc115671a59a6f2  Tests/Fixtures/W07/review/mutable/Kit-coroutine.swiftinterface
37e362ee8e174b9ee4b2038aeb5879452f46d9f6486a2119ac840638aba2e32e  Tests/Fixtures/W07/review/mutable/Kit.swift
5b231d6336c9e5029d94dd1ba3fdca16c33bce92f6f1901f44872ab25ad9aef5  Tests/Fixtures/W07/review/mutable/Kit.swiftinterface
a8240e7de3d77937a87c766abaf4044d20cc2f26ef278561d399e4119a085382  Tests/Fixtures/W07/review/mutable/config.yaml
d0239c4474f71e2c71d9fa8020a3ec77ae367ac37da25d473105bf0368a6e297  Tests/Fixtures/W07/review/mutable/selection.yaml
ddd247f3802c46cea7abe876ca06f3ac554f6fd0055344cc8dc5af74ea1d4e50  Tests/Fixtures/W07/review/ownership/Kit-second.swiftinterface
64c4f33a8e14e7ea000647f2bfeb780f8ab18601770e280c58a97500139046f9  Tests/Fixtures/W07/review/ownership/Kit.swift
75ae364924b84378801c912083c2e510c3e9721c25dfbccf40f37c4e69b23f45  Tests/Fixtures/W07/review/ownership/Kit.swiftinterface
2287dea8688d2cff162cf4c1b33683c5dd68d4f1f1f170817c8d67f4e7ea15b8  Tests/Fixtures/W07/review/ownership/config.yaml
b7445e74a1d3f7508bce3cfa23997cfeb768f646d820e03eb81aa7c53359a074  Tests/Fixtures/W07/review/ownership/selection.yaml
63bd94295ca9e9bf302d26daf4e2980c4394190e5a5db56efac23272bb805d1e  Tests/Fixtures/W07/review/statics/Kit.swift
b998f316d5a4fc8b5445bf43e8126fafcbe34a87a3d2730621bdf38f879aeb97  Tests/Fixtures/W07/review/statics/Kit.swiftinterface
5a5243eab24e21bb7a86f0d7887b78a56e97c9900f453967f7c1b540ad3cfd32  Tests/Fixtures/W07/review/statics/config.yaml
ad2fbbabb120450bfdbeff40221e7840d351e40557da4522c99ebb6d905694db  Tests/Fixtures/W07/review/statics/selection.yaml
f14fc9abf7cd0063ce77c446b72041c7fb738f2e336853165a5fc663dfe2f7f4  Tests/GikhCoreTests/W07ReviewSupport.swift
b3113953b76bfa1138a3a21099bed255a0cf9813bdac50b1258a694edaa033ce  Tests/GikhCoreTests/W07_6_BToC.swift
f86debf17964da8bb293b926c75dab2cf95b531f3a098416bdc095d00a0a5f42  Tests/GikhCoreTests/W07_8_Disfavored.swift
a576224eb86a9f9154b90a571f0adbb30ee27a7cea13aa45683f9d37539bf257  Tests/GikhCoreTests/W07_8_Mutability.swift
043c5537980302a9e7f3af6ac5ea8317571cc1b915244ce66625a5183201e252  Tests/GikhCoreTests/W07_8_Ownership.swift
d7a86fa22ea2a459d37452f2556e5b2b4cb98f45fc062b14d488d1f78ba024d5  Tests/GikhCoreTests/W07_8_ProtocolAliases.swift
6300d25d598612250f86b82ec131aeb58709f33eabd4c24e0c9843f62a19776a  Tests/GikhCoreTests/W07_8_StaticReceivers.swift
5f7703e17af3ed39cbb01f6fce8ca7c1c27197c96ba39ffba1cdbde6d073a178  scripts/checks/W07.8.sh
```

VERDICT: DONE
