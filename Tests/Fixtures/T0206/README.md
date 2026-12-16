# Held suites of task 0206

`held/` holds six files to be activated by copying them to `Tests/GikhCoreTests/` without `.txt`
(the convention of `Tests/Fixtures/T0189/held/`): kept out of the build so the tree stays at its
21 red-by-design tests until the changes of D-0158 are made.

```
for f in Tests/Fixtures/T0206/held/*.swift.txt; do cp "$f" "Tests/GikhCoreTests/$(basename "${f%.txt}")"; done
swift test --filter '\.T0206_'
```

| File | What it pins | Red today | Green today |
|---|---|---|---|
| `T0206Support.swift.txt` | `T0206`: places in a text, `fmt` in a temporary directory, a row of the compiled spelling table | | |
| `T0206_1_CompoundNameCollisions.swift.txt` | D-0158 item 3 (review F1): a name written like a compound entry | 4 tests | 4 |
| `T0206_2_BuildFormFinalLetters.swift.txt` | D-0162 item 1 (task 0212, replaces D-0158 item 1): the build accepts a name however its last letter is spelled; `נעצ` and `נעץ` are two names; `verify` and `fmt` unchanged | 6 tests (90 arguments) | 6 |
| `T0206_3_FmtNeverJoinsNames.swift.txt` | D-0158 item 2: `gikh fmt` never joins two names | 3 | 3 |
| `T0206_4_InvisibleCharacterLines.swift.txt` | review F3 (one removal line after `#`); mutants m24, m29 | 2 | 5 |
| `T0206_5_FinalFormMarks.swift.txt` | mutants m04, m06, m07 | 0 | 5 |

34 tests: 12 fail on the delivered part 2 (`b4c200c2`), 22 pass there.

**Which is which:** a test named `control_…` passes today and must pass after the changes. Every
other test fails today, and a parameterized one fails in every argument. The measurement is
`evidence/W09/0206-red-run.log`.

The green tests that kill a surviving mutant of `evidence/W09/0189-review.md` §3:

| Mutant | Test |
|---|---|
| m04 | `T0206_5.control_theMarkIsRefusedOnAWordWithNoBareLastLetter` |
| m06 | `T0206_5.control_theLexiconCheckRefusesAMarkedEntryWhoseFinalTypingIsAnotherSpelling` |
| m07 | `T0206_5.control_theFormatterRewritesEveryKeywordTypedNonFinal`, `…control_fmtRewritesAKeywordTypedNonFinalAndTheProgramRuns` |
| m09 | `T0206_1.control_yiddishToEnglishReadsACompoundOfThreeWords` |
| m24 | `T0206_4.control_fmtDeletesAnInvisibleCharacterInABacktickedName` |
| m29 | `T0206_4.control_anInvisibleCharacterAtTheEdgeOfANameIsStillAnError`, `…control_aMarkerAtTheEdgeOfANameIsReplacedAndNothingIsSaid` |

The run of each mutant is `evidence/W09/0206-mutation-run.md`.

They need no skeleton: only declarations that exist at `b4c200c2`, the support code of the T0189
suites (`T0189`, and the static lists of `T0189_1_FinalForms` and `T0189_5_InvisibleCharacters`)
and the helpers of the locked suites (`W08R`, `expectScalars`). So the T0189 suites must be in the
build with them, as they are since part 2. There are no fixture files: every lexicon and every
source file is text inside the test sources, written into a temporary directory when a test runs.

Yiddish in these files, as in T0189: fixture words are made up or plain-letter words, written
without points and ligatures; every point, maqaf, gershayim and invisible character is a `\u{…}`
escape or a code point; keyword words, the word of `print` and the one spelling-table row are read
from the compiled tables and the real lexicon when a test runs.

Report: `evidence/W09/0206-tests-report.md`.

## Corrected by task 0212 (D-0162 item 1: the build enforces no spelling style)

`T0206_2` first pinned "the build refuses a word whose last letter is not final". The user
withdrew that rule. In place of its three tests (`compileRefuses…`, `toHybridRefuses…`,
`transpileForBuildRefuses…`, 20 arguments each) the file has `compileAccepts…`, `toHybridAccepts…`
and `transpileForBuildAccepts…` (same 20 typings: the file is accepted, its output is written, the
compiled program prints `1 2`), `twoNamesThatDifferOnlyInTheLastLetterAreTwoNames` (20: one
program declares the word and its non-final typing, prints `1 2`), the same with the typed
spelling declared first and for the other two build commands (5 each). New control
`control_fmtStillRewritesTheLastLetterToTheFinalForm` (20). Unchanged: `control_verifyReports…`,
`control_theOfficialFormIsBuilt`, `control_aWordOfOneLetter…`, `control_aMarkedEntryIsIn…`,
`control_theTypingsAreWhatTheySay`. The other suites of task 0206 are untouched. The red run is
`evidence/W09/0212-red-run.log`; the description of the original tests above is history.
