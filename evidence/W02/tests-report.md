# W02 locked tests: report

## Result

The tests compile warning-free with `swift build --build-tests -Xswiftc -warnings-as-errors`. I did not run them (every API body is `fatalError`). `swift test list` shows 112 entries: the 111 W02 tests below plus the existing `versionIsSet`. A parameterized test is listed once, and each of its cases is reported separately when it runs.

| Suite (file) | Tests listed | Covers |
|---|---|---|
| `W02_0_LexiconLoading` | 25 | main fixture, directory load, file/entry/cross-entry/candidate rules, error precedence |
| `W02_1_Normalizer` | 13 | W02.1 |
| `W02_2_FormatCharacters` | 7 | W02.2 |
| `W02_3_FinalForms` | 5 | W02.3 |
| `W02_4_CasingRoundTrip` | 12 | W02.4 |
| `W02_5_SpellingVariants` | 6 | W02.5 |
| `W02_6_StrictMaps` | 14 | W02.6 |
| `W02_7_TierPrecedence` | 14 | W02.7 |
| `W02_8_LexiconCheck` | 15 | W02.8 |
| total W02 | 111 | |

Select with `swift test --filter W02_4`, and so on.

## Files created

Tests, all in `/Users/yankee/Documents/Projects/gikh/Tests/GikhCoreTests/`:
- `W02Support.swift`: fixture location from `#filePath`, scalar helpers, exact fingerprints, error helpers, builders, a word-splitting oracle.
- `W02_0_LexiconLoading.swift`
- `W02_1_Normalizer.swift`
- `W02_2_FormatCharacters.swift`
- `W02_3_FinalForms.swift`
- `W02_4_CasingRoundTrip.swift`
- `W02_5_SpellingVariants.swift`
- `W02_6_StrictMaps.swift`
- `W02_7_TierPrecedence.swift`
- `W02_8_LexiconCheck.swift`

Fixtures, under `/Users/yankee/Documents/Projects/gikh/Tests/Fixtures/W02/`:
- `words/{canonical,suggested,candidates}.yaml`
- `tiers/{canonical,suggested,candidates}.yaml`
- `project/{same-yiddish-same-namespace,same-signature-same-type,initializer-collision,same-english,identical-twice,shape-mismatch,label-count-mismatch,different-namespaces,check}.yaml`

Nothing else was touched: `Sources/`, `docs/`, `lexicon/`, `scripts/`, `Package.swift`, `ScaffoldTests.swift` and `tests.lock` are unchanged. I made one scratch file, `Tests/GikhCoreTests/W02Probe.swift`, to test a name clash, and deleted it. The colocated checkout briefly showed it as staged, so if it appears in a snapshot, the deletion is the final state.

## How the tests resist gaming

- **No `String ==` on Yiddish.** Every comparison goes through `expectScalars` (arrays of scalar values) or through `fp(...)`, a fingerprint that renders every string field of every value as hex scalars (`GikhError`, `ValueProblem`, `EntryReference`, `DictionaryEntry`, `TierConflict`, `MissingWord`, `NameConversion`, `ConversionIssue`, `VariantRewrite`, `LexiconEntry`, `CandidateEntry`). `GikhError` is switched over exhaustively, so a new case breaks the build. Errors are asserted with their full payload (entries, locations, offsets, scalars), not just "throws".
- **Normalizer.** Nothing is stripped, trimmed or normalized before comparing. The expected data, not an oracle, decides each result. I cross-checked every Hebrew-only normalize case, and the 16 letter rows, against Python's `unicodedata` NFD. Only two cases differ, and both are intentional "marks not after a Hebrew letter stay unsorted" cases.
- **Case tables.** I cross-checked the W02.3 and W02.4 tables, and the W02.5 offsets, against an independent reference implementation of the format doc's section 5. It is in `$CLAUDE_JOB_DIR/tmp/reference_check.py`, not delivered. All rows agree.
- **Escapes.** Pointed letters, presentation forms and invisible characters are `\u{...}` in Swift and `\uXXXX` in double-quoted YAML. A scan of all test and fixture files finds no non-ASCII scalar other than Hebrew letters, maqaf (U+05BE) and gershayim (U+05F4). Fixture scalars were verified by decoding them.
- **Property tests are not vacuous.** The 4c property asserts at least 40 words and at least 15 words with a final letter. I computed 89 and 35.

