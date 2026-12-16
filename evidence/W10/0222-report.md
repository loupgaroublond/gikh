# Task 0222: the viewer harness's library symbols (report)

Lane: implementer of task 0222, jj workspace `.worktrees/t0222`, base `201500d4` (D-0170).
Goal: `gikh compile Examples/viewer/Sources/SyntaxHighlighter.gikh Examples/viewer/Sources/KeywordList.gikh
Examples/viewer/Harness/main.gikh` builds and prints `ALL PASS`.

## Result in one paragraph

The harness **builds in Yiddish** (0 errors, 0 warnings; at the base 8 errors). Run on
`Examples/viewer/Resources/Keywords.txt` and `Examples/viewer/Samples` it prints `FAILURES: 1`, and
the **English original fails the same way** with the same inputs: the hand-written case
`"#אויב #פֿאַרבאָרגן"` of `Harness/main.swift` expects `#אויב` (two vavs) to be a keyword, while the
keyword list, respelled by the spelling pass (a29b077d, task 0189), has `#אױב` (ligature). The English
harness passes (`ALL PASS (14 cases, 4 sample files)`) only with the stale keyword list in the main
checkout's `.mode-a/viewer/Resources/`. Making it pass needs an edit of the viewer's original (the case
string), which this lane may not make: reported to the orchestrator, proposed for task 0223 (§6).

## 1. What the compile showed, round by round

| Round | Errors | What they were |
|---|---|---|
| base | 8 | `CommandLine.arguments`, `String(contentsOfFile:encoding:)`, `exit(_:)` (×2), `zip(_:_:)`, `allSatisfy(_:)` (×2, shown as "cannot convert `_` to `Bool`"), the enumerator line ("failed to produce diagnostic") |
| 1: the ten symbols of the task selected | library did not build | the wrapper of `CommandLine.arguments` forwarded its **deprecated setter** (`-warnings-as-errors`): generator fix 1 |
| 2: after fix 1 | 5 | `exit(_:)` (×2); `String.UnicodeScalarView.startIndex`; the "`String` range subscript" (`subscript 'אינדעקסירונג(_:)' requires … 'Int' be equivalent`); `allSatisfy` on a slice |
| 3: `Substring.unicodeScalars`, `UnicodeScalarView.startIndex` selected | 2 | `exit(_:)` only: generator fix 2 |
| 4: `exit(_:)` selected through fix 2 | **0** | builds; runs with 1 failure (§6) |

**The "String range subscript" is not a wrapper defect.** `טעקסט[$0.אינטערװאַל]` is a `Substring`; its
`.יוניקאָד־סקאַלאַרן` did not exist (only `String.unicodeScalars` was selected), the closure failed to
type-check, and the compiler reported its last candidate, the standard library's *unavailable*
`String.subscript<R>(bounds: R) where R.Bound == Int` ("cannot subscript String with an integer range";
the note in the log names `Swift.String.subscript`). No wrapper subscript exists for `String` at all
(subscripts that write only `_` are never wrapped, D-0061). Selecting `Swift.Substring.unicodeScalars`
removed the error; no generator change.

## 2. Symbols selected, their Yiddish names and how each is derived

Twelve lines in `bibliotek/selection.yaml`. Every name is what the generator makes from words already in
`lexicon/suggested.yaml` (§15.1); each is **exactly** the name `Harness/main.gikh` already writes (A→B
wrote them from the same lexicon when the viewer was converted). Test `T0222_1_HarnessLibrary` pins both.

| Selected (namespace, signature) | Yiddish (manifest) | Words (suggested.yaml) |
|---|---|---|
| `Foundation`, `exit(_:)` | `יציאה(_:)` | exit יציאה |
| `Foundation.FileManager`, `enumerator(at:includingPropertiesForKeys:options:errorHandler:)` | `אױסרעכענער(בײַ:אַרײַנגערעכנט־אײגנשאַפֿטן־פֿאַר־שליסלען:אָפּציעס:טעות־באַהאַנדלער:)` | enumerator, at, including, properties, for, keys, options, error, handler |
| `Foundation.NSEnumerator`, `allObjects` | `אַלע־אָביעקטן` (fallback context `override`: an `open` member) | all, objects |
| `Swift`, `zip(_:_:)` | `צונױפֿפּאָרן(_:_:)` | zip |
| `Swift.CommandLine`, `arguments` | `אַרגומענטן` (read-only wrapper, fix 1) | arguments |
| `Swift.Range`, `lowerBound` | `נידעריקער־גרענעץ` | lower, bound |
| `Swift.Range`, `upperBound` | `אױבערשט־גרענעץ` | upper, bound |
| `Swift.Sequence`, `allSatisfy(_:)` | `אַלע־באַפֿרידיקן(_:)` | all, satisfy |
| `Swift.String`, `init(contentsOfFile:encoding:)` | `(אינהאַלטן־פֿונעם־טעקע:קאָדירונג:)` | contents, of, file, encoding |
| `Swift.String`, `init(format:_:)` | unwrapped, `variadic` (fallback task 0095): B→C writes `String(format: …)` as `print` | — |
| `Swift.String.UnicodeScalarView`, `startIndex` | `אָנהײבן־אינדעקס` | start, index |
| `Swift.Substring`, `unicodeScalars` | `יוניקאָד־סקאַלאַרן` | unicode, scalars |

