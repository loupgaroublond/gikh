# Task 0210: the held tests for the rulings on the second review of part 2

Lane t0210-tests, 2026-12-15, in the jj workspace `.worktrees/rev-0206`, on parent `qlkplpsvrnkr`
(`4cdba7ab`, the second review of task 0206). Tests only: nothing under `Sources/`, `lexicon/` or
the documents was changed, nothing was locked, no locked, held or active test file of another task
was touched.

- Held suites: `Tests/Fixtures/T0210/held/` (seven files) and `Tests/Fixtures/T0210/README.md`.
- Red run: `evidence/W09/0210-red-run.log`. Mutants: `evidence/W09/0210-mutation-run.md`.
- 32 tests: 7 fail today, 25 pass today (all named `control_…`). Nothing is not as declared; every
  argument of the five red parameterized tests fails.
- The ten mutants of the brief are all killed.

To activate: copy the seven files to `Tests/GikhCoreTests/` without `.txt`. They use the support
code and the static lists of the T0206 and T0189 suites, which are in the build.

## 1. What each test pins

### `T0210_1_BuildAgreesWithFmt` (ruling 1, review F1)

The words are read from the compiled tables. A "name" is a word typed in backticks or bare in the
file `<let> <name> = 1` / `<print>(<name>)`. The file given to the build is the one `gikh fmt`
writes, with the name put back as typed where `fmt` rewrote it.

| Test | Red today | Pins |
|---|---|---|
| `theBuildTakesAVariantThatFmtLeaves` (2 names × 3 commands) | yes, 6/6 | a recorded variant that ends in a bare כ מ נ פ צ and that `gikh fmt` leaves as typed (today one: the unpointed variant of the word of `associatedtype`), in backticks and bare: `compile`, `transpile-for-build` and `to-hybrid` exit 0 and write their output; the compiled program prints `1` |
| `theOfficialFormTheBuildNamesIsTheOneFmtWrites` (14 names × 3 commands) | yes, 42/42 | a recorded variant that ends in a bare letter and that `fmt` rewrites to something other than "last letter final" (today the seven that end in a bare פ): each command refuses and writes nothing (true today); a line that names the word's place holds the spelling `fmt` writes as a whole word, and does not hold the word with a final last letter |
| `theBuildAndFmtAgreeOnTheLastLetterOfEveryWord` | yes | the property, over about 1500 names (below) |
| `control_theBuildAndFmtAgreeOnEveryOtherWord` | no | the same property without the eight words above: it holds today |
| `control_theListsAreWhatTheySay` | no | asked of the `gikh fmt` command: it leaves the first list's word (twice the same bytes; `verify` passes it in backticks; it is a keyword's variant), rewrites the second list's words to their recorded official spelling; neither list is empty |
| `control_theOfficialSpellingsAreBuilt` | no | the official spelling of each of the seven is built by all three commands and prints `1` |

The property, for each name: `gikh fmt` exits 0. If it leaves the name: `verify` passes the file
(names in backticks), `to-hybrid` accepts it, and `transpile-for-build` accepts it (asked where the
word ends in one of the ten letters and for a tenth of the rest). If the word ends in a bare
כ מ נ פ צ (two letters or more) and `fmt` rewrites it: `transpile-for-build` and `to-hybrid` refuse,
write nothing, and a line at the word's place holds what `fmt` writes. The names: every keyword's
word of one word (94) in backticks, and typed non-final where it ends in a final letter (33);
every recorded variant of one word (1190) in backticks, and bare where it is a keyword's variant
or ends in a bare letter; every tenth lexicon word that ends in a final letter, as it is and typed
non-final, and every twentieth other lexicon word, in backticks and bare.

### `T0210_2_CollisionLines` (ruling 2, review F2; m24, m27)

The ten programs and the lexicon of `T0206_1`, and the review's program in three files. Each is
given to `to-yiddish a -o b` and to `to-hybrid a -o c`, each as a first run (own empty project
directory; the two local-only programs also without `--project`).

| Test | Red today | Pins |
|---|---|---|
| `toHybridOfAnEnglishFileSaysTheCollisionsThatToYiddishSays` (10) | yes, 10/10 | at every place where `to-yiddish` has a line `a/main.swift:<l>:<c>:` that holds the own name (there must be one), `to-hybrid` has one too; `to-hybrid` has as many lines of that file that quote the name as `to-yiddish`; it exits 0 and writes its Swift file (true today) |
| `toHybridOfThreeEnglishFilesSaysTheCollisionsOfEach` | yes | the same for each of three files of one run |
| `control_toYiddishSaysACollisionOnceForEachPlace` (10), `…OfThreeFiles` | no | exactly one line at every place of the own name, and no more lines of that file that quote it. Kills m27 |
| `control_theCollisionsAreCountedAmongTheNamesThatStayEnglish` (10) | no | the count of the summary line is the count of the same program with a harmless name plus the places of the own name. Kills m24 |
| `control_withAHarmlessNameNeitherCommandSaysAnything` (10) | no | with a harmless name both commands exit 0, say nothing about it, and `to-hybrid` writes its file |

