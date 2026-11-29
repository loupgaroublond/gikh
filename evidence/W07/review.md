# W07 independent review

Reviewer: reviewer-w07 (independent; did none of the W07 work). Workspace `.worktrees/w07-review` at `2897f68f`.
Scratch: `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/w07-review/`.

**Summary.** Everything the waypoint's scripts check holds: the build, the 527 tests, all seven W07 checks, provenance, byte-identical regeneration, the selection numbers, the words, the interface diff, the apps' A→B→A round trip with no English left in Mode B. Structurally the library is renames only. But no check ever *calls* a wrapper, and calling them shows that the library is not yet usable: importing ביבליאָטעק makes `Text("a")`, `Spacer()`, `HStack { }` and other initializer calls ambiguous (87 initializer wrappers can be called without a Yiddish label), in English as well as Yiddish (F2); six Foundation wrappers are emitted twice (F3); the `Dictionary[_:default:]` wrapper is read-only (F4). Three type names the viewer uses have neither wrapper nor fallback (F1). The implementation report's "22 Mode C errors, cli and swiftui down to one each" counted only the first failing file per app; the real figure is 158 (F1b), 26 of them caused by F2–F4.

## What I ran and saw

Toolchain: Xcode 27.2 (27B52), Swift 6.4.2, macOS 27.0 SDK. Logs in the scratch directory.

| Run | Result |
|---|---|
| `swift build --build-tests -Xswiftc -warnings-as-errors` | exit 0, 0 warnings (all 13 ביבליאָטעק targets built) |
| `swift test -Xswiftc -warnings-as-errors` | 527 tests in 61 suites pass; no `.disabled`, `withKnownIssue`, `XCTSkip` or conditional enablement anywhere in `Tests/GikhCoreTests` |
| `shasum -c evidence/W07/tests-before-lock.sha256` | 32 of 32 OK |
| commit order | `ba352be` tests and fixtures, `ecdf008` lock, then `74078a4`/`c304603` checks, `95e0bef` implementation: tests precede the implementation |
| `shasum -c evidence/W07/check-scripts-after-real-run.sha256` | 14 of 14 OK; against `check-scripts-before-implementation.sha256` only `W07.2.sh` differs |
| `W07.1.sh` | PASS (2 min 14 s): 782 wrapped, 63 unwrapped (23/39/1), 12 modules, 24 interfaces; 13 files only imports, typealiases, forwarding members |
| `W07.2.sh` | PASS (49 s): 12 wrapper modules, client through the umbrella, 20 re-exports, 21 protocol candidates skipped, implicit-import fixture builds and runs |
| `W07.3.sh` | PASS: derived dictionary 2 equals the manifest (794 entries incl. modules) |
| `W07.4.sh` | PASS: 573 distinct words in 804 entries, 0 missing |
| `W07.5.sh` (as the orchestrator ran it, no `.mode-a` in the tree) | PASS, but prints `NOTICE: .mode-a does not exist ...; the provisional cross-check against SYMBOLS.md is skipped` |
| `W07.5.sh` with `GIKH_MODE_A_DIR=<main checkout>/.mode-a` | **FAIL**: `15 type names that the examples' SYMBOLS.md files list are not in bibliotek/selection.yaml` (see finding F1) |
| `W07.6.sh` | PASS: 8 W07_6 tests; dictionary 5 = 10 macros, 0 selectors |
| `W07.7.sh` | PASS: 4 W07_7 tests; 5 added, 3 removed |

No `.build`/`.swiftpm` was left under `Tests/`, `scripts/`, `Spikes/`.

### W07.2.sh, changed after the implementation

