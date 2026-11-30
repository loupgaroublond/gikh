# Task 0105 implementation report

Implementer: impl-w07 (claude-opus-5-5), 2026-11-29. Workspace `.worktrees/t0105` (jj workspace at `05446f52`).
Scratch: `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/t0105-impl/`. Nothing under `Tests/`, `scripts/`, `Spikes/`
changed (`python3 -I scripts/testlock.py verify --tree-only`: `lock: 521 locked file(s) verified`); no jj/git
write; `lexicon/` untouched; no GUI app; no helper agent.

## 1. What changed, per file, and why

| File | Change | Why |
|---|---|---|
| `Sources/GikhCore/BibliotekGenerating.swift` | `@_disfavoredOverload ` opens the declaration line of every forwarding wrapper (func, init, property, subscript, both enum-case forms), once, after the copied attribute lines; never on type aliases or imports. Static receiver of a class member is `M.T.` (also in subscripts); structs, enums, protocols keep `Self.`. A file never gets the same block twice | D-0057 item 1, item 2; D-0058 |
| `Sources/GikhCore/InterfaceReading.swift` | an original carrying `@_disfavoredOverload` → `unsupported-feature` (no longer copied); `normalize` (the cross-interface shape key) drops `__shared`, `__owned`, `borrowing`, `consuming`; `set`, `_modify`, `modify`, `mutate` (`yielding mutate`), `unsafeMutableAddress` make a property/subscript settable (`nonmutating set` when that accessor is `nonmutating`); a protocol-body `typealias` is read like an associated type with no fallback context; an `init`/`subscript` with only `_` labels stays `no-rename-needed` even when disfavored | D-0057 items 1–4 |
| `Sources/GikhCore/BibliotekForms.swift` | the form check accepts `M.T.<member>` as a receiver only when `M.T` is the enclosing extension's type (with `::` read as `.`); the derivation refuses a repeated declaration in one namespace (`notAWrapperForm` at the repeat, "repeated declaration"), compared without `@available`, `@_disfavoredOverload`, ownership words and `M::` selectors, and with the enclosing extension's `where` clause; wrappers with and without the attribute are accepted | D-0058; D-0057 item 2; the locked hand-written wrappers without the attribute |
| `bibliotek/selection.yaml` | + `SwiftUI.FileDocument ReadConfiguration`, `WriteConfiguration`, `SwiftUI.NSViewRepresentable Context`, `SwiftUI.ViewModifier Content` (849 items) | D-0057 item 4, review F1; `Content` is the same kind of alias and was W07.5's fourth real gap |
| `bibliotek/manifest.yaml`, `Sources/ביבליאָטעק/**`, `Sources/GikhCore/Generated/CompiledBibliotek.swift` | regenerated | |
| `docs/bibliotek-generator.md` | §3.2 de-duplication (ownership words), §6.3 the disfavored skip, §7.3 every form with the attribute, the class-static receiver, member aliases, mutability; §18 item 20 | |
| `evidence/W07/implementation-report.md` | new §12 "Correction after the review" (dated; earlier text kept) | F1b |

## 2. Generation (SDK 27.2)

- Selected **849**; wrapped **784**; unwrapped **65**: 23 `no-rename-needed`, 39 `missing-words`, 1 `variadic`,
  2 `unsupported-feature` (`Foundation.ParseStrategy iso8601`, `SwiftUI.View overlay(_:alignment:)`: every
  overload disfavored). 12 modules, 24 interfaces; dictionary 2: 795 entries.
- **629** forwarding wrappers carry `@_disfavoredOverload` (each once, on its declaration line; 0 type aliases).
- **84** overloads whose original is `@_disfavoredOverload` are no longer wrapped (the old library copied the
  attribute on exactly 84 wrappers); the six Foundation doubles are gone (one wrapper each); the
  `Dictionary.subscript(_:default:)` wrapper forwards `get` and `set`; the 16 class-static wrappers forward
  through `M.T.`.
- Regeneration: `gikh bridge --generate --check` twice: `15 files identical (784 wrapped, 65 unwrapped (23
  no-rename-needed, 39 missing-words, 1 variadic, 2 unsupported-feature); 12 modules, 24 interfaces)`.

## 3. Build and tests

- `NO_COLOR=1 swift build --build-tests -Xswiftc -warnings-as-errors`: `Build complete!`, 0 warnings (the 13
  wrapper modules included).
- `NO_COLOR=1 swift test -Xswiftc -warnings-as-errors`: `✔ Test run with 551 tests in 68 suites passed`.

## 4. Check scripts (workspace, `GIKH_ROOT=$PWD`, `NO_COLOR=1`)