Notes. The task named `FileManager.enumerator(at:includingPropertiesForKeys:)`: the declaration's full
signature has two defaulted parameters; the selection names it in full (BG §5), the harness's call leaves
them out. `FileManager.DirectoryEnumerator.allObjects` is declared on `NSEnumerator` (selected where
declared, BG §5).

**New words for the user: none.** Every word was already a suggestion; nothing was added to
`suggested.yaml`, `candidates.yaml` or `LEXICON-REVIEW.md`, and `canonical.yaml` is untouched.

## 3. The generator changes (tests first)

1. **An accessor marked deprecated or unavailable is not forwarded**
   (`Sources/GikhCore/InterfaceReading.swift`, `accessors(_:)`). `CommandLine.arguments` is
   `{ get @available(*, deprecated, …) @available(swift, obsoleted: 6.0) set }`; the wrapper's `set` called
   the deprecated setter and ״גיך failed to build. The accessor's own `@available` attributes are judged
   with the declaration rule (BG §6.3); the wrapper is now `get` only. No existing wrapper changed (the
   regenerated library only gains lines).
2. **`submodule:` on a Clang interface item** (`BibliotekConfig.swift`, `BibliotekConfigLoader.swift`,
   `Sources/gikh/BridgeCommand.swift`). `exit(_:)` is declared in `_DarwinFoundation3._stdlib`, an
   *explicit* Clang submodule; `swift-synthesize-interface -include-submodules` prints only `import` lines
   for explicit submodules, so no configured synthesis contained it (Darwin's 54 332 lines do not either).
   `-module-name _DarwinFoundation3._stdlib` without `-include-submodules` prints it (253 lines).
   `bibliotek/config.yaml` gains `{module: _DarwinFoundation3, clang: true, submodule: _stdlib}` and
   `_DarwinFoundation3` in the Foundation group's modules (so ״יסוד `@_exported import`s it and the wrapper
   calls `_DarwinFoundation3::exit(p0)`). Manifest input `clang:_DarwinFoundation3` (the label W07.1 expects); 26
   interfaces. Documented in `docs/bibliotek-generator.md` §4 and §7.3. **Needs a D-entry** (§7).

Tests: `Tests/GikhCoreTests/T0222_1_HarnessLibrary.swift`, fixture `Tests/Fixtures/T0222/` (own commit,
then the lock commit adding the 7 new files). 9 tests (14 cases with arguments). Red at the base, shown by
running them on the test commit without the implementation: the three deprecated/unavailable setter
cases, `aClangItemMayNameASubmodule` (`unknownKey … "submodule"`), the real-library tests; the controls
(`anAvailableSetterIsStillForwarded`, `withoutTheKeyThereIsNoSubmodule`, the refusals,
`eachYiddishNameIsWrittenInTheHarness`) pass at the base. The suite reads `InterfaceLocation.submodule` by
reflection so that the test target compiles at the base. All 9 pass with the change.

## 4. Mode C of the apps, before and after

`gikh to-hybrid` of every directory with `.gikh` files of the five apps, with the gikh of the base and the
gikh of this change: **identical for all five apps' `Sources/` and the viewer's `Samples/`**. The one
difference is the harness itself, line 20: `״שטריקל(פֿאָרמאַט: "<%04X>", …)` becomes
`״שטריקל(format: "<%04X>", …)` (the variadic fallback of `String(format:_:)`, as `print`).

## 5. Checks

Before: the base `201500d4`, from PROGRESS.md (2026-12-16T12:10Z) and the test plan (W10.3); not rerun.
After: this change (commits below), `NO_COLOR=1 GIKH_MODE_A_DIR=<main checkout>/.mode-a scripts/check.sh --only <ID>`,
one at a time.