The pre-implementation version was never committed (the only commit of the file is `74078a4`, already the corrected one), so I judged the change from `checks-first-run-fix-report.md` and the current script. Two changes:
1. A group module is left out of the required `@_exported import` lines only when its own SDK interface header says `-public-module-name P` with P another module of the same group (`W07.2.sh:238-270`, `298-304`). Unreadable interface, missing header, P outside the group, P itself hidden, or a group left with no import: each a hard failure. Today this skips exactly one module, SwiftUICore (the compiler refuses `import SwiftUICore`: "an implementation detail of SwiftUI"). The rule is exact and comes from the SDK, not from the generator. Legitimate.
2. The client's "one Yiddish type per module" may skip a candidate only when `_ = Y.self` gives the diagnostic "must be written 'any'" (a protocol with associated types); any other diagnostic fails naming the type. Legitimate: that diagnostic is the language's, not the wrapper's.
Neither change loosens what is proved: every module of every config group (except the SDK-hidden one, which its public module re-exports) must be `@_exported import`ed in config order, and the umbrella must be exactly the list of all wrapper modules. What the script does not prove is that config lists every framework the examples import; that is W07.1's "the 12 example frameworks are all among the manifest inputs", itself taken from a fixed list in the script. I checked the apps' imports directly (`grep import` over `.mode-a/*/Sources`): AppKit, ArgumentParser, Charts, Foundation, Observation, SwiftData, SwiftUI, UniformTypeIdentifiers, all configured groups.

What neither W07.2 nor any other check does is **call** a single wrapper from client code: the client only writes `_ = Y.self` per module. That gap is where findings F2 and F3 below live.

## Further runs

