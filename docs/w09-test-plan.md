# W09 design and test plan: the five example apps in Yiddish

This plan is for the orchestrator and for the agents of W09. It is written before any W09 work. It
says what has to land before an app is converted. For each app it says what converting it involves
and where the files go. For each exit check W09x.1–W09x.10 it says which scripts and tests prove
it. It lists the questions the design leaves open, with a recommended tentative answer for each,
then the risks, and then how to split the work into parallel lanes.

Sources: `gikh-handover.md` (W09, W10–W12, "Translations", "Running unattended"),
`gikh-design_5.md` ("Example applications", "B→C in stages", "Tooling"), `PROGRESS.md`,
`DECISIONS.md` D-0047–D-0067, `QUESTIONS.md` (B2, B7, C7, E8, G1, G3–G6, H1–H7), tasks 0056,
0078, 0091–0100, 0103–0107 and 0110, the W07 reviews, the five Mode A reports and
`string-translations-report.md` in `evidence/W09/`, and the handoffs in `evidence/handoffs/`.
The measurements behind every number here are in `evidence/W09/design-report.md`. Each one was
rerun on 2026-11-30, with the exact commands given there.

Words used in this plan:

- **App letters:** a = cli (`TextTool`), b = swiftui (`RecipeBook`), c = charts (`WeatherCharts`),
  d = swiftdata (`Library`), e = viewer (`GikhViewer`). `x` stands for any of them.
- **Mode A original:** the English app in `.mode-a/<app>/`, prepared by task 0078.
- **Final conversion:** the `gikh to-yiddish` run whose output is committed.

---

## 0. Where W09 starts (measured, not copied)