### `T0210_3_FmtOneCallOneProgram` (ruling 3, review F3)

The pair is a recorded variant and its official spelling from the compiled table
(`T0206.digraphRow()`), both accepted by the build (a control compiles the review's program: it
prints `1`).

| Test | Red today | Pins |
|---|---|---|
| `fmtOfSeveralFilesWritesNoneWhenTwoNamesOfTheCallWouldBeJoined` (10 calls) | yes, 10/10 | non-zero exit; every file of the call byte-identical and no file added; a place of each of the two names is named by `<file>:<line>:<column>`; nothing on standard output |
| `control_oneFileGivenAloneIsFormattedAsBefore` | no | `gikh fmt d/main.gikh` alone rewrites the variant (exit 0) and does not touch `one.gikh` |
| `control_theFileThatDeclaresBothIsRefusedAlone` | no | as task 0206 made it |
| `control_severalFilesWithNothingToJoinAreFormatted` | no | five sets of files, each as a directory and as files in both orders: all formatted to the bytes of the official text, exit 0. Among them: only the variant in every file; a name with an invisible character or a non-final letter only used in one file and declared right in another (a careless spelling, put right) |
| `control_thePairIsTwoNamesTheBuildAccepts` | no | the two files build and print `1`; one file with both names prints `1 2`; `fmt` writes each spelling alone as the official one |

The ten calls: the review's two files as a directory, as two files in both orders, with a third
file that is only unformatted (two orders), with the declaring file in a subdirectory, as a file
and a directory; the two spellings declared in two different files and a third unformatted file;
a name with U+200B and the name without, declared in two files; the two accepted spellings only
used, one in each of two files.

### `T0210_4_ProjectDictionaryCollisions` (ruling 4, review F4)