| Run | Result |
|---|---|
| `gikh bridge --generate --check` (second run, after W07.1's) | exit 0, `15 files identical (782 wrapped, 63 unwrapped (23 no-rename-needed, 39 missing-words, 1 variadic); 12 modules, 24 interfaces)`: regeneration byte-identical twice |
| `gikh bridge --missing-words` | exit 0, 46 lines. Spot-check of 12 words (backup, splits, maximum, priority, design, edges, include, modifiers, plan, user, display, usage): none is in canonical or suggested (nor in candidates): real gaps |
| `gikh bridge --diff` on real interfaces (Charts arm64e vs x86_64) | exit 0, one line `- Swift.Float16 type PrimitivePlottable`, which is exactly the textual difference (`extension Swift::Float16 : Charts::PrimitivePlottableProtocol` only in arm64e) |
| my own word check of all 804 manifest + dictionary-5 names (own YAML read and word split) | 0 words outside canonical/suggested; 0 words that exist only in `candidates.yaml`; 26 names/labels that are a keyword's word, each for the same English keyword spelling (`default`→`געוויינטלעך`, `as`, `for`, `in`, `where`, `get`/`set`, `some`, `none`, `right`, `prefix`), which D-0056 item 10 allows (`BibliotekGenerating.swift:56`: only another keyword's word is refused) |
| my own renames-only scanner (`scan/scan.py`) over the 13 generated files | 55 imports, 221 typealiases, 33 nested typealiases, 337 funcs, 130 inits, 245 vars, 1 subscript; no stored property, no `let`, no control flow, no `willSet`/`didSet`, every accessor body `self.x`/`Self.x`/`.x` or `… = newValue`, every call passes exactly its parameters in order (`&` never needed); parameter-level result builders (`@SwiftUICore.ContentBuilder`, `@TabContentBuilder<V>` …) are kept, so trailing-closure builder syntax still works through the Yiddish name |
| apps A→B→A (`apps/run.sh`, real tool, copies of `.mode-a`) | cli 7/7, swiftui 8/8, charts 8/8, swiftdata 10/10, viewer 9/9 byte-exact; `gikh verify` 0 problems for each; to-hybrid exit 0 |
| my own Latin-token scan of Mode B (`apps/latin.py`) | rule: comments and string/regex literal text skipped, code inside `\(…)` scanned, numeric literals skipped (`0x00A1` etc.), everything else with `[A-Za-z]` reported. 0 English names; the only hits are a regex literal's text (`cli PageFetcher.gikh:54`, `#/(?s)<(script|style)…/#`) and five hex literals after a bidi isolate (`viewer SyntaxHighlighter.gikh:318-322`). SF Symbol names are string text |
| Mode C type-check of all five apps, every file as primary (`apps/tcpf.sh`, `swift-frontend -typecheck` with the SDK macro plugins, against the review workspace's built modules) | **cli 51, swiftui 29, charts 34, swiftdata 23, viewer 21 distinct errors = 158**, not the 22 the implementation report gives (finding F1b) |
| the deferred test `W07_6_BToC` (extracted verbatim from `tests-amendment-report.md`, added to a scratch copy) | compiles with `-warnings-as-errors` unchanged (the assumed `ModeCDictionaries(keywords:fallbacks:bibliotek:macros:)` exists, `ModeC.swift:18`) and its 4 tests pass |

### Tamper experiments (scratch copy of the tree, `tamper.sh`; the tree restored before each)

| Check | Tamper | Result |
|---|---|---|
| W07.1 | a `public struct` with a stored property and a mutating method appended to `״גיך.swift` | exit 1: `gikh bridge --generate --check failed` |
| W07.1 (`--forms` alone) | a file whose "forwarding" bodies are `self.append(self[0])`, `self.advanced(by: x > 0 ? x * 2 : x)`, and a getter running a `for` loop in a closure | **exit 0, `1 files: only imports, type aliases and forwarding members`** (finding F6) |
| W07.2 | the Charts wrapper removed from the umbrella's re-exports | exit 1, names the umbrella's code lines |
| W07.3 | one manifest Yiddish signature changed | exit 1: `gikh bridge --verify-dictionary failed` |
| W07.4 | a manifest name changed to `מיטל־middle` | **exit 0** (finding F7: Latin letters are "not words", so nothing checks them) |
| W07.5 | `tasks/0096-*.md` (untranslated) deleted | exit 1: `39 selected symbols or fallback classes are not covered` |
| W07.6 | one dictionary-5 task id changed to `0001` | exit 1: `1 problems in bibliotek/macros-and-selectors.yaml` |
| W07.7 | a function appended to `Tests/Fixtures/W07/Kit-v2.swiftinterface` | exit 1: the W07_7 tests fail |

## Findings so far (details and reproductions; severities final at the end)

**F1 (should-fix). W07.5's cross-check with the examples was never run, and fails when run.** In every recorded run `.mode-a` was absent from the tree, so step 2 printed a NOTICE and was skipped (the orchestrator's log shows only `PASS`). With `GIKH_MODE_A_DIR` pointing at the real `.mode-a`: exit 1, `15 type names that the examples' SYMBOLS.md files list are not in bibliotek/selection.yaml`. Most are false alarms of the rule (`W07.5.sh:317-326`): the apps' own types or generic parameters (Author, Book, FileNode, Pane, TokenKind, WeatherStore, T, Content, Root) and nicknames for selected types (AxisPosition = AxisMarkPosition, StackingMethod = MarkStackingMethod; `ChartScrollableAxes` is not a type). But three are **real gaps**: `ReadConfiguration`, `WriteConfiguration` (the `FileDocument` member type aliases) and `Context` (`NSViewRepresentable.Context`) are written exactly so in the viewer's Mode A (`SourceDocument.swift:20,28`, `SourceTextView.swift`), A→B translates them, and there is neither a wrapper nor a fallback: Mode C fails with `cannot find type '״לײענען־קאָנפֿיגוראַציע' in scope` (and `״שרײַבן־קאָנפֿיגוראַציע`, `״קאָנטעקסט` twice). The implementer "replaced [them] by the real types" (`implementation-report.md` §4), which the apps do not spell. So W07.5 is not met for these three symbols, and the check that would have said so never ran. Fix: select the three nested aliases (or give them a fallback), and fix the rule (or bring the W08 `gikh scan` step forward) so that W07.5 runs and passes on the real `.mode-a`.

**F1b (must-fix in the evidence). The Mode C error counts in `implementation-report.md` §5 are wrong.** The implementer's `typecheck.sh` runs `swift build`, whose build system stops at the first file that fails; their own `tc-cli/build.log` shows only `TextTool.swift` compiled to an error. The same Mode C (byte-identical to mine apart from paths) gives 51 distinct errors for cli and 29 for swiftui when every file is type-checked, 158 in all. "cli and swiftui are down to one error each" is not true. Classification is below (section "The five apps").

