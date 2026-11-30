# Task 0108 implementation report (D-0061, D-0062)

Implementer: impl-w07 (claude-opus-5-5), 2026-11-30. Workspace `.worktrees/t0105` at `1f04c671`. Scratch:
`/Users/yankee/.claude/jobs/7b2fa5e1/tmp/t0108-impl/` (apps: `tmp/t0105-impl/apps/`). Nothing under `Tests/`,
`scripts/`, `Spikes/` changed (`lock: 559 locked file(s) verified`); no jj/git write; `lexicon/` untouched; no GUI;
no helper agent; checks run one at a time.

## 1. What changed, per file, and why

| File | Change | Why |
|---|---|---|
| `Sources/GikhCore/InterfaceReading.swift` | reads `-language-mode N` / `-swift-version N` from an interface's `swift-module-flags` (`ReadInterface.languageMode`, nil when none is stated, as in a Clang synthesis); an original's `@_disfavoredOverload` is recorded (`originalIsDisfavored`) instead of making it unsupported; `reachableWithoutALabel` for initializers and subscripts (every labelled parameter has a default, is `wrappedValue` of a property wrapper, or is the last one and of a function type, also behind attributes or as `(() -> T)?`); a disfavored original that is also reachable stays `unsupported-feature` (after the `no-rename-needed` rule) | D-0061 items 1, 2; D-0062 item 4 (last parameter only) |
| `Sources/GikhCore/BibliotekGenerating.swift` | a wrapper module's `languageMode` = the lowest mode stated by its group's interfaces, 6 when none; `@_disfavoredOverload ` written on a func/init/var/subscript declaration line exactly when the original is disfavored or the wrapper is reachable; never on the enum-case forms | D-0061 |
| `Sources/GikhCore/BibliotekManifestText.swift` | the module item gets `, languageMode: N` after `reexports` only when N ≠ 6; the loader accepts the key (a value that is not a positive integer: `invalidValue(…, key: "languageMode", problem: "not a language mode")`) | "Assumed API" |
| `Sources/GikhCore/BibliotekManifest.swift` | doc of `WrapperModule.languageMode` (phase 1 added the property) | |
| `Package.swift` | `swiftSettings: [.swiftLanguageMode(.v5)]` on the 10 wrapper targets the manifest marks 5; ObjectiveC and ArgumentParser stay in the package default 6 | D-0061 item 1 |
| `bibliotek/manifest.yaml`, `Sources/ביבליאָטעק/**`, `Sources/GikhCore/Generated/CompiledBibliotek.swift` | regenerated | |
| `docs/bibliotek-generator.md` | §7.3: the mirror rule replaces "every wrapper"; forms show the attribute as optional, enum cases without it; §6.3 the unsupported reason; §8.3 language mode; §18 item 21 | |
| `evidence/W07/implementation-report.md` | §12 addendum (dated) with the new counts | |

The form check and the derivation were not changed: they already accept wrappers with and without the attribute.

## 2. Generation (SDK 27.2)

- Selected **849**; wrapped **786**; unwrapped **63**: 23 `no-rename-needed`, 39 `missing-words`, 1 `variadic`,
  **0 `unsupported-feature`** (`overlay(_:alignment:)` and `ParseStrategy.iso8601` are wrapped again).
