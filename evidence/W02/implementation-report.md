# W02 implementation report

All of GikhCore is implemented and builds with zero warnings. 111 of the 112 tests pass. The one failure is a single assertion in a locked test, and I believe that assertion is wrong (details below). Nothing is committed. I ran no jj or git commands that change state.

## Checks, run directly (`GIKH_ROOT=$PWD bash scripts/checks/<id>.sh`)

Summary saved in `evidence/W02/checks-direct.log`. Full test log in `evidence/W02/swift-test.log`.

| Check | Result | Key line |
|---|---|---|
| W00.1 | PASS | `Build complete!` (`--build-tests -Xswiftc -warnings-as-errors`) |
| W00.7 | FAIL | `swift test failed`. The only cause is the W02.1 assertion below. The run has 112 tests, which equals the sum of `scripts/test-counts/` (1 + 111). |
| W01.1 | PASS | Spikes/names builds with warnings as errors; target ״פרוב־מאדול exists and is imported by name |
| W01.2 | PASS | Spikes/names builds: Date is available to פרוב through ״יסוד alone |
| W01.3 | PASS | פרוב ran and printed exactly expected-output.txt |
| W01.4 | PASS | plugin-hello built from one .gikh, printed exactly expected-output.txt, and left the tree unchanged |
| W01.5 | PASS | gikh compile produced an executable that printed exactly expected-output.txt; nothing left beside the source |
| W01.6 | FAIL, screenshot step only | Build, the `-warnings-as-errors` grep, launch and 10 s uptime all pass. Then `screenshot failed: the screen is locked`. |
| W01.7 | PASS | both builds failed and named the .gikh file and line of the deliberate error |
| W01.8 | FAIL, screenshot step only | Build, bundle name and launch pass. Then `screenshot failed: the screen is locked`. |
| W02.0 | PASS | 25 W02_0_ tests ran and passed |
| W02.1 | FAIL | `presentationRangeSweep() ... W02_1_Normalizer.swift:211:9: Expectation failed: table.count == 33` (a wrong locked test, see below) |
| W02.2 to W02.8 | PASS | 7, 5, 12, 6, 14, 14 and 15 tests ran and passed |
| W02.9 | PASS | `lexicon/ loads cleanly` |

On the real lexicon, `gikh lexicon --check lexicon` printed `.../lexicon: 33 entries, 0 candidates, no conflicts` and exited 0.

## A locked test I believe is wrong

**Test:** `W02_1_Normalizer.presentationRangeSweep()`, at `Tests/GikhCoreTests/W02_1_Normalizer.swift:211`. The failing assertion is `#expect(table.count == 33)`.

`table` is built only from the test's own `decompositions` array, not from any implementation output. That array has 34 rows: FB1D, FB1F, FB2A–FB36 (13), FB38–FB3C (5), FB3E, FB40, FB41, FB43, FB44 and FB46–FB4E (9).

Three other sources also give 34:
- The table in `docs/lexicon-format.md` §2.2 has 34 rows.
- Unicode has 34 canonical decompositions in U+FB1D–U+FB4E. I checked this with Python `unicodedata`.
- The test contradicts itself. Its `untouched` set has 17 members, and FB1D...FB4F is 51 scalars, so 51 − 17 = 34.

No implementation can make this assertion pass. Every normalization expectation in the same test passes, including all 51 per-scalar `expectNormalizes`. The fix is `33` → `34` in the test, through your lock change. W02.1 and W00.7 both fail on this line alone.

## Files changed

- `Package.swift`: adds `.package(url: "https://github.com/jpsim/Yams.git", exact: "6.2.2")`. GikhCore depends on product `Yams`.
- `Package.resolved` (new): pins Yams 6.2.2, revision a27b21e0c81c5bf42049b897a62aaf387e80f279.
- Bodies filled in, public API unchanged: `Sources/GikhCore/Orthography.swift`, `Lexicon.swift`, `LexiconCheck.swift`, `NameConverter.swift`, `NameMap.swift`, `VariantRewriter.swift`. `NameConverter`, `VariantRewriter` and `NameMap` got private stored properties.
- New internal files in `Sources/GikhCore/`:
  - `HebrewText.swift`: scalar classes and the §2.4 word splitter.
  - `YAMLFile.swift`: Yams wrapper, line numbers, the file-level rules of §6.1.
  - `LexiconLoader.swift`: Y1–Y4 and Y3v, the entry rules, the cross-entry rules, the candidates tier and tier precedence.
  - `ProjectDictionaryLoader.swift`: the signature and namespace grammar, and §8.
  - `NameConversionAlgorithm.swift`: §5.
- `Sources/gikh/LexiconCommand.swift` (new) and `Sources/gikh/main.swift`: the `gikh lexicon --check <directory>` command.
  - It prints one line per error or conflict, as `<file>:<line>: error: …` or `<file>:<line>: conflict: …`.
  - It exits 1 on any error or conflict and 0 when the lexicon is clean. A usage error exits 64.
  - `transpile-for-build`, `compile` and `--version` still work, and W01.4, W01.5 and W01.7 pass.
  - The comment in `main.swift` that said "no package dependencies yet" is replaced.