**F2 (must-fix). Importing ביבליאָטעק makes ordinary SwiftUI calls ambiguous, in English and in Yiddish.** With only `import ביבליאָטעק`, each of `Text("a")`, `Spacer()`, `Capsule()`, `HStack { Text("a") }`, `VStack { … }`, `List { … }`, `Button("a") { }` fails with `error: ambiguous use of 'init'` (probe: scratch `probe/one.swift`, `swiftc -typecheck -I .build/out/Products/Debug`); the note names the original in SwiftUI and the wrapper, e.g. `״גיך־ו״י.swift:2018` (`Spacer.init(מינימום־לענג minLength: CGFloat? = nil)`). Cause: an initializer wrapper whose labelled parameters all have defaults (or end in a closure that can be written as a trailing closure), and whose unlabelled ones are the same as the original's, has the original's call shape once the labels are left out; the type checker cannot rank two identical candidates. My scan (`scan/amb.py`) finds 250 wrappers callable without writing any Yiddish label, 87 of them initializers (base name `init`, so they collide; a function with a different Yiddish base name does not). This is the opposite of renames-only: adding the library changes the meaning of existing code (it stops compiling). It hides behind W09 because no check calls a wrapper. A fix that keeps renames-only: mark every forwarding wrapper `@_disfavoredOverload` (verified in `probe/fix.swift`: `Text("a")`, `Text("b", טאַבעלע: "t")`, `Spacer()`, `Spacer(מינימום־לענג: 3)` all type-check); it needs a decision because BG §11 lists the attributes a wrapper may carry.

**F3 (must-fix). Six wrappers are generated twice, so every call to them is ambiguous.** `Sources/ביבליאָטעק/״יסוד/״יסוד.swift:1195/1207` `URL.init(טעקע־ור״ל־מיט־וועג:)`, `:1219/1231` `URL.init(טעקע־ור״ל־מיט־וועג:איז־אָרדנער:)`, `:1243/1250` `URL.init?(שטריקל:)`, `:302/309` `Data.init(אינהאַלטן־פֿונעם:אָפּציעס:)`, `:1395/1402` `String.init(אינהאַלטן־פֿונעם:קאָדירונג:)`, `:1409/1416` `String.init?(דאַטן:קאָדירונג:)`. Each pair differs only in `__shared Foundation::URL` vs `Foundation.URL` (the Swift interface and the Clang interface of Foundation). `URL(טעקע־ור״ל־מיט־וועג: p)` → `error: ambiguous use of 'init(טעקע־ור״ל־מיט־וועג:)'` (`probe/url.swift`); the cli app hits it 4 times. Cause: the cross-interface de-duplication key (D-0056 item 3, `Sources/GikhCore/InterfaceReading.swift:800-804`, `normalize` at `:808`) removes module qualification but not the ownership specifiers `__shared`/`__owned`. W07.3 misses it because the derivation accepts a repeated identical mapping silently (`BibliotekForms.swift`, `add`: `if let i = index[key] … return`). Scan: `scan/dups.py`, 6 groups, all in Foundation.

**F4 (must-fix). A wrapper drops the setter (`_modify`) of `Dictionary.subscript(_:default:)`.** `״גיך.swift:341-347` declares only `get`; the stdlib has `get` and `_modify` (Swift interface line 7866-7870). `d["a", געוויינטלעך: 0] += 1` → `error: left side of mutating operator isn't mutable: subscript is get-only` (`probe/sub.swift`). The cli app does exactly this (`TextStatistics.swift:72`, `result[item, default: 0] += 1`). Changed mutability: not a rename. The wrapper should forward `set` (or be left unwrapped with a fallback) when the original is mutable through `_modify`/`unsafeMutableAddress`.

**F5 (should-fix). Five CoreGraphics wrappers have type `Double` where the original has `CGFloat`.** `swift-synthesize-interface` prints the Clang struct fields of `CGPoint`/`CGSize` as `Swift.Double` (`cf-clang.txt:1780-1784`), and the generator copies that: `״יסוד.swift:158` `var איקס: Swift.Double` forwards `self.x` (a `CGFloat`) through the implicit CGFloat⇄Double conversion. `let b: CGFloat.Type = type(of: p.איקס)` → `error: cannot convert value of type 'Double.Type' to specified type 'CGFloat.Type'` (`probe/cg.swift`). Affected: `CGPoint.x`, `CGSize.width`, `CGSize.height` and the two initializers `CGPoint(איקס:איגרעק:)`, `CGSize(ברײט:הײך:)` (these forward to the real `Double` overloads, so only the vars change a type). The implicit conversion hides most effects; still a changed type.