| Script | Result line |
|---|---|
| W07.1 | `W07.1: every configured interface was read; 13 generated files hold only typealiases and forwarding members, and no struct, class, enum or actor` |
| W07.2 | `W07.2: the library builds warning-free, every module has a Yiddish name and @_exported imports its frameworks, a client importing only the umbrella builds, and a .gikh with no import line can use the Yiddish stdlib names` |
| W07.3 | `W07.3: dictionary 2 derived from Sources/ביבליאָטעק equals the manifest, with no duplicates; the command rejects a manifest with an entry removed or two Yiddish names swapped` |
| W07.4 | `W07.4: gikh bridge --lexicon-check: every Yiddish word of the manifest and of dictionary 5 is in canonical or suggested` |
| W07.5 | `W07.5: every selected symbol is wrapped, needs no rename, or has a fallback task; gikh bridge --coverage agrees` |
| W07.6 | `W07.6: dictionary 5 is documented, loads, and its fallback tasks exist; the locked W07_6_ suite applies it in B→C` |
| W07.7 | `W07.7: gikh bridge --diff lists exactly the 5 added and 3 removed symbols; the reverse diff and the self diff are right` |
| **W07.8** | `W07.8: English calls compile and resolve to the originals with ביבליאָטעק imported, the Yiddish calls compile and give the same values, no label-free initializer call becomes ambiguous (65 wrappers, 9 calls), and every forwarding declaration is @_disfavoredOverload` |
| W06.1, W06.2, W06.5, W06.6, W06.7, W06.8 | pass (`A→B goldens … pass`; `A→B→A byte-exact for names syntax senses missing …`; `W06.5 passed …`; `compiled lexicon is current (4677 lines)`; `A↔B never turns a name into a keyword …`; `a merging --lexicon is refused …`) |
| W05.3 | `all four W04 build fixtures round-trip byte for byte through the real tool` |
| W04.1–W04.9 (not 4b) | all pass (`6 goldens type-check …`, `negative control: problems.yaml was refused with exit 1`, `source map verified …`, `the Mode B hello printed exactly …`, `gikh reported the error at .gikh:4:23 …`, `all five fixture builds behaved as required …`, `gikh compile with relative -o, -I and -L built hello …`, `12 W04_7_ tests ran and passed`, `19 W04_9_ tests ran and passed`) |
| W01.4, W01.5, W01.7 | pass (`plugin-hello built from one .gikh … left the tree unchanged`; `gikh compile produced an executable …`; `both builds failed and named the .gikh file and line …`) |

W07.8's step lines: `calls: templates/Yiddish.swift.in: 60 tokens resolved`; `ClassStatics.swift.in: 16 tokens
resolved`; `the English calls compile with import ביבליאָטעק (warnings as errors)`; `the static members of
classes compile through their Yiddish names`; `21 values equal in English and Yiddish`; **sweep: `65
initializer wrappers can be called without a Yiddish label; 9 calls synthesised; 56 could not be (22 trailing
closure, 34 unsynthesisable argument)`; `9 calls; 3 fail without the library too (synthesis, excluded); 0 fail
only with the library, 0 of them ambiguous`; `floors: 65 wrappers considered (at least 50), 9 calls
synthesised (at least 6)`.**

**W07.5 with `GIKH_MODE_A_DIR=/Users/yankee/Documents/Projects/gikh/.mode-a`:** exit 1, `11 type names that the
examples' SYMBOLS.md files list are not in bibliotek/selection.yaml`. The real gaps are gone: `ReadConfiguration`,
`WriteConfiguration`, `Context` and `Content` (the 15 the review saw included all four). The 11 left are the
rule's false alarms:
- the apps' own types: `Author`, `Book` (swiftdata), `FileNode`, `Pane`, `TokenKind` (viewer), `WeatherStore` (charts);
- generic parameters: `T`, `Root` (swiftui);
- names that are not the SDK's: `AxisPosition` (= `Charts.AxisMarkPosition`, selected), `StackingMethod`
  (= `Charts.MarkStackingMethod`, selected), `ChartScrollableAxes` (not a type; `chartScrollableAxes` takes
  `SwiftUI.Axis.Set`, selected).
The script's author handles the rule.

After the runs no `.build`/`.swiftpm` is left under `Tests/`, `scripts/`, `Spikes/` (the W01/W04 scripts left
`Spikes/plugin-hello/.build`, `plugin-error/.build`, `xcode-error/.build`; removed).

## 5. The five apps (copies of `.mode-a`; `tmp/t0105-impl/apps/run.sh`, `tcpf.sh`)

