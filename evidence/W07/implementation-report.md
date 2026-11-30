# W07 implementation report

Implementer: impl-w07 (claude-opus-5-5), 2026-11-29. Workspace `.worktrees/w07-impl` (W00–W06 plus the
held W07 tests). Scratch: `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/w07-impl/`. No file under `Tests/`,
`scripts/` or `Spikes/` was changed in the end (see §9 for three files the earlier checks rewrote and I
restored). `lexicon/` untouched. No GUI app launched. One slip: I ran `jj status` once (read-only by intent;
jj snapshots the working copy when it runs).

## 1. What was built, file by file

| File | What |
|---|---|
| `Sources/GikhCore/BibliotekYAML.swift` (new) | Yams reading for the W07 files with `BibliotekError`s at lines; shared value rules |
| `Sources/GikhCore/BibliotekConfigLoader.swift` (new) | `bibliotek/config.yaml` and `selection.yaml` (incl. `senses`) loaders |
| `Sources/GikhCore/InterfaceReading.swift` (new) | the reader (BG §6): `#if` evaluation, diagnostics policy, hidden-protocol projection, namespaces, skip reasons, attribute/modifier lists, everything the emitter needs as text, shape keys |
| `Sources/GikhCore/BibliotekGenerating.swift` (new) | translation with sense filters, outcomes, collisions, fallback tasks, missing words, the emitter (§7.3 forms, §7.4 files) |
| `Sources/GikhCore/BibliotekManifestText.swift` (new) | manifest text and loader (§9.1), `CompiledBibliotek.swift` source (§8.4) |
| `Sources/GikhCore/BibliotekForms.swift` (new) | W07.1 form check (§11) and W07.3 derivation (§9.4) |
| `Sources/GikhCore/MacroSelectorLoader.swift` (new) | dictionary 5 loader (§12.1) |
| `Sources/GikhCore/ModeCDictionary5.swift` (new) | B→C's dictionary-5 rules (§12.3) with `fallback` source-map entries (§12.4) |
| `Sources/GikhCore/CompiledBibliotekData.swift` (new) | `CompiledBibliotek.manifest`, `.macrosAndSelectors`, `.fallbacks`, `.modeCDictionaries`; `FallbackTable.mergedWithBibliotek` |
| `Sources/GikhCore/Generated/CompiledBibliotek.swift` (generated) | manifest + dictionary 5 as raw strings (919 lines) |
| Skeletons `Bibliotek{Config,Dictionary,Generator,Manifest}.swift`, `InterfaceDiff.swift`, `MacroSelectorDictionary.swift` | bodies filled; `UnwrappedReason.keywordWord` added (§6 item 3) |
| `Sources/GikhCore/ModeC.swift`, `ModeCWriter.swift` | `ModeCDictionaries(keywords:fallbacks:bibliotek:macros:)` (defaults keep every caller); writer merges dictionary-5 rewrites |
| `Sources/gikh/BridgeCommand.swift` (new), `main.swift` | `gikh bridge` with every option of BG §14; `gikh implicit-imports <file>` |
| `Sources/gikh/BuildCommands.swift`, `TranspileCommands.swift`, `FormatCommands.swift` | B→C, `to-hybrid`, A↔B, `verify`'s fallback tables and `fallbacks --check` use the compiled dictionaries 2 and 5 and requirement fallbacks; `gikh compile` rejects `_GikhImplicitImports.gikh` |
| `Plugins/GikhPlugin/GikhPlugin.swift` | writes `_GikhImplicitImports.swift` for targets depending on `ביבליאָטעק` (SwiftPM and Xcode), rejects the reserved name |
| `Package.swift`, `Package.resolved` | swift-argument-parser 1.8.2 (URL); 12 wrapper targets + umbrella `ביבליאָטעק` and its product |
| `bibliotek/config.yaml` | BG §4 verbatim with the task ids 0092–0097 |
| `bibliotek/selection.yaml` | 845 items (§4) |
| `bibliotek/macros-and-selectors.yaml` | 10 macros (`main`, `Model`, `Observable`, `State`, `Query`, `Query(sort:)`, `Predicate` (arguments english), `Attribute(_:)`, `Relationship(deleteRule:inverse:)`, `Transient`); tasks 0098 (macro), 0100 (macro-argument) |
| `tasks/0092-fallback-requirement.md` … `tasks/0100-fallback-macro-argument.md` (new, 10, incl. 0103) | the fallback tasks, §8 |
| `bibliotek/interfaces/ArgumentParser.swiftinterface` | from `gikh bridge --package-interface ArgumentParser` (660 lines, 10 s) |
| `bibliotek/manifest.yaml`, `Sources/ביבליאָטעק/**` (13 files, 6 845 lines) | generated |
| `docs/bibliotek-generator.md` | new §18 "What the implementation settled (W07)", 19 points |