**F6 (should-fix). `gikh bridge --forms` does not check that a forwarding call passes the wrapper's own parameters.** It accepts any single call to `self.<name>(…)` whatever the arguments: a file with `self.append(self[0])`, `self.advanced(by: x > 0 ? x * 2 : x)` and a getter running a `for` loop inside a closure passes (`forms-t/t.swift`, exit 0). `BibliotekForms.swift:154-161` reads only the labels. Today the generated sources are fine (my scanner checked every argument list), and `--generate --check` guards edits, so this is a weak backstop rather than a hole in W07.1; W07.1's "only forwarding members" rests on the generator's code, not on the form check.

**F7 (should-fix). Nothing rejects Latin letters in a generated name.** A manifest name changed to `מיטל־middle` passes W07.4 (`LexiconCheck.yiddishWords`: "Latin letters … are not words", `LexiconCheck.swift:19-28`). No generated name contains Latin today (my scan: only the reserved `subscript`), so W07.4 holds, but a check that "Mode B is 100% Yiddish" for dictionary 2 would need a Latin-letter refusal in `--lexicon-check` or W07.4.sh.

**F8 (should-fix). W07.6's "applied by B→C in fixtures" rests on a test that is not on the branch.** The eight locked `W07_6_` tests load, merge and reject dictionary 5; none runs B→C. W07.6.sh's pass line ("the locked W07_6_ suite applies it in B→C") overstates what ran. The deferred test does exist (`tests-amendment-report.md`), I ran it unchanged in a scratch copy and its 4 tests pass (B→C output lines, the seven `module`/`fallback` source-map entries, C→B byte-exact after fmt). The apps confirm it on real code: `@State`, `@Model`, `@Query`, `@Observable`, `@main`, `#Predicate` … appear in English in Mode C and the `.gikhmap` files carry `fallback` rows. Lock and commit the deferred test (and have W07.6.sh run it) to make the exit check rest on evidence.

**F9 (note). SwiftUI's constant-range initializers are recognised by group name and parameter type** (`InterfaceReading.swift:903-908`); the SDK marks them `@_semantics("swiftui.requires_constant_range")` (SwiftUICore interface line 22304). Keying on the attribute is exact and survives a rename of the group.

**F10 (note). SDK and host assumptions.** `config.yaml` names `arm64e-apple-macos` interfaces and the Clang synthesis passes `-target arm64-apple-macos…` (`BridgeCommand.swift:103`): an Intel host or another SDK makes `--generate --check` fail loudly (the manifest records `sdkVersion: "27.2"`); that is honest, but worth a sentence in `docs/bibliotek-generator.md`. Output ordering is by Unicode scalars throughout (no locale, no file-system order): regeneration was byte-identical twice.

## Per exit check

| Check | Established? | Evidence | Tamper |
|---|---|---|---|
| **W07.1** reads every interface; only typealiases and forwarding members | **Yes**, structurally | 24 interfaces read, regenerated byte-identical twice; my own scanner over all 13 files: no type, no storage, no control flow, every call passes its own parameters | struct added → red. `--forms` alone accepts non-forwarding argument expressions (F6) |
| **W07.2** builds warning-free; Yiddish modules; `@_exported import`; umbrella re-exports all | **Yes** | 12 modules, client through umbrella, 20 re-exports, implicit-import fixture builds and runs; the post-implementation change to W07.2.sh is a legitimate correction (SwiftUICore cannot be imported; a protocol with associated types cannot be written as `_ = P.self`) and the skip rule is exact | umbrella re-export dropped → red. Not covered: a single wrapper *call* (F2, F3) |
| **W07.3** dictionary 2 from sources = manifest, no duplicates | **Yes** as worded | `--verify-dictionary` and the script's derivation agree, 794 entries | manifest signature changed → red. But a wrapper emitted twice with the same mapping is accepted silently (F3) |
| **W07.4** every word canonical or suggested | **Yes** | tool and my own split: 0 missing, 0 candidate-only words; keyword words only for the same keyword (D-0056 item 10 holds) | English word in a name → **green** (F7) |
| **W07.5** every symbol the examples use has a wrapper or a fallback task | **No** | `ReadConfiguration`, `WriteConfiguration`, `Context` (viewer) have neither (F1); the provisional cross-check was skipped in every recorded run and fails on the real `.mode-a` | fallback task removed → red |
| **W07.6** dictionary 5 documented, loads, applied by B→C in fixtures | **Yes in substance, not on the branch** | docs §12, loader tests; B→C shown only by the deferred test (passes in scratch) and by the apps (F8) | task id changed → red |
| **W07.7** SDK diff lists exactly added and removed | **Yes** | locked fixtures 5 added / 3 removed; real Charts arm64e vs x86_64 gives exactly the one textual difference | symbol added to Kit-v2 → red |