| Check | Before | After |
|---|---|---|
| `swift test` (whole) | 1319 tests, none failing (D-0167 count) | **1328 tests in 190 suites, all pass** (the 9 new ones of T0222 included); run twice, the second after the W07.1 label fix (714 s) |
| W07.1 | pass | pass (first run failed: the manifest input was `clang:_DarwinFoundation3._stdlib`, which W07.1 does not match to the configured item; the label is now `clang:<module>`, run again: pass) |
| W07.5 | pass | pass |
| W07.8 | pass | pass |
| W09.0 (and W09.0b) | pass | pass |
| W09e.1, W09e.10, W09e.11, W09e.12 | pass | pass |
| W09e.2 to W09e.7 | pass | pass (each) |
| W09a.8 | pass | pass |
| W09a.11, W09b.11, W09d.11 | pass | pass |
| W09c.11 | fail (one key-path line, task 0169) | fail, the same: `1 differing lines are not on the known-differences list; first: WeatherStore:74` |
| W10.3 | fail: the harness does not build (8 errors) | fail, one step later: the classification test passes (31 cases, 14 files), its negative control passes, **the harness builds with `gikh compile`**, then runs `FAILURES: 1` (§6). The colour and screen steps are not reached |

`gikh bridge --generate --check`: 15 files identical; `--forms`, `--verify-dictionary` (894 entries),
`--lexicon-check` (0 missing), `--coverage` (875 selected, 0 uncovered): all exit 0.
`python3 -I scripts/testlock.py verify`: `1379 locked file(s) verified`.

**Proposed lock change: none.** No golden, count, fallbacks table or known-differences list moved: the
whole `swift test` passes and every check above that passed still passes. No patch is written under
`evidence/W10/0222-proposed-lock-change/`.

## 6. What blocks ALL PASS: the harness's case against the respelled keyword list

| Run | Keywords.txt | Result |
|---|---|---|
| English original (`.mode-a/viewer`, swiftc -swift-version 6) | `.mode-a/viewer/Resources` (114 words, `#אויב`) | `ALL PASS (14 cases, 4 sample files)` |
| English original | `Examples/viewer/Resources` (115 words, `#אױב`) | `FAILURES: 1` |
| Yiddish harness (`gikh compile`, this change) | `Examples/viewer/Resources` | `FAILURES: 1`, the same case |

The failing line: `FAIL אינטערפּונקציע[#] נאָמען[אויב] אינטערפּונקציע[#] נאָמען[פֿאַרבאָרגן]`. Proposed fix,
in the original (task 0223, which edits the original once and re-pins): in `Harness/main.swift` write the
case as `"#אױב #פֿאַרבאָרגן"` with expected `"#אױב"` (and regenerate `main.gikh`). Not made here.

## 6a. Acceptance as amended by the orchestrator (2026-12-16)

The harness builds in Yiddish with 0 errors and its only failure is that one case: **met.** W10.3, step
by step (`check.sh --only W10.3` on `wuvotout`'s tree):

| W10.3 step | Result |
|---|---|
| the locked classification test (`w10_highlight.py`, 31 cases, 14 `.gikh` files) | PASS (`ALL PASS: 31 cases equal expected.txt, 14 .gikh files covered exactly`) |
| its negative control | PASS |
| `Harness/main.gikh` built with `gikh compile` | PASS (0 errors, 0 warnings) |
| the harness run | FAIL: `FAILURES: 1`, the case of §6 only (every other case and the 4 sample files PASS) |
| probe `colours`, ΔE ≥ 20, bundled `Keywords.txt`, screen | not reached (the check stops at the first failure) |

The two edits of the original (the case string, and `.mode-a/viewer/Resources/Keywords.txt`) are added
to `tasks/0223-viewer-original-w10-edits-and-repin.md`, with this evidence.

## 6b. Does dropping deprecated or unavailable accessors remove anything from the current library?

No. The regenerated library's diff (`jj diff -r rmzqzvvm` over `Sources/ביבליאָטעק/`,
`Sources/GikhCore/Generated/CompiledBibliotek.swift`, `bibliotek/manifest.yaml`) has **no removed line**:
only the new symbols' wrappers (84 lines in ״גיך and ״יסוד), the `@_exported import _DarwinFoundation3`
line, their manifest entries and the manifest input `clang:_DarwinFoundation3`. Every wrapper `set` and
`_modify` of the five apps' library is unchanged; the rule only made the new `CommandLine.arguments`
wrapper read-only.

## 7. Needs a decision

- `submodule:` in `bibliotek/config.yaml` (§3 item 2): a configuration key the design does not have.
  Alternatives considered: a committed hand-written excerpt interface (a `file:` item) — rejected, it is
  not derived from the SDK; leaving `exit(_:)` unselected — the harness cannot build.
- The harness case (§6).
- `Examples/viewer/SYMBOLS.md` line 105 still says the harness's symbols are "not converted"; it is the
  viewer's document, not edited here.