A→B→A and to-hybrid with the real tool; Mode C type-checked **per file** (every file as the primary file,
`swift-frontend -typecheck` with the SDK macro plugins against this workspace's built modules: the
reviewer's `tcpf.sh`, paths changed only).

| App | Files | Byte-exact back | verify | English names in Mode B (to-yiddish warnings) | Mode C errors (per file) | at the review |
|---|---|---|---|---|---|---|
| cli | 7 | 7/7 | 0 problems | 0 | 46 | 51 |
| swiftui | 8 | 8/8 | 0 problems | 0 | 31 | 29 |
| charts | 8 | 8/8 | 0 problems | 0 | 40 | 34 |
| swiftdata | 10 | 10/10 | 0 problems | 0 | 19 | 23 |
| viewer | 9 | 9/9 | 0 problems | 0 | 16 | 21 |
| **total** | **42** | **42/42** | | **0** | **152** | **158** |

**By cause** (classification script `tmp/t0105-impl/apps/classify.py`, each error mapped to its Mode A line):

| Cause | Errors | Per app | Whose |
|---|---|---|---|
| missing wrapper: symbol unwrapped for missing lexicon words, or not selected (`CommandConfiguration.init`, `Argument`/`Option`/`Flag` inits, `split`, `replacing`, `replaceItemAt`, `tag(_:includeOptional:)`, `background(_:ignoresSafeAreaEdges:)`, `stroke`/`strokeBorder`, `clipped`, `contentShape(_:eoFill:)`, `Font.system(size:weight:design:)`, `DateComponents.init`, `Calendar.date(byAdding:…)`, `SectorMark`, `AxisMarks`, `StrokeStyle`, `ModelConfiguration`, `ModelContainer`, `Query.init(filter:sort:transaction:)`, `task(name:priority:…)`, …, with their cascades) | 76 | cli 24, swiftui 14, charts 22, swiftdata 9, viewer 7 | translator lane (39 missing words) and selection |
| **overload not wrapped because its original is `@_disfavoredOverload`** (D-0057 item 1): `Label(String, systemImage:)`, `Button(String, systemImage:…)`, `Toggle(String, isOn:)`, `navigationTitle(String)`, `chartYAxisLabel(String)`, `PlottableValue.value` overloads, `Date(_:strategy: .iso8601)` | 19 | cli 1, swiftui 6, charts 5, swiftdata 4, viewer 3 | the decided rule; see §6 item 1 |
| requirement and associated-type fallbacks (memberwise-init label `id`, `self.id =` on a renamed property, `path(in:)`, `init(configuration:)`, `fileWrapper(configuration:)`, conformance cascades, `AllCases.Index` in a `where` clause) | 16 | cli 5, swiftui 5, charts 3, viewer 3 | W09 (task 0092) |
| variadic `print` (`דרוקן`) | 15 | cli 14, swiftdata 1 | W09 (task 0095) |
| compiler-implicit names `error`, `newValue`, `oldValue` | 9 | cli 2, swiftui 1, swiftdata 5, viewer 1 | W09 (proposed class) |
| the compiler's `subscript(keyPath:)` with its label translated (`שליסל־וועג:`) | 6 | swiftui 2, charts 4 | W09 (same kind as implicit names) |
| Darwin `sin(Double)` (Darwin is not a configured group) | 4 | charts 4 | config/selection |
| `@escaping` written in Yiddish in Mode C | 2 | swiftui 2 | keyword table / B→C |
| type checker gave up | 2 | charts 2 | cascades of the missing wrappers in the same expressions |
| key path to a tuple element (`\.offset`) | 1 | swiftui 1 | not a framework symbol (A→B) |
| enum-case pattern `.success(let …)` | 1 | viewer 1 | W09 (task 0094) |
| `NSRange(_:in:)` (declared on underscored `_NSRange`) | 1 | viewer 1 | not selectable |

**None of the 152 is caused by a wrapper:** 0 ambiguity (`grep -ci ambiguous`: 0 in all five), 0 duplicate,
0 lost setter, 0 missing protocol alias, 0 compiler crash. Of the reviewer's 158, the 26 wrapper defects (25
ambiguous, 1 `Dictionary` subscript) and the 3 missing aliases are gone; the 19 errors of the disfavored rule are
new (they were ambiguities before).

Every error, with its cause:

| App | Place (.gikh) | Cause | Error (first 110 chars) |
|---|---|---|---|
| cli | Commands:10 | missing wrapper: missing lexicon words / not selected | referencing initializer 'init(הילף:פֿאַרענדיקונג:)' on 'Argument' requires that '[״שטריקל]' (aka 'Array<String |
| cli | Commands:100 | missing wrapper: missing lexicon words / not selected | extra argument 'הילף' in call |
| cli | Commands:106 | variadic print | cannot find 'דרוקן' in scope |
| cli | Commands:107 | variadic print | cannot find 'דרוקן' in scope |
| cli | Commands:108 | variadic print | cannot find 'דרוקן' in scope |
| cli | Commands:113 | missing wrapper: missing lexicon words / not selected | extra arguments at positions #1, #2 in call |
| cli | Commands:126 | variadic print | cannot find 'דרוקן' in scope |
| cli | Commands:13 | missing wrapper: missing lexicon words / not selected | cannot infer contextual base in reference to member 'קורץ־און־לאַנג' |
| cli | Commands:13 | missing wrapper: missing lexicon words / not selected | extra arguments at positions #2, #3 in call |
| cli | Commands:130 | requirement / associated-type fallback | type '״באַריכט־באַפֿעל' does not conform to protocol 'Decodable' |
| cli | Commands:131 | missing wrapper: missing lexicon words / not selected | extra arguments at positions #1, #2 in call |
| cli | Commands:139 | missing wrapper: missing lexicon words / not selected | extra argument 'הילף' in call |
| cli | Commands:152 | variadic print | cannot find 'דרוקן' in scope |
| cli | Commands:158 | variadic print | cannot find 'דרוקן' in scope |
| cli | Commands:16 | missing wrapper: missing lexicon words / not selected | cannot infer contextual base in reference to member 'צוגעפּאַסט־לאַנג' |
| cli | Commands:16 | missing wrapper: missing lexicon words / not selected | extra arguments at positions #2, #3 in call |
| cli | Commands:167 | disfavored original not wrapped (D-0057 item 1) | type 'ParseStrategy' has no member 'איסאָ8601' |
| cli | Commands:174 | requirement / associated-type fallback | type '״טאָטאַל־באַפֿעל' does not conform to protocol 'Decodable' |
| cli | Commands:175 | missing wrapper: missing lexicon words / not selected | extra arguments at positions #1, #2 in call |
| cli | Commands:180 | missing wrapper: missing lexicon words / not selected | referencing initializer 'init(הילף:פֿאַרענדיקונג:)' on 'Argument' requires that '[״שטריקל]' (aka 'Array<String |
| cli | Commands:196 | variadic print | cannot find 'דרוקן' in scope |
| cli | Commands:197 | variadic print | cannot find 'דרוקן' in scope |
| cli | Commands:31 | variadic print | cannot find 'דרוקן' in scope |
| cli | Commands:36 | variadic print | cannot find 'דרוקן' in scope |
| cli | Commands:4 | requirement / associated-type fallback | type '״צאָל־באַפֿעל' does not conform to protocol 'Decodable' |
| cli | Commands:42 | variadic print | cannot find 'דרוקן' in scope |
| cli | Commands:48 | requirement / associated-type fallback | type '״פֿאַרבײַטן־באַפֿעל' does not conform to protocol 'Decodable' |
| cli | Commands:49 | missing wrapper: missing lexicon words / not selected | extra arguments at positions #1, #2 in call |
| cli | Commands:5 | missing wrapper: missing lexicon words / not selected | extra arguments at positions #1, #2 in call |
| cli | Commands:63 | missing wrapper: missing lexicon words / not selected | extra argument 'הילף' in call |
| cli | Commands:66 | missing wrapper: missing lexicon words / not selected | extra argument 'הילף' in call |
| cli | Commands:69 | missing wrapper: missing lexicon words / not selected | extra argument 'הילף' in call |
| cli | Commands:83 | variadic print | cannot find 'דרוקן' in scope |
| cli | Commands:85 | variadic print | cannot find 'דרוקן' in scope |
| cli | Commands:86 | variadic print | cannot find 'דרוקן' in scope |
| cli | Commands:91 | requirement / associated-type fallback | type '״ברענגען־באַפֿעל' does not conform to protocol 'Decodable' |
| cli | Commands:92 | missing wrapper: missing lexicon words / not selected | extra arguments at positions #1, #2 in call |
| cli | FileLoader:35 | missing wrapper: missing lexicon words / not selected | value of type '״טעקע־פֿאַרוואַלטער' (aka 'FileManager') has no member 'פֿאַרבײַטן־זאַך־בײַ' |
| cli | PageFetcher:56 | missing wrapper: missing lexicon words / not selected | value of type '״שטריקל' (aka 'String') has no member 'פֿאַרבײַטנדיק' |
| cli | StringProcessing:42 | missing wrapper: missing lexicon words / not selected | cannot infer key path type from context; consider explicitly specifying a root type |
| cli | StringProcessing:42 | missing wrapper: missing lexicon words / not selected | cannot find 'צעשפּאַלטן' in scope |
| cli | StringProcessing:81 | missing wrapper: missing lexicon words / not selected | value of type '״שטריקל' (aka 'String') has no member 'פֿאַרבײַטנדיק' |
| cli | TextStatistics:56 | missing wrapper: missing lexicon words / not selected | value of type '״שטריקל' (aka 'String') has no member 'צעשפּאַלטן' |
| cli | TextStatistics:88 | implicit names (error/newValue/oldValue) | cannot find 'נײַ־ווערט' in scope |
| cli | TextStatistics:93 | implicit names (error/newValue/oldValue) | cannot find 'אַלט־ווערט' in scope |
| cli | TextTool:5 | missing wrapper: missing lexicon words / not selected | extra arguments at positions #1, #2, #3, #4, #5 in call |
| swiftui | ContentView:52 | missing wrapper: missing lexicon words / not selected | value of type '״זײַטפּאַס־שורה' has no member 'עטיקעט' |
| swiftui | ContentView:71 | missing wrapper: missing lexicon words / not selected | missing argument for parameter 'אין' in call |
| swiftui | ContentView:77 | missing wrapper: missing lexicon words / not selected | cannot convert value of type 'String' to expected argument type 'KeyboardShortcut' |
| swiftui | Models:59 | requirement / associated-type fallback | incorrect argument label in call (have 'אײַדי:נאָמען:רעזומע:שוועריקײט:מינוטן:איז־באַליבט:שאַטירונג:אינגרעדיענט |
| swiftui | PlateStudioView:104 | missing wrapper: missing lexicon words / not selected | value of type 'some View' has no member 'אינהאַלט־פֿאָרעם' |
| swiftui | PlateStudioView:32 | missing wrapper: missing lexicon words / not selected | extra argument 'מינדסטער־געדויער' in call |
| swiftui | PlateStudioView:46 | missing wrapper: missing lexicon words / not selected | value of type 'some View' has no member 'אָפּגעשניטן' |
| swiftui | PlateStudioView:95 | missing wrapper: missing lexicon words / not selected | value of type 'Circle' has no member 'שטריך־ראַנד' |
| swiftui | RecipeDetailView:103 | disfavored original not wrapped (D-0057 item 1) | no exact matches in call to instance method 'נאַוויגאַציע־טיטל' |
| swiftui | RecipeDetailView:22 | missing wrapper: missing lexicon words / not selected | value of type '״האַ־קופּע<TupleContent<״טעקסט, ״צווישנרוים, Text>>' (aka 'HStack<TupleContent<Text, Spacer, Te |
| swiftui | RecipeDetailView:33 | missing wrapper: missing lexicon words / not selected | missing argument for parameter 'אין' in call |
| swiftui | RecipeDetailView:34 | disfavored original not wrapped (D-0057 item 1) | no exact matches in call to instance method 'נאַוויגאַציע־טיטל' |
| swiftui | RecipeDetailView:39 | disfavored original not wrapped (D-0057 item 1) | instance method 'געצײַגפּאַס(אינהאַלט:)' requires that '״קנעפּל<Label<Text, Image>>' (aka 'Button<Label<Text,  |
| swiftui | RecipeDetailView:74 | key path to a tuple element (not a framework symbol) | value of tuple type 'EnumeratedSequence<[״שטריקל]>.Element' (aka '(offset: Int, element: String)') has no memb |
| swiftui | RecipeDetailView:79 | missing wrapper: missing lexicon words / not selected | missing argument for parameter 'אין' in call |
| swiftui | RecipeDetailView:95 | missing wrapper: missing lexicon words / not selected | type 'Font?' has no member 'סיסטעם' |
| swiftui | RecipeEditorView:11 | @escaping written in Yiddish (keyword table / B→C) | assigning non-escaping parameter 'אויפֿהיטן' to an '@escaping' closure |
| swiftui | RecipeEditorView:23 | disfavored original not wrapped (D-0057 item 1) | cannot convert value of type '״שטריקל' (aka 'String') to expected argument type 'LocalizedStringKey' |
| swiftui | RecipeEditorView:24 | missing wrapper: missing lexicon words / not selected | value of type '״צעטל<Text, Image>' (aka 'Label<Text, Image>') has no member 'עטיקעט' |
| swiftui | RecipeEditorView:9 | @escaping written in Yiddish (keyword table / B→C) | unknown attribute 'אַנטלויפֿנדיק' |
| swiftui | RecipeStore:45 | requirement / associated-type fallback | incorrect argument label in call (have 'אײַדי:נאָמען:רעזומע:שוועריקײט:מינוטן:איז־באַליבט:שאַטירונג:אינגרעדיענט |
| swiftui | RecipeStore:56 | requirement / associated-type fallback | incorrect argument label in call (have 'אײַדי:נאָמען:רעזומע:שוועריקײט:מינוטן:איז־באַליבט:שאַטירונג:אינגרעדיענט |
| swiftui | Styling:11 | missing wrapper: missing lexicon words / not selected | failed to produce diagnostic for expression; please submit a bug report (https://swift.org/contributing/#repor |
| swiftui | Styling:29 | compiler-provided subscript(keyPath:) with a translated label | value of type 'Element' has no subscripts |
| swiftui | Styling:29 | compiler-provided subscript(keyPath:) with a translated label | value of type 'Element' has no subscripts |
| swiftui | Styling:3 | requirement / associated-type fallback | type '״קאַרטל־סטיל' does not conform to protocol 'ViewModifier' |
| swiftui | Styling:40 | disfavored original not wrapped (D-0057 item 1) | cannot convert value of type '״שטריקל' (aka 'String') to expected argument type 'LocalizedStringKey' |
| swiftui | Styling:53 | disfavored original not wrapped (D-0057 item 1) | cannot convert value of type '״שטריקל' (aka 'String') to expected argument type 'LocalizedStringKey' |
| swiftui | Styling:77 | missing wrapper: missing lexicon words / not selected | value of type 'Circle' has no member 'שטריך' |
| swiftui | Styling:95 | implicit names (error/newValue/oldValue) | cannot find 'נײַ־ווערט' in scope |
| swiftui | Styling:98 | requirement / associated-type fallback | instance method 'path(אין:)' has different argument labels from those required by protocol 'Shape' ('path(in:) |
| charts | ComparisonScreen:12 | missing wrapper: missing lexicon words / not selected | value of type '״טעקסט' (aka 'Text') has no member 'עטיקעט' |
| charts | ConditionsScreen:19 | missing wrapper: missing lexicon words / not selected | value of type '״טעקסט' (aka 'Text') has no member 'עטיקעט' |
| charts | ConditionsScreen:32 | missing wrapper: missing lexicon words / not selected | generic parameter 'some Plottable' could not be inferred |
| charts | ConditionsScreen:32 | missing wrapper: missing lexicon words / not selected | extra arguments at positions #1, #2, #3 in call |
| charts | ConditionsScreen:33 | missing wrapper: missing lexicon words / not selected | missing argument for parameter 'angle' in call |
| charts | ConditionsScreen:33 | missing wrapper: missing lexicon words / not selected | cannot infer contextual base in reference to member 'ווערט' |
| charts | ConditionsScreen:34 | missing wrapper: missing lexicon words / not selected | cannot infer contextual base in reference to member 'פֿאַרהעלטעניש' |
| charts | ExplorerScreen:14 | missing wrapper: missing lexicon words / not selected | value of type '״טעקסט' (aka 'Text') has no member 'עטיקעט' |
| charts | ExplorerScreen:33 | type checker gave up | the compiler is unable to type-check this expression in reasonable time; try breaking up the expression into d |
| charts | HeatMapScreen:14 | disfavored original not wrapped (D-0057 item 1) | no exact matches in call to static method 'ווערט' |
| charts | Models:5 | requirement / associated-type fallback | '״אינדעקס' was defined in extension of protocol 'Collection' and cannot be referenced from a 'where' clause |
| charts | Models:6 | requirement / associated-type fallback | cannot convert value of type 'Self.AllCases.Index?' to expected argument type '״גאַנץ?' (aka 'Optional<Int>') |
| charts | Models:86 | missing wrapper: missing lexicon words / not selected | extra arguments at positions #1, #2, #3 in call |
| charts | Models:86 | missing wrapper: missing lexicon words / not selected | missing argument for parameter 'פֿון' in call |
| charts | Models:86 | missing wrapper: missing lexicon words / not selected | cannot infer contextual base in reference to member 'טאָג' |
| charts | Models:96 | compiler-provided subscript(keyPath:) with a translated label | value of type 'Self.Element' has no subscripts |
| charts | TrendsScreen:13 | missing wrapper: missing lexicon words / not selected | value of type '״טעקסט' (aka 'Text') has no member 'עטיקעט' |
| charts | TrendsScreen:31 | missing wrapper: missing lexicon words / not selected | extra arguments at positions #1, #2 in call |
| charts | TrendsScreen:49 | missing wrapper: missing lexicon words / not selected | extra arguments at positions #1, #2 in call |
| charts | TrendsScreen:49 | missing wrapper: missing lexicon words / not selected | cannot infer contextual base in reference to member 'שפּאַן' |
| charts | TrendsScreen:56 | missing wrapper: missing lexicon words / not selected | extra arguments at positions #1, #2 in call |
| charts | TrendsScreen:56 | missing wrapper: missing lexicon words / not selected | cannot infer contextual base in reference to member 'אָנהײבזײַט' |
| charts | TrendsScreen:61 | disfavored original not wrapped (D-0057 item 1) | cannot convert value of type '״שטריקל' (aka 'String') to expected argument type 'LocalizedStringKey' |
| charts | TrendsScreen:69 | compiler-provided subscript(keyPath:) with a translated label | value of type '״וועטער־אָפּלײענונג' has no subscripts |
| charts | TrendsScreen:92 | compiler-provided subscript(keyPath:) with a translated label | value of type '״וועטער־אָפּלײענונג' has no subscripts |
| charts | WeatherChartsApp:24 | disfavored original not wrapped (D-0057 item 1) | cannot convert value of type '״שטריקל' (aka 'String') to expected argument type 'LocalizedStringKey' |
| charts | WeatherChartsApp:25 | missing wrapper: missing lexicon words / not selected | value of type '״צעטל<Text, Image>' (aka 'Label<Text, Image>') has no member 'עטיקעט' |
| charts | WeatherChartsApp:33 | disfavored original not wrapped (D-0057 item 1) | no exact matches in call to instance method 'נאַוויגאַציע־טיטל' |
| charts | WeatherChartsApp:38 | missing wrapper: missing lexicon words / not selected | value of type '״טעקסט' (aka 'Text') has no member 'עטיקעט' |
| charts | WeatherChartsApp:57 | disfavored original not wrapped (D-0057 item 1) | cannot convert value of type '״שטריקל' (aka 'String') to expected argument type 'LocalizedStringKey' |
| charts | WeatherChartsApp:63 | missing wrapper: missing lexicon words / not selected | missing argument for parameter 'אין' in call |
| charts | WeatherStore:30 | not configured (Darwin sin(Double)) | cannot find 'סינוס' in scope |
| charts | WeatherStore:31 | not configured (Darwin sin(Double)) | cannot find 'סינוס' in scope |
| charts | WeatherStore:32 | not configured (Darwin sin(Double)) | cannot find 'סינוס' in scope |
| charts | WeatherStore:34 | type checker gave up | the compiler is unable to type-check this expression in reasonable time; try breaking up the expression into d |
| charts | WeatherStore:34 | not configured (Darwin sin(Double)) | cannot find 'סינוס' in scope |
| charts | WeatherStore:36 | requirement / associated-type fallback | incorrect argument label in call (have 'אײַדי:שטאָט:דאַטע:טעמפּעראַטור:רעגנפֿאַל:זונשײַן־שעהען:', expected 'id |
| charts | WeatherStore:48 | compiler-provided subscript(keyPath:) with a translated label | value of type '״וועטער־אָפּלײענונג' has no subscripts |
| charts | WeatherStore:9 | missing wrapper: missing lexicon words / not selected | extra arguments at positions #2, #3 in call |
| charts | WeatherStore:9 | missing wrapper: missing lexicon words / not selected | missing argument for parameter 'strategy' in call |
| swiftdata | BookDetailView:31 | disfavored original not wrapped (D-0057 item 1) | cannot convert value of type '״שטריקל' (aka 'String') to expected argument type 'LocalizedStringKey' |
| swiftdata | BookDetailView:71 | implicit names (error/newValue/oldValue) | cannot find 'טעות' in scope |
| swiftdata | BookDetailView:8 | missing wrapper: missing lexicon words / not selected | no exact matches in call to initializer  |
| swiftdata | BookEditorView:18 | missing wrapper: missing lexicon words / not selected | value of type '״טעקסט' (aka 'Text') has no member 'עטיקעט' |
| swiftdata | BookEditorView:82 | implicit names (error/newValue/oldValue) | cannot find 'טעות' in scope |
| swiftdata | BookListView:11 | missing wrapper: missing lexicon words / not selected | extra argument 'סאָרטירן' in call |
| swiftdata | BookListView:11 | missing wrapper: missing lexicon words / not selected | cannot convert value of type '״פּרעדיקאַט<״בוך>' (aka 'Predicate<״בוך>') to expected argument type 'FetchDescr |
| swiftdata | ContentView:36 | disfavored original not wrapped (D-0057 item 1) | no exact matches in call to instance method 'נאַוויגאַציע־טיטל' |
| swiftdata | ContentView:69 | disfavored original not wrapped (D-0057 item 1) | value of type '״צעטל<Text, Image>' (aka 'Label<Text, Image>') has no member 'עטיקעט' |
| swiftdata | ContentView:69 | disfavored original not wrapped (D-0057 item 1) | cannot convert value of type '״שטריקל' (aka 'String') to expected argument type 'LocalizedStringKey' |
| swiftdata | LibraryStore:35 | missing wrapper: missing lexicon words / not selected | extra arguments at positions #2, #3 in call |
| swiftdata | LibraryStore:37 | missing wrapper: missing lexicon words / not selected | incorrect argument labels in call (have 'פֿאַר:קאָנפֿיגוראַציעס:', expected 'for:configurations:') |
| swiftdata | LibraryStore:39 | implicit names (error/newValue/oldValue) | cannot find 'טעות' in scope |
| swiftdata | LibraryStore:49 | implicit names (error/newValue/oldValue) | cannot find 'טעות' in scope |
| swiftdata | LibraryStore:49 | variadic print | cannot find 'דרוקן' in scope |
| swiftdata | SampleData:31 | missing wrapper: missing lexicon words / not selected | missing argument for parameter 'strategy' in call |
| swiftdata | SampleData:31 | missing wrapper: missing lexicon words / not selected | extra arguments at positions #2, #3, #4 in call |
| swiftdata | SummaryView:31 | missing wrapper: missing lexicon words / not selected | value of type 'some View' has no member 'אויפֿגאַבע' |
| swiftdata | SummaryView:35 | implicit names (error/newValue/oldValue) | cannot find 'טעות' in scope |
| viewer | DocumentWindow:34 | enum-case-pattern fallback | 'let' binding pattern cannot appear in an expression |
| viewer | DocumentWindow:56 | disfavored original not wrapped (D-0057 item 1) | cannot convert value of type '״שטריקל' (aka 'String') to expected argument type 'LocalizedStringKey' |
| viewer | DocumentWindow:60 | disfavored original not wrapped (D-0057 item 1) | no exact matches in call to instance method 'נאַוויגאַציע־טיטל' |
| viewer | KeywordList:9 | missing wrapper: missing lexicon words / not selected | value of type '״שטריקל' (aka 'String') has no member 'צעשפּאַלטן' |
| viewer | KeywordList:9 | missing wrapper: missing lexicon words / not selected | cannot infer key path type from context; consider explicitly specifying a root type |
| viewer | PaneViews:41 | missing wrapper: missing lexicon words / not selected | value of type 'Rectangle' has no member 'שטריך־ראַנד' |
| viewer | PaneViews:54 | disfavored original not wrapped (D-0057 item 1) | converting non-Sendable function value to '@MainActor @Sendable () -> Void' may introduce data races |
| viewer | PaneViews:62 | missing wrapper: missing lexicon words / not selected | missing argument for parameter 'אין' in call |
| viewer | PaneViews:63 | missing wrapper: missing lexicon words / not selected | value of type 'some View' has no member 'אינהאַלט־פֿאָרעם' |
| viewer | PaneViews:65 | missing wrapper: missing lexicon words / not selected | cannot infer key path type from context; consider explicitly specifying a root type |
| viewer | SourceDocument:20 | requirement / associated-type fallback | initializer 'init(קאָנפֿיגוראַציע:)' has different argument labels from those required by protocol 'FileDocume |
| viewer | SourceDocument:28 | requirement / associated-type fallback | instance method 'fileWrapper(קאָנפֿיגוראַציע:)' has different argument labels from those required by protocol  |
| viewer | SourceTextView:10 | requirement / associated-type fallback | type '״מקור־טעקסט־בליק' does not conform to protocol 'NSViewRepresentable' |
| viewer | SourceTextView:78 | not selectable (NSRange(_:in:) on _NSRange) | incorrect argument label in call (have '_:אין:', expected '_:in:') |
| viewer | Workspace:19 | missing wrapper: missing lexicon words / not selected | cannot assign to property: 'אײַדי' is a get-only property |
| viewer | Workspace:80 | implicit names (error/newValue/oldValue) | cannot find 'טעות' in scope |

## 6. What D-0057, D-0058 and the tests did not settle (choices)

1. **The cost of D-0057 item 1's second half.** Not wrapping a disfavored original removes its Yiddish form
   altogether, and SwiftUI marks most of its `StringProtocol` title overloads disfavored: `Label(title,
   systemImage:)`, `Button(title, systemImage:)`, `Toggle(title, isOn:)`, `navigationTitle(title)` with a
   `String` variable no longer have a Yiddish call (19 errors in the apps). The locked test
   `anOriginalThatIsItselfDisfavoredIsNotWrapped` fixes the rule (even for a labelled original), and the tests
   author showed why a wrapper of it cannot be ranked right (`@_disfavoredOverload` has one level). This needs a
   decision (for example: wrap such originals under a different Yiddish base name, or a B→C fallback that writes
   them in English); I did not choose one.
2. **No-rename precedence:** an `init`/`subscript` whose labels are all `_` stays `no-rename-needed` even if
   disfavored (it is used as is either way), so `SwiftUI.Text init(_:)` keeps that reason instead of
   `unsupported-feature`.
3. **"Never writes the same wrapper twice"** is enforced twice: the shape key ignores ownership words, and the
   emitter skips a block identical to one already in the file.
4. **Repeat detection in the derivation** includes the enclosing extension's `where` clause (without it,
   `removeLast()` in `where Self: BidirectionalCollection` and in `… , Self == Self.SubSequence` counted as a
   repeat and W07.3 failed on the real library).
5. **Accessors:** `_read`/`read` getters stay `unsupported-feature` as before; `mutableAddressWithNativeOwner`
   is also settable.
6. **`ViewModifier.Content`** added to the selection (the fourth alias the apps write, same rule as item 4).
7. **The class-static receiver** is written `M.T.` with dots (D-0058's example), not `M::T.`; in the form check
   `M::T` of the extended type is compared as `M.T`.

## 7. Anything wrong in a test or script

- **W07.5.sh's example cross-check** (`W07.5.sh` around lines 317–326, the rule taking every upper-case
  identifier of a backticked span) gives the 11 false alarms of §4; known to its author. No other test or
  script is wrong as far as I found; every locked test passes unchanged.

VERDICT: DONE — 551 tests pass