## Renames-only audit

Method: my own scanner (`scan/scan.py`) over every declaration of the 13 generated files, a duplicate finder (`scan/dups.py`), a label-free-call finder (`scan/amb.py`), and a side-by-side of 30 wrappers with their originals (`scan/cmp.py`, outputs `scan/cmp1.txt`, `cmp2.txt`): `Color.init(hue:…)`, `NSAttributedString.init(string:attributes:)`, `Gradient.init(colors:)`, `VStack.init(alignment:spacing:content:)`, `Chart.init(_:content:)`, three `PointMark.init(x:y:)`, three `RuleMark.init(xStart:xEnd:y:)`, `RoundedRectangle.init(cornerRadius:style:)`, six `ForEach.init(_:content:)`, `View.chartOverlay`, two `symbolSize(_:)`, `Scene.defaultSize(width:height:)`, `foregroundStyle(by:)`, `Array.filter(_:)`, `Calendar.dateInterval(of:for:)`, twelve `PlottableValue.value(_:_:)`, `ModelContext.fetchCount(_:)`, `NSTextView.isSelectable`, `App.body`, `Collection.isEmpty`, `UTType.sourceCode`, `ButtonRole.destructive`, `Visibility.visible`, `Date.timeIntervalSince1970`, `Dictionary.subscript(_:default:)`, `Binding.init(get:set:)`, and the seven `senses:` symbols.

What holds: labels in the same order, the same parameter types, default values copied verbatim (`= .center`, `= 0...1`, `= { _ in }`), generic clauses and `where` clauses (on the member and on the extension) identical, `throws`/`throws(E)`/`rethrows`/`async`, `consuming`/`mutating`/`static` as in the original, `nonisolated` kept, `@MainActor @preconcurrency` kept on `App.body` and gesture members, `@escaping`/`@autoclosure`/`@Sendable`/`@isolated(any)`/`@_inheritActorContext` kept, `@_disfavoredOverload` kept where the original has it, parameter result builders kept (so `״ווע־קופּע { … }` trailing-closure syntax works), availability copied (including `@available(swift 5.9)`). The seven `senses:` symbols are right (`Set` → `״מענגע` for the collection, `set:` → `שטעלן` in `Binding.init(get:set:)` and `setAttributedString`). Declaration-level result builders are dropped (D-0056 item 11) only where the wrapper's own body is a plain forward, which does not change what a caller can write. An enum case becomes a `static var` (pattern matching needs the `enum-case-pattern` fallback, as designed). `Array.filter` wraps the `_ArrayProtocol` member on `Array` (a namespace choice, harmless).

What does not hold: F2 (87 initializers change overload resolution of existing code), F3 (six duplicates), F4 (`_modify` dropped: `InterfaceReading.swift:927-930` ignores `_modify`/`modify`/`unsafeMutableAddress`, so any original mutable only through them becomes read-only), F5 (`CGFloat` → `Double`).

## The five apps

A→B→A: 42 of 42 files byte-exact, `gikh verify` clean, no English name in Mode B (my own token scan; rules above). **Reproduced.**

Mode C type-check: **not 22 errors but 158** (cli 51, swiftui 29, charts 34, swiftdata 23, viewer 21), each file type-checked as the primary file with the SDK's macro plugins (`apps/tcpf.sh`; errors in `apps/out/<app>/tcpf-errors.txt`). By cause:

