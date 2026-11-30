# W07 regeneration: translator's words merged, five selection items added, library regenerated

Author: regen-w07 (claude-opus-5-5), 2026-11-30. Workspace `.worktrees/regen`, base `afe91173` (attempt-003 at the
time of the brief). Scratch: `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/regen-w07/` (logs named below).

Result: check W07.5 passes; every non-GUI check passes except W00.4 (known, fixed at head e00d6af5) and W00.7
(the W08_ tests crash on the unimplemented skeletons at this base; W08 is implemented at head). No locked test,
fixture or check failed because of the new inputs, so no lock change is needed. Missing words: 0. Mode C
per-file errors of the five apps: 134 → 65.

## 1. Lexicon

The translator's prepared files (`tmp/translate-b/lexicon/`) are pure appends to the files at the base (`diff`
shows no removed line in either). Copied over `lexicon/suggested.yaml` and `lexicon/candidates.yaml`.

```
before  8fd811ad667848c731f0140d97060635ada2cd00184f118d85a7e72348a49c6e  lexicon/canonical.yaml
after   8fd811ad667848c731f0140d97060635ada2cd00184f118d85a7e72348a49c6e  lexicon/canonical.yaml
after   19d061b5460d23f1bb6e44cebc78a954e579fb3e4449e119bee54849df84393a  lexicon/suggested.yaml   (as briefed)
after   768e2f84172e21dbae32b436a2231c5dac3b34d06b689965f96d875e946e55d8  lexicon/candidates.yaml  (as briefed)
```

`gikh lexicon --check lexicon`: `1015 entries, 1071 candidates, no conflicts`.

## 2. Selection (`bibliotek/selection.yaml`, 849 → 854 symbols)

The file is sorted by (namespace, english) in plain code-point order; the new lines were inserted at their sorted
places, in the existing flow style. Lines added (exactly these five):

```
  - {namespace: Charts, english: AxisMarkValues}
  - {namespace: Charts, english: MarkDimension}
  - {namespace: Charts.AnnotationOverflowResolution, english: Strategy}
  - {namespace: Foundation.CGPoint, english: y}
  - {namespace: SwiftUI, english: Angle}
```

