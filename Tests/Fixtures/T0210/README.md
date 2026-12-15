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
| `T0210_1_BuildAgreesWithFmt.swift.txt` | ruling 1 (review F1): the build and `fmt` agree on the last letter | 3 tests | 3 |
| `T0210_2_CollisionLines.swift.txt` | ruling 2 (F2): `to-hybrid` of an English file says the compound collisions; mutants m24, m27 | 2 | 4 |
| `T0210_3_FmtOneCallOneProgram.swift.txt` | ruling 3 (F3): the files of one `fmt` call are one program | 1 | 4 |
| `T0210_4_ProjectDictionaryCollisions.swift.txt` | ruling 4 (F4): a project dictionary entry written like a compound lexicon entry is refused | 1 | 3 |
| `T0210_5_JoinRule.swift.txt` | mutants m07, m10, m11, m23, m25, m26 | 0 | 8 |
| `T0210_6_BuildFormMarks.swift.txt` | mutants m16, m17 | 0 | 3 |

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