Generated files are committed per BG §2 (W08.4 compares).

## 2. Build and tests

- `NO_COLOR=1 swift build --build-tests -Xswiftc -warnings-as-errors`: `Build complete! (12.87 sec)`, no warning (the wrapper library included).
- `NO_COLOR=1 swift test -Xswiftc -warnings-as-errors`: `✔ Test run with 463 tests in 53 suites passed after 2.368 seconds.` (396 + 67).
- **The deferred test** (tests-amendment-report.md, `W07_6_BToC`, source as written there): added to a scratch copy of the workspace only; `swift test --filter '\.W07_6_'`: `Test run with 12 tests in 2 suites passed`. Its assumed API (`ModeCDictionaries(keywords:fallbacks:bibliotek:macros:)`, `FallbackTable(entries: [])`) exists unchanged, so it can be added as written.

## 3. Check scripts (`w07-checks/scripts/checks`, `GIKH_ROOT=` set)

| Script | Tree | Result line |
|---|---|---|
| W07.1 | workspace | `W07.1: every configured interface was read; 13 generated files hold only typealiases and forwarding members, and no struct, class, enum or actor` |
| W07.2 | scratch copy (needs `Spikes/bibliotek-{client,implicit}` in the tree), **original script** | FAILS: `…״גיך־ו״י.swift: the first code lines are [@_exported import SwiftUI; …] but config.yaml requires [@_exported import SwiftUI; @_exported import SwiftUICore; …]` — script defect, §6.1 |
| W07.2 | same scratch, **fixed script** | `W07.2: the library builds warning-free, every module has a Yiddish name and @_exported imports its frameworks, a client importing only the umbrella builds, and a .gikh with no import line can use the Yiddish stdlib names` (step 4 = the plugin's implicit import, real) |
| W07.3 | workspace | `W07.3: dictionary 2 derived from Sources/ביבליאָטעק equals the manifest, with no duplicates; the command rejects a manifest with an entry removed or two Yiddish names swapped` |
| W07.4 | workspace | `W07.4: gikh bridge --lexicon-check: every Yiddish word of the manifest and of dictionary 5 is in canonical or suggested` |
| W07.5 | workspace | `W07.5: every selected symbol is wrapped, needs no rename, or has a fallback task; gikh bridge --coverage agrees` |
| W07.6 | workspace | `W07.6: dictionary 5 is documented, loads, and its fallback tasks exist; the locked W07_6_ suite applies it in B→C` |
| W07.7 | workspace | `W07.7: gikh bridge --diff lists exactly the 5 added and 3 removed symbols; the reverse diff and the self diff are right` |

Earlier non-GUI checks (each run individually in the workspace, `GIKH_ROOT` set; W01.6, W01.8, W04.4b not run):
pass: W00.1, W00.2, W00.4 (with the nine new task files), W00.5, W00.6, W01.1, W01.2, W01.3, W01.3b, W01.5, W01.7, W01.tag, W02.0–W02.14, W02.tag, W03.0–W03.7, W03.tag, W04.0–W04.9 (W04.2 rerun after the task files existed: exit 0), W05.1–W05.6, W05.8, W05.9, W06.1–W06.6.
Fail, all expected and outside the code (final runs after the task ids: W07.1, .3–.7 in the workspace, 463 tests, W00.1, W00.4, W04.2 all pass):
- **W00.3** `lock: 32 problem(s); first: file is not locked: Tests/Fixtures/W07/Kit-v2.swiftinterface` — exactly the 32 unlocked W07 test files.
- **W00.7** `463 tests ran; scripts/test-counts/ expects exactly 396` — the W07 count is not recorded yet.
- **W01.4** `the build changed files outside .build/ in Spikes/plugin-hello` — the root package gained swift-argument-parser (BG §3.3), so SwiftPM rewrites `Package.resolved` of the three locked SwiftPM fixtures that resolve the root package: `Spikes/plugin-hello`, `Spikes/plugin-error`, `Tests/Fixtures/W04/builds/hello-package` (design-report §1 item 1 predicted this, "as in D-0019"). Needs a lock change; the regenerated files are in `tmp/w07-impl/lockchange/` (one added pin, argument-parser 1.8.2 rev 6a52f32). I restored the originals in the workspace.

After the runs: no `.build`/`.swiftpm` under `Tests/`, `scripts/`, `Spikes/` (the four `Spikes/*/.build` the W01 checks left were removed); the three `Package.resolved` are byte-identical to the base.

## 4. The real SDK (Xcode 27.2, SDK 27.2)

- **Inputs:** 24 interfaces of 12 groups (18 `.swiftinterface`, 6 Clang syntheses, ArgumentParser's file).
- **Declarations read** (`--diff` against an empty file, deprecated/unavailable excluded): Swift 4 406 symbols, Foundation 6 259 (Swift) + 12 463 (Clang, overlay included), SwiftUI 3 972 + SwiftUICore 3 282, AppKit 1 480 + 12 455, Charts 692, SwiftData 620, …, ArgumentParser 223.
- **Selection:** 845 symbols. **Wrapped 782**, unwrapped 63: 23 `no-rename-needed`, 39 `missing-words`, 1 `variadic` (`print(_:separator:terminator:)`), 0 `unsupported-feature` now. 790 dictionary-2 entries (12 modules + 778 + …; `--verify-dictionary` 790).
- **Missing words** (the translator lane; nothing added to any lexicon file): aliases antialiased backup blend bound cloud coding collision comparator coordinate database delta design display edges eo era include join maximum migration miter modifiers multi names nanosecond omitting ordinal orientation outer parsing plan preset priority quarter replacements single span splits subcommand subsequences transaction usage user weekday wrapping (`gikh bridge --missing-words` lists who uses each). Most are labels of long initializers whose full signature the apps reach through defaults (`DateComponents.init(calendar:…:yearForWeekOfYear:)`).
- **Generation:** 2 min 10 s (debug build, both `--generate` and `--generate --check`; 3 min 40 s when the machine was loaded). **Regeneration identical:** `gikh bridge --generate --check: 15 files identical`.
- **Library build:** 13 modules, 6 845 lines, builds with `-warnings-as-errors`; a fresh client package importing only `ביבליאָטעק`: `Build complete! (13.53 sec)` (real 17.7 s, includes swift-argument-parser).
- **SDK diff on real data:** `gikh bridge --diff /Library/Developer/CommandLineTools/SDKs/MacOSX27.0.sdk <Xcode SDK 27.2>` over all configured interfaces: exit 0, 181 s, **116 added, 0 removed** (e.g. `+ SwiftUI type ArrangementView`, `+ SwiftUI type ContentMarginGuide`); output `tmp/w07-impl/sdkdiff.txt`.
- **Selection method:** a subagent (in scratch) built the five apps' type-checked ASTs (`swiftc -dump-ast`) and collected every non-implicit reference to an SDK declaration outside macro expansions, then resolved each to its declaring namespace with the symbol catalogue (`--diff` dumps) and iterated with `gikh bridge --generate` until no `selectedSymbolNotFound`. Limits: names used only inside macro expansions and compiler-synthesised requirements are not seen; its report: `swiftc -typecheck -dump-ast` per app; `extract.py` collects declaration references outside macro-expansion buffers; `resolve.py` maps them to catalogue namespaces (13 ambiguous hits decided by hand); `scantypes.py` adds type names lexically; implemented requirements (`body`, `id`, `body(content:)`, `path(in:)`, `run()`, `init(configuration:)`, …) added by hand. It misses: members used only inside macro expansions (`#Predicate` bodies checked by hand), witnesses and synthesized members (added from a grep), implicit calls (`callAsFunction`, `wrappedValue`, builders), files outside `Sources/`. Not placeable: `NSRange(_:in:)` (on underscored `_NSRange`), `sin(Double)` (Darwin, not configured; CoreGraphics' `sin` selected). SYMBOLS.md names that are not public types under that name (`Context`, `ReadConfiguration`, `WriteConfiguration`, `ViewModifier.Content`, `AxisPosition`, `StackingMethod`, `ChartScrollableAxes`) were replaced by the real types. I added `Symbols BounceSymbolEffect` (§6.3).

## 5. The five apps (`tmp/w07-impl/run-apps.sh`, `typecheck.sh`)

Real tool, compiled dictionaries 2 and 5, `--project` copies, `--module`. Outputs in `tmp/w07-impl/apps/<app>/` (`b` Mode B, `c` back, `h` to-hybrid, `tc-<app>` the type-check package).

| App | Files | Byte-exact back | verify | English names left | Latin name tokens in Mode B | Name tokens | B→C `fallback` entries | Mode C type-check against ביבליאָטעק |
|---|---|---|---|---|---|---|---|---|
| cli | 7 | 7/7 | 0 problems | 0 | 0 | 1 008 | 7 | 1 error |
| swiftui | 8 | 8/8 | 0 problems | 0 | 0 | 1 315 | 19 | 1 error |
| charts | 8 | 8/8 | 0 problems | 0 | 0 | 1 492 | 21 | 6 errors |
| swiftdata | 10 | 10/10 | 0 problems | 0 | 0 | 1 225 | 56 | 11 errors |
| viewer | 9 | 9/9 | 0 problems | 0 | 0 | 1 575 | 10 | 3 errors |

- **English names:** W06 left 10 (all `set`); now **0**: `Swift.Set`, `Binding.init(get:set:)` and `setAttributedString(_:)` have `senses` in the selection and A→B finds the entries. `to-yiddish` reports "0 names stay English; untranslated words: none" for every app, and the to-hybrid maps have no `name`/`fallback`/`module` token with a Latin letter.
- **Symbols:** the apps use 845 framework symbols (the AST extraction); 782 are wrapped, 23 need no rename, 39 wait for words, 1 is variadic.
- **Mode C type-check** (a real `swift build` of the to-hybrid Mode C plus `_GikhImplicitImports.swift` against the `ביבליאָטעק` product; never run). It does **not** fully type-check yet for any app; cli and swiftui are down to one error each. Every remaining error, with its cause (W09's input):

| App | Place (.gikh) | Error | Cause |
|---|---|---|---|
| cli | TextTool:5:97 | extra arguments in call | `CommandConfiguration.init(commandName:…:aliases:)` unwrapped: words usage, display, subcommand, names, aliases missing |
| swiftui | Models:59:25 | incorrect argument label, have `אײַדי:…` expected `id:…` | the `id` requirement fallback renames the property to `id`, so the memberwise initializer's label becomes English while the call stays Yiddish (a requirement-fallback consequence for B→C) |
| charts | Models:5:107, 6:72 | `״אינדעקס` "defined in extension of protocol 'Collection' and cannot be referenced from a 'where' clause"; `Self.AllCases.Index?` conversion | an associated-type alias in a protocol extension cannot be used in a `where` clause (new fallback case of `requirement`/associated types) |
| charts | Models:86:115–147 | extra arguments / missing `פֿון` / `.טאָג` | `Calendar.date(byAdding:value:to:wrappingComponents:)` unwrapped (word `wrapping`) |
| charts | Models:96:55 | `Self.Element` has no subscripts | follows from the two above (same generic extension) |
| swiftdata | LibraryStore:20:79, 45:67 | ambiguous use of `init` | wrapper overloads ambiguous with each other for that call (overloads of one Yiddish signature whose original disambiguation depends on `@_disfavoredOverload`/defaults) — to analyse in W09 |
| swiftdata | LibraryStore:35:92, 37:58 | extra arguments; labels `פֿאַר:קאָנפֿיגוראַציעס:` vs `for:configurations:` | `ModelConfiguration.init(…cloudKitDatabase:)`, `ModelContainer.init(for:migrationPlan:configurations:)` unwrapped (words cloud, database, migration, plan) |
| swiftdata | LibraryStore:39:148, 49:125, SummaryView:35:111 | cannot find `טעות` | the implicit `error` of a `catch` block is translated by A→B; B→C must write it in English (a new fallback class, §8) |
| swiftdata | LibraryStore:49:13 | cannot find `דרוקן` | `print` is a `variadic` fallback; B→C does not yet write variadic fallbacks in English |
| swiftdata | SampleData:31 | missing `strategy` / extra arguments | `DateComponents.init(calendar:…)` unwrapped (era, nanosecond, weekday, ordinal, quarter) |
| swiftdata | SummaryView:31:10 | `some View` has no member `אויפֿגאַבע` | `View.task(name:priority:file:line:_:)` unwrapped (word `priority`) |
| viewer | KeywordList:9:14, 9:65 | `String` has no member `צעשפּאַלטן`; key path | `Collection.split(maxSplits:omittingEmptySubsequences:whereSeparator:)` unwrapped (splits, omitting, subsequences) |
| viewer | KeywordList:17:47 | ambiguous `init(אינהאַלטן־פֿונעם:קאָדירונג:)` | `String.init(contentsOf:encoding:)` overloads ambiguous through the wrappers — to analyse in W09 |

So what is missing for a full type-check: the lexicon words named in the table (translator lane), B→C writing the `variadic` fallback and the implicit `error`/`newValue`-style names, a B→C rule for the memberwise-initializer label of a requirement-fallback property, and two overload ambiguities to analyse.

## 6. What is wrong in a script, test, fixture or the design

1. **W07.2.sh line 259** (script defect, proven): `expect = ["@_exported import " + x for x in g["modules"]]` requires `@_exported import SwiftUICore`, which the compiler rejects ("module 'SwiftUICore' is an implementation detail of 'SwiftUI'; import 'SwiftUI' instead"; its interface says `-public-module-name SwiftUI`). Replacement: line 259 becomes `expect = ["@_exported import " + x for x in g["modules"] if importable(x, g["modules"])]` plus a 23-line helper before `rows = []` that reads `-public-module-name` from each configured SDK interface (`tmp/w07-impl/scriptfix/W07.2.sh`, diff `W07.2.diff`). Proof: on the scratch copy the fixed script passes (line in §3); the original fails only there. BG §4/§7.4 ("each is `@_exported import`ed") needs the same exception (done in §18 item 7).
2. **BG §16.1 item 6 vs the locked W04 test**: the design makes `FallbackTable.builtIn` the manifest's requirement fallbacks, but `W04_2_Fallbacks.emptyTablesAndTheProjectFileName` (line 103) asserts `FallbackTable.builtIn.entries.isEmpty`. I kept `builtIn` empty and added `CompiledBibliotek.fallbacks` + `FallbackTable.mergedWithBibliotek` (§18 item 11). The test is right as a W04 test; the design wording should change.
3. **W07.2.sh's client "first non-generic type" may be a protocol** (`_ = ״סימבאָל־עפֿעקט.self` → ExistentialAny warning, an error with `.treatAllWarnings(as: .error)`). Not a failure now (I selected `Symbols.BounceSymbolEffect`, a type the apps reach through `.bounce`, which sorts first), but the script would fail for any group whose first type entry is a protocol. Suggested fix for its author: skip entries whose type is a protocol (or use only the fixed framework table).
4. **BG §7.4** "the group's interfaces' imports": `import SwiftUICore` from AppKit's interface is also rejected; settled by importing a group's first module (§18 item 7).
5. **BG §6.3 / §7.2 attribute lists** are not enough for the real SDK: `@_semantics("swiftui.requires_constant_range")`, SwiftUI's `Range<Int>` initializers, result builders, property wrappers on properties, `@warn_unqualified_access` (§18 items 8, 16).
6. **The Clang synthesis includes the Swift overlay** (BG §3.2 did not say so): without deduplication every Foundation overlay member would be wrapped twice ("invalid redeclaration"). Settled by shape keys (§18 item 2).
7. **BG §16.1 item 3** says `gikh compile` "always links ביבליאטעק"; W04's `gikh compile` does not link it. I did not add the implicit-import file to `gikh compile` (it would break W01.5/W04.7's hello, which do not have the library); a follow-up must decide how `gikh compile` finds the built library.

## 7. Choices the design and tests did not settle (for DECISIONS.md)

1. **Parse diagnostics:** inside a member → that member `unsupported-feature`; anywhere else → `interfaceDoesNotParse`. Alt: fail on any diagnostic (Foundation's `@abi` would stop generation); skip silently. Reason: the test (`public struct {`) and BG §3.2 both hold.
2. **`#if` evaluation** as §18 item 1. Alt: always the first clause (wrong for `#if !$Embedded`); read both (duplicates). Reason: the clause the building compiler takes.
3. **Deduplication by shape** across interfaces (§18 item 2). Alt: drop one interface kind per module (would lose Clang-only overloads or need special cases).
4. **Attributes on types are not validated; type aliases copy `@available`.** Alt: apply the member lists (would skip types for `@frozen`… no gain).
5. **Modifiers:** dropped `weak unowned lazy indirect nonisolated(unsafe)`, `internal(set)` etc. make read-only, unknown → unsupported.
6. **`@available(swift, deprecated: V ≤ 6)`** → `deprecated`.
7. **SwiftUICore not imported; other groups' modules imported as their group's first module** (§18 item 7). Alt: import every module (does not compile).
8. **Constant-range overloads unsupported** (§18 item 8). Alt: an exclusion list in the config (format change); design-report decision 28 anticipated an exclusion.
9. **Reserved words as parameter names are backticked.**
10. **New `UnwrappedReason.keywordWord`** ("keyword-word", fallback `untranslated`): a wrapper name equal to another keyword's word or variant is never generated (how the rule "wrapper names are never a keyword's word" is ensured; the check covers base names and labels, with the keyword table taken from the lexicon's `keyword: true` entries and their variants). None occurs with today's selection. Alt: fail generation; silently write it.
11. **Result builders and property wrappers dropped, `@warn_unqualified_access` copied** (§18 item 16).
12. **`FallbackTable.builtIn` stays empty;** compiled requirement fallbacks merged in front of a project's file, which may restate them (§6 item 2). Alt: duplicates as errors (would break W04's fixtures, which list `״בליק גוף`).
13. **`gikh bridge --missing-words` line format:** `word<TAB>usedBy; usedBy…[<TAB>senses: a, b]`; `--generate` prints the same lines prefixed `missing word:` (from the manifest, so the interfaces are read once).
14. **`--verify-dictionary` order** (§18 item 17); **`--diff --module`** config fallback (§18 item 14); **re-export import order** = the group's list (§18 item 15).
15. **`--lexicon` drops dictionaries 2 and 5 in A↔B** (§18 item 19). Found by W06.2–W06.4, which failed (project dictionary changed) until this.
16. **`gikh implicit-imports <file>`** is the plugin's command (a new CLI subcommand); `gikh verify` keeps W05's dictionaries.
17. **Dictionary 5 content:** `arguments: english` also for `Attribute(_:)`, `Query(sort:)`, `Relationship(deleteRule:inverse:)` (macro implementations read their arguments as syntax, E14); `@main` as an entry (§18 item 18).
18. **Selection additions:** `Symbols BounceSymbolEffect` (W07.2 client, §6 item 3).

## 8. The fallback tasks (created, ids from the orchestrator)

Ten `kind = "fallback"` task files, waypoint W11, status open, priority 2, from `tasks/TEMPLATE.md`; `GIKH_ROOT=$PWD bash scripts/checks/W00.4.sh`: `task files valid; validator self-test passed`. Each says what stays English, why (design-report §5 experiment) and its acceptance criteria.

| File | Class | Used by |
|---|---|---|
| `tasks/0092-fallback-requirement.md` | requirement (incl. the memberwise-init `id` label case of §5) | config.yaml, manifest, `CompiledBibliotek.fallbacks` |
| `tasks/0093-fallback-override.md` | override | config.yaml, manifest |
| `tasks/0094-fallback-enum-case-pattern.md` | enum-case-pattern | config.yaml, manifest |
| `tasks/0095-fallback-variadic.md` | variadic (`print`; swiftdata error) | config.yaml, manifest |
| `tasks/0096-fallback-untranslated.md` | untranslated (missing/ambiguous/keyword words) | config.yaml, manifest |
| `tasks/0097-fallback-unsupported.md` | unsupported (constant-range initializers, `@_lifetime`, …) | config.yaml |
| `tasks/0098-fallback-macro.md` | macro (dictionary 5, incl. `@main`) | macros-and-selectors.yaml |
| `tasks/0099-fallback-selector.md` | selector (dictionary 5) | none yet (no selector entry) |
| `tasks/0100-fallback-macro-argument.md` | macro-argument (`#Predicate`) | macros-and-selectors.yaml |
| `tasks/0103-fallback-keyword-word.md` | the new reason `keyword-word` (class `untranslated`, §7 item 10) | none today |

Proposed, not created (a class the design does not have): **implicit names** — compiler-implicit names (`error` in `catch`, `newValue`/`oldValue`) are translated by A→B and must be written in English by B→C (swiftdata: three `טעות` errors). Acceptance: B→C writes them in English with `fallback` map entries; those errors gone.

## 9. Known limits

- No app's Mode C fully type-checks yet (§5); cli and swiftui have one error each.
- `gikh compile` does not link ביבליאטעק and so does not add the implicit import (§6 item 7).
- B→C applies requirement fallbacks (W04 rule, now fed by the manifest) and dictionary 5; the `override`, `enum-case-pattern`, `variadic` contexts are recorded in the manifest (`fallbackContexts`) but not yet applied by B→C.
- Generation reads every interface with a debug swift-syntax: about 2 minutes per `--generate`/`--check`; `swift-synthesize-interface` runs every time (Clang outputs are not cached).
- The three `Package.resolved` of locked SwiftPM fixtures need the lock change (§3, W01.4).

## 10. What W08 and W09 need to know

- **W08:** `gikh scan --format yaml` must carry `senses` keys over (7 items use them) and should reproduce the AST-derived selection (845 items) — `tmp/w07-impl/sel/` holds the extraction scripts. W08.4 is `gikh bridge --generate --check` (identical today). `bibliotek/config.yaml` exists with 12 groups. Namespaces follow the declaring module's group (`CoreFoundation` CGFloat → `Foundation.CGFloat`).
- **W09:** the remaining Mode C errors of §5 are the work list; apps depend on the `ביבליאָטעק` product so the plugin adds `_GikhImplicitImports.swift`; `@main` is handled by dictionary 5. `tmp/w07-impl/typecheck.sh <app>` is the quick type-check loop.

## 11. The lock change for three `Package.resolved` files (for the orchestrator)

**Why the root package needs swift-argument-parser.** The ArgumentParser group's wrapper module
(`״אַרגומענט־צעגלידערער`, BG §4, §8.3) `@_exported import`s ArgumentParser and forwards to it, so the
target must depend on the `ArgumentParser` product; ביבליאטעק is part of the root package (W00.1 builds
it, W07.2 checks its targets against the manifest), so the root package gets the dependency, as a URL
pin (BG §3.3: a path dependency fails `-warnings-as-errors` on ArgumentParser's own deprecations, E4).
A design without it was possible only by dropping the ArgumentParser group (the cli example's
`ParsableCommand`, `@Option`, `@Argument` would then have no Yiddish names) or by moving ביבליאטעק into a
separate package (BG §8.3 and W07.2 assume the root package). Consequence: every locked SwiftPM fixture
that resolves the root package by path gets one more pin.

**The change** (each file gains exactly this pin, 9 lines, before the swift-syntax pin; nothing else
changes; diffs in `tmp/w07-impl/lockchange/{plugin-hello,plugin-error,hello-package}.diff`):

```
>       "identity" : "swift-argument-parser",
>       "kind" : "remoteSourceControl",
>       "location" : "https://github.com/apple/swift-argument-parser.git",
>       "state" : {
>         "revision" : "6a52f3251125d74daf04fcbd5e6f08a75d074382",
>         "version" : "1.8.2"
>       }
>     },
>     {
```

| File | SHA-256 before (locked) | SHA-256 after (`tmp/w07-impl/lockchange/<path>`) |
|---|---|---|
| `Spikes/plugin-hello/Package.resolved` | `af69df404228a9ea601a1a3a433b9361db728572d649770fb1e55719357d99da` | `6baa75ae5fdd6c9ca17369a5610f54b689e4f6db56d3cd97fdb89ac53c15bfd5` |
| `Spikes/plugin-error/Package.resolved` | `c696d6d63238b1258015b0c6b39a4cb533becb88fa5f2204dc88e178e7b84fc1` | `3d2523c9c3e6a56dd179fbd2ad5f74fdcff63dbd8d188b79b2298d9b0c8a3bda` |
| `Tests/Fixtures/W04/builds/hello-package/Package.resolved` | `539250bbecf00c4222507ca8f6fe23c365e0094c1e0d6c2c59083e678e68555f` | `652f2274607cc6e3d2255fad8165c7c28d249088f0c0c5ecc6ff1a54bf6bcff3` |

**Proof** (the three new files put in place in the workspace, then the originals restored):
- `W01.4 exit 0 : plugin-hello built from one .gikh, printed exactly expected-output.txt, and left the tree unchanged`
- `W01.5 exit 0 : gikh compile produced an executable that printed exactly expected-output.txt; nothing left beside the source`
- `W01.7 exit 0 : both builds failed and named the .gikh file and line of the deliberate error`
- `W04.4 exit 0 : the Mode B hello printed exactly expected-output.txt through swift build (no new warnings) and gikh compile; nothing left behind`
- `W04.6 exit 0 : all five fixture builds behaved as required and left every file outside .build/ unchanged`
- `W05.3 exit 0 : all four W04 build fixtures round-trip byte for byte through the real tool`
- After those builds all three files are byte-identical to the regenerated ones (SwiftPM did not rewrite them).
- **Deterministic:** `Package.resolved` of `Spikes/plugin-hello` deleted and `swift package resolve` run again: identical bytes.
- Afterwards the originals were restored (byte-identical to the base) and every `.build`/`.swiftpm` under `Tests/`, `scripts/`, `Spikes/` removed.

## 12. Correction after the review (2026-11-29, task 0105)

§5 above is wrong in two ways, found by the independent review (`evidence/W07/review.md`, F1b, F2–F4):

1. **The error counts were measured wrongly.** `typecheck.sh` ran `swift build`, which stops at the first
   file that fails, so "cli 1, swiftui 1, charts 6, swiftdata 11, viewer 3" counted only one file per app.
   Type-checking every file as the primary file (the reviewer's `tcpf.sh`) gave **158** errors at the W07
   head: cli 51, swiftui 29, charts 34, swiftdata 23, viewer 21.
2. **26 of those 158 were caused by the wrappers themselves** (25 ambiguous initializer calls: label-free
   wrappers tying with their originals, and six Foundation wrappers written twice; one read-only
   `Dictionary[_:default:]` wrapper), and three more by the missing `FileDocument.ReadConfiguration`,
   `WriteConfiguration` and `NSViewRepresentable.Context` wrappers. "No error is caused by a wrapper" was not
   checked and was not true.

After task 0105 (D-0057, D-0058; `evidence/W07/0105-implementation-report.md`), measured the same way
(every file type-checked, `tmp/t0105-impl/apps/tcpf.sh`): **152** errors, cli 46, swiftui 31, charts 40,
swiftdata 19, viewer 16. None is an ambiguity, a duplicate, a lost setter, a missing protocol alias or a
compiler crash. By cause: 76 missing wrappers (lexicon words or symbols not selected), 19 overloads not
wrapped because their original is itself `@_disfavoredOverload` (D-0057 item 1), 16 requirement and
associated-type fallbacks, 15 variadic `print`, 9 implicit names, 6 the compiler's `subscript(keyPath:)` with
a translated label, 4 Darwin `sin(Double)`, 2 `@escaping` written in Yiddish, 2 type checker gave up, 1
tuple-element key path, 1 enum-case pattern, 1 `NSRange(_:in:)`. The full list is in
`0105-implementation-report.md` §5.

**Addendum (2026-11-30, task 0108, D-0061).** With each wrapper module built in its interfaces' language mode
and `@_disfavoredOverload` mirroring the original (the 62 disfavored originals that need a Yiddish label wrapped
again), measured the same way: **134** errors, cli 45, swiftui 22, charts 37, swiftdata 17, viewer 13. None from
an ambiguity, a Sendable/concurrency difference, a duplicate, a lost setter, a missing alias or a crash; none
from a disfavored original (the 19 of task 0105 are gone). By cause: 74 missing wrappers (lexicon words or not
selected, one of them a "failed to produce diagnostic" in a chain with an unwrapped `strokeBorder`), 17
requirement and associated-type fallbacks, 15 variadic `print`, 9 implicit names, 6 `subscript(keyPath:)` with a
translated label, 4 type checker gave up (two of them new, the known cost of D-0062 item 4), 4 Darwin `sin`, 2
`@escaping` in Yiddish, 1 tuple key path, 1 enum-case pattern, 1 `NSRange(_:in:)`. List:
`0108-implementation-report.md` §5.

VERDICT: DONE — 463 tests pass; remaining: the reviewed lock change of three Package.resolved files (§11, proven), the checks author's fix of W07.2.sh line 259 (proven, tmp/w07-impl/scriptfix/), locking the W07 tests and recording the count (W00.3, W00.7); the five apps' Mode C compile errors (§5) are W09's input
