# Review of task 0222 (the viewer harness's library symbols)

Reviewer: independent (claude-opus-5-5), jj workspace `.worktrees/t0222`, on `wuvotout` (02e3a38c);
base `201500d4` (xmszlvyo). Rule applied: D-0164 (one round; a finding blocks only if it affects the five
apps or an ordinary program on the normal build path, a check could pass wrongly, or the change is not
what it claims).

Scratch: `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/rev-0222/` (deleted at the end).

## 1. Lexicon

`jj diff --from 201500d4 --to wuvotout --stat`: no file under `lexicon/` changed (23 files; the only
`lexicon/` paths are the T0222 test fixture `Tests/Fixtures/T0222/lexicon/*`). `canonical.yaml` untouched.

Every word of the eleven Yiddish names is an entry, in exactly the form used, of `lexicon/suggested.yaml`
or `lexicon/canonical.yaml` (no inflection by the generator, no new form):

| Name | Words (file) |
|---|---|
| `יציאה(_:)` | exit (suggested) |
| `אױסרעכענער(בײַ:אַרײַנגערעכנט־אײגנשאַפֿטן־פֿאַר־שליסלען:אָפּציעס:טעות־באַהאַנדלער:)` | enumerator, at, including, properties, keys, options, error, handler (suggested); for (canonical) |
| `אַלע־אָביעקטן` | all, objects (suggested) |
| `צונױפֿפּאָרן(_:_:)` | zip (suggested) |
| `אַרגומענטן` | arguments (suggested) |
| `נידעריקער־גרענעץ` | lower (canonical), bound (suggested) |
| `אױבערשט־גרענעץ` | upper, bound (suggested) |
| `אַלע־באַפֿרידיקן(_:)` | all, satisfy (suggested) |
| `(אינהאַלטן־פֿונעם־טעקע:קאָדירונג:)` | contents, of, encoding (suggested); file (canonical) |
| `אָנהײבן־אינדעקס` | start, index (suggested) |
| `יוניקאָד־סקאַלאַרן` | unicode, scalars (suggested) |

Each name occurs verbatim in `Examples/viewer/Harness/main.gikh` (grep, 1 to 5 times each). No name is
built from a word the user never saw as an entry; nothing needs to go to `LEXICON-REVIEW.md`.
(Observation only, not a finding of this change: the pair `נידעריקער־גרענעץ` / `אױבערשט־גרענעץ` is
asymmetric — comparative "lower" from canonical, superlative "upper" from suggested — the lexicon's
words as they stand.)

## 2. Generator change 1: deprecated or unavailable accessors

**No existing wrapper changed.** `jj diff --from 201500d4 --to wuvotout` over `Sources/ביבליאָטעק/`,
`Sources/GikhCore/Generated/CompiledBibliotek.swift` and `bibliotek/manifest.yaml`: additions only (no `-`
line other than the file headers). `gikh bridge --generate` run twice on `wuvotout`: both outputs equal the
committed library (`jj diff` empty for every generated file) and each other (`diff -r` of copies).

Own fixture through the generator (a scratch suite and fixture area `ZZR0222`, run with `GenFixture`,
deleted afterwards, never committed), one `Kit.Line` with:

| Property | Accessor attribute | Wrapper |
|---|---|---|
| `alpha` | `set` `@available(iOS, unavailable)` | get, set, _modify (kept: right, macOS is judged) |
| `epsilon` | `set` `@available(iOS, deprecated: 10.0)` | get, set, _modify (kept: right) |
| `gamma` | `set` `@available(macOS, unavailable)` | get only (right) |
| `delta` | `set` `@available(macOS, obsoleted: 10.15)` | get only (right) |
| `subscript(at:)` | `set` `@available(*, deprecated)` | get only (right) |
| `beta` | **`get`** `@available(*, deprecated)`, plain `set` | get, set, _modify: the wrapper's `get` still calls the deprecated getter |

Findings (none blocking under D-0164; no selected symbol of the current library is affected):

