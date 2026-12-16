# Held suites of task 0210

`held/` holds seven files to be activated by copying them to `Tests/GikhCoreTests/` without `.txt`
(the convention of `Tests/Fixtures/T0206/held/`): kept out of the build so the tree stays at its
21 red-by-design tests until the changes the second review of part 2 requires are made
(`evidence/W09/0206-review.md`; the orchestrator's rulings on it, to be recorded as D-0160).

```
for f in Tests/Fixtures/T0210/held/*.swift.txt; do cp "$f" "Tests/GikhCoreTests/$(basename "${f%.txt}")"; done
swift test --filter '\.T0210_'
```

| File | What it pins | Red today | Green today |
|---|---|---|---|
| `T0210Support.swift.txt` | `T0210`: letters, lines of a command's output, `fmt` of one name, the three build commands, `fmt -` | | |
| `T0210_1_BuildAgreesWithFmt.swift.txt` | ruling 1, corrected by task 0212: the build takes every name as typed, whatever `fmt` makes of it | 2 tests (43 arguments) | 4 |
| `T0210_2_CollisionLines.swift.txt` | ruling 2 (F2): `to-hybrid` of an English file says the compound collisions; mutants m24, m27 | 2 | 4 |
| `T0210_3_FmtOneCallOneProgram.swift.txt` | ruling 3 (F3): the files of one `fmt` call are one program | 1 | 4 |
| `T0210_4_ProjectDictionaryCollisions.swift.txt` | ruling 4 (F4): a project dictionary entry written like a compound lexicon entry is refused | 1 | 3 |
| `T0210_5_JoinRule.swift.txt` | mutants m07, m10, m11, m23, m25, m26 | 0 | 8 |
| `T0210_6_FormatterMarks.swift.txt` | task 0212: `fmt` and `verify` honour a marked entry (replaces m16, m17) | 0 | 2 |

32 tests: 7 fail on the reviewed tree (`4cdba7ab`), 25 pass there.

**Which is which:** a test named `control_…` passes today and must pass after the changes. Every
other test fails today, and a parameterized one fails in every argument. The measurement is
`evidence/W09/0210-red-run.log`.

The red tests:

| Test | Arguments |
|---|---|
| `T0210_1.theBuildTakesAVariantThatFmtLeaves` | 6: the one recorded variant that ends in a bare letter and that `fmt` keeps, in backticks and bare, for `compile`, `transpile-for-build`, `to-hybrid` |
| `T0210_1.theOfficialFormTheBuildNamesIsTheOneFmtWrites` | 42: the seven recorded variants that end in a bare פ, in backticks and bare, for the three commands |
| `T0210_1.theBuildAndFmtAgreeOnTheLastLetterOfEveryWord` | one test over about 1500 names |
| `T0210_2.toHybridOfAnEnglishFileSaysTheCollisionsThatToYiddishSays` | 10: the programs of `T0206_1` |
| `T0210_2.toHybridOfThreeEnglishFilesSaysTheCollisionsOfEach` | |
| `T0210_3.fmtOfSeveralFilesWritesNoneWhenTwoNamesOfTheCallWouldBeJoined` | 10 calls |
| `T0210_4.aHandMadeEntryWrittenLikeACompoundEntryIsRefused` | 15: five entries, three commands |

The green tests that kill a surviving mutant of `evidence/W09/0206-review.md` §3:

| Mutant | Test |
|---|---|
| m07 | `T0210_5.control_aKeywordTypedTwoWaysIsNoPairOfNames`, `…control_fmtFormatsAFileWithAKeywordTypedTwoWays` |
| m10 | `T0210_5.control_twoSpellingsTheBuildAcceptsAreTwoNamesWhereverTheyAreDeclared` |
| m11 | `T0210_5.control_aSpellingTheBuildRefusesIsPutRightUnlessBothAreDeclared` |
| m16 | `T0210_6.control_theBuildCheckTakesAMarkedEntrysWordAsItIsSpelled` |
| m17 | `T0210_6.control_theBuildCheckRefusesAMarkedEntrysWordTypedWithAFinalLetter` |
| m23 | `T0210_5.control_fmtOfStandardInputWritesNothingWhenItWouldJoinTwoNames` |
| m24 | `T0210_2.control_theCollisionsAreCountedAmongTheNamesThatStayEnglish` |
| m25, m26 | `T0210_5.control_convertingAModeBFileWritesNothingWhenItWouldJoinTwoNames` |
| m27 | `T0210_2.control_toYiddishSaysACollisionOnceForEachPlace`, `…OfThreeFiles` |

The run of each mutant is `evidence/W09/0210-mutation-run.md`.

They need no skeleton: only declarations that exist at `4cdba7ab`, the support code and the static
lists of the T0206 and T0189 suites (`T0206`, `T0189`, `T0206_1_CompoundNameCollisions.cases` and
`.vocabulary`, `T0206_3_FmtNeverJoinsNames.fixedPairs`, `T0189_1_FinalForms.madeUp`) and the
helpers of the locked suites (`W08R`, `expectScalars`). So the T0206 and T0189 suites must be in
the build with them, as they are. There are no fixture files: every lexicon, dictionary and source
file is text inside the test sources, written into a temporary directory when a test runs.

`T0210_1` takes three to four minutes: two of its tests share one pass over about 1500 names, and
`transpile-for-build` and `to-hybrid` take most of a second for each file they accept.

Report: `evidence/W09/0210-tests-report.md`.

## Corrected by task 0212 (D-0162 item 1: the build enforces no spelling style)

- `T0210_1`: `theBuildTakesAVariantThatFmtLeaves` is now `control_theBuildTakesAVariantThatFmtLeaves`
  (it passes on the tree with the check; still true under the user's rule). `theOfficialFormTheBuildNamesIsTheOneFmtWrites`
  (the build's message names the form `fmt` writes) is replaced by `theBuildTakesAVariantThatFmtRewrites`
  (the seven recorded variants that end in a bare פ are accepted as typed by all three commands,
  the program prints `1`). `theBuildAndFmtAgreeOnTheLastLetterOfEveryWord` (the build refuses
  exactly what `fmt` rewrites) is replaced by `theBuildTakesEveryWordAsTyped` (same universe, the
  build takes each name as typed); its control is `control_theBuildTakesEveryOtherWordAsTyped`
  (the words that do not end in a bare letter). Unchanged: `control_theListsAreWhatTheySay`,
  `control_theOfficialSpellingsAreBuilt`.
- `T0210_6_BuildFormMarks` is removed (it called `BuildForm.firstWordNotInFinalForm`): m16 and m17
  have no counterpart, the build reads no mark. `T0210_6_FormatterMarks` has the fixture test and
  `control_fmtAndVerifyHonourAMarkedEntrysSpelling`.
- `T0210_5`: comments only (no test changed). The test names `control_twoSpellingsTheBuildAccepts…`
  and `control_aSpellingTheBuildRefuses…` stay, so that the mutation table names them; they now
  pin `fmt`'s rule only. Whether `fmt` keeps putting right a spelling that is only used is open
  (report of task 0212, section 5).
- `T0210_2`, `_3`, `_4`: unchanged.