| Measurement | Result |
|---|---|
| A→B→A of the 42 app sources (`gikh to-yiddish` then `to-english`, with each app's `לעקסיקאן.yaml`) | **42/42 byte-exact**; `verify` finds no problems; 0 names stay English; 0 warnings |
| Lines | Mode A, Mode B and Mode C have the same line numbers in every file. Mode C has one extra `#sourceLocation` line at the top, so line N of the `.gikh` file is line N of the original |
| Latin-letter tokens in the Mode B code, comments and string text excluded | cli 3 (the regex literal `#/(?s)<(script\|style).*?</\1>/#`); viewer 5 (hex literals `0x00A1` … in `SyntaxHighlighter`); others 0 |
| Mode C type-checked file by file against the library built at the head (`f0fd0b8`) | **134 errors**: cli 45, swiftui 22, charts 37, swiftdata 17, viewer 13. This agrees with review-3 |
| The same, with the translator's 46 prepared words merged and the four D-0063 types added to the selection, then the library regenerated (`829 wrapped, 24 unwrapped (23 no-rename-needed, 1 variadic)`; `--missing-words` prints nothing) | **65 errors**: cli 27, swiftui 11, charts 13, swiftdata 7, viewer 7 |
| `fallback` entries in the source maps of the current Mode C (counted by name) | requirement 63, macro 66, macro-argument 22; total 151 (cli 8, swiftui 33, charts 29, swiftdata 65, viewer 16) |
| `viewer/Harness/main.swift`, which is not among the 42 | A→B leaves 13 words English (49 Latin names). The round trip is not exact, because the original contains `/(` inside string text and A→B writes it as `\u{2F}(` (QUESTIONS B2) |
| `viewer/Samples/בײַשפּיל/*.gikh` | `gikh verify`: 16 problems in 4 of 4 files. They are not in `fmt` form (they were written before W05) |

The 65 errors that remain after the words, by cause. Each one is an item in §1.

| Cause | Errors | Apps | Item |
|---|---|---|---|
| variadic `print` (B→C does not write `print` yet) | 15 | cli 14, d 1 | P6 |
| requirement fallbacks that B→C misses | 15 | cli 3, b 5, c 3, e 4 | P7 |
| implicit names `error`, `newValue`, `oldValue` | 9 | cli 2, b 1, d 5, e 1 | P8 |
| ArgumentParser property-wrapper initializers (`@Option`, `@Flag`) | 8 | cli 8 | P4 |
| the compiler's `subscript(keyPath:)` with a translated label | 6 | b 2, c 4 | P9 |
| Darwin `sin(Double)`, not in the library | 4 | c 4 | P3 |
| `@escaping` written in Yiddish | 2 | b 2 | P10 |
| the type checker gave up (an expression that already contains an error: `sin`, `keyPath`) | 2 | c 2 | P13 (remeasure) |
| key path to a framework tuple label (`\.offset` of `enumerated()`) | 1 | b 1 | P11 |
| enum-case pattern `if case .success(let x)` | 1 | e 1 | P6 |
| `NSRange(_:in:)`, declared on `_NSRange` | 1 | e 1 | P3 |
| `ModelContainer(for:configurations:)` takes the array overload; the variadic one is not wrapped | 1 | d 1 | P5 |

In the 134, the "missing wrapper" class went from 74 errors to 9 once the words were merged
(cli 8 and swiftdata 1 are left, and both are listed above). The cli's three `Decodable` errors are
caused by the property-wrapper errors, and the cascade has not been proven. P7 covers them, but
they should be measured again after P4.

**Two defects that do not show as errors today.** B→C leaves `static let configuration` Yiddish in
every cli command type. The requirement belongs to `ParsableCommand`, and the types conform to
`AsyncParsableCommand`, which refines it. So once the cli compiles, ArgumentParser silently uses
its default configuration, and the command names and subcommands are lost. This is P7(b). It was
found by impl-w08, `evidence/handoffs/impl-w08.md` §3. The second defect is the sibling-overload
capture of task 0110, which compiles and means something else. The `ModelContainer` error is that
same capture; it is caught here only because the argument types differ. Both are why §2 adds two
checks that compare meaning (W09x.11 and W09x.12).

---

## 1. The work, in order

### 1.1 Before any app is converted for good (P1–P15)

"Depends on" names what must be merged first. Items without a dependency can start now. Every code
change is tests first, by a different agent, as always.

| # | Item | Depends on | Fixes | Task |
|---|---|---|---|---|
| P1 | **Merge the 46 prepared words** (`$CLAUDE_JOB_DIR/tmp/translate-w07/lexicon/`, SHA-256 `7065d36f…` and `302100f1…`; their first bytes are identical to the head's files, checked). Then regenerate `CompiledLexiconText`, `CompiledSpellingTable` and the library (`gikh bridge --generate`), confirm the keyword table is unchanged (W03.7), and regenerate W08's real-app goldens | W08 delivered (PROGRESS.md: merging earlier moves the library under W08) | 65 of the 74 "missing wrapper" errors | new (translation) |
| P2 | **Add the four D-0063 types** to `bibliotek/selection.yaml` (`SwiftUI.Angle`, `Charts.AxisMarkValues`, `Charts.MarkDimension`, `Charts.AnnotationOverflowResolution.Strategy`), plus their members that the apps use, with the seven member words the translator proposed in `evidence/handoffs/translator-apps.md` (radians, desired, fixed, pad, boundary, integer, hasher), drafted properly | P1, the same regeneration | W07.5 passes; `w07-done` | 0106 or new |
| P3 | **Selection and configuration gaps from `gikh scan`**. Darwin `sin(_:)`, which the apps call as `Darwin.sin(Double)` (the index reports it unresolved; see Q13). `NSRange(_:in:)`, which is declared on `_NSRange` (Foundation's overlay). `CGPoint.y`. Classify `App.init()` and `DismissAction.callAsFunction()` as `no-rename-needed`. Then rerun `gikh scan --format diff` against the selection: no `+` line may remain | P1 | 5 errors (c 4, e 1) | new |
| P4 | **ArgumentParser property wrappers.** (a) When the generator wraps the initializer of a property-wrapper type, it keeps the label `wrappedValue` in English. The compiler calls `init(wrappedValue:…)` by that name for `@Option var top = 3`; the label never appears in a `.gikh` file unless someone writes the call out (Q12). (b) Select the `Option`/`Flag`/`Argument` initializers as whole overload families (task 0110), and `NameSpecification.Element.customLong(_:withSingleDash:)` and `.shortAndLong` | P1, 0110 | 8 errors (cli), probably also the 3 `Decodable` ones | new |
| P5 | **Task 0110, overload families (D-0065).** Must close before the final conversion; D-0065 says so. `ModelContainer(for:configurations:)` is a live case: the Yiddish call takes the array overload | tests-0110 (running) | 1 error (d); prevents silent captures | 0110 |
| P6 | **Tasks 0093–0095, the fallback contexts B→C does not apply yet:** `override`, `enum-case-pattern` and `variadic` | tests-0104 (running, the three contexts) | 16 errors (variadic 15, pattern 1) | 0093–0095 |
| P7 | **Task 0092, requirement fallbacks.** As built, B→C renames only the base name of a requirement, and only in a type that lists the protocol directly. It must also: (a) rename the requirement's **argument labels** (`path(in:)`, `body(content:)`, `init(configuration:)`, `fileWrapper(configuration:)`, `makeNSView(context:)`, `updateNSView(_:context:)`); (b) follow **protocol refinement** (`AsyncParsableCommand` → `ParsableCommand` → `ParsableArguments`, so `static let configuration` gets renamed; the manifest has to record each protocol's parents, Q9); (c) cover **`static let`/`let`** declarations as well as `var` and `func`; (d) rename the **uses** of a renamed stored property in the places where the compiler needs it: memberwise-initializer labels (`Recipe(id: …)`, 4 errors), `self.id = id` and bare `id` inside the type and its extensions (Q10, which needs one pass over the whole target); (e) rename associated types named in **`where` clauses** and constraints (`AllCases.Index == Int`, 2 errors, Q11) | P1 (manifest) | 15 errors, plus the silent `configuration` | 0092 |
| P8 | **Implicit names** `error` (in `catch` without a pattern), `newValue` (in `set` and `willSet`), `oldValue` (in `didSet`). Recommended (Q6): Mode C spells out the binding with the Yiddish name (`catch let טעות`, `set(נײַ־װערט)`), which compiles with no English. The insertion is recorded in the source map so that C→B removes it. Fallback if that cannot be made byte-exact: the English name, as a new fallback class `implicit-name` with its own task | none | 9 errors | new (fallback) |
| P9 | **The compiler's `subscript(keyPath:)`.** B→C writes the label `keyPath:` in a subscript call whose only argument is labelled with the Yiddish of `keyPath`, unless the project declares a subscript with that label. New fallback class `builtin-label` and its task (Q7) | none | 6 errors | new (fallback) |
| P10 | **Built-in attributes** (`@escaping`, and `@autoclosure`, `@discardableResult`, `@Sendable`, `@unknown` where they occur). Dictionary 5 gains an `attributes:` section; B→C writes them in English. New fallback class `attribute` and its task (Q5) | P1 (dictionary 5 is generated together with the library) | 2 errors | new (fallback) |
| P11 | **Tuple labels declared by frameworks** (`offset` and `element` of `enumerated()`). B→C writes the English label in key-path components and in member accesses that are not calls, when the Yiddish word is such a label's and the project declares no member of that name. New fallback class `tuple-label` and its task (Q8) | none | 1 error | new (fallback) |
| P12 | **A fallback report** for W09x.10: `gikh to-hybrid … --fallback-report <file.tsv>` writes one row per English fallback token in Mode C: `file⟶line⟶column⟶class⟶task⟶english⟶yiddish`. The source-map format stays as it is, because its tests are locked | P6–P11 (every class known) | (W09x.10, W11.2) | new |
| P13 | **Remeasure** the per-file type check after P1–P11. Target: 0 errors in every app. The two "unable to type-check in reasonable time" errors in charts (`ExplorerScreen:33`, `WeatherStore:34`) are expected to go with `sin` and `keyPath`. If one stays, it is a defect in the library or its ranking, and it gets a task. It is never fixed by splitting the original's expression without a recorded decision (Q28) | P1–P11 | | |
| P14 | **Task 0104:** `gikh compile` links the library. It does not block a–e, which build with `xcodebuild`. It blocks the viewer's highlighter harness (E3), which is what W10.3's locked test drives, so it must land before W10. It must accept several `.gikh` files ("small folders") | tests-0104 (running) | | 0104 |
| P15 | **Task 0106 F5** (`CGPoint.x`, `CGSize.width`/`height` typed `Double` instead of `CGFloat`). The apps compile with it, because `CGFloat` and `Double` convert implicitly, but W09x.11 would report the differing conversions. F6, F7, F9, F10 and H2 do not block W09 | tests-0106 (running) | parity | 0106 |

Not blocking W09: task 0107. The 22 overloads that are disfavored and reachable without a label
have no labelled Yiddish form, and the apps do not use one (W07 review-3). Tasks 0103 and 0099 have
no case in the apps. Task 0098 (macros) and task 0100 (macro arguments) stay fallbacks, and
W09x.10 counts them.

**First light.** When P1–P11 are merged, the per-file type check (check W09.0, §2.1) must show 0
errors in all five apps. Only then is any app converted for good.

### 1.2 The repository layout (new: `Examples/`)

```
Examples/
  <app>/                              cli | swiftui | charts | swiftdata | viewer
    project.yml                       Mode B xcodegen spec (English: Apple's tools read it)
    לעקסיקאן.yaml                     project dictionary (dictionary 3); only where the app has one
    Sources/*.gikh                    the app's sources: .gikh only (W09x.4)
    CHECKLIST.md SCREENS.md SYMBOLS.md WORDS.md   moved from .mode-a/<app>/, then updated (§1.4)
    mode-a.sha256                     SHA-256 of every Mode A source file, paths relative to Sources/
    mode-a/project.yml                the Mode A spec, kept so Mode A can be rebuilt from the repository (Q1)
  cli/Samples/{fox.txt,swift.txt,page.html}
  cli/transcript.sh                   runs the scripted commands against a built executable
  cli/expected-transcript.txt         the Yiddish build's expected output (W09a.8)
  cli/mode-a/{run-transcript.sh,expected-transcript.txt}   the English build's script and output
  viewer/Resources/Keywords.txt  viewer/Support/Info.plist
  viewer/Harness/main.gikh            the highlighter harness, converted (E3)
  viewer/Samples/בײַשפּיל/…           sample Mode B project, in fmt form (E4)
  viewer/tools/{make-keywords.py,make-samples.py}
```

- **Mode A originals are not committed** (design, "Example applications"; handover W09 step 3).
  What is committed is `mode-a.sha256` and the Mode A `project.yml`. The originals can always be
  regenerated exactly with `gikh to-english`: W09x.3 proves this on every run, and a helper
  (`scripts/examples/mode-a.sh <out-dir>`, §2.1) does it. `.mode-a/` stays in the main checkout as
  the working copy until W12 (R9). Q1 has the alternatives.
- **Why `Examples/` and not `Sources/`:** the root package never sees these files, and the folder
  sits beside `Spikes/` and `Tests/`. Every name below `Examples/<app>/` other than the `.gikh`
  files is English, because Apple's tools read those files (design, "Mode B scope").
- **File stems stay English** (`ContentView.gikh`), as A→B writes them (G1 default). D-0067 holds:
  no two `.gikh` files of one target share a base name. The viewer's `Harness/main.gikh` is in no
  Xcode target.
- **The viewer's `Samples/` is in no target's `sources:`.** Otherwise the plugin would compile it.
- **Build output** goes only under `Examples/<app>/.build/`: the generated `.xcodeproj` in
  `.build/xcode`, DerivedData in `.build/DerivedData`. This is the W04 fixture convention
  (`Tests/Fixtures/W04/builds/hello-app/build.sh`) and is covered by `.gitignore`. A check leaves
  the tree unchanged.
- **`Examples/<app>/project.yml` (Mode B):**
  - It depends on the root package by path (`packages: gikh: path: ../..`). It takes the
    product `ביבליאָטעק` and the build plugin `GikhPlugin`, and sets
    `EXCLUDED_SOURCE_FILE_NAMES: "*.gikh"`, as `hello-app/project.yml` does.
  - It has no direct ArgumentParser package: the cli gets it through ״אַרגומענט־צעגלידערער, which
    re-exports it from the root package's pin (D-0055).
  - The target and product names are Yiddish and the bundle identifier stays ASCII (H2, W01.8; Q3).
  - The viewer keeps its document type and UTI unchanged (W10.1 needs them).

### 1.3 Per app: what converting it involves

The same steps for every app, in order:

1. Make any change the original still needs (§1.3 per app, Q23). Rebuild the Mode A original and
   run it (W09x.2 evidence, the GUI queue). The evidence records the SHA-256 of the sources it
   built.
2. With P1–P13 merged, run
   `gikh to-yiddish .mode-a/<app>/Sources -o Examples/<app>/Sources --project Examples/<app> --module <ModeAModule>`,
   then `gikh fmt Examples/<app>` (a no-op; the check asserts it).
3. Write `mode-a.sha256` from the same original, and copy the four `.md` files and the non-source
   files. Write the Mode B `project.yml`.
4. Build with `xcodebuild` (W09x.7), launch (W09x.8, GUI), take screenshots (W09x.9, GUI), and
   count the fallbacks (W09x.10).
5. If anything is wrong in the Yiddish, fix the transpiler, lexicon or library and go back to
   step 2. **Never edit a `.gikh` file by hand** (handover). W09x.3b catches a hand edit.

| App | What its conversion needs beyond P1–P15 | Runtime and GUI points |
|---|---|---|
| **a cli** | P4 (property wrappers), P6 (14 `print`), P7(b)(c) (`configuration`), P8 (`newValue`/`oldValue` in `TextStatistics:88,93`). The regex literal stays as written (G6). The original's `commandName: "texttool"` changes to the Yiddish executable name if Q3 makes the product Yiddish. A **Yiddish expected transcript** (Q19): flags, short flags (`-t` becomes the first letter of the Yiddish property name), argument placeholders and the JSON keys of `count --דזשסאָן` all become Yiddish, while ArgumentParser's own words stay English (H2). `reports.json` written by the English build cannot be read by the Yiddish one, so the transcript makes its own | none (no GUI). W09a.8 is the transcript |
| **b swiftui** | P7(a) (`path(in:)`, `body(content:)`), P7(d) (3× `Recipe(id: …)`), P9 (2), P10 (2), P11 (1), P8 (`Styling:95`) | 14 screens; rows 10–12 are gestures (drag, pinch, long press); row 11 cannot be scripted (Q17) |
| **c charts** | P3 (`sin`), P9 (4), P7(d)(e) (memberwise `id:`, `AllCases.Index`), P13 (the two type-checker timeouts). The enum raw values shown on screen (`rawValue.capitalized`) become the Yiddish case names. That holds because app enum cases keep Yiddish names in Mode C; W09c.9's screenshots confirm it | selection, scrolling and animation have never been seen running (task 0056) |
| **d swiftdata** | P8 (5× `error`), P6 (1 `print`), P5 (`ModelContainer`). Dictionary 5's `#Predicate` arguments stay English (task 0100) | `#Predicate` shapes that compile but may fail at fetch time (`tags.contains`, `author?.name`, `persistentModelID ==`); a store saved by an English run keeps English books, so launch with `--in-memory` (SCREENS.md) |
| **e viewer** | P7(a)(d) (`init(configuration:)`, `fileWrapper(configuration:)`, `makeNSView`/`updateNSView`, `self.id = id`), P6 (pattern), P3 (`NSRange`), P8 (1). **E1:** `Keywords.txt` regenerated by `make-keywords.py` from the current lexicon, and checked to be current (W09e.6). **E2:** the original's `Harness/main.swift` writes `\u{2F}(` where it now writes `/(` inside string text (B2); then the harness round-trips. **E3:** words for the harness's 13 untranslated words (describe, expect, actual, rlm, lri, rli, fsi, pdi, failures, samples, covered, gaps, are); `Harness/main.gikh` is committed and built with `gikh compile` (P14), and W10.3's locked test runs it. **E4:** the samples are put through `gikh fmt` (`make-samples.py` calls it last) and committed in fmt form. Their one deliberate LTR run (`SwiftUI`) stays: they are documents the app opens, not app sources (Q16) | the nine launch risks (§4, R1). A launch with no document shows only the open panel, so W09e.8 launches with a sample document (Q18) |

**Order of the apps (Q29), recommended:** d, e, b, c, a. Swiftdata needs the fewest new rules.
The viewer gates W10, and its launch risks should show early. The cli needs the most library work
(P4). The prerequisites are shared, so the order matters only for which per-app checks join the
branch first (§2, ground rule 4).

### 1.4 Keeping W09x.3 true

- **What W09x.3 asserts:** `to-english` of the committed `.gikh` equals the original, by SHA-256
  against `mode-a.sha256` and by `cmp` against `.mode-a/<app>` when that folder is there.
  **W09x.3b, the other direction:** `to-yiddish` of that regenerated Mode A, then `fmt`, equals
  the committed `.gikh` byte for byte. Without 3b, a hand edit that swaps one Yiddish name for
  another with the same English would pass. 3b is the proof of "generated by the transpiler".
- **`mode-a.sha256` is tied to the evidence.** The W09x.2 evidence run writes
  `evidence/W09/<app>/mode-a-sources.sha256` for the sources it built and launched. W09x.3
  requires the committed `mode-a.sha256` to be identical to it, so the reference is the original
  that was actually seen running.
- **When the original must change** (a string the user rewrites, H1; a bug a launch shows):
  1. regenerate Mode A with `scripts/examples/mode-a.sh` (exact, by W09x.3);
  2. edit it;
  3. rebuild and relaunch it (W09x.2);
  4. convert it again;
  5. commit the `.gikh` files, `mode-a.sha256` and the new evidence together.
- **When the lexicon or library changes** (the user promotes a word to canonical, a new
  suggestion, a regenerated library): W09x.3b fails on purpose, because the committed `.gikh` no
  longer equals what the transpiler writes. The fix is to convert the app again (Q22):
  1. *before* merging the words, regenerate Mode A from the committed `.gikh` with the old tool;
  2. merge the words and rebuild;
  3. run `to-yiddish`;
  4. commit everything in one change.

  The handover's rule fits this: once a word is approved, update every place that used the old
  one.
- **The checks need no `.mode-a/`.** A fresh clone (W12.1) passes W09x.3 from the hashes alone.

---

## 2. The checks

### 2.0 Ground rules

1. **One script per id** (D-0011): `scripts/checks/W09<x>.<n>.sh`, with the second line
   `# name: …`. Each is a thin wrapper around a shared helper in `scripts/examples/` (for example
   `check-sources-only.sh <app>`), so that the five apps are checked by one piece of code. The
   wrappers and helpers are new files. They are **locked after their first real run** (D-0032),
   by their author, before the app's checks join the branch.
2. **Builds run only from copies or under `Examples/<app>/.build/`.** The working tree is unchanged
   afterwards. Evidence is never written into the tree from inside `check.sh`: W04.4b's
   `GIKH_SAVE_EVIDENCE` did that and broke the runner's tree rule (PROGRESS.md). W09 scripts write
   to `${GIKH_EVIDENCE_OUT:-$WORK}` and print the path; the orchestrator copies the files into
   `evidence/W09/<app>/` (Q24).
3. **Byte comparisons** (`cmp`, SHA-256), never text equality after normalization. Every script
   runs with `NO_COLOR=1` (task 0111) and fails with one last line that says why.
4. **Joining the branch** (D-0034). The shared check W09.0 joins first. Each app's checks join
   when that app is next in the order of §1.3, so that `check.sh` passes at every app's tag
   (`w09d-done`, …).
5. **GUI checks** (marked **GUI** below) launch apps and take screenshots. Only the orchestrator
   runs them, in the GUI queue of task 0056, with the screen unlocked. They need Screen Recording
   permission, and W09x.9 needs Accessibility permission too (Q17). Without those permissions
   they FAIL and say why; they never pass.
6. **No locked Swift test reads `Examples/`, `.mode-a/` or the SDK.** The new B→C rules (P6–P12)
   are tested by locked Swift tests on small fixtures (§2.3). The apps themselves are tested by
   the scripts.

### 2.1 Shared helpers and the shared check

- `scripts/examples/mode-a.sh <out>`: regenerates `<out>/<app>/Sources` from the committed
  `.gikh` (`to-english` with `--project` and `--module`) for all five apps. It also copies
  `SYMBOLS.md` and the other `.md` files, so that W07.5 and W07.8 can run from a fresh clone with
  `GIKH_MODE_A_DIR=<out>` (R9).
- `scripts/examples/build.sh <app> <mode-a|mode-b>`: xcodegen into `.build/xcode`, then
  `xcodebuild … -derivedDataPath .build/DerivedData -skipPackagePluginValidation`. It prints the
  product's absolute path as its last line, like W04's `build.sh`. It is incremental, so W09x.7,
  .8, .11 and .12 share one build.
- `scripts/examples/tcpf.sh <app>`: the per-file Mode C type check of the W07 reviews, with the
  macro plugin flags (`evidence/handoffs/reviewer-w07.md`). It prints `file:line: error` lines.
- `scripts/examples/launch-with-document.sh <App.app> <file> <seconds> [<png>]`: like the locked
  `scripts/launch-app.sh`, but opens a document (the viewer).
- `scripts/examples/ui/` (Q17): a small Swift helper, compiled with `swiftc` into `$WORK`, that
  finds an app's window (CGWindowList), clicks and types through the Accessibility API and
  CGEvent, and takes the window screenshot (`screencapture -l<id> -o`). The steps per screen are
  in `Examples/<app>/screens.tsv`, one row per SCREENS.md row: number, slug, and the steps in a
  small fixed vocabulary (`click-row <text>`, `click-button <title>`, `key <combo>`, `type <text>`,
  `drag <from> <to>`, `wait <s>`, `manual <reason>`).

**W09.0 (shared, not a handover criterion; joins first).** For each of the five apps:
`to-yiddish` of the original, `to-hybrid`, and the per-file type check against the built library
give **0 errors**. Before it passes, it prints the errors grouped by the causes of §0, which is the
work list. It also asserts that `gikh bridge --missing-words` prints nothing and that
`gikh scan --format diff` against the selection has no `+` line. This is the gate "P1–P13 done".

### 2.2 Per exit check

Each row is one check per app, `W09a.n` … `W09e.n`. The evidence goes in `evidence/W09/<app>/`.

**W09x.1: the checklist covers every area, at real locations.** Script `W09x.1.sh` (no GUI).
- `Examples/<app>/CHECKLIST.md` exists. It has one table row per area the design lists for the
  app, matched by the area's name. The names are fixed in the helper:
  - a: Foundation, ArgumentParser, file I/O, networking, string processing;
  - b: views, state, navigation, modifiers, shapes, colors, gestures, animations;
  - c: Swift Charts (plus the chart kinds the app's CHECKLIST lists);
  - d: `@Model`, `ModelContainer`, `FetchDescriptor`, queries;
  - e: `DocumentGroup`, opening `.gikh` files, syntax highlighting, RTL rendering, file-tree
    sidebar, several files tiled in one window.

  Every area row must cite at least one location.
- Every location is written as `<Stem>.gikh:N` (or `:N-M`, `:N,M`), and the file exists under
  `Examples/<app>/Sources/` (or `Harness/` for e) with at least N lines. Locations still written
  `.swift`, or with the `Sources/` prefix, are rewritten when the files move (§1.3 step 3); the
  check refuses `.swift`.
- **The name is really there.** Every backticked English API name in a row (`` `FileManager` ``,
  `` `@Query` ``, `` `navigationDestination(for:)` ``) must appear, as a token, on one of the
  row's cited lines of the regenerated Mode A (`mode-a.sh`). This catches stale line numbers,
  which happened once already (task 0078 moved FileLoader by 3 lines).
- Evidence: `checklist.log` (each area, each location, OK).

**W09x.2: the Mode A version builds and launches; log and screenshot from before conversion.**
Script `W09x.2.sh`. By default it checks the evidence and does not build.
- `evidence/W09/<app>/mode-a-build.log`: a full `xcodebuild` log of the original, ending
  `** BUILD SUCCEEDED **`, with **0** lines matching `\.swift:[0-9]+:[0-9]+: (warning|error)`
  and no `warning:` line other than Xcode's tool notes (the allow-list of W04.4b).
- a: `mode-a-transcript.txt` equals `Examples/cli/mode-a/expected-transcript.txt`.
  b–e: `mode-a-launch.log` says the app stayed up 10 s, and `mode-a-main.png` is a PNG of at least
  100×100 (W04.4b's test). **The screenshot is GUI evidence.**
- `mode-a-sources.sha256` equals `Examples/<app>/mode-a.sha256`.
- With `GIKH_REBUILD=1` the script rebuilds the regenerated Mode A with `mode-a/project.yml` and,
  with the screen, relaunches it (**GUI**). That is the version a fresh clone can rerun.

**W09x.3: `to-english` reproduces the originals byte for byte (and 3b, the reverse).** Script
`W09x.3.sh` (no GUI).
- `gikh to-english Examples/<app>/Sources -o $WORK/a --project Examples/<app> --module <M>`
  exits 0, prints `0 ambiguous places`, and writes **no** warning on stderr.
- The set of output files equals the set in `mode-a.sha256`, and every SHA-256 matches. When
  `${GIKH_MODE_A_DIR:-.mode-a}/<app>/Sources` exists, every file is also `cmp`-identical to it.
- `mode-a.sha256` equals `evidence/W09/<app>/mode-a-sources.sha256` (§1.4).
- **3b:** `gikh to-yiddish $WORK/a -o $WORK/b --project <copy of Examples/<app>> --module <M>`
  then `gikh fmt $WORK/b` gives the committed `.gikh` files byte for byte. The project dictionary
  of the copy is unchanged after the run (A→B appends only what is missing; nothing may be
  missing).
- Evidence: `to-english.log`.

**W09x.4: the app's source directories hold only `.gikh` files.** Script `W09x.4.sh` (no GUI).
- The source directories are read from `Examples/<app>/project.yml`: every `sources:` path of
  every target whose `buildPhase` is not `resources`. For e, `Harness/` is added. Every regular
  file under them ends in `.gikh`, there is no hidden file and no symbolic link, and there are at
  least as many `.gikh` files as lines in `mode-a.sha256`.
- `git ls-files Examples/<app>` lists no `.swift` file at all.
- After the W09x.7 build, no `.swift` and no `.xcodeproj` exists under `Examples/` outside
  `.build/` (W04.6's rule).
- Evidence: the listing.

**W09x.5: the English scan.** Script `W09x.5.sh` (no GUI), with an independent Python tokenizer
written for this check, plus `gikh lexicon --scan`. The rule (Q4):
- **Scanned:** every `.gikh` file in the app's source directories (W09x.4's list). Code tokens:
  identifiers, keywords, attribute names, `#` names, labels, and every token inside an `/(…)`
  interpolation. Also comment text.
- **A hit:** any character of the Unicode script Latin (not just `[A-Za-z]`; fullwidth and
  accented Latin count too).
- **Not scanned (allowed exceptions):**
  1. the text of string literals of every form (this covers SF Symbol names, the keyboard
     shortcut `"n"`, identifiers in strings);
  2. the words `MARK:` and `TODO:` at the start of a comment, and those words only;
  3. **numeric literals** as Swift's grammar defines them: the prefixes `0x`, `0o`, `0b`, the hex
     digits `a–f`/`A–F`, the exponents `e`/`E`/`p`/`P`, and `_`. A number is neither a keyword
     nor a name, so `0x00A1` is not a hit. This is the answer proposed for task 0091 N1;
  4. **regex literals** (`#/…/#`), delimiters and contents (G6, tentative with B1).
- Bidi markers are not letters and are not hits. A marker *inside* a token is not an exception:
  the tokenizer splits at markers first, which is how the earlier `latin.py` miscounted
  `⁧0x00A1`.
- **Output:** every hit as `<file>:<line>:<column>: <token>`, where the column counts scalars as
  Gikh counts them (B8), then a total. The check fails on any hit.
- **Second opinion:** `gikh lexicon --scan Examples/<app>/Sources` must report no untranslated
  name. The two implementations must agree.
- **Negative controls:** the script runs its scanner once on a copy where one `.gikh` file has a
  Latin name appended, and once with a Latin word in a comment, and requires a hit each time.
- Evidence: `latin-scan.txt`.

**W09x.6: `gikh verify` passes.** Script `W09x.6.sh` (no GUI).
- `gikh verify Examples/<app>` exits 0 with "no problems". It covers every `.gikh` file under the
  app, including e's `Harness/` and `Samples/`.
- `gikh fmt` on a copy changes no byte.
- For e: `python3 -I Examples/viewer/tools/make-keywords.py --check` (a `--check` option L6
  adds) says `Keywords.txt` matches the current compiled keyword table (E1).
- Evidence: `verify.log`.

**W09x.7: `xcodebuild` with warnings as errors builds the product from the `.gikh` sources.**
Script `W09x.7.sh` (no GUI).
- `scripts/examples/build.sh <app> mode-b` exits 0 and the log ends `** BUILD SUCCEEDED **`. The
  project sets `SWIFT_TREAT_WARNINGS_AS_ERRORS: YES`, and the compile lines contain
  `-warnings-as-errors`.
- No `warning:` line other than the allow-listed Xcode notes. In particular, no "no rule to
  process file … .gikh" (D-0031).
- The product exists (b–e: `<Yiddish name>.app`; a: the executable).
- **The `.gikh` files were compiled, not something else.** For every `.gikh` source, a generated
  `.swift` under `.build/DerivedData` starts with `#sourceLocation(file: "<that .gikh>", line: 1)`.
  It imports the mangled module of at least one wrapper group (`import _יסוד` or another), and its
  bytes after the first line equal `gikh to-hybrid` of the same file (so W09x.10's count is the
  build's own Mode C).
- The tree is unchanged and nothing exists outside `.build/` (W04.6).
- Evidence: `build.log`, and the product path in the report.

**W09x.8: it runs.** Script `W09x.8.sh`.
- **a (no GUI):** `Examples/cli/transcript.sh <executable>` runs the scripted commands from a
  scratch copy of `Samples/`. The output, with each command's exit status, equals
  `Examples/cli/expected-transcript.txt` byte for byte. That expected file is **not taken on
  trust** (Q19). The script also takes the English transcript (`mode-a/expected-transcript.txt`),
  replaces every name ArgumentParser derives from a declaration (command names, long and short
  flags, value placeholders, JSON keys) by its Yiddish form, read from A→B's name map of the app
  (`--project` dictionary plus dictionaries 1, 2), and requires the result to equal the Yiddish
  transcript. So the only differences allowed are the derived names.
- **b–e (GUI):** `launch-app.sh` (e: `launch-with-document.sh` with
  `Samples/בײַשפּיל/מאָדעל/״ליסטע.gikh`). The app is up after 10 s, and no new crash report for its
  executable appears in `~/Library/Logs/DiagnosticReports` during the run.
- Evidence: `transcript.txt` (a), `launch.log` (b–e).

**W09x.9: screenshots of every main screen and feature (a: transcript).** Script `W09x.9.sh`.
- **a (no GUI):** the transcript of W09a.8 is saved as `evidence/W09/cli/transcript.txt`, and it
  includes `--help` of the root command and of each subcommand.
- **b–e (GUI):** for every row of `SCREENS.md`, `screens.tsv` has a row with the same number. The
  UI helper reaches the state and saves `screens/NN-<slug>.png` (a PNG of the app's window, at
  least 100×100, and differing from the previous screenshot unless the row says it may not).
  Rows marked `manual` (b row 11, pinch) fail until a PNG of that name is in the evidence, taken
  by the user (Q17).
- The script also requires every row of `SCREENS.md` to be covered: none missing, none extra.
- Evidence: `screens/`, `screens.log`. W12.3's screenshot index is built from these names.

**W09x.10: the English fallbacks, by kind, recorded in PROGRESS.md.** Script `W09x.10.sh` (no
GUI).
- `gikh to-hybrid Examples/<app>/Sources -o $WORK/c --fallback-report $WORK/f.tsv` (P12). The
  Mode C must be byte-identical to the build's (W09x.7).
- **Classes:** the nine tasks' classes (`requirement`, `override`, `enum-case-pattern`,
  `variadic`, `untranslated`, `unsupported`, `macro`, `macro-argument`, `selector`) plus the new
  ones (`implicit-name` if Q6 falls back to English, `builtin-label`, `tuple-label`, `attribute`).
  Each row of the report has its class's task id, and the task file exists with
  `kind = "fallback"`.
- **Count:** occurrences (Mode C tokens) and distinct English names, per class.
- **Nothing hidden.** An independent tokenizer lists every token of Mode C that contains a Latin
  letter, leaving out:
  - the English side of the compiled keyword table (`gikh lexicon --keyword-table lexicon`);
  - string text, comments, `#sourceLocation` lines, regex literals and numeric literals;
  - `_`;
  - the module names on `import` lines;
  - the `_GikhImplicitImports.swift` file.

  This list must equal the report's rows, position for position. A Latin token without a report
  row is a hidden English name, and the check FAILS.
- **`untranslated` must be 0.** It would also fail W09x.5.
- **The record:** PROGRESS.md holds, between `<!-- W09-fallbacks:begin -->` and
  `<!-- W09-fallbacks:end -->`, a table with one row per app and one column per class (cell
  `occurrences/distinct`). The check recomputes the app's row and requires it to equal the table.
  So "recorded in PROGRESS.md" stays true and cannot drift. W11.2's "before" numbers are this
  table at the W09 tags.
- Evidence: `fallbacks.tsv` (every row), `fallbacks-summary.txt`.

**W09x.11 (proposed; not a handover criterion): Mode C means what Mode A means.** Script
`W09x.11.sh` (no GUI). It asserts `-dump-ast` resolution parity, the reviewer's method.
- Compile the regenerated Mode A and the Mode C with `-dump-ast`.
- From each, collect per source line the multiset of declarations referred to (`decl=` without
  `@path` and `0x…`).
- Map Mode C's references to library wrappers to their originals through `bibliotek/manifest.yaml`
  (namespace and Yiddish signature to English signature). Map references to the app's own
  declarations through the app's name map.
- Every line's multiset must be equal, or the line must be named, with exactly the references that
  differ, in the app's reviewed known-differences list `scripts/examples/known-differences/<app>.txt`
  (the user's decision of 2026-12-06, task 0184; format and listable kinds in
  `scripts/examples/known_differences.py`). The check fails on a differing line that is not listed,
  on a listed line that differs otherwise than listed, on a stale entry (the line no longer differs or
  no longer exists) and on a malformed or missing list. Only kinds shown not to change behaviour may
  be listed; a key path that names a wrapper (task 0169) may not. The lists are locked, so every
  change to one is reviewed; task 0185 brings each to empty, and the mechanism stays. W09x.12 has no
  list. This catches task 0110's sibling capture (H1), F5's `Double` for `CGFloat` (listed, as
  CGFLOAT-DOUBLE, only where the values are bit-identical), and any wrong sense.
- As built, the comparison reads canonical SIL with the wrappers inlined, not
  `-dump-ast` plus the manifest; see `scripts/examples/parity.sh`.
- Evidence: `resolution-parity.txt` (the count of references compared per app, at least the
  numbers W07.8 compares for the English side: cli 2128, swiftui 11071, charts 7253, swiftdata
  7389, viewer 2666).

**W09x.12 (proposed; not a handover criterion): every requirement is witnessed by the same
declaration.** Script `W09x.12.sh` (no GUI). It compares witness tables.
- Emit SIL (`-emit-sil`) for Mode A and for Mode C.
- For each `sil_witness_table <AppType>: <Protocol>`, every requirement whose witness in Mode A
  is the app's own declaration must have, in Mode C, a witness from the app module at the same
  line. It must not be the protocol extension's default.
- This is the check for P7(b): the silent `configuration`, `CodingKeys`, a default `run()`.
- Evidence: `witnesses.txt`.

### 2.3 Locked Swift tests (written before the code, by a tests author)

These run on small fixtures and are required for P6–P12. They do not depend on the apps.

| Suite | What it locks |
|---|---|
| `W09_1_RequirementContexts` | P7 (a)–(e): labels renamed with the base name; refinement chains (`AsyncParsableCommand` → `ParsableCommand`), with a fixture manifest whose protocol records its parents; `static let`; memberwise-init labels and `self.X` and bare `X` inside the type and its extensions, across two files of one target (the per-target prepass, Q10); associated types in `where` clauses. Each one golden Mode C, and B→C→B byte-exact |
| `W09_2_ImplicitNames` | P8: `כאַפּן {…טעות…}`, `שטעלן {…נײַ־װערט…}`, `פֿאַרן־שטעלן`, `נאָך־שטעלן` with `אַלט־װערט`. Golden Mode C (either the explicit binding of Q6 or the English fallback). B→C→B byte-exact. A Mode B file that writes the binding explicitly round-trips unchanged too (the ambiguity Q6 must survive) |
| `W09_3_BuiltinLabel` | P9: `x[שליסל־װעג: kp]` becomes `x[keyPath: kp]`; a project subscript with that label is left alone |
| `W09_4_Attributes` | P10: dictionary 5's `attributes:` loads; `@אַנטלױפֿנדיק` becomes `@escaping`; C→B restores it |
| `W09_5_TupleLabels` | P11: `/.פֿאַררוקונג` in a key path over a tuple, and the member access, become English; the call `.פֿאַררוקונג(x: 1)` (the wrapped modifier) stays Yiddish |
| `W09_6_FallbackReport` | P12: the TSV format, one row per fallback token, class and task correct for each class, rows in file/line/column order |
| (tests-0104) | P6: `override`, `enum-case-pattern`, `variadic`, already being written |
| (tests-0110) | P5: families |

Generator tests for P2–P4 (the `wrappedValue` rule, `_NSRange`, Darwin) go into W07-style suites
(`W07_9_…`) with fixture interfaces, by the W07 tests author's conventions.

**What a wrong implementation could still pass**, which the reviewer should attack:
- **W09x.3b passes trivially** if the committed `.gikh` was produced with a different lexicon and
  the check runs the same stale binary. The check must use the binary built from the tree it
  checks: the W07 checks' `swift build` pattern.
- **W09x.10's hidden-English cross-check** depends on the keyword table's English column. A
  keyword missing from the table would hide an English name, so the script reads the table from
  the tool and never from a hand list.
- **W09x.9 screenshots** could show the wrong state. The rows' slugs and the "differs from the
  previous" rule are weak, so the reviewer looks at every PNG.

---

## 3. Questions the design leaves open (recommended tentative answers)

| # | Question | Recommended answer | Why |
|---|---|---|---|
| Q1 | Are the Mode A originals committed? | **No Swift.** Commit `mode-a.sha256` and `mode-a/project.yml` (and a's English transcript script and output). The originals are regenerated exactly by `to-english` (`scripts/examples/mode-a.sh`) | The design says "Mode A originals are not kept in version control", and the handover lists what is committed. The hashes make W09x.3 hold in a fresh clone (W12.1), and the Mode A spec makes W09x.2 rerunnable. Cost of changing later: low (commit the regenerated files) |
| Q2 | Where do the apps live? | `Examples/<app>/` with the layout of §1.2 | Beside `Spikes/` and `Tests/`. The root package never sees it, and the names match `.mode-a/` and `evidence/W09/` |
| Q3 | Yiddish product and target names? | **Yes:** Yiddish xcodegen target and `PRODUCT_NAME`, ASCII bundle identifier. For the cli the executable gets a Yiddish name too, and the original's `commandName` string changes to match before the final conversion | H2's default already says the product names become Yiddish at W09. W01.8 proved it builds. The user's "100% Yiddish" is about what people see |
| Q4 | The rule of the English scan (task 0091 N1, G6) | §2.2 W09x.5: Unicode-script Latin; comments scanned except a leading `MARK:`/`TODO:`; string text, numeric literals and regex literals not scanned | A number is not a keyword or a name, and Swift's syntax requires those letters. A regex is parked (B1, G6). Comments are part of what a Yiddish reader reads, and the apps already have no Latin in comments |
| Q5 | Built-in attributes (`@escaping` …) | Dictionary 5 gains `attributes:`. B→C writes English, and they are counted as a fallback class `attribute`, with a task | B3's default puts attributes in dictionary 5, and every dictionary-5 entry is a fallback with a task. W11 can close it as `wontfix` with the compiler's error as evidence |
| Q6 | Implicit names `error`, `newValue`, `oldValue` | Mode C spells out the binding with the Yiddish name (`catch let טעות`, `set(נײַ־װערט)`, `didSet(אַלט־װערט)`), recorded in the source map so that C→B removes it. If B→C→B cannot then be made byte-exact, fall back to English with class `implicit-name` and a task | It means exactly the same, keeps Mode C free of English, and changes no line |
| Q7 | The compiler's `subscript(keyPath:)` | English label in B→C, class `builtin-label`, with a task | No wrapper can add a subscript to every type |
| Q8 | Tuple labels of framework types (`offset`, `element`) | English in key-path components and non-call member accesses, class `tuple-label`, with a task. Do not rewrite the app to avoid `enumerated()` | A typealias cannot rename a tuple label. Writing an English framework name is always safe, because the library is renames only. Bending the original to the tool is what the earlier attempts did |
| Q9 | Requirements of refined protocols | The manifest records each selected protocol's parents (from the interface). B→C applies the requirements of every protocol a conformance reaches | Without it `configuration` silently falls back to the default (P7(b)). It is the same rule, applied completely |
| Q10 | Uses of a renamed stored property (B7) | The plugin runs a per-target prepass (like `implicit-imports`) that writes a generated file listing each project type's renamed properties. Each per-file B→C reads it for memberwise labels and for `self.X` and bare `X` inside the type. Reads through other values stay Yiddish (they compile through the wrapper) | B→C is per file today, while the memberwise initializer and its callers sit in different files. B7 said "fix with the index or in W11", but the apps do not compile without it |
| Q11 | Associated types in `where` clauses | English (requirement class) when the base is a generic parameter, `Self` or an associated type and the name is a manifest requirement type | Swift refuses a protocol-extension typealias there (charts `Models:5`) |
| Q12 | `wrappedValue` in property-wrapper initializers | The generator keeps the label English in those wrappers. It is not counted in W09x.10, because no Mode C of the apps contains it | The compiler supplies the label. The `.gikh` text never shows it unless written out |
| Q13 | Darwin's math functions (`sin`) | Wrap them in the Foundation group (module יסוד, which re-exports Darwin), selected like any symbol | `import ״יסוד` is what the apps write. A Darwin module of its own would need its own Yiddish module name for one function |
| Q14 | Variadic `print` | Stays an English fallback (task 0095). No joining wrapper | A wrapper that joins its arguments is not a rename |
| Q15 | The viewer's highlighter harness | Convert it (`Harness/main.gikh`; 13 words; the B2 escape in the original). Build it with `gikh compile` (P14). W10.3's locked test runs it | W09x.4 applies to it, and W10.3 needs a test of the Yiddish highlighter, not the English one |
| Q16 | The viewer's samples | Put them through `gikh fmt` and commit them in fmt form. W09x.6 covers them; W09x.5 does not (they are documents, and one LTR run is deliberate) | The user: "any .gikh file that is not wrapped in a RTL marker is invalid". They are data, not app sources |
| Q17 | How screenshots of interactive states are taken | A small AX/CGEvent helper driven by `screens.tsv`. **The user grants Accessibility** to the process that runs the GUI queue, once. Rows that cannot be synthesized (b row 11, pinch) are `manual`: the user takes that one screenshot, and the app's tag waits for it | No launch-argument "demo modes" in the originals: they would be app code written only for the check. A pinch has no public way to be synthesized |
| Q18 | The viewer's launch | With a sample document | `DocumentGroup(viewing:)` with no file shows only the open panel (risk 8) |
| Q19 | The cli's expected Yiddish transcript | Committed, and accepted only if the English transcript with the derived names substituted equals it (§2.2 W09x.8) | A transcript captured from the first Yiddish run would otherwise be taken on trust |
| Q20 | What W09x.10 counts | Occurrences and distinct names per class; a PROGRESS.md table that the check compares (§2.2) | "By kind" means one number per class. A table the check compares cannot drift |
| Q21 | Add W09x.11, W09x.12 and W09.0 to the W09 checks | **Yes** | Compiling is not proof. H1, F5 and the silent `configuration` all compile. The handover lets checks be added; W05.8 and W06.6 did the same |
| Q22 | Converting again after a lexicon or library change | §1.4: W09x.3b fails on purpose. Mode A is regenerated with the old tool before merging, then converted again, and everything is committed together | Canonical words "must be used" (design). Committed Yiddish that the tool would no longer write is stale |
| Q23 | Changes to the originals during W09 | Allowed before an app's final conversion, each recorded in that app's report. W09x.2's evidence is redone (the hash forces it) | Product names, `commandName`, the harness's escape, and fixes the first launch shows |
| Q24 | Where GUI checks write evidence | Outside the tree (`GIKH_EVIDENCE_OUT`); the orchestrator copies the files in and commits them | W04.4b's flag wrote into the tree and failed the runner's tree rule |
| Q25 | DerivedData | One per app, under `Examples/<app>/.build/` | Isolation between apps and between workspaces. The disk cost is R6 |
| Q26 | The member words of the four D-0063 types | Drafted properly by the translator (P2), as suggestions | Translations never block, but the words have to exist |
| Q27 | CHECKLIST locations after the move | `<Stem>.gikh:N`; same line numbers (measured) | A↔B and B→C keep lines |
| Q28 | An expression the type checker gives up on only in Yiddish | Treat it as a library or ranking defect with a task. Never split the original without a decision | Splitting would bend the example to the tool |
| Q29 | Order of the apps and tags | d, e, b, c, a; one tag per app (`w09d-done` …) | Fewest new rules first; the viewer gates W10; the cli needs the most library work |
| Q30 | Should the tool's `.gikh` stems be Yiddish (G1)? | Keep the default (English stems). Ask the user again at W09, because the apps make the question visible | Changing it later is a renaming in both directions, which is cheap. W09x.5 scans contents only |

---

## 4. Risks

**R1. The viewer's nine launch risks** (`evidence/W09/mode-a-viewer-report.md`). Every one is
seen first on the **Mode A** launch (W09e.2, GUI queue), before conversion, so that fixes go into
the original.

| # | Risk | Where it shows | If it fails |
|---|---|---|---|
| 1 | Markers drawn as visible glyphs by TextKit 2 | W09e.9 screen "file open"; W10.2 | glyph-hiding layout step: a bigger change to `SourceTextView` |
| 2 | RTL paragraph style not taking effect; trailing-comment lines differ | W09e.9; W10.2 | set direction on the text container as well; check E4 lines |
| 3 | Hebrew falls back to a proportional font in SF Mono | W09e.9 (indentation still aligns: spaces) | accepted, noted for the user |
| 4 | `open -a` / UTI refused (stale Launch Services claim) | W09e.8 launches with a document; W10.1 | `lsregister -f` on the built app inside the check, logged |
| 5 | Clicking in the NSTextView does not focus the pane | W09e.9 tiling row | header click (SCREENS.md says so) |
| 6 | `HSplitView` with dynamic panes: dividers and widths | W09e.9 tiling rows; W10.5 | fixed minimum widths |
| 7 | RTL sidebar rows and disclosure triangles; selection sync loop | W09e.9 sidebar row; W10.4 | the guard already in `Workspace` |
| 8 | Launch with no document shows only the open panel | W09e.8 (launched with a document) | expected behaviour |
| 9 | Sibling files not readable under App Sandbox | W09e.9 sidebar row | the app is not sandboxed. If W09 ever requires it, security-scoped folder access |

**R2. Silent changes of meaning.** These compile and run differently:
- sibling overloads (0110, H1);
- requirements with defaults (`configuration`, `CodingKeys`, `run()`);
- `CGFloat` vs `Double` (F5).

W09x.11 and W09x.12 exist for these. Without them a green build proves nothing about meaning
(reviewer-w07's handoff, point 3).

**R3. Runtime-only failures.**
- SwiftData `#Predicate` shapes (d);
- Charts gestures and scrolling (c);
- a persisted English store (d: launch with `--in-memory`);
- JSON written by the English cli is not readable by the Yiddish one (a: the transcript makes its
  own).

The GUI rows and the transcript are the only checks of these.

**R4. Type-check time.** Wrapped generic functions (`min`, `max`, arithmetic) add overloads. Two
charts expressions time out today, both containing errors. If one stays after P13, it is a library
defect (Q28).

**R5. Network.** Xcode resolves swift-argument-parser for the root package in each app's
DerivedData. A fresh clone (W12.1) or a cleared `.build` needs network or a warm SwiftPM cache.
The check must say so when resolution fails, not report "build failed".

**R6. Disk.** On 2026-11-30 at 05:48Z the data volume was full and a build failed with
`No space left on device`. Each Mode B app builds swift-syntax, the tool and the library again in
its own DerivedData (not measured: expect about 1 GB each, against 120 MB for a Mode A build). Old
workspaces under `.worktrees/` are about 1 GB each.

**R7. Parallel builds** (task 0112). Five app builds plus other lanes. Until 0112 reports, the
GUI-queue runs and the app builds run one at a time.

**R8. Lexicon changes make committed `.gikh` stale** (W09x.3b fails). This is by design; §1.4 has
the procedure. The danger is someone "fixing" the check instead.

**R9. Locked checks W07.5 and W07.8 read `.mode-a/`** (`GIKH_MODE_A_DIR`). Keep `.mode-a/` until
W12. In a fresh clone, run `scripts/examples/mode-a.sh` first and point `GIKH_MODE_A_DIR` at its
output. Otherwise those steps print NOT RUN, and under `GIKH_SAVE_EVIDENCE` they fail.
`.mode-a/charts/SYMBOLS.md` holds corrections that exist only in the main checkout (D-0063).
Moving SYMBOLS.md into `Examples/` makes them durable.

**R10. GUI permissions and the screen.** Screen Recording and (Q17) Accessibility, a locked
screen, and the user's hold. GUI items block only their app's tag; everything else continues.

**R11. Typing Yiddish flags** (H3) and misaligned ArgumentParser help (string report "Unsure" 11).
These are accepted and visible in the transcript.

**R12. `gikh-fallbacks.yaml` is looked up from the file up to `/`** (D-0038). A stray file in the
user's home folder would change the example builds. W09x.10's report names the file it used.

**R13. The per-target prepass (Q10)** adds an ordering dependency between plugin commands in
SwiftPM and in Xcode. W04.10 and the D-0067 base-name check are the precedent: test it in both
build systems.

**R14. A word that becomes ambiguous.** A merged word could give two English words one Yiddish
form in different namespaces (allowed), and then `to-english` without a build warns (G4).
W09x.3's "zero warnings" catches it. The remedy is a sense choice in `לעקסיקאן.yaml`.

**What W09's layout must not block:**
- **W10.1 and W10.4:** the UTI and document type stay in the Mode B `project.yml`, and the sample
  project stays at `Examples/viewer/Samples/בײַשפּיל`.
- **W10.2:** a fmt-formatted sample exists (E4).
- **W10.3:** `SyntaxHighlighter.gikh` and `KeywordList.gikh` stay standard-library only, so the
  harness compiles them with `gikh compile` outside the app (P14, E3). The locked test is a check
  script with a golden of the harness's output.
- **W10.6:** the W09e checks must survive W10's additions. W09e.9 compares against `SCREENS.md`,
  which W10 extends.
- **W11.1:** every new fallback class gets a task of kind `fallback` in W09.
- **W11.2:** W09x.10's report and table are the "before" numbers. The format must stay stable.
- **W12.1:** everything a W09 check needs is committed (hashes, specs, transcripts, samples, the
  evidence that W09x.2, .8 and .9 compare against). Network is needed (R5).
- **W12.3:** screenshots are named `evidence/W09/<app>/screens/NN-<slug>.png`, so the index is
  generated.

---

## 5. Lanes

| Lane | Who | Workspace | Work | Can start |
|---|---|---|---|---|
| L0 GUI | orchestrator only | `.worktrees/checks` | The Mode A launches and screenshots of b–e (task 0056 step 2, W09x.2), including the viewer's nine risks. Later, the W09x.2/.8/.9 GUI checks per app | **now**. It exposes fixes to the originals before conversion |
| L1 checks author | one agent (opus) | its own workspace | `scripts/examples/*` and `scripts/checks/W09*.sh` for W09.0 and W09x.1–.12, the UI helper, `screens.tsv` per app. Locked after the first real run | now, against the prototype in `$CLAUDE_JOB_DIR/tmp/design-w09/` |
| L2 B→C tests | one agent (opus), not the implementer | its own | §2.3 suites W09_1–W09_6 (P7–P12). tests-0104 continues P6 | now |
| L3 B→C implementer | one agent (opus) | its own | P6–P12 against L2's locked tests. **One writer** of B→C and the plugin | after L2 locks |
| L4 library | generator tests author, then implementer | their own | P2–P5, P15 (with tests-0110 and tests-0106 already running) | P1 after W08; the rest now (tests) |
| L5 translator | translator (opus) | scratch lexicon copy | P2's seven member words; E3's 13 harness words; anything W09.0 still lists | now |
| L6 app integrator | one agent (sonnet or opus) for all five, for consistent conventions | its own | `Examples/<app>/` skeletons: Mode B `project.yml`, moved and updated `.md` files (CHECKLIST to `.gikh`), cli transcript scripts and the English transcript, viewer tools (E1, E4), the original's edits (Q3, E2). Trial builds against the prototype | now. The final conversion only after W09.0 passes |
| L7 reviewer | independent (opus) | a workspace at the app's tag commit | per app, against W09x.1–.12; looks at every screenshot | at each app's tag |

**What cannot run in parallel:**
- Lexicon merges and library regeneration: one writer, after W08, then sequenced by the
  orchestrator. They change `CompiledLexiconText`, `CompiledSpellingTable`, the library and the
  manifest that B→C reads.
- B→C and plugin changes (L3): one writer.
- The final conversions: after L3 and L4 are merged and W09.0 passes, one app at a time in the
  order of Q29 (each app's checks join then).
- GUI runs: the orchestrator, one at a time, screen unlocked.
- Heavy builds (`xcodebuild` of the apps, `swift build` of the library) until task 0112 says
  parallel builds are safe; mind the disk (R6).
