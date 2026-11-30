# Task 0113: tests that pin full case folding of `.gikh` base names (tests first)

**Author:** tests-0091 (claude-opus-5-5), tests author only; no implementation. Workspace
`.worktrees/t0091`. Inputs read: `tasks/0113-base-name-tests-full-case-folding.md`,
`evidence/W04/0016-review.md` (§2 and follow-up 1), D-0067, `Sources/GikhCore/GikhBaseNames.swift`,
the locked `Tests/GikhCoreTests/W04_10_BaseNames.swift`.

## 1. What was added

| File | What |
|---|---|
| `Tests/GikhCoreTests/W04_10b_BaseNameFolding.swift` | New suite `W04_10b_BaseNameFolding`, **active** (it uses only the public API that exists and passes at head). 2 tests: one parameterized over 32 pairs, one grouping test. |
| `scripts/test-counts/W04-0113-base-name-folding` | `2` (swift-testing counts a parameterized test once; same convention as `W04-0016-base-names` = 11). |
| `evidence/W04/0113-tests-before-lock.sha256` | Hashes of the two files above. |

No locked file was changed (`python3 -I scripts/testlock.py verify` reports only the new, unlocked
files).

## 2. What the tests pin

Each pair `(a, b)` is checked three ways, and all three must agree:

1. **A fixed expected answer** written in the file (`oneFile: true/false`). I measured it on this machine's
   APFS volume (`/System/Volumes/Data`, macOS 27). I created `<a>.swift` in a fresh directory and then
   looked up `<b>.swift`, using `xcrun swift` in my scratch space.
2. **What the file system does at test time.** In a fresh directory under `FileManager.default.temporaryDirectory`,
   the test:
   - creates `<a>.swift`;
   - checks whether `<b>.swift` exists;
   - writes `<b>.swift`;
   - counts the directory's entries;
   - reads `<a>.swift` back.

   The results must form one of two patterns, or the test records an "inconsistent probe" issue:
   - **one file:** `<b>.swift` exists, there is 1 entry, and `<a>.swift` now holds the content written to `<b>.swift`;
   - **two files:** `<b>.swift` does not exist, there are 2 entries, and `<a>.swift` is unchanged.

   **If the measured answer differs from (1), the test fails.** The failure message says that the
   meaning of the pair is a decision under D-0067, not an edit to the test. So on a case-sensitive
   volume the test fails loudly instead of quietly changing what it checks.
3. **What `GikhBaseNames.problems(inGikhFiles:)` returns** for `["/t/A/<a>.gikh", "/t/B/<b>.gikh"]`:
   exactly `[.sameBaseName(paths)]` when the pair is one file, and `[]` when it is two. Descriptions
   are compared by scalars.

The pairs (32): the review's 23 and 9 more.

- **One file, where `lowercased()` gets it wrong (11):**
  - `ß`/`ss`, `ß`/`SS`, `ẞ`/`ss`
  - `ﬁ`/`fi`, `ﬁ`/`FI`, `ﬀ`/`ff`
  - `ſ`/`s`
  - `Σ`/`ς`, `σ`/`ς`
  - `ŉ`/`ʼn`
  - `ß`/`ẞ` (this one `lowercased()` gets right)
- **One file, where `lowercased()` also gets it right (12):**
  - Kelvin `K`/`k`, `Å` (U+212B)/`å`, Ohm/`ω`
  - `Σ`/`σ`, `ǅ`/`ǆ`, `ǅ`/`Ǆ`, `ᾳ`/`ᾼ`
  - `Ⅰ`/`ⅰ`, `Ａ`/`ａ`, `ⓐ`/`Ⓐ`
  - `İ`/`i`+U+0307
  - `אַ` (U+FB2E)/`א`+U+05B7
- **Two files, so no Turkish folding (3):** `İ`/`i`, `ı`/`I`, `ı`/`i`.
- **Two files, so no compatibility, width or diacritic folding (6):**
  - `A`/`Ａ`, `Ⅰ`/`I`, `ǈ`/`lj`
  - `e`/`é`
  - `א`/`אַ`
  - `בּ` (U+FB31)/`ב`

  These 9 pairs were added beyond the review. The probe showed that APFS keeps each one apart, and they
  catch an implementation that folds too much.