Members the apps use were already selected, so none was added for the four types:
`Charts.AxisMarkValues stride(by:count:roundLowerBound:roundUpperBound:calendar:)` (the apps' `.stride(by: .month)`),
`Charts.MarkDimension ratio(_:)` (`innerRadius: .ratio(...)`), `Charts.AnnotationOverflowResolution.Strategy
fit(to:)` and `disabled`, `Charts.AnnotationOverflowResolution.Boundary chart`, `SwiftUI.Angle degrees(_:)`
(the only Angle use in the sources: `.rotationEffect(.degrees(...))`, three places). Searched with grep over
`.mode-a/*/Sources` and the five `SYMBOLS.md`.

D-0069 (added mid-job): `Foundation.CGPoint y` added (word איגרעק exists). `Foundation.NSRange init(_:in:)` NOT
added: `gikh bridge --missing-words` refuses it with
`gikh: bridge: bibliotek/selection.yaml:266: Foundation.NSRange init(_:in:) is in no interface` — `NSRange` is a
typealias and the initializer is declared on the underscored `_NSRange` (Foundation interface line 1612 and the
String-range overload). Not a word problem; recorded by the orchestrator as task 0114.

## 3. Regeneration (documented commands only; no hand edits to generated files)

```
gikh lexicon --keyword-table lexicon     > …  → identical to Sources/GikhCore/Generated/CompiledKeywordTable.swift (115 rows, 0 issues; not changed)
gikh lexicon --spelling-table lexicon    > Sources/GikhCore/Generated/CompiledSpellingTable.swift   (changed, +62)
gikh lexicon --compiled-lexicon lexicon  > Sources/GikhCore/Generated/CompiledLexiconText.swift     (changed, +268)
swift build --product gikh
gikh bridge --missing-words   → 0 lines, exit 0
gikh bridge --generate        → 830 wrapped, 24 unwrapped (23 no-rename-needed, 1 variadic); 12 modules, 24 interfaces
```

`--generate` wrote the six wrapper files listed in §7, `bibliotek/manifest.yaml` and
`Sources/GikhCore/Generated/CompiledBibliotek.swift` (dictionaries 2 and 5 compiled in). No module, group or
language mode changed, so `Package.swift` is unchanged (W07.2's mode equality passes).

Verification after generation:

```
gikh bridge --verify-dictionary  dictionary 2 derived from Sources/ביבליאָטעק (13 files) equals bibliotek/manifest.yaml: 842 entries
gikh bridge --lexicon-check      647 distinct Yiddish words checked in 852 entries of dictionaries 2 and 5; 0 missing
gikh bridge --coverage           854 selected symbols: 1 fallback variadic, 23 no-rename-needed, 830 wrapped; 0 uncovered
python3 -I scripts/testlock.py verify --tree-only   lock: 658 locked file(s) verified
```

`--generate --check` ran inside W07.1 (pass). Missing words after the merge: **0** (list empty); no selected
symbol lacks a word.

## 4. Verification

- `swift build --build-tests -Xswiftc -warnings-as-errors`: `Build complete!`, exit 0 (log `build2.log`).
- `swift test --skip '\.W08_' -Xswiftc -warnings-as-errors`: `Test run with 570 tests in 72 suites passed` (`test2.log`).
- All non-GUI checks: copy of `scripts/checks/*.sh` minus W01.6, W01.8, W04.4b, W07.8 in `regen-w07/checks/`;
  `NO_COLOR=1 GIKH_MODE_A_DIR=/Users/yankee/Documents/Projects/gikh/.mode-a GIKH_CHECKS_DIR=<that dir> scripts/check.sh`,
  06:50Z–07:29Z: `# 73 passed, 2 failed` (`checks-run-final.log`, per-check logs in `regen-w07/check-logs/`):
  - `FAIL W00.4 task files are valid — task validator: 3 problem(s) in tasks/` — tasks 0016 (status `closed`),
    0112 (kind `investigation`), 0113 (kind `test-gap`): known, fixed at head e00d6af5, not touched.
  - `FAIL W00.7 … swift test failed` — the unfiltered `swift test` runs the W08_ suites, which crash at
    `GikhCore/SymbolResolution.swift:108: Fatal error: unimplemented: W08` at this base. Pre-existing, independent
    of this job; W08 is implemented at head.
  - All others pass, among them W02.10, W03.7 (keyword table), W06.6 (compiled lexicon), W07.1–W07.7.
    W07.5: `5 SYMBOLS.md files: all 244 framework type names are selected (9 are the apps' own and ignored)`;
    `coverage: 854 selected symbols covered; by reason {'wrapped': 830, 'no-rename-needed': 23, 'variadic': 1}`;
    pass line `W07.5: every selected symbol is wrapped, needs no rename, or has a fallback task; gikh bridge --coverage agrees`.
- W07.8 separately: `NO_COLOR=1 GIKH_ROOT=$PWD GIKH_MODE_A_DIR=/Users/yankee/Documents/Projects/gikh/.mode-a bash scripts/checks/W07.8.sh`,
  exit 0 (`w078.log`): `… no label-free initializer call becomes ambiguous (85 wrappers, 24 calls), @_disfavoredOverload is exactly where D-0061 puts it, and English code resolves to the same declarations with and without the library`.
- Locked tests/fixtures pinning generated output or counts: none failed, so there is no lock change to prepare.
- Afterwards the checks' leftovers `Spikes/{names,plugin-error,plugin-hello,xcode-error}/.build` were deleted;
  no `Package.resolved` was rewritten (not in the diff).

An earlier run (06:22Z) was aborted by me when D-0069 changed the selection; in it W00.1 reported "this check
changed files in the working tree" because I created this report file during the run (the runner fingerprints
untracked files). Not a defect; the final run had no writes to the workspace. No spurious build failures occurred.

## 5. Measurements

Symbols (manifest at base → now):

| | base | now |
|---|---|---|
| selected | 849 | 854 |
| wrapped | 786 | 830 |
| unwrapped | 63 (39 missing-words, 23 no-rename-needed, 1 variadic) | 24 (23 no-rename-needed, 1 variadic) |

Per-file Mode C type-check of the five apps against the new library (method of impl-w07's handoff §3.7: the
t0105 scripts copied to `regen-w07/apps/`, pointed at this workspace's `.build/out/Products/Debug` and the
real `.mode-a` sources; `run.sh`, then `ctxa.py` and `classify.py`). Round trip unchanged: 42/42 files
byte-exact, `gikh verify` no problems, 0 warnings.

| app | base (0108) | now |
|---|---|---|
| cli | 45 | 27 |
| swiftui | 22 | 11 |
| charts | 37 | 13 |
| swiftdata | 17 | 7 |
| viewer | 13 | 7 |
| **total** | **134** | **65** |

Breakdown by cause (now; base in brackets, by the same classifier):

| cause | count | apps |
|---|---|---|
| variadic `print` (fallback, tasks 0093–0095 area) | 15 [15] | cli 14, swiftdata 1 |
| requirement / associated-type fallback | 15 [17] | cli 3, swiftui 5, charts 3, viewer 4 |
| wrong or missing overload in the selection (see below) | 9 [74, then mostly missing words] | cli 8, swiftdata 1 |
| implicit names `error`/`newValue`/`oldValue` | 9 [9] | cli 2, swiftui 1, swiftdata 5, viewer 1 |
| compiler-provided `subscript(keyPath:)` with a translated label | 6 [6] | swiftui 2, charts 4 |
| Darwin `sin(Double)` not configured | 4 [4] | charts 4 |
| `@escaping` written in Yiddish | 2 [2] | swiftui 2 |
| type checker gave up | 2 [4] | charts 2 |
| key path to a tuple element | 1 [1] | swiftui 1 |
| enum-case-pattern fallback | 1 [1] | viewer 1 |
| `NSRange(_:in:)` not selectable (task 0114) | 1 [1] | viewer 1 |

So 56 of the 65 are transpiler fallbacks and known non-selection causes; none is a missing word. The 9 in the
"missing wrapper" bucket are overloads the selection lacks or picked wrongly (selection gaps for W08 `gikh scan`
/ task 0110, D-0065), not words:
- cli `Commands:63, 66, 69, 100` (`@Flag(help:)`, `@Option(help:)`): `Flag.init(name:help:)`,
  `Flag.init(wrappedValue:name:help:)` and the matching `Option` overloads are not selected;
- cli `Commands:13`, `:14` (`@Option(name: .shortAndLong, help:) var top = 3`) and `:16` (two errors,
  `@Flag(name: .customLong(…), help:)`): the call needs `Option.init(wrappedValue:name:parsing:help:completion:)`;
  only `init(name:parsing:help:completion:)` is selected;
- swiftdata `LibraryStore:37` (`ModelContainer(for: schema, configurations: configuration)`): the selection has the
  array overload `init(for:migrationPlan:configurations:)` (`[ModelConfiguration]`); the call uses the variadic
  sibling `configurations: ModelConfiguration...`.

Three of the 65 lines are new messages at places that failed before too (base: `Commands:13` ×2,
`LibraryStore:37` ×1; now `Commands:13` ×1, `Commands:14` ×1, `LibraryStore:37` ×1): with the words in place the
Yiddish call now reaches the one wrapped sibling and fails on its parameters instead of on the label. That is the
D-0065 family problem made visible, not a regression; no previously clean place fails now.

## 6. Choices no decision settles (for the orchestrator)

1. New selection lines were placed by the file's observed order (sorted by namespace, then english, code-point order).
2. `GIKH_MODE_A_DIR` was set for the whole checks run (so W07.5 step 2 ran for real, not `NOT RUN`).
3. `Foundation.NSRange init(_:in:)` left out (generator refuses it; task 0114).
4. The 9 selection gaps of §5 were not added: the brief allowed only the named items.

## 7. Files changed (`jj diff --name-only`)

```
Sources/GikhCore/Generated/CompiledBibliotek.swift
Sources/GikhCore/Generated/CompiledLexiconText.swift
Sources/GikhCore/Generated/CompiledSpellingTable.swift
Sources/ביבליאָטעק/״אַרגומענט־צעגלידערער/״אַרגומענט־צעגלידערער.swift
Sources/ביבליאָטעק/״גיך/״גיך.swift
Sources/ביבליאָטעק/״גיך־דאַטן/״גיך־דאַטן.swift
Sources/ביבליאָטעק/״גיך־ו״י/״גיך־ו״י.swift
Sources/ביבליאָטעק/״דיאַגראַמען/״דיאַגראַמען.swift
Sources/ביבליאָטעק/״יסוד/״יסוד.swift
bibliotek/manifest.yaml
bibliotek/selection.yaml
evidence/W07/regeneration-report.md
lexicon/candidates.yaml
lexicon/suggested.yaml
```

None of them is locked; `Package.swift`, `lexicon/canonical.yaml`, `CompiledKeywordTable.swift`, Tests/, scripts/,
Spikes/ and tasks/ are untouched. Merge note: the head gained W08 files and D-0076 since this base; none overlaps
this list.

## 8. Disk clean-up

Deleted after the results were in: the workspace's `.build` (944 MB; it held the only build of this job), the
checks' `Spikes/*/.build` leftovers (§4), and in scratch the copied checks directory, the copied `gikh` binary
and the apps' type-check copies (`apps/out/*/tc`). Kept: sources, logs, classified error lists. Afterwards
`du -sh`: workspace 11M, scratch `regen-w07/` 3.6M; volume 18 GB free.

VERDICT: DONE