| Test | Red today | Pins |
|---|---|---|
| `aHandMadeEntryWrittenLikeACompoundEntryIsRefused` (5 entries × 3 commands) | yes, 15/15 | `to-yiddish a --project p`, `to-hybrid a --project p` and `to-hybrid b --project p` (the Mode B file made without the dictionary): non-zero exit; nothing under the output directory; the dictionary's bytes unchanged; the output names `לעקסיקאן.yaml:3` (the entry's line), and a line that names the dictionary holds the English name of the lexicon's compound entry |
| `control_twoEntriesOfOneNamespaceWithOneYiddishNameAreRefused` (3 commands) | no | already refused (W02.6): non-zero, nothing written, the second entry's line and the first entry's English name |
| `control_aDictionaryWithoutSuchAPairWorksAsBefore` | no | three harmless dictionaries (a hand-made name of its own; an entry for the compound's own English name written as the compound; an entry about another name): `to-yiddish` exit 0, A→B→A exact, `verify` clean, both `to-hybrid` runs write, the dictionary unchanged, the Mode B program prints `2 1` |
| `control_theProgramsAreConvertedWithoutADictionary` | no | the five programs convert and round-trip without a dictionary |

The five entries: `Main`/`overTake` (the review's), `Main.Box`/`overTake` (a member), `Main`/
`OverTake` with ״ (a type; reads back as `Takeover`), `Main`/`last` (another English word
altogether), and the review's entry with a program that uses neither name.

### `T0210_5_JoinRule` and `T0210_6_BuildFormMarks` (the surviving mutants)

| Test | Pins | Kills |
|---|---|---|
| `T0210_5.control_twoSpellingsTheBuildAcceptsAreTwoNamesWhereverTheyAreDeclared` (4) | a recorded variant and its official spelling in one file, neither declared, one of them declared, or each used in its own function: `fmt` exits non-zero, leaves the file, names both places | m10 |
| `T0210_5.control_aSpellingTheBuildRefusesIsPutRightUnlessBothAreDeclared` | for the five made-up words: the non-final typing only used beside the declared official one, both only used, the non-final one declared and the official only used, and in a name of two words: exit 0, the bytes of the official file | m11 |
| `T0210_5.control_aKeywordTypedTwoWaysIsNoPairOfNames` | every keyword whose word holds a ligature with a recorded two-letter typing, typed both ways in one text: the formatter finds no two names and writes the keyword twice | m07 |
| `T0210_5.control_fmtFormatsAFileWithAKeywordTypedTwoWays` | `private` typed both ways in a program: `gikh fmt` exits 0, writes the bytes of the official file, and the program prints `1 2` | m07 |
| `T0210_5.control_fmtOfStandardInputWritesNothingWhenItWouldJoinTwoNames` | four pairs (final form, invisible character, backticks, recorded variant): non-zero, standard output empty, both places named | m23 |
| `T0210_5.control_fmtOfStandardInputFormatsATextInWhichNothingIsJoined` | with one name of the pair: exit 0, standard output is what `gikh fmt` writes into a file | (control) |
| `T0210_5.control_convertingAModeBFileWritesNothingWhenItWouldJoinTwoNames` (`to-english`, `to-yiddish`) | the four pairs: with `-o`, non-zero and no file; without, non-zero and empty standard output; both places named; the input untouched | m25, m26 |
| `T0210_5.control_convertingAModeBFileInWhichNothingIsJoinedWritesIt` (2) | with one name of the pair the file is written (`to-yiddish`: exit 0 and the bytes of `fmt`) | (control) |
| `T0210_6.control_theBuildCheckTakesAMarkedEntrysWordAsItIsSpelled` | `BuildForm.firstWordNotInFinalForm(_:marks:)` with the table generated from a lexicon that marks `km` and a compound: the marked words alone, in longer names, capitalized, in backticks are not refused; with the compiled table each is; an ordinary word typed non-final is refused with the marks too | m16 |
| `T0210_6.control_theBuildCheckRefusesAMarkedEntrysWordTypedWithAFinalLetter` | the marked word typed with a final letter: refused at the word, `written` and `official` as expected; taken with the compiled table | m17 |
| `T0210_6.control_theMarksAreWhatTheySay` | the fixture: two rows, the lexicon passes its check, the words are free | (control) |

## 2. Choices where the rulings fix no wording, exit code or scope

1. **Bare typing (ruling 1).** The ruling names the variant "in backticks"; the review's change
   list says "in backticks or not". I pin both. Bare, `verify` does not pass the file (it reports
   the keyword variant), but `fmt` leaves it and the build takes every other kept keyword variant
   bare today (the control covers them), so the last letter is the only reason it is refused.
2. **"The form its message names" (ruling 1).** Pinned as: a line that names the word's place
   (`x.gikh:<line>:<column>` inside the word) holds what `fmt` writes as a whole word (no Hebrew
   letter or point beside it), and no such line holds the word with a final last letter. The
   words "official form" and the rest of the wording are not pinned.
3. **The property is one-directional where nothing was ruled.** A name that `fmt` rewrites and
   that does not end in a bare letter (a two-letter typing of a ligature, an unpointed variant) is
   not asked of the build: the build takes those today and no ruling says otherwise.
4. **`to-hybrid` and collisions (ruling 2).** Same places and the same number of lines that quote
   the name as `to-yiddish`; not the same text. Also pinned: `to-hybrid` still exits 0 and writes.
5. **One program (ruling 3) is read literally.** Besides the review's case I pin: no file of the
   call is rewritten, also one that is only unformatted; the two spellings **declared in two
   different files** are two names; a name with an invisible character and the same name without,
   declared in two files, are two names; two accepted spellings that are **only used**, one per
   file, are two names (as inside one file today). An implementation of the review's narrower
   suggestion ("leave every file that holds a spelling of a refused group") fails the third file
   and these three shapes. If the narrower reading is meant, the shapes `threeFiles`,
   `threeFilesOtherOrder`, `declaredInTwoFiles`, `invisibleDeclaredInTwoFiles` and
   `acceptedAndOnlyUsed` must go before locking.
6. **"Names both places" (ruling 3).** A place of each of the two names, in the file where it
   stands. No line is required for the file that only uses a spelling.
7. **Which dictionaries are an error (ruling 4).** Red: one entry whose Yiddish is read back
   through a compound lexicon entry as another English name, in any namespace, whatever the
   program holds (also a program that uses neither name). Green already: two entries of one
   namespace with one Yiddish name. Not pinned: two entries of different namespaces with one
   Yiddish name (the locked `W02_6.sameYiddishInDifferentNamespacesLoads` lets the map load them),
   and an entry that gives a name the Yiddish of a single lexicon word of another English word.
8. **"Both entries named" (ruling 4).** The dictionary entry by `לעקסיקאן.yaml:<its line>`; the
   lexicon's entry by its English name on a line that names the dictionary (capitals not
   compared). The lexicon file and line are not required. For two dictionary entries the control
   pins what is said today: the second entry's line and the first entry's English name.
9. **The count (m24)** is read as the second number of the last line that starts `to-yiddish:`
   (the format of docs/a-to-b.md §8).
10. **`fmt -` (m23):** places are matched as `:<line>:<column>` whatever the file is called.

## 3. What could not be pinned, and contradictions

- **`transpile-for-build` given such a dictionary (ruling 4).** `transpile-for-build` and `compile`
  take no project dictionary (no `--project`; B→C reads names as written). There is nothing to
  give it, so nothing is pinned. `to-hybrid` is pinned for an English and for a Mode B input.
- No ruling contradicts a locked or held test. `T0206_3.fmtOfSeveralFilesLeavesTheOneItWouldJoin`
  asks only that the joined file is left and the call fails, which ruling 3 keeps.

## 4. What a wrong implementation could still pass

- **Ruling 1.** `compile` is asked only for the eight words and the controls, not for every word
  of the property. The property knows no marked entry (the compiled lexicon has none). A build
  that accepts the kept variant only in a file shaped like the fixture (a global `let`) passes;
  other positions (argument label, member, interpolation) are not tried for this word. An
  implementation that changes `fmt` instead (so that it rewrites the variant in backticks) fails
  `control_theListsAreWhatTheySay`, as intended.
- **Ruling 2.** Only `--lexicon` runs (the compiled lexicon has one compound, a keyword's). A
  `to-hybrid` that prints the lines but with other text passes. `to-hybrid <file>` to standard
  output is not tried.
- **Ruling 3.** `gikh fmt` of files of two unrelated programs in one call is treated as one
  program by these tests; nothing pins the opposite. A directory given twice, or a file given
  twice, is not tried. The message for the using file is free.
- **Ruling 4.** `to-english` with such a dictionary is not pinned (the ruling does not name it).
  An implementation that refuses only entries whose Yiddish is exactly a compound entry passes;
  a name that *contains* the compound (`countOverTake` written by hand) is not tried. The compiled
  lexicon's own compound is not tried.
- **Mutants.** The edits are reconstructions. m16 and m17 are killed only through the library
  function with a generated table; no command reads marks from a fixture lexicon, so a command
  that passes the wrong table to the function passes. m07 is killed for keywords with a
  two-letter typing only (the one case where the build accepts both typings).
- Not pinned by instruction: F5 (`אינ` as a name) and F6 (the wording for three names). Not in the
  brief and not tried: m01, m03, m08, m09, m13, m14, m18.

## 5. Verified, not verified, failed

**Verified** (run in this workspace, Swift 6.4.4):

- The red run with the seven files active: 32 tests, 7 fail, 25 pass, each as declared; 6/6,
  42/42, 10/10, 10/10 and 15/15 arguments of the red parameterized tests have an issue
  (`evidence/W09/0210-red-run.log`).
- The ten mutants, each killed by a `control_` test that passes unmutated; `jj diff --stat Sources`
  is `0 files changed` after each and at the end.
- With the held files inactive, `swift test`: `1199 tests in 172 suites`, 76 issues, 21 failing
  tests, all in the seven `T0157_*` and `T0158_*` suites.
- `python3 -I scripts/testlock.py verify` after the commit of the tests: 33 problems, the 25 of the
  review (`evidence/W09/0206-review.md` §4) and eight "file is not locked" lines for the eight
  files of `Tests/Fixtures/T0210/`. Nothing else.

**Not verified:**

- That the 7 red tests pass on a correct implementation: there is none.
- That the mutants are the reviewer's own edits.
- `T0210_1` under the mutants (left out for time; reasons in the mutation file).
- `scripts/check.sh` was not run. No app was built, no GUI check.

**Failed or odd:**

- The first two full runs of the suites did not end within ten minutes and were stopped by me
  (my own background runs): the property test ran `to-hybrid` and `transpile-for-build` once per
  name, and each takes about 0.8 s for a file it accepts (they load the lexicon). The test now
  asks `to-hybrid` and `verify` for all accepted files in one call and `transpile-for-build` for a
  part of them; `T0210_1` takes just under four minutes.
- The lane was cut off once by a usage limit and resumed; nothing was lost.
- One control was wrong when first run and was corrected before the red run:
  `control_twoEntriesOfOneNamespace…` asked for the second entry's English name, which today's
  message does not give (it gives its line).
- No command was refused by the permission system. Nothing went to `evidence/spurious/`.

Cleaned up: the tests remove their temporary directories; my scratch files are in the job's own
directory, outside the repository. `.build` of the workspace is kept.
