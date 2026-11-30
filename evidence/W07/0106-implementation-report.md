# Task 0106: implementation (impl-0106)

Author: impl-0106 (claude-opus-5-5), 2026-11-30. Workspace `.worktrees/t0106-impl` (base: fe33a75's line with
task 0104 merged, lock 727 files). Scratch `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/impl-0106/` (logs only now).
Implements D-0074 (F5, F6, F7, F9, H2, F10). Also merges translate-c's 18 words into `lexicon/suggested.yaml` and
`candidates.yaml` and regenerates everything generated. I ran no jj/git command that writes (only `jj diff`, read-only)
and edited no locked file. I did not touch `lexicon/canonical.yaml` or any of task 0116's seven files. I did not
read the tests author's prototype. The work was interrupted once by a usage limit (17:41Z). Before resuming I checked
that no build or check of mine was still running or half-done. The checks I was running when cut off (W07.1–W07.7)
had already finished, all exit 0. Their logs are in scratch.

## Files changed (`jj diff --name-only`)

```
Sources/GikhCore/BibliotekForms.swift                 F6
Sources/GikhCore/BibliotekGenerating.swift            F5 (typeProbes, corrections applied in generate)
Sources/GikhCore/BibliotekGenerator.swift             F5 (public API: typeProbes, generate(…, typeCorrections:))
Sources/GikhCore/BibliotekManifest.swift              F5 (typeCorrections field, defaulted)
Sources/GikhCore/BibliotekManifestText.swift          F5 (render and load of the typeCorrections key)
Sources/GikhCore/BibliotekTypeProbes.swift            F5 (new file: probes, corrections)
Sources/GikhCore/InterfaceReading.swift               F9, H2
Sources/GikhCore/LexiconCheck.swift                   F7 (namesWithLatinLetters)
Sources/gikh/BridgeCommand.swift                      F7 (--lexicon-check), F5 (swiftc type-check of the probes)
Sources/GikhCore/Generated/CompiledBibliotek.swift    generated (manifest embedded)
Sources/GikhCore/Generated/CompiledLexiconText.swift  generated (gikh lexicon --compiled-lexicon)
Sources/GikhCore/Generated/CompiledSpellingTable.swift generated (gikh lexicon --spelling-table)
Sources/ביבליאָטעק/״גיך/״גיך.swift                      generated (H2)
Sources/ביבליאָטעק/״יסוד/״יסוד.swift                    generated (F5)
bibliotek/manifest.yaml                               generated (F5: typeCorrections)
Tests/GikhCoreTests/W07_10_LatinLetters.swift         new: the held suite, activated byte for byte
docs/bibliotek-generator.md                           F5, F6, F7, F9, H2, F10 (§3.2, §7.3, §9.1, §11, §14, §18 items 8, 22)
lexicon/candidates.yaml, lexicon/suggested.yaml       Part B
evidence/W07/0106-implementation-report.md            this report
```

## Part A: what each point does

- **F6** (`BibliotekForms.swift`). `Forward` now records each call argument's value (`values`, trimmed text).
  `ownValues(_:isSubscript:)` rebuilds the generator's argument forms from the wrapper's own parameter clause:
  - the internal name, or `p<i>` for `_`, with backticks kept;
  - `&` before an `inout` parameter;
  - `repeat each ` before a pack expansion;
  - `()` after an `@autoclosure`.

  These rules mirror `BibliotekEmitter.arguments` and `Reader.parameters`. A subscript parameter's only name is its
  internal name. Functions, initializers, and subscript getters and setters must pass exactly these values, in this
  order. A property's accessors must pass `nil`, meaning no call at all. Labels are not compared. The real library
  still passes: `gikh bridge --forms` finds no violation in the 13 files (W07.1).
- **F7** (`LexiconCheck.namesWithLatinLetters(in:)`, exactly the held API). It applies the Latin ranges and the
  `subscript` exception from the held suite's comment. `gikh bridge --lexicon-check` prints
  `latin: <namespace> <english> -> <yiddish>` for each such entry, appends `; N with Latin letters` to the summary
  line, and exits 1. W07.4.sh's pattern still matches. The held suite was activated with `cp`, then `cmp` (exit 0).