## W02.1 to W02.8 coverage, as the handover words them

- **W02.1:** all 16 letters (stored form unchanged; presentation form to stored form; both again inside a word) and the full presentation-range sweep. Marks in any order: the plan's table, plus every ordered selection of 1 to 3 distinct marks on 6 base letters (1,554 cases), plus repeated marks. Idempotence is asserted on every case. Also what must not change.
- **W02.2:** first and last scalar of each range, the neighbours that must be accepted, a sweep over U+2000 to U+207F, and a sweep over all of Unicode (exactly the three ranges are forbidden). Every scalar of every range is checked through `validateName`. Offsets are asserted, including cases that show scalar counting (pointed letters, a supplementary-plane scalar, a combining mark).
- **W02.3:** `applyingFinalForms` table, then each of the five letters in every position and before every kind of word end (maqaf, `_`, digit, Latin, space, leading ״). Conversions via the `words` fixture, plus a small inline lexicon so that all five final letters really are produced by `toYiddish`, plus the 4c property.
- **W02.4:** the plan's full list (lower, Capitalized, multi-hump, leading underscore, snake_case, digits, upper and lower acronyms) plus 14 more shapes. Each case asserts the exact Yiddish, `issues == []`, and the exact original English back, also from the typed-out Yiddish. Also unknown words, ambiguity both ways, and the unsupported-name lists.
- **W02.5:** every known variant kind at the exact offsets, unknown words and look-alikes untouched, dropped suggested entries' variants not used, and idempotence.
- **W02.6:** all collision fixtures with both entries named, the different-namespaces fixture and its lookups, the merge cases, the rule order, `Signature` parsing (valid and invalid), and project-file validation.
- **W02.7:** the exact conflict list and order, the surviving entries, converter behaviour, each conflict kind inline, one conflict per pair, a suggested entry conflicting with two canonical entries, candidates never conflicting, and `containsWord` and `officialSpelling` after dropping.
- **W02.8:** the criterion with exactly one missing word (קראם, reported with its entry), plus the 10b and 10c cases and extras.

## Where the plan or docs were ambiguous or disagreed

1. **LRM and RLM (U+200E, U+200F).** The handover's W02.2 criterion and the design doc list U+200B to U+200D, U+202A to U+202E and U+2060 to U+206F. The plan and `lexicon-format.md` 2.3 also forbid U+200E and U+200F. I followed the plan, because it is the specification, and I assert exactly the three ranges in the all-Unicode sweep. This is a superset of the criterion. If you do not want U+200E/F enforced, change the plan, the doc and the tests together before locking.
2. **Invisible characters in the plan's 7e table.** The row `yiddish: "דא​טן"` contains a ZWSP that is invisible in the plan. I used the explicit `​` escape and offset 2.
3. **`"אַב"` and `"שּׂ"` in plan section 9.** These are not distinguishable by eye. I used `אַ` followed by `ב`, and `שּׂ`, so the case is "presentation form". I added the wrong-mark-order spelling (`ש`, U+05C2, U+05BC) with the same stored form as an extra row.
4. **`Lexicon.load(directory:)` with files missing.** The plan only says to test it "if desired". I test canonical, then suggested, then candidates, by file name and directory, ignoring path-symlink differences. This assumes the loader checks the files in that order.
5. **Section 6.4 pair order.** I assert that when entries 4/5 have a variant conflict and 4/6 have a duplicate sense, the error is the 4/5 variant conflict, following the literal "each entry as second, in file order". If the intended order is "all duplicate-sense checks first", change the doc and this one case.
6. **Plan 5c.** I assume `toEnglish("set־דאטן")` returns `setData` with no issues (Latin is copied), as the plan says.
7. **Tool-layer incident, resolved.** While writing, the file tool turned any `\uXXXX` I typed into the literal character. I found literal pointed letters in some files, rewrote them as escapes with a script, and re-verified bytes. The final scan is clean. Anyone editing these files with a similar tool should be aware of it.