| Cause | Errors | Whose |
|---|---|---|
| missing wrapper: the symbol is unwrapped (`missing-words`, untranslated fallback) or not selected, and B→C does not yet write English (`split`, `replacing`, `replaceItemAt`, `CommandConfiguration.init`, `Argument`/`Option` inits, `stroke`/`strokeBorder`, `clipped`, `Font.system(size:weight:design:)` …) | 72 | lexicon words (translator lane) and W09 (untranslated fallback) |
| **ambiguous `init`** (F2: `Text`, `Spacer`, `Capsule`, `HStack`, `WindowGroup`, `ForEach` …; F3: `URL(טעקע־ור״ל־מיט־וועג:)`, `String(אינהאַלטן־פֿונעם:קאָדירונג:)`) | 25 | **W07 wrapper defects** |
| requirement fallbacks: memberwise-init label `id`, `path(in:)`, `ViewModifier.Content`, protocol conformance cascades, `id` get-only | 17 | W09 (requirement fallback) |
| variadic `print` (`דרוקן`) | 15 | W09 (task 0095) |
| compiler-implicit names `newValue`, `oldValue`, `error` | 9 | W09 (proposed class) |
| type checker gave up ("reasonable time") | 4 | unclear; possibly the doubled overload sets of F2 |
| **`Dictionary[_:default:] += 1`** (F4) | 1 | **W07 wrapper defect** |
| `@escaping` written as `@אַנטלויפֿנדיק` in Mode C | 1 | keyword table / B→C |
| other (key-path roots, `״אינדעקס` in a `where` clause, `ReadConfiguration`/`WriteConfiguration`/`Context` (F1), cascades) | 14 | mixed; the three type names are W07.5 |

How far a real program is from compiling in Yiddish: far. Even with every lexicon word added and every W09 fallback written, the 26 W07 errors stay, and F2 alone means that *any* SwiftUI view stops type-checking as soon as ביבליאָטעק is imported, English or Yiddish.

## D-0056, the eighteen choices

Sound: 1, 2, 4, 5 (apart from `_modify`, F4), 6, 7, 9, 10, 11, 13, 14, 16, 17, 18. Item 3 is right in intent but its "shape" ignores ownership specifiers (F3). Item 8 works but should key on the SDK's attribute (F9). Item 12 (requirement fallbacks compiled in beside an empty built-in table, merged in front of a project's file) and item 15 (`--lexicon` drops dictionaries 2 and 5) change what the design said; both look reasonable to me, and both are for the user, as D-0056 says. New for the user: whether wrappers may carry `@_disfavoredOverload` (the fix I suggest for F2).

## Was anything bent?

No. The locked tests and fixtures are byte-identical to their delivery and precede the implementation; the one check script changed after the implementation (W07.2.sh) was corrected for two compiler facts, and its skip rule is exact. What I found is not bending but untested ground: no check calls a wrapper, W07.5's example cross-check never ran, and the B→C test of W07.6 is not on the branch. The implementation report's Mode C error counts are wrong because of how they were measured (F1b), not because anything was hidden.

## Before W07 counts as done

1. F2: wrappers must not change overload resolution of existing calls (e.g. `@_disfavoredOverload` on every forwarding wrapper, after the user's decision), with a check that compiles calls through wrappers (at least `Text("a")`, `Spacer()`, `HStack { }`, `URL(טעקע־ור״ל־מיט־וועג:)`, `d[k, געוויינטלעך: 0] += 1`).
2. F3: de-duplicate across interfaces ignoring `__shared`/`__owned`; make W07.3 (or the generator) refuse a repeated declaration.
3. F4: forward `set` for originals mutable through `_modify`/`unsafeMutableAddress`.
4. F1: wrap or give fallbacks to `FileDocument.ReadConfiguration`/`WriteConfiguration` and `NSViewRepresentable.Context`; make W07.5's cross-check pass on the real `.mode-a`.
5. F1b: correct `implementation-report.md` §5 (or add an addendum) with the real per-file counts.
Follow-up tasks: F5, F6, F7, F8 (lock the deferred test), F9, F10.

VERDICT: DISAGREE — importing ביבליאָטעק makes ordinary initializer calls ambiguous (F2), six wrappers are duplicated (F3), a mutable subscript became read-only (F4), and W07.5 misses three symbols the viewer uses (F1); no check calls a wrapper, so all checks pass regardless.