- **F9** (`InterfaceReading.swift`). The `Range<Int>`-by-group rule in `readInitializer` is removed. The attribute
  test now reads the string literal of `@_semantics(…)` (`Reader.semanticsValue`) and requires exactly
  `swiftui.requires_constant_range`. No selected symbol changed (the manifest's entries are unchanged).
- **H2** (`InterfaceReading.swift` `finish`). The last parameter counts as a trailing closure only when it is a
  function type **and not `@autoclosure`**.
- **F5** (new `BibliotekTypeProbes.swift`; CLI in `BridgeCommand.swift`).
  - Probe selection: `BibliotekGenerator.typeProbes(…)` runs the same selection and outcome pass as `generate`. It
    returns one probe for each wrapped declaration that was read from an interface labelled `clang:<M>` and whose
    type texts contain `Swift.Double` as a whole name. The type texts are the parameters, then the result or the
    property type.
  - Probe lines: each probe yields one Swift line per assignment of `CoreFoundation.CGFloat` to the occurrences.
    The as-synthesized assignment comes first. Properties use a metatype (`let _: (T).Type = type(of: v.\`x\`)`).
    Functions and initializers use the unapplied reference with the function type written out.
  - Type-check: `gikh bridge` writes all lines into one temporary file and runs
    `xcrun swiftc -typecheck -sdk <sdk> -target arm64-apple-macos<deploymentTarget> -swift-version 5` once, with
    `NO_COLOR=1`. It then reads which lines have errors.
  - Decision:
    - if the as-synthesized line type-checks, nothing changes;
    - if exactly one other assignment type-checks, that is the correction;
    - if none or several do, the run stops with an error.
  - Declarations a probe cannot name are reported on stderr (`type not probed (<why>)`) and left as synthesized:
    generic ones, mutating functions, subscripts, operators, effectful getters, and those with `Self` or an opaque
    type. None occurs today.
  - Applying and recording: `generate(…, typeCorrections:)` applies the corrections to the wrapped declarations and
    records the ones it applied in the manifest's new last key `typeCorrections`. The key is written only when it is
    non-empty, so every locked fixture's manifest text is unchanged. Its items start with `{input:`, never with
    `{namespace:`. That matters because W07.3.sh and W07.8.sh pick out entry lines by `- {namespace:`.
    `BibliotekManifest.load` reads the key back: `load(text).text == text`.
  - Reproducibility: `--generate --check` probes again and compares, so the check stays reproducible. W07.1 ran it:
    `15 files identical`.
  - Today: `type probes: 6 declarations, 16 probe lines, 4 corrected: Foundation.CGPoint x; Foundation.CGPoint y;
    Foundation.CGSize height; Foundation.CGSize width`. The two memberwise initializers
    `CGPoint(איקס:איגרעק:)` and `CGSize(ברײט:הײך:)` type-check as synthesized, because they resolve to the overlay's
    real `Double` overloads, so they are not changed.
  - Manifest format conflict check: no locked W07 fixture pins a manifest that would gain the key, so there is no
    conflict to report. All locked W07 unit tests pass, and so do W07.1–W07.7, W07.10 and W07.8 (the reviewed file).
- **F10**: the tests author's paragraph is now a "Host and SDK" paragraph at the end of §14, corrected to what the
  code does. It adds that the `CGFloat` probes also use the arm64 target and the SDK, and that a probe no assignment
  satisfies on another SDK stops the run. I re-ran the missing-SDK case: `--generate --check --sdk /nonexistent`
  exits 1 with `NSFilePath=/nonexistent/usr/lib/swift/Swift.swiftmodule/arm64e-apple-macos.swiftinterface`.

### An important finding for F5: the compiler's type depends on the imports

In SDK 27.2 the Clang importer gives `CGPoint.x` the type `Double` when only Foundation or CoreFoundation is
imported, and the type `CGFloat` once CoreGraphics is loaded. I checked this with a key path
(`let _: KeyPath<CGPoint, CGFloat> = \CGPoint.x`):

| Imports | Result |
|---|---|
| `import Foundation` | error |
| `import CoreFoundation` | error |
| `import CoreGraphics`, `AppKit` or `SwiftUI` | compiles |

A program that runs `print(type(of: CGPoint().x))` with only Foundation prints `Double`. In my first regeneration the
probe imported only the declaring and interface modules. It therefore found **no** correction, and the library's
only change was H2.

The probe now imports every SDK module of `bibliotek/config.yaml`, leaving out underscored modules and SwiftUICore.
That is the context of a program that imports ביבליאָטעק, and also W07.10's sweep context. With it, the four
corrections appear. A consequence: inside the ״יסוד module itself, whose imports do not load CoreGraphics, `self.x`
is a `Double`. The `CGFloat` wrapper there compiles through the implicit `Double`↔`CGFloat` conversion of values. It
builds warning-free (W07.2) and has the original's type at every use site that W07.10 probes. This choice is recorded
under "Choices" below.

## Part B: lexicon

```
suggested: repository file is a byte prefix of the new one: True (152857 → 157107 bytes)
candidates: True (240588 → 248265 bytes)
05b799bcd51cdadb1f8ffa5cb8165884c579fcfe4b87109f899c769bad2c71ec  lexicon/suggested.yaml   (= translate-c hashes.txt)
a18a288127d7847c236161fd16b437841d49e1e056ef15f495e35a8b4524dba7  lexicon/candidates.yaml  (= translate-c hashes.txt)
canonical before: 8fd811ad667848c731f0140d97060635ada2cd00184f118d85a7e72348a49c6e  lexicon/canonical.yaml
canonical after:  8fd811ad667848c731f0140d97060635ada2cd00184f118d85a7e72348a49c6e  lexicon/canonical.yaml
gikh lexicon --check lexicon: 1033 entries, 1089 candidates, no conflicts
```

## Part C: regeneration (documented commands only, no hand edits)

```
gikh lexicon --keyword-table lexicon     → identical to CompiledKeywordTable.swift (115 rows, 0 issues; not changed)
gikh lexicon --spelling-table lexicon    > Sources/GikhCore/Generated/CompiledSpellingTable.swift   (+14)
gikh lexicon --compiled-lexicon lexicon  > Sources/GikhCore/Generated/CompiledLexiconText.swift     (+87)
swift build --product gikh
gikh bridge --missing-words              → 0 lines, exit 0
gikh bridge --generate                   → type probes: 6 declarations, 16 probe lines, 4 corrected: …
                                           830 wrapped, 24 unwrapped (23 no-rename-needed, 1 variadic); 12 modules, 24 interfaces
```

Wall time of `--generate` is about 11 to 14 minutes on the loaded machine, with 3.6 min of CPU. It runs the
interface reading three times: once in `typeProbes`, once in `generate` and once in `missingWords`. The probe run
itself takes seconds. Modules and language modes are unchanged, so `Package.swift` is unchanged.

**Every changed library line** (6 lines; the manifest gains 5 lines, and `CompiledBibliotek.swift` gains the same 5
lines embedded):

| File:line | Before | After | Why |
|---|---|---|---|
| `״גיך.swift:350` | `@_disfavoredOverload public subscript(_ key: Key, געוויינטלעך defaultValue: @autoclosure () -> Value) -> Value {` | the same without `@_disfavoredOverload` | H2: the last parameter is `@autoclosure`, so not a trailing closure; the `געוויינטלעך` label must be written, so the wrapper is not reachable by an English call and is no longer disfavored |
| `״יסוד.swift:158` | `public var איקס: Swift.Double {` | `public var איקס: CoreFoundation.CGFloat {` | F5: `CGPoint.x` |
| `״יסוד.swift:169` | `public var איגרעק: Swift.Double {` | `… CoreFoundation.CGFloat {` | F5: `CGPoint.y` |
| `״יסוד.swift:191` | `public var הײך: Swift.Double {` | `… CoreFoundation.CGFloat {` | F5: `CGSize.height` |
| `״יסוד.swift:208` | `public var ברײט: Swift.Double {` | `… CoreFoundation.CGFloat {` | F5: `CGSize.width` |

Manifest addition:
```
typeCorrections:
  - {input: "clang:CoreFoundation", namespace: "Foundation.CGPoint", english: "x", kind: var, type: "Swift.Double", cgfloat: [0]}
  - {input: "clang:CoreFoundation", namespace: "Foundation.CGPoint", english: "y", kind: var, type: "Swift.Double", cgfloat: [0]}
  - {input: "clang:CoreFoundation", namespace: "Foundation.CGSize", english: "height", kind: var, type: "Swift.Double", cgfloat: [0]}
  - {input: "clang:CoreFoundation", namespace: "Foundation.CGSize", english: "width", kind: var, type: "Swift.Double", cgfloat: [0]}
```
F9 changed nothing in the output. The 18 new words changed no selected symbol: `--missing-words` was empty before
and after, and the entries are the same 830.

## Part D: W07.8

```
$ NO_COLOR=1 GIKH_ROOT=$PWD GIKH_MODE_A_DIR=…/.mode-a bash scripts/checks/W07.8.sh        (the locked file in the tree)
W07.8 failed (1 failures); first failure: D-0061 item 2 in Sources/ביבליאָטעק and the manifest: attribute missing: 1;
first: Sources/ביבליאָטעק/״גיך/״גיך.swift:350 (reachable without a Yiddish label)                     exit 1 — as expected

$ shasum -a 256 …/reviewer-locks/combined/scripts/checks/W07.8.sh
754980ce0a8ecab5847193fb830804c411ff44c8e545ef42093c9d71e6aa19f1
$ (same environment) bash …/reviewer-locks/combined/scripts/checks/W07.8.sh                      exit 0
W07.8: English calls compile and resolve to the originals with ביבליאָטעק imported, the Yiddish calls compile, give
the same values and rank as their English twins, no label-free initializer call becomes ambiguous (85 wrappers,
24 calls), @_disfavoredOverload is exactly where D-0061 puts it, and English code resolves to the same declarations
with and without the library
```
The reviewed file was run from where it lies. It was not copied over the locked file.

## Verification

- `NO_COLOR=1 swift build --build-tests -Xswiftc -warnings-as-errors`: `Build complete! (63.77 sec)`, exit 0.
- `NO_COLOR=1 swift test` (full):
  - Summary line: `✘ Test run with 739 tests in 102 suites failed after 11.332 seconds with 91 issues.`
  - **739 = 736 + 3**: the held suite has three test functions (`aYiddishNameWithALatinLetterIsRefused`,
    `entriesAreListedOnceInInputOrderAcrossDictionaries`, `theMissingWordCheckIsUnchanged`), not two.
  - Only `W08R_` tests fail: **15 test functions in 5 suites**, not 18. Possibly some of the 18 pass at this base.
  - `W08R_1_AuditInitializers`: `anInitializerCallIsKeptExactlyWhenItSpellsAnEnglishLabel(_:)`,
    `theDecisionsHoldWithAllCallsInOneFile()`.
  - `W08R_2_AuditNoModeC`: `aBuildOfPlainSwiftWithNoModeCFileExits2()`,
    `compiledNamingTheBuildDirectoryWithTheModeCFileOutsideExits2()`, `compiledNamingTheStoreRootExits2()`.
  - `W08R_3_AddKeywordWords`: `aKeywordsWordIsRefusedNamingTheKeywordAndNothingIsWritten(_:)`.
  - `W08R_4_GenericSpecialization`: `aSpecializedCallInsideTryAndParentheses()`,
    `aSpecializedCallWithATrailingClosure()`, `aSpecializedCallWithOneGenericArgument()`,
    `aSpecializedCallWithTwoGenericArguments()`, `aSpecializedExplicitInit()`, `aSpecializedStaticMemberCall()`.
  - `W08R_5_ArgumentLabels`: `aFieldNamedOnlyAsAnArgumentLabelIsNotUsed()`,
    `aMemberIsUsedOnlyWhereItIsReadOrWritten(_:_:_:)`, `noFieldUseIsOnALabelLine()`.
  - Every `W07_` suite passes, including `W07_10_FormArguments`, `W07_10_ConstantRange`, `W07_10_Autoclosure` and
    `W07_10_LatinLetters`. Before the regeneration: `Test run with 109 tests in 25 suites passed` for `--filter W07_`.
- `NO_COLOR=1 GIKH_ROOT=$PWD bash scripts/checks/W07.10.sh`: exit 0
  ```
  F5: CGPoint.x, CGSize.width and CGSize.height have type CGFloat through ביבליאָטעק, as in English
  F5 sweep: 301 probes, 257 type-check cleanly, 44 could not be formed, 0 mismatches
  F6: gikh bridge --forms refuses the reviewer's three bodies (lines 2, 3, 4) and accepts the forwarding one
  F7: gikh bridge --lexicon-check passes the real inputs and refuses a Latin letter in dictionary 2 and in dictionary 5
  W07.10: wrappers keep their originals' types; --forms checks forwarding arguments; --lexicon-check refuses Latin letters
  ```
- W07.1–W07.7 from the tree, one at a time, `NO_COLOR=1 GIKH_ROOT=$PWD`: every one exits 0.
  - W07.1: `gikh bridge --generate --check: 15 files identical …`.
  - W07.5 passes: `854 selected symbols: … 0 uncovered` / `W07.5: every selected symbol is wrapped, needs no
    rename, or has a fallback task; gikh bridge --coverage agrees`.
- `NO_COLOR=1 scripts/check.sh --only W02`: every W02.x passes (W02.0–W02.14, W02.tag).
- `NO_COLOR=1 scripts/check.sh --only W03`: every W03.x passes, including
  `PASS W03.7 the compiled keyword table is exactly what the real lexicon/ generates`.
- In both runs, the only failures are LOCK, LOCK-PINNED and LOCK-AFTER, with 2 problems. Both are about the new file:
  `file is not locked: Tests/GikhCoreTests/W07_10_LatinLetters.swift` and
  `uncommitted new file under a locked directory: …W07_10_LatinLetters.swift`. They go away when the file is locked.
- `gikh bridge --missing-words`: 0 lines, exit 0.
- `gikh bridge --lexicon-check`: `647 distinct Yiddish words checked in 852 entries of dictionaries 2 and 5; 0 missing`, exit 0.
- `--verify-dictionary`: `… equals bibliotek/manifest.yaml: 842 entries`.
- `--coverage`: `854 selected symbols: 1 fallback variadic, 23 no-rename-needed, 830 wrapped; 0 uncovered`.
- `python3 -I scripts/testlock.py verify --tree-only`: `lock: 1 problem(s); first: file is not locked:
  Tests/GikhCoreTests/W07_10_LatinLetters.swift`, the only unlocked file.

## Five apps, per-file Mode C errors

Method: regeneration-report §5. The scripts were copied to scratch `apps/` and pointed at this workspace's build and
the real `.mode-a`. Round trip: 42/42 files byte-exact, `gikh verify` reports no problems, hybrid exit 0.

**53 errors** (was 65): cli 13, swiftui 12, charts 14, swiftdata 7, viewer 7.

| Cause | Count | Apps | Before |
|---|---|---|---|
| requirement / associated-type fallback | 15 | cli 3, swiftui 5, charts 3, viewer 4 | 15 |
| missing wrapper / not selected | 13 | cli 8, swiftui 1, charts 1, swiftdata 2, viewer 1 | 9 |
| implicit names `error`/`newValue`/`oldValue` | 9 | | 9 |
| compiler-provided `subscript(keyPath:)` | 6 | | 6 |
| Darwin `sin` not configured | 4 | | 4 |
| `@escaping` in Yiddish | 2 | | 2 |
| type checker gave up | 2 | | 2 |
| key path to a tuple element | 1 | | 1 |
| `NSRange(_:in:)` not selectable | 1 | | 1 |
| variadic `print` | 0 | | 15 |

- Variadic `print` errors went from 15 to 0. That is task 0104's B→C variadic fallback, already in this base.
- The missing-wrapper errors went from 9 to 13. Four of them are new `.mode-a` code, not this task: each app's new
  right-to-left line `UserDefaults.standard.set(true, forKey: "AppleTextDirection")` (task 0125) gives
  `cannot find '״באַניצער־Defaults'` in swiftui, charts, swiftdata and viewer. `to-yiddish` also warns
  `no lexicon word for "Defaults"` and `"set" has several senses`, which is the `warn=2` in those four apps.
- No error involves `CGFloat`, `Dictionary[_:default:]` or a constant range.

## Choices beyond D-0074 (for the orchestrator to record)

1. **F5 probe context:** the probe imports every SDK module of the configuration, leaving out `_`-prefixed modules
   and SwiftUICore. That is the import set of a program importing ביבליאָטעק. Reason: the importer's type of
   `CGPoint.x` depends on whether CoreGraphics is loaded (the finding above).
2. **F5 manifest record:** a last top-level key `typeCorrections`, written only when non-empty, with the item form of
   §9.1. Items carry `input`, `namespace`, `english`, `kind`, `type` (the as-synthesized type text) and `cgfloat`
   (0-based, ascending `Swift.Double` occurrence indices). `format` stays `1`, since the key is optional and old
   manifests are byte-identical.
3. **F5 `--check` re-probes** rather than trusting the recorded corrections, so a changed SDK shows up as
   `differs`. The record documents the corrections and makes them reviewable.
4. **F5 failure policy:**
   - When no assignment, or more than one other assignment, type-checks, the run stops.
   - More than 8 occurrences in one declaration also stops it.
   - A declaration no probe can name is reported on stderr (`type not probed (<why>)`) and left as synthesized.
     There are 0 today.
   - Probes run in language mode 5, so actor isolation never decides a probe.
5. **F5 only CGFloat:** the alternative tried is `CoreFoundation.CGFloat` only, per the survey's "the typedef is
   CGFloat, and only CGFloat".
6. **F7 output format:** `latin: <namespace> <english> -> <yiddish>` lines, plus `; N with Latin letters` on the
   summary line.
7. **F6** compares argument texts after trimming (`trimmedDescription`), so whitespace inside an argument expression
   counts. The generator writes single spaces.
8. **gikh bridge prints to stderr** `type probes: N declarations, M probe lines, K corrected: …` on every
   `--generate`.

## Doubts and notes for the successor (tasks 0110, 0125 continue in this lane)

- No unit test pins the F5 mechanism's decision logic: `BibliotekTypeProbe.assignments`, `line(name:cgfloat:)`,
  `correction(compiling:)` and the manifest round trip with `typeCorrections`. W07.10 pins only the outcome on the
  real SDK. A tests author could lock tests of these pure functions, which are public.
- Because of the import dependence, the CGFloat wrapper is right where ביבליאָטעק is imported with CoreGraphics
  (always through the umbrella), but in a Foundation-only context its type differs from `self.x`. That is not
  reachable from apps, which import the umbrella.
- `--generate` is slow: it reads all interfaces three times. Folding `typeProbes` into one pass, for example by
  having `generate` take the type checker as a closure or return the probes, would save about two thirds.
- Generator architecture and regeneration commands: `evidence/handoffs/impl-w07.md` §1 and §3 still hold. Step 2 now
  also runs the probes, which need `xcrun swiftc` and the SDK.

## Disk

Deleted: the workspace `.build` (967 MB, including `.build/check-logs`, with LOCK.log copied to scratch), the
scratch app outputs `apps/out` (2 MB), the copied `gikh` binary and the probe test files. There are no
`Tests/`/`Spikes/` build directories. Afterwards `du -sh`: workspace 13M, scratch 564K (logs and scripts).
`df`: 29 GiB free.

VERDICT: DONE