## Cases beyond the plan that the implementer may contest

Each is derived from the docs.
- Normalize: a non-Hebrew mark inside the run after a Hebrew letter is sorted (`05D0 0323 05B7` becomes `05D0 05B7 0323`). Marks after a space, a maqaf or at the start of the text are not reordered. Repeated marks are kept. A zero-width space and a supplementary-plane scalar pass through.
- `validateName` offsets after a supplementary-plane scalar and after a combining sequence.
- Loader: `entries:` empty or a mapping gives `wrongType(.list)`; a top-level scalar gives `notAMapping`; an unknown key is reported before `format`; `format` before `tier`. Error precedence across values (yiddish, english, sense, note, keyword) and across tiers (canonical, then suggested, then candidates). The YAML trap words `on off yes no null true false` as `english` and `note` stay strings. `keywordEntries` ordering and the skipping of dropped entries.
- Candidates: missing `origin`, `register`, `etymology` in that order; `origin` is case-sensitive; alternatives are checked with Y1 to Y4.
- Project dictionary: a forbidden character inside an argument label reports its offset in the whole value. Hyphen in a namespace. A non-ASCII label or a leading digit in an English signature.
- `NameMap`: shape mismatch before duplicate Yiddish; the first failing entry is reported; the identical-entry duplicate is also tested on keyword entries.
- `Signature(parsing:)`: extra invalid forms (`data(from::)`, `data(a,b:)`, `data (from:)`, tab, newline, leading or trailing space and others).
- `toEnglish` capitalization rules (underscore resets, a leading ״ per part), untranslated words keeping their maqaf, and unsupported forms such as `״דאטן״`, `״״דאטן`, `דאטן־_זיצונג`, `_־דאטן`.

## Skeleton: nothing blocked a test

The public API had everything needed (public initializers on `LexiconEntry`, `CandidateEntry`, `TierConflict`, `MissingWord`, `NameConversion`, `VariantRewrite`, `DictionaryEntry`, `Signature`, and `Hashable` on the error types).

Two notes for the implementer:
- Test files that use both Testing and GikhCore import `struct GikhCore.SourceLocation` explicitly, because `SourceLocation` also exists in `Testing`, and `GikhCore.SourceLocation` cannot be written, since the `GikhCore` enum shadows the module name. Do not rename `SourceLocation`, and do not remove or rename the `GikhCore` enum, without telling the test owner.
- `Lexicon` has no public initializer, so tests cannot build one by hand. Every test loads one through `Lexicon.load`.

## Cases the plan is missing, in my view

- YAML corner cases: duplicate keys in one mapping, anchors, aliases and merge keys, explicit tags, tab indentation, CRLF line endings (line numbers), a BOM, `format: "1"` and `format: 1.0`, and non-UTF-8 files. The format doc is silent on all of them.
- Whether `Lexicon.load` or `ProjectDictionary.load` must call `Orthography.validateName` on whole names. The docs only cover the `yiddish` value rules, and project `yiddish` has a format-character check. Which callers apply `validateName` is left to W03 and W04.
- Presentation forms or marks out of order given to `toEnglish` or `toYiddish`. The docs say callers normalize first, so I left behaviour unspecified. They are currently "unsupported name" for `toEnglish`, because those scalars are outside its grammar.
- Other invisible characters (U+00AD soft hyphen, U+FEFF, U+180E, tag characters) are not forbidden in names under the current ranges. The sweep test enshrines that. Decide whether that is intended.
- Which `Signature` or namespace comparisons count canonically equivalent spellings as equal (`NameMap` says `String` equality). I left that untested, because I did not want to lock in a behaviour that conflicts with the stored-form rule.