- **125** wrappers carry `@_disfavoredOverload`: **62** because their original is disfavored, **63** because an
  English call could reach them (W07.8 step 4's counts); every other wrapper carries none. The disfavored originals
  that are also reachable without a Yiddish label stay unwrapped (overloads; no whole symbol is affected).
- **Language modes:** mode 5: Swift, Foundation, Observation, CoreGraphics, UniformTypeIdentifiers, Symbols,
  SwiftUI, Charts, SwiftData, AppKit; mode 6: ObjectiveC, ArgumentParser.
- Regeneration: `gikh bridge --generate --check` twice: `15 files identical (786 wrapped, 63 unwrapped (23
  no-rename-needed, 39 missing-words, 1 variadic); 12 modules, 24 interfaces)`.

## 3. Build and tests

- `NO_COLOR=1 swift build --build-tests -Xswiftc -warnings-as-errors`: `Build complete!`, 0 warnings (the ten
  mode-5 wrapper targets included).
- `NO_COLOR=1 swift test -Xswiftc -warnings-as-errors`: `✔ Test run with 559 tests in 71 suites passed`.

## 4. Check scripts (workspace, `GIKH_ROOT=$PWD`, `NO_COLOR=1`, one at a time)

**W07.8 with `GIKH_MODE_A_DIR=/Users/yankee/Documents/Projects/gikh/.mode-a`:** exit 0,
`W07.8: English calls compile and resolve to the originals with ביבליאָטעק imported, the Yiddish calls compile,
give the same values and rank as their English twins, no label-free initializer call becomes ambiguous (62
wrappers, 9 calls), @_disfavoredOverload is exactly where D-0061 puts it, and English code resolves to the same
declarations with and without the library`. Its counts:
- calls: 60 + 16 + 10 + 10 tokens resolved (Yiddish, ClassStatics, Sendable, Ranking templates); English calls
  compile with the library; class statics compile; 21 values equal; "a non-Sendable closure value is accepted by
  the Yiddish Button actions as by the English ones";
- sweep: `62 initializer wrappers can be called without a Yiddish label; 9 calls synthesised; 53 could not be
  (19 trailing closure, 34 unsynthesisable argument)`; `9 calls; 3 fail without the library too (synthesis,
  excluded); 0 fail only with the library, 0 of them ambiguous`; floors 62/9;
- ranking: `14 calls, 14 resolve as their English twins do`;
- step 4 (mirror): 0 misplaced or doubled, 0 missing, 0 without reason, 0 wrapper of a disfavored original
  reachable without a Yiddish label, 0 disfavored original needing a label listed unsupported, 0 wrapped although
  every original is disfavored and reachable, 0 on a line that declares nothing; floors: 691 declarations, 245
  computed properties, 848 disfavored originals in 17 interfaces, **63 reachable wrappers, 62 wrappers of
  disfavored originals**;
- English references compared with and without `import ביבליאָטעק`: sample 2750, charts 7253, cli 2128, swiftdata
  7389, swiftui 11071, viewer 2666 (all identical).

**W07.8 without the variable:** exit 0, the same pass line; `english: sample: 2750 resolved references compared …`
and `the five apps' Mode A sources were NOT compared (… .mode-a does not exist; set GIKH_MODE_A_DIR); only the
committed sample was`.

| Script | Result line |
|---|---|
| W07.1 | `W07.1: every configured interface was read; 13 generated files hold only typealiases and forwarding members, and no struct, class, enum or actor` |
| W07.2 | `W07.2: the library builds warning-free, every module has a Yiddish name and @_exported imports its frameworks, a client importing only the umbrella builds, and a .gikh with no import line can use the Yiddish stdlib names` (built with the per-target modes) |
| W07.3 | `W07.3: dictionary 2 derived from Sources/ביבליאָטעק equals the manifest, with no duplicates; the command rejects a manifest with an entry removed or two Yiddish names swapped` |
| W07.4 | `W07.4: gikh bridge --lexicon-check: every Yiddish word of the manifest and of dictionary 5 is in canonical or suggested` |
| W07.5 | `W07.5: every selected symbol is wrapped, needs no rename, or has a fallback task; gikh bridge --coverage agrees` |
| W07.6 | `W07.6: dictionary 5 is documented, loads, and its fallback tasks exist; the locked W07_6_ suite applies it in B→C` |
| W07.7 | `W07.7: gikh bridge --diff lists exactly the 5 added and 3 removed symbols; the reverse diff and the self diff are right` |
| W06.1, W06.2, W06.5–W06.8 | pass (`A→B goldens (W06_1_) and the smaller parts (W06_0_) pass`; `A→B→A byte-exact for names syntax senses missing …`; `W06.5 passed …`; `compiled lexicon is current (4677 lines)`; `A↔B never turns a name into a keyword …`; `a merging --lexicon is refused before any output …`) |
| W05.3 | `all four W04 build fixtures round-trip byte for byte through the real tool` |
| W04.1–W04.9 (not 4b) | all exit 0 (`6 goldens type-check …`; `negative control: problems.yaml was refused with exit 1`; `source map verified …`; `the Mode B hello printed exactly expected-output.txt …`; `gikh reported the error at .gikh:4:23 …`; `all five fixture builds behaved as required …`; `gikh compile with relative -o, -I and -L built hello …`; `12 W04_7_ tests ran and passed`; `19 W04_9_ tests ran and passed`) |
| W01.4, W01.5, W01.7 | all exit 0 (`plugin-hello built from one .gikh … left the tree unchanged`; `gikh compile produced an executable …`; `both builds failed and named the .gikh file and line …`) |

After the runs, the `.build` directories the W01/W04 scripts leave in `Spikes/plugin-error`, `plugin-hello`,
`xcode-error` were removed; none is left under `Tests/`, `scripts/`, `Spikes/`.

## 5. The five apps (copies of `.mode-a`; `tmp/t0105-impl/apps/run.sh`, per-file `tcpf.sh`)

| App | Files | Byte-exact back | verify | English names in Mode B | Mode C errors (per file) | 0105 | review |
|---|---|---|---|---|---|---|---|
| cli | 7 | 7/7 | 0 problems | 0 | 45 | 46 | 51 |
| swiftui | 8 | 8/8 | 0 problems | 0 | 22 | 31 | 29 |
| charts | 8 | 8/8 | 0 problems | 0 | 37 | 40 | 34 |
| swiftdata | 10 | 10/10 | 0 problems | 0 | 17 | 19 | 23 |
| viewer | 9 | 9/9 | 0 problems | 0 | 13 | 16 | 21 |
| **total** | **42** | **42/42** | | **0** | **134** | **152** | **158** |

134, the number the test author's prototype got. By cause:

| Cause | Errors | Per app |
|---|---|---|
| missing wrapper: unwrapped for missing words or not selected (with cascades; one is "failed to produce diagnostic" in a chain after the unwrapped `strokeBorder`) | 74 | cli 24, swiftui 9, charts 24, swiftdata 11, viewer 6 |
| requirement and associated-type fallbacks (incl. `self.id = id` on the renamed `id`) | 17 | cli 5, swiftui 5, charts 3, viewer 4 |
| variadic `print` | 15 | cli 14, swiftdata 1 |
| implicit names `error`, `newValue`, `oldValue` | 9 | cli 2, swiftui 1, swiftdata 5, viewer 1 |
| the compiler's `subscript(keyPath:)` with a translated label | 6 | swiftui 2, charts 4 |
| type checker gave up (expressions already containing an unwrapped member; the two swiftui ones are the known cost of D-0062 item 4) | 4 | swiftui 2, charts 2 |
| Darwin `sin(Double)` | 4 | charts 4 |
| `@escaping` written in Yiddish | 2 | swiftui 2 |
| tuple-element key path | 1 | swiftui 1 |
| enum-case pattern | 1 | viewer 1 |
| `NSRange(_:in:)` | 1 | viewer 1 |

**None is caused by a wrapper:** 0 "ambiguous", 0 Sendable/data-race, 0 duplicate, 0 "isn't mutable", 0
"cannot find type", 0 compiler crash; the one "get-only" (`viewer Workspace:19`, `self.id = id`) is the
requirement fallback renaming the app's `id`. **From disfavored originals: 0.** The 19 of task 0105 are gone; no
app uses a labelled form of one of the label-free-reachable disfavored originals (task 0107).

Every error:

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
| swiftui | ContentView:51 | type checker gave up | the compiler is unable to type-check this expression in reasonable time; try breaking up the expression into d |
| swiftui | Models:59 | requirement / associated-type fallback | incorrect argument label in call (have 'אײַדי:נאָמען:רעזומע:שוועריקײט:מינוטן:איז־באַליבט:שאַטירונג:אינגרעדיענט |
| swiftui | PlateStudioView:104 | missing wrapper: missing lexicon words / not selected | value of type 'some View' has no member 'אינהאַלט־פֿאָרעם' |
| swiftui | PlateStudioView:32 | missing wrapper: missing lexicon words / not selected | extra argument 'מינדסטער־געדויער' in call |
| swiftui | PlateStudioView:46 | missing wrapper: missing lexicon words / not selected | value of type 'some View' has no member 'אָפּגעשניטן' |
| swiftui | PlateStudioView:95 | missing wrapper: missing lexicon words / not selected | value of type 'Circle' has no member 'שטריך־ראַנד' |
| swiftui | RecipeDetailView:17 | type checker gave up | the compiler is unable to type-check this expression in reasonable time; try breaking up the expression into d |
| swiftui | RecipeDetailView:74 | key path to a tuple element (not a framework symbol) | value of tuple type 'EnumeratedSequence<[״שטריקל]>.Element' (aka '(offset: Int, element: String)') has no memb |
| swiftui | RecipeDetailView:79 | missing wrapper: missing lexicon words / not selected | missing argument for parameter 'אין' in call |
| swiftui | RecipeDetailView:95 | missing wrapper: missing lexicon words / not selected | type 'Font?' has no member 'סיסטעם' |
| swiftui | RecipeEditorView:11 | @escaping written in Yiddish (keyword table / B→C) | assigning non-escaping parameter 'אויפֿהיטן' to an '@escaping' closure |
| swiftui | RecipeEditorView:24 | missing wrapper: missing lexicon words / not selected | value of type '״צעטל<Text, Image>' (aka 'Label<Text, Image>') has no member 'עטיקעט' |
| swiftui | RecipeEditorView:9 | @escaping written in Yiddish (keyword table / B→C) | unknown attribute 'אַנטלויפֿנדיק' |
| swiftui | RecipeStore:45 | requirement / associated-type fallback | incorrect argument label in call (have 'אײַדי:נאָמען:רעזומע:שוועריקײט:מינוטן:איז־באַליבט:שאַטירונג:אינגרעדיענט |
| swiftui | RecipeStore:56 | requirement / associated-type fallback | incorrect argument label in call (have 'אײַדי:נאָמען:רעזומע:שוועריקײט:מינוטן:איז־באַליבט:שאַטירונג:אינגרעדיענט |
| swiftui | Styling:11 | missing wrapper: missing lexicon words / not selected | failed to produce diagnostic for expression; please submit a bug report (https://swift.org/contributing/#repor |
| swiftui | Styling:29 | compiler-provided subscript(keyPath:) with a translated label | value of type 'Element' has no subscripts |
| swiftui | Styling:29 | compiler-provided subscript(keyPath:) with a translated label | value of type 'Element' has no subscripts |
| swiftui | Styling:3 | requirement / associated-type fallback | type '״קאַרטל־סטיל' does not conform to protocol 'ViewModifier' |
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
| charts | HeatMapScreen:23 | missing wrapper: missing lexicon words / not selected | extra arguments at positions #1, #2 in call |
| charts | HeatMapScreen:23 | missing wrapper: missing lexicon words / not selected | cannot infer contextual base in reference to member 'שפּאַן' |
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
| charts | TrendsScreen:69 | compiler-provided subscript(keyPath:) with a translated label | value of type '״וועטער־אָפּלײענונג' has no subscripts |
| charts | TrendsScreen:92 | compiler-provided subscript(keyPath:) with a translated label | value of type '״וועטער־אָפּלײענונג' has no subscripts |
| charts | WeatherChartsApp:25 | missing wrapper: missing lexicon words / not selected | value of type '״צעטל<Text, Image>' (aka 'Label<Text, Image>') has no member 'עטיקעט' |
| charts | WeatherChartsApp:38 | missing wrapper: missing lexicon words / not selected | value of type '״טעקסט' (aka 'Text') has no member 'עטיקעט' |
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
| swiftdata | BookDetailView:71 | implicit names (error/newValue/oldValue) | cannot find 'טעות' in scope |
| swiftdata | BookDetailView:8 | missing wrapper: missing lexicon words / not selected | no exact matches in call to initializer  |
| swiftdata | BookEditorView:18 | missing wrapper: missing lexicon words / not selected | value of type '״טעקסט' (aka 'Text') has no member 'עטיקעט' |
| swiftdata | BookEditorView:82 | implicit names (error/newValue/oldValue) | cannot find 'טעות' in scope |
| swiftdata | BookListView:11 | missing wrapper: missing lexicon words / not selected | extra argument 'סאָרטירן' in call |
| swiftdata | BookListView:11 | missing wrapper: missing lexicon words / not selected | cannot convert value of type '״פּרעדיקאַט<״בוך>' (aka 'Predicate<״בוך>') to expected argument type 'FetchDescr |
| swiftdata | ContentView:51 | missing wrapper: missing lexicon words / not selected | value of type '״טעקסט' (aka 'Text') has no member 'עטיקעט' |
| swiftdata | ContentView:69 | missing wrapper: missing lexicon words / not selected | value of type '״צעטל<Text, Image>' (aka 'Label<Text, Image>') has no member 'עטיקעט' |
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
| viewer | KeywordList:9 | missing wrapper: missing lexicon words / not selected | value of type '״שטריקל' (aka 'String') has no member 'צעשפּאַלטן' |
| viewer | KeywordList:9 | missing wrapper: missing lexicon words / not selected | cannot infer key path type from context; consider explicitly specifying a root type |
| viewer | PaneViews:41 | missing wrapper: missing lexicon words / not selected | value of type 'Rectangle' has no member 'שטריך־ראַנד' |
| viewer | PaneViews:62 | missing wrapper: missing lexicon words / not selected | missing argument for parameter 'אין' in call |
| viewer | PaneViews:63 | missing wrapper: missing lexicon words / not selected | value of type 'some View' has no member 'אינהאַלט־פֿאָרעם' |
| viewer | PaneViews:65 | missing wrapper: missing lexicon words / not selected | cannot infer key path type from context; consider explicitly specifying a root type |
| viewer | SourceDocument:20 | requirement / associated-type fallback | initializer 'init(קאָנפֿיגוראַציע:)' has different argument labels from those required by protocol 'FileDocume |
| viewer | SourceDocument:28 | requirement / associated-type fallback | instance method 'fileWrapper(קאָנפֿיגוראַציע:)' has different argument labels from those required by protocol  |
| viewer | SourceTextView:10 | requirement / associated-type fallback | type '״מקור־טעקסט־בליק' does not conform to protocol 'NSViewRepresentable' |
| viewer | SourceTextView:78 | not selectable (NSRange(_:in:) on _NSRange) | incorrect argument label in call (have '_:אין:', expected '_:in:') |
| viewer | Workspace:19 | requirement / associated-type fallback | cannot assign to property: 'אײַדי' is a get-only property |
| viewer | Workspace:80 | implicit names (error/newValue/oldValue) | cannot find 'טעות' in scope |

## 6. Choices D-0061, D-0062 and the tests did not settle

1. The language-mode value comes from `swift-module-flags` lines among the first eight lines of the interface;
   a dotted value (`-swift-version 5.10`) counts as its major version.
2. A malformed `languageMode` in a manifest is `invalidValue(…, key: "languageMode", problem: "not a language
   mode")`; no new error case.
3. A function-type last parameter counts when written behind attributes (`@escaping`, `@MainActor`), `sending`,
   `__owned`/`__shared`, or as `(() -> T)?`/`!`.
4. The order of the rules: `no-rename-needed` (all labels `_`) first, then "disfavored and reachable →
   `unsupported-feature`".
5. `Package.swift` stays hand-kept: the 10 targets were edited to match the regenerated manifest (W07.2 does not
   compare the mode; the test author recommends it should).

## 7. Anything wrong in a test or script

Nothing found: every locked test passes unchanged; every script reaches its pass line. As before, W07.2 does
not compare a target's language mode with the manifest (the test author's recommendation; the script is locked).

VERDICT: DONE — 559 tests pass