- `scripts/test-counts/W02` (new): `111`.
- `evidence/W02/swift-test.log` and `evidence/W02/checks-direct.log` (new).
- Spikes changes are listed in the next section.

## Yams and the fixtures

1. **SwiftPM fixtures.** `Spikes/plugin-hello` and `Spikes/plugin-error` now resolve Yams, so SwiftPM creates a `Package.resolved` in each. I created both with `swift package --package-path Spikes/<fixture> resolve`; you need to commit them. Both pin Yams 6.2.2 at the same revision as the root. `originHash` differs per fixture, which is normal. With the files present, a clean build leaves them unchanged, and W01.4 passes on the "tree unchanged" check. `Spikes/names` does not depend on the root package and gets no file.
2. **Xcode fixtures. I edited `build.sh` in `Spikes/xcode-hello`, `xcode-error` and `xcode-yiddish`.** Please review this, because it goes beyond committing `Package.resolved`.
   - **Problem:** with Yams in the graph, every Xcode build failed with `error: Conflicting options '-warnings-as-errors' and '-suppress-warnings' (in target 'Yams' from project 'Yams')`.
   - **Cause:** the `SWIFT_TREAT_WARNINGS_AS_ERRORS=YES` and `GCC_TREAT_WARNINGS_AS_ERRORS=YES` overrides on the xcodebuild command line apply to package targets too. For a remote package, Xcode adds `-suppress-warnings`.
   - **Change:** I removed those two command-line overrides and added a comment saying why. Each fixture's `project.yml` already sets both settings at project level. That keeps warnings as errors on the app target only, and W01.6's grep still finds `-warnings-as-errors` in the build output.
   - **Unchanged:** the locked checks, `Spikes/README.md` and the `project.yml` files. The README still holds, since `build.sh` still builds "with warnings as errors". You may want a DECISIONS entry for this.
   - **Not affected:** Xcode's own `Package.resolved` lives inside the gitignored `.xcodeproj`.
3. **What to know about this setup:**
   - The first build of a fixture now needs the network or a warm SwiftPM cache.
   - If the root package's dependencies change again, regenerate the two fixture `Package.resolved` files with the same `resolve` command. Otherwise SwiftPM may rewrite them during W01.4 or W01.7 and dirty the tree. I did not test whether the fixtures' `originHash` depends on the root manifest.

## Ambiguous readings, and doc clarifications

I made no edits to `docs/lexicon-format.md`. The tests pin these readings, and the doc already says the same:
- **§6.4:** the rules are checked per pair, with entries as *second* in file order and both rules applied to each pair. So a variant conflict at entries 4/5 is reported before a duplicate sense at 4/6.
- **Normalize:** a non-Hebrew combining mark inside the run after a Hebrew letter is sorted with that run.
- **`Lexicon.load(directory:)`:** reads canonical, suggested and candidates in that order, all three before validating any. So a missing `candidates.yaml` is reported even if `canonical.yaml` is invalid.

These readings are mine. No test pins them, and the doc could state them explicitly:
- A non-scalar `format` gives `wrongType(<key line>, "format", .integer)`, and a non-scalar `tier` gives `wrongType(..., .string)`. The doc's general rule that "a list where a scalar is expected is wrongType" covers this.
- `format` and `keyword` are matched on the scalar's text whatever its quoting. So `format: "1"` and `keyword: "true"` are accepted.
- A project-dictionary `note` that is only whitespace counts as `.empty`. §8 says "not empty", but `ValueProblem.empty` is documented as "or only whitespace", and the tier files use that rule.
- If an item's mapping starts on a line after its `-`, the loader scans back to the `-` for the entry line, as §6 says.
- Duplicate keys in one YAML mapping: Yams 6 rejects them, so they come back as `yamlSyntax`.
- Variants are checked item by item: Y1, Y2 and Y3v, then "equals the official spelling", then "duplicate of an earlier item".
- `officialSpelling(ofVariant:)` returns the first entry in `entries` order that records the variant.
- `missingWords` keys words and entries by position, so two identical entries at different positions are both listed.

## Notes for later waypoints

- **Performance.**
  - `Lexicon.entries(english:)`, `entries(yiddish:)`, `officialSpelling` and `containsWord` are linear scans.
  - `NameConverter`, `VariantRewriter` and `NameMap` build dictionaries once at init, so construct them once per run.
  - The full test suite runs in about 0.2 s.
- **Unicode.**
  - All lookups use Swift `String` and `Dictionary<String, _>`. These use canonical equivalence, as the doc says for lookups.
  - Exact stored-form comparisons, in Y2 and Y4 and the project `yiddish` check, use scalars.
  - Combining classes come from `Unicode.Scalar.Properties.canonicalCombiningClass`.
- **API.**
  - `GikhError` has no human-readable description. The CLI formats errors in `Sources/gikh/LexiconCommand.swift`; W04 diagnostics may want that moved into GikhCore.
  - `Lexicon` has no public initializer, so tests and tools must go through `load`.
- **Xcode.** Any future Xcode fixture or example app must set warnings-as-errors in project or target settings, never as a command-line build setting, because of the Yams conflict described above.
- **Shared build directory.** At one point another SwiftPM process (another agent) held the root `.build`. Parallel agents running checks in the same checkout contend for it.