The second test puts `straße`, `STRASSE`, `straſſe` and `Straẞe` into one group, in input order,
and keeps `main` out of it.

## 3. Evidence

At head (workspace, unchanged sources):

```
$ NO_COLOR=1 swift build --build-tests -Xswiftc -warnings-as-errors        → Build complete!
$ NO_COLOR=1 swift test --skip-build --filter W04_10
✔ Test twoStemsClashExactlyWhenTheVolumeMakesTheirGeneratedFilesOne(_:) with 32 test cases passed
✔ Suite W04_10b_BaseNameFolding passed
✔ Test run with 13 tests in 2 suites passed
$ NO_COLOR=1 swift test --skip-build --skip '\.W08_'
✔ Test run with 572 tests in 73 suites passed            (570 + these 2)
```

**Wrong prototype 1, `lowercased()`.** I worked in a scratch copy of the package
(`/Users/yankee/.claude/jobs/7b2fa5e1/tmp/tests-0091/proto`), never in the workspace's `Sources/`.
There, `key` uses `.lowercased()` in place of `.folding(options: .caseInsensitive, locale: nil)`.
- The 11 locked `W04_10_BaseNames` tests still pass.
- The new tests fail:

```
✘ Test clashesFoundOnlyByFullFoldingAreGroupedWithTheirOthers() … Expectation failed: got == want
✘ Test twoStemsClash…(_:) with 32 test cases failed … with 10 issues
   (ſ/s, Σ/ς, ẞ/ss, ß/SS, ŉ/ʼn, ﬁ/FI, ß/ss, ﬁ/fi, ﬀ/ff, σ/ς)
✘ Test run with 13 tests in 2 suites failed … with 11 issues.
```

**Wrong prototype 2, folding too much.** Here `key` uses
`.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)`.
- The 11 locked tests still pass.
- The new tests fail on `A`/`Ａ`, `İ`/`i` and `e`/`é`:

```
✘ Test twoStemsClash…(_:) with 32 test cases failed … with 3 issues.
```

After each prototype, the scratch copy was restored to the real `GikhBaseNames.swift`.

## 4. What a wrong implementation could still pass

- **A key that matches APFS on these 32 pairs but not on others.** For example, a table made for
  exactly these pairs, or a folding that differs on scripts not sampled here (Cherokee, Georgian,
  Armenian ligatures). The pairs are a sample, not an exhaustive comparison against the volume.
- **The plugin's copy.** These unit tests exercise `Sources/GikhCore/GikhBaseNames.swift` only. Check W04.10 part D
  compares that file with `Plugins/GikhPlugin/GikhBaseNames.swift` byte for byte, and that comparison is what covers the plugin.
- **A different volume.** The probe runs in the temporary directory, which on this machine is the Data
  volume, the same volume as the projects. A build whose plugin work directory sits on a volume with
  other rules (for example a case-sensitive external disk) is not modelled. D-0067 already calls the
  case-sensitive comparison a possible user choice.

## 5. Choices no decision settles (for the orchestrator to record)

1. **Expectations are fixed in the test and also measured at test time.** If the measurement differs, the test fails
   rather than adapting (the lead's instruction). As a result, the suite fails on a case-sensitive
   temporary volume.
2. **The probe directory is `FileManager.default.temporaryDirectory`**, removed after each pair. A
   probe that fails or is inconsistent records an issue rather than skipping.
3. **Nine pairs were added beyond the review**, to catch folding that goes too far (compatibility, width,
   diacritic, Hebrew presentation forms with a dagesh).
4. **The optional item of the task is not done:** the plugin still has its own constant instead of
   using `GikhBaseNames.reservedStem`. That is implementation, not tests.

## 6. Files added or changed

- `Tests/GikhCoreTests/W04_10b_BaseNameFolding.swift` (new)
- `scripts/test-counts/W04-0113-base-name-folding` (new)
- `evidence/W04/0113-tests-before-lock.sha256` (new)
- `evidence/W04/0113-tests-report.md` (this file)

No spurious build failures were met. The first build attempt failed with "No space left on device"
because the disk was full, not because of a fault in my sources. I reported it to the lead, and the
later builds ran after space was freed.

VERDICT: DONE