- **F1 (minor, claim wider than the code).** The comment in `InterfaceReading.swift` `accessors(_:)` and
  `docs/bibliotek-generator.md` §7.3 say an accessor marked deprecated or unavailable "is not forwarded";
  for a **getter** that is not so: the skipped getter only loses its effects/modifier (`getter` is nil),
  and the generated wrapper still writes `get { self.beta }`, which would fail the library under
  `-warnings-as-errors` exactly as `CommandLine.arguments`' setter did. (If such a getter were `async`
  or `throws`, its effects would now also be lost.) A getter so marked should make the whole
  declaration unwrapped (reason `deprecated`/`unavailable`), or the text should say "setter". Task.
- **F2 (minor, silent).** A dropped setter is recorded nowhere: the manifest row is an ordinary `var`;
  `--coverage` counts it as wrapped; no fallback report line. A program that assigns a property whose
  setter is only *deprecated* on macOS compiles with a warning in English and fails in Yiddish ("get-only
  property"). Today the one affected symbol is `CommandLine.arguments`, whose setter is also
  `obsoleted: 6.0` in Swift, so English Swift 6 refuses the assignment too: no app or ordinary program
  is affected now. Before this change such a selection broke the library's build, so this is an
  improvement; the report of a dropped setter belongs in a task (e.g. a manifest mark `readOnly:
  deprecated-setter`, listed by `--coverage`).

## 3. Generator change 2: `submodule:`

- `_DarwinFoundation3._stdlib` synthesized alone (SDK of this machine, `-target arm64-apple-macos27.0`):
  253 lines, 96 functions. Of these, only `exit` is selected (`comm` of its function names against the
  Foundation namespace's selected names); nothing else becomes selected. `--coverage`: 875 selected,
  0 uncovered; no ambiguity reported. The `@_exported import _DarwinFoundation3` in ״יסוד adds nothing a
  Foundation program did not already see (Foundation re-exports Darwin); the five apps' Mode C is
  compared in §6.
- `gikh bridge --generate --check` (15 files identical), `--coverage`, `--verify-dictionary` (894
  entries), `--lexicon-check` (0 missing), `--forms`: all clean on `wuvotout`. Reproducible: §2.
- `exit` keeps `Never`: `@_transparent public func יציאה(_ p0: Swift.Int32) -> Swift.Never {
  _DarwinFoundation3::exit(p0) }`; the harness uses it in `guard … else` bodies and builds with 0
  warnings (§6).
- **F3 (minor).** `docs/bibliotek-generator.md` says "one Clang item per module", and the manifest input
  label of a submodule item is `clang:<module>`; nothing enforces it: the loader accepts
  `{module: X, clang: true}` together with `{module: X, clang: true, submodule: s}` and both would be
  labelled `clang:X`. Not the case in `bibliotek/config.yaml`. A refusal in the loader is a task.
- **F4 (process, already raised by the lane).** `submodule:` is a configuration key the design does
  not have and needs a D-entry (report §7); `DECISIONS.md` has none in this change. The orchestrator
  writes it at merge.

## 4. Locked files

`quwynmwr` touches only `Tests/tests.lock`: 7 lines added, 0 removed (the 7 new files of `mpntxovl`).
`mpntxovl` adds 7 files and changes none; `rmzqzvvm` and `wuvotout` touch nothing under `Tests/`,
`scripts/`, `Spikes/`. `python3 -I scripts/testlock.py verify`: `1379 locked file(s) verified`.

## 5. Mutations (T0222 suite, `swift test --filter T0222_1`)

| Mutation | Result |
|---|---|
| M1: the `continue` for a skipped accessor removed (deprecated setters forwarded again) | killed: `aDeprecatedOrUnavailableSetterIsNotForwarded`, all 3 cases, 9 issues |
| M2a: `submodule:` read but dropped by the loader | killed: `aClangItemMayNameASubmodule`, 2 issues |
| M2b: `submodule:` ignored by `BridgeCommand` (whole module, `-include-submodules`) | **survives the suite** (the synthesis runs a subprocess on the SDK, outside unit tests); caught by `gikh bridge --generate --check`: `selection.yaml:175: Foundation exit(_:) is in no interface`, exit 1 (the check W07.1 runs) |
| M3: `zip(_:_:)` removed from the selection, library regenerated | killed: `theLibraryWrapsEachSymbolUnderTheHarnesssName` |
| M4: the word for "objects" respelled in `suggested.yaml`, library regenerated | killed: `theLibraryWrapsEachSymbolUnderTheHarnesssName` (the name of `allObjects`) |

All mutations reverted (`jj restore --from wuvotout`); the working copy afterwards differs from
`wuvotout` only by this report.

## 6. Runs

All on `wuvotout`'s tree, one at a time.

| Run | Result |
|---|---|
| `swift test` (whole) | **1328 tests in 190 suites passed** (733 s), none failing |
| `gikh compile Examples/viewer/Sources/SyntaxHighlighter.gikh Examples/viewer/Sources/KeywordList.gikh Examples/viewer/Harness/main.gikh -o <scratch>/harness` | exit 0, **0 errors, 0 warnings** |
| the harness on `Examples/viewer/Resources/Keywords.txt` and `Examples/viewer/Samples` | exit 1, 17 `PASS`, `FAILURES: 1`; the one `FAIL` is `אינטערפּונקציע[#] נאָמען[אויב] אינטערפּונקציע[#] נאָמען[פֿאַרבאָרגן]` (the `#אויב` case against the respelled list); output byte-identical to the lane's `evidence/W10/0222-harness.txt` |
| English original (`.mode-a/viewer`: `SyntaxHighlighter.swift`, `KeywordList.swift`, `Harness/main.swift`, `swiftc -swift-version 6`), same inputs | exit 1, `FAILURES: 1`, the same case (`FAIL punctuation[#] name[אויב] …`); with `.mode-a/viewer/Resources/Keywords.txt`: `ALL PASS (14 cases, 4 sample files)`. The lane's account (§6 of its report) holds |
| `check.sh --only W07.1` | pass (6 passed, 0 failed) |
| `W07.5` | pass (4/0) |
| `W07.8` | pass (4/0) |
| `W09e.3` | pass (4/0) |
| `W09e.10` | pass (4/0) |
| `W09e.11` | pass (4/0) |
| `W09a.8` | pass (4/0) |
| `W09a.11` | pass (4/0) |

All checks with `NO_COLOR=1 GIKH_MODE_A_DIR=/Users/yankee/Documents/Projects/gikh/.mode-a`.

**Mode C of the five apps, before and after.** `gikh` built at the base (`jj new 201500d4`, `swift build
--product gikh`) and at `wuvotout` (binaries differ; the rebuild at `wuvotout` afterwards is byte-identical
to the first, so the comparison used the right binaries). With each: `gikh to-hybrid <dir> -o <out>
--fallback-report <out>.tsv` for `Examples/{charts,cli,swiftdata,swiftui,viewer}/Sources`,
`Examples/viewer/Samples` and `Examples/viewer/Harness`; then `diff -r` of the two output trees.
**Identical** for all five apps' `Sources/` and the viewer's `Samples/` (`.swift`, `.gikhmap`, fallback
reports). The only difference is the harness, line 20: `״שטריקל(פֿאָרמאַט: …)` becomes
`״שטריקל(format: …)` with a new `variadic 0095` row in its fallback report — exactly what the lane
reported (the variadic fallback of `String(format:_:)`).

## Summary of findings

None blocking under D-0164: no app or ordinary program on the normal build path is affected, no check
can pass wrongly because of this change, and the change does what it claims except for the wording of F1.

1. F1: "a deprecated or unavailable accessor is not forwarded" holds for setters only; a deprecated
   getter is still called by the wrapper (fixture `beta`). Task: make such a declaration unwrapped, or
   narrow the comment and `docs/bibliotek-generator.md` §7.3 to "setter".
2. F2: a dropped setter is silent (manifest, `--coverage`, fallback report). Task: record it.
3. F3: "one Clang item per module" is not enforced; two items for one module would share the label
   `clang:<module>`. Task: refuse it in the loader.
4. F4: `submodule:` needs its D-entry (the lane's report §7); `DECISIONS.md` is unchanged.
5. M2b (the submodule ignored by `BridgeCommand`) survives the T0222 suite; it is caught by
   `gikh bridge --generate --check`, which W07.1 runs. Acceptable.

VERDICT: APPROVE WITH CHANGES — at merge, the orchestrator writes the D-entry for `submodule:` (F4) and
opens one task for F1 to F3 (or narrows F1's wording in the comment and BG §7.3). No change to the code
or the library is required before the merge.
