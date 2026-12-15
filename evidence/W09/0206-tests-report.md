# Task 0206: the held tests for the changes the review of part 2 requires

Lane t0206-tests, 2026-12-15, in the jj workspace `.worktrees/rev-0189`, on parent `b4c200c2`
(part 2 of the spelling pass and its review). Tests only: nothing under `Sources/`, `lexicon/` or
the documents was changed, nothing was locked, no locked or held file of another task was touched.

- Held suites: `Tests/Fixtures/T0206/held/` (six files) and `Tests/Fixtures/T0206/README.md`.
- Red run: `evidence/W09/0206-red-run.log`. Mutants: `evidence/W09/0206-mutation-run.md`.
- 34 tests: 12 fail today, 22 pass today (all named `control_…`). Nothing is not as declared.

To activate: copy the six files to `Tests/GikhCoreTests/` without `.txt`. They use the support
code of the T0189 suites, so those must be in the build (they are since part 2).

## 1. What each test pins

Fixture lexicon of suite 1, as in the review: `over` איבער, `take` נעמען, `count` מנין, `last`
לעצט, two made-up words for `show` and `box`, the real word of `print`, and the compound
`takeover` איבער־נעמען. The own name `overTake` would be written exactly like it.

### `T0206_1_CompoundNameCollisions` (D-0158 item 3, review F1)

Ten programs, each run through `to-yiddish --lexicon --project` with a project directory that
holds no dictionary yet (the first run), `to-english` with the same options, `verify`, `swiftc`
on the English file and `gikh compile` on Mode B.

| Program | Names |
|---|---|
| a local name and a global one | the review's program |
| two local names of one function | `let takeover`, `let overTake` |
| two global names | the same at file level |
| two argument labels of one function | `func show(overTake:takeover:)` and its call |
| two members of one type | `var takeover`, `var overTake` in a struct |
| local names of two functions | one in each; not one scope |
| a local name alone | `overTake` with no `takeover` in the program |
| the compound inside a longer name | `countTakeover`, `countOverTake` |
| a compound of three words | `handover` לעצט־איבער־נעמען against `lastOverTake` |
| a compound written with a variant spelling | the entry is spelled with a recorded two-letter variant of the word of `over`; the name and the entry meet only in the spelling `fmt` gives them |

| Test | Red today | Pins |
|---|---|---|
| `theProgramComesBackAndPrintsTheSame` (10) | yes, 10/10 | A→B writes a file; A→B→A gives the English file back byte for byte; `verify` is clean; the English program and the program compiled from Mode B both print the stated text (`2 1`) |
| `theProgramComesBackAndPrintsTheSameWithoutAProject` (2) | yes, 2/2 | the same without `--project`, for the two programs in which only local names take part |
| `theCollisionIsSaidOnTheFirstRun` (10) | yes, 10/10 | the first `to-yiddish` run prints a line that starts `a/main.swift:<line>:<column>:` at the declaration of the own name and holds that name; for the two local-only programs also without `--project` |
| `theCollidingOwnNameStaysEnglish` (7) | yes, 7/7 | where both names stand in one scope: Mode B holds the own name in English letters; the entry's name is written as the compound at every place it stands in the source; a second identical run writes the same bytes |
| `control_theSameProgramWithAnotherNameRoundTripsAndRuns` (10) | no | every program with a harmless name of the same shape (`overCount`, …): all of the first test holds today, the name does not stay English, nothing is said about it, a second run writes the same file |
| `control_theEntrysOwnNameIsWrittenAsTheCompoundAndNotReported` | no | `takeover` alone is written as the compound, round-trips, and is not reported |
| `control_yiddishToEnglishReadsACompoundOfThreeWords` | no | `NameConverter`: a three-word entry is read back alone, capitalized, with words before and after, twice, after `_`; its parts alone are still single words; with a two-word entry inside it the longer one wins. Kills m09 |
| `control_theVocabulariesAreSound` | no | the fixture words are no keyword's word and no recorded variant; the three lexicons pass `lexicon --check`; the variant row is a variant |

### `T0206_2_BuildFormFinalLetters` (D-0158 item 1)

A file in `gikh fmt` form in which one name is typed with a non-final last letter wherever it
stands (declaration and use), so the file is a valid program today and prints `1 2`. Twenty
typings: the five made-up words of `T0189_1` (ending in ך ם ן ף ץ), each alone, before a maqaf,
after a maqaf, and after a leading ״.

| Test | Red today | Pins |
|---|---|---|
| `compileRefusesAWordNotInItsFinalForm` (20) | yes, 20/20 | `gikh compile` exits non-zero, builds no program, and standard error names `x.gikh:<line>:<column>` inside the typed name |
| `toHybridRefusesAWordNotInItsFinalForm` (20) | yes, 20/20 | the same for `gikh to-hybrid`: no `.swift` file written |
| `transpileForBuildRefusesAWordNotInItsFinalForm` (20) | yes, 20/20 | the same for `gikh transpile-for-build` (what the build plugin runs) |
| `control_verifyReportsAWordNotInItsFinalForm` (20) | no | `gikh verify` exits 1 and names a place inside the typed name |
| `control_theOfficialFormIsBuilt` | no | the twenty names in official form in one file: all three commands accept it and the program prints |
| `control_aWordOfOneLetterKeepsItsLetterAndIsBuilt` | no | the names כ מ נ פ צ; a one-letter word last, first and in the middle of a hyphenated name; after ״; beside `_` and a digit: `fmt` changes nothing, `verify` is clean, all three commands accept the file, the program prints |
| `control_aMarkedEntryIsInOfficialFormAsItIsSpelled` | no | with the spelling table generated from a lexicon that marks `km` קמ and `KM` ק״מ non-final: `Verifier` finds nothing in the file as spelled, and reports the final typing on its line only |
| `control_theTypingsAreWhatTheySay` | no | 20 typings, each differs from its official form in one scalar |

### `T0206_3_FmtNeverJoinsNames` (D-0158 item 2)

A file with two declarations and one use of both: `let A = 1`, `let B = 2`, `print(A, B)`. A and
B differ today; the official form writes them alike. Fifteen pairs: the five final forms; a final
form before a maqaf; the official name first; U+200B, U+00AD and LRI inside a name; two different
invisible characters in the two names (neither is in official form); an invisible character
against a final form; a pair in backticks; a presentation-form ligature (U+FB1F) against its
stored form; and a recorded two-letter variant against its ligature, read from the compiled
spelling table when the test runs.

| Test | Red today | Pins |
|---|---|---|
| `fmtLeavesAFileInWhichItWouldJoinTwoNames` (14) | yes, 14/14 | `gikh fmt` exits non-zero; the file is byte-identical; the output names `x.gikh:<line>:<column>` inside a place of each of the two names |
| `fmtLeavesAFileInWhichALigatureWouldJoinTwoNames` | yes | the same for the pair from the spelling table |
| `fmtOfSeveralFilesLeavesTheOneItWouldJoin` | yes | `gikh fmt <dir>` with a second, harmless file: non-zero, the first file byte-identical and named |
| `control_aFileInWhichNothingIsJoinedIsFormattedAsBefore` | no | for every pair, the file with only one of the two names (typed the same at its three places) is formatted, exit 0, to the bytes of the file typed in official form |
| `control_twoNamesThatStayDifferentAreFormatted` | no | two names that are both rewritten and stay different; a one-letter name beside its final letter |
| `control_thePairsAreDifferentNamesThatComeOutAlike` | no | each name of each pair alone comes out as the stated official name; the made-up words are in no table |

### `T0206_4_InvisibleCharacterLines` (review F3; m24, m29)

| Test | Red today | Pins |
|---|---|---|
| `theRemovalLineForAKeywordAfterHashIsPrintedOnce` (5 characters) | yes, 5/5 | `#if` with the character inside its word: exit 0, the file is `fmt` of the clean file, exactly one line at the character's place, it names the character, and standard error has one line for the file in all |
| `theRemovalLineForAnyWordAfterHashIsPrintedOnce` (2) | yes, 2/2 | a word after `#` that is no keyword, and a second character in an ordinary name: one line each, two in all |
| `control_oneLineForEachCharacterOfOrdinaryNames` | no | two characters in one name and the same character at the same column of another line: three lines |
| `control_fmtDeletesAnInvisibleCharacterInABacktickedName` (6) | no | in the middle of a backticked name, right before the closing backtick, and inside a backticked keyword's word: deleted, said once at its place; the result is `fmt` of the clean name. Kills m24 |
| `control_anInvisibleCharacterAtTheEdgeOfANameIsStillAnError` (9) | no | a forbidden character after the last letter (declaration, use) or before the first: `fmt` exits 1, a line at its place, the file byte-identical. Kills m29 |
| `control_aMarkerAtTheEdgeOfANameIsReplacedAndNothingIsSaid` (5) | no | one of the five markers there: exit 0, the clean result, nothing on standard error. Kills m29 and m29a |
| `control_theNamesAreFree` | no | the made-up names are in no table |

### `T0206_5_FinalFormMarks` (m04, m06, m07)

| Test | Pins |
|---|---|
| `control_theMarkIsRefusedOnAWordWithNoBareLastLetter` (5) | `non-final: true` on a word ending in an ordinary letter or in פּ, פֿ, כּ: `lexicon --check` exits 1 and names the entry's line, the loader throws; the same word unmarked passes. Kills m04 |
| `control_theMarkIsRefusedOnAWordThatEndsInAFinalLetter` (5) | the mark on a word that ends in a final letter is refused (by the final-form rule; not a mutant killer) |
| `control_theLexiconCheckRefusesAMarkedEntryWhoseFinalTypingIsAnotherSpelling` (4) | a marked `km` קמ beside an entry whose word, first or last compound word, or variant is קם: exit 1, an entry named, in three arrangements (either order, across tiers); each entry alone passes. Kills m06 |
| `control_theFormatterRewritesEveryKeywordTypedNonFinal` | for every row of the compiled keyword table that ends in a final letter (33 today, one of them after `#`): the formatter gives the bytes of the keyword typed right and lists no keyword variant. Kills m07 and m07b |
| `control_fmtRewritesAKeywordTypedNonFinalAndTheProgramRuns` | a `for … in` loop with `in` typed non-final: `gikh fmt` exits 0, says nothing, writes the bytes of the loop typed right; `verify` clean; the program prints `1`, `2`. Kills m07 |

## 2. Choices where D-0158 fixes no wording or exit code

1. **How a collision is "said"** (F1). A line that starts `<the English file>:<line>:<column>:`
   at the own name's declaration and holds the name. This is the shape of the existing warning
   for a keyword's compound (`a/main.swift:1:5: warning: "byCases" would be written …`). Not
   pinned: the word "warning", the wording, a line for each further use, the exit status of
   `to-yiddish` (only that a Mode B file is written).
2. **Where the own name must stay English.** Pinned only where both names are declared in one
   scope (seven programs). For local names of two functions, a local name alone and the compound
   inside a longer name, only the round trip, the two programs and the report are pinned: D-0158
   speaks of "two different English names of one scope".
3. **A second run writes the same bytes** (in `theCollidingOwnNameStaysEnglish` and the
   controls). My addition, from "reported on the first run": the result must not depend on what
   the first run put into the project dictionary.
4. **"A collision with a compound variant"**, as the brief names it. A variant may not hold a
   maqaf, so I read it as: the compound entry is spelled with a recorded variant of one of its
   words, and the collision exists only after `fmt`'s respelling. If something else was meant,
   that case is missing.
5. **"With its position"** (item 1). `<path ending in x.gikh>:<line>:<column>` on standard error,
   with the column anywhere inside the typed name, on the line of its declaration or of its use.
   So both the word's first letter (as `verify` reports) and the letter itself (as
   `BuildForm.firstDifference` would) are accepted. Exit status: non-zero, not a number.
6. **"Reports both places"** (item 2). The output (standard error or standard output) holds
   `x.gikh:<line>:<column>` inside some occurrence of each of the two names. One line for both or
   a line each, and which occurrence, are left open. Exit status: non-zero.
7. **The file with several files** (item 2): pinned only that the call fails and the file that
   would lose a name is untouched; not whether the other file is still formatted.
8. **One line per character**: counted as lines of standard error that start with `x.gikh:`.
9. **m29 is about names outside backticks.** Between backticks a character beside a backtick is
   deleted today ("between the backticks"), and the test of m24 pins that.

## 3. What a wrong implementation could still pass

- **F1.**
  - Names of other kinds are not covered: a type name (`OverTake` against `Takeover`), an enum
    case, a generic parameter, a function's base name, names in two files of one module.
  - Only `--lexicon` runs: the compiled lexicon has one compound, the keyword `fallthrough`,
    whose case was already safe.
  - The other direction (a hand-written Mode B file that holds both names) is not covered.
  - A collision that comes through an existing project dictionary entry is covered only by the
    T0189 test (reported with the entry's line), not for what is written.
  - An implementation that keeps the own name English and prints its line but exits 1 passes.
  - For the three programs of choice 2, an implementation may write the own name in any way that
    round-trips and builds.
- **Item 1.**
  - **A marked entry and the build:** no command reads a mark from a fixture lexicon and the
    compiled lexicon marks no entry, so nothing here shows that the build accepts a marked word.
    The control goes through `Verifier` with a generated table. An implementation whose build
    check ignores marks passes everything until the first entry is marked.
  - Only made-up words are tried. Not tried: a non-final letter before `_` or a digit, in
    backticks, after `#`, in an interpolation, and a word of the real lexicon.
  - A wrong line that happens to be the other occurrence's line passes (declaration or use).
- **Item 2.**
  - Two names in different scopes of one file, and a name against a keyword's word (`אינ` beside
    `אין`), are not tried either way. A file-wide rule and a rule that spares keywords both pass.
  - `gikh fmt -` (standard input) and the commands that format on their way (`to-yiddish` and
    `to-english` on a Mode B file) are not tried.
  - Mark order and a recorded variant that is no two-letter spelling are not tried as causes.
  - An implementation that refuses whenever *any* word is rewritten fails the controls; one that
    compares only declared names, not uses, passes (every fixture name is declared).
- **F3.** An implementation that removes duplicate lines by their text passes; the control with
  the same character at the same column of two lines stops only a duplicate filter that ignores
  the line number.
- **Mutants.** See the limits in `0206-mutation-run.md`: the edits are reconstructions, and m09
  is caught only at the level of `NameConverter`.

## 4. Verified, not verified, failed

**Verified** (run in this workspace):

- The red run: 34 tests, 12 fail, 22 pass, each as declared; every red parameterized test fails
  in every argument (`evidence/W09/0206-red-run.log`).
- The six mutants, each killed by a test that passes today; `jj diff --stat Sources` empty
  afterwards.
- With the held files inactive, `swift test`: `1165 tests in 167 suites`, 21 failing tests, all
  in the seven `T0157_*` and `T0158_*` suites.
- `python3 -I scripts/testlock.py verify`, after the commit of the tests: 19 problems. Five locked
  files changed by part 2, the six T0189 suites not locked, the seven new files of
  `Tests/Fixtures/T0206/` not locked (six held files and the README), and the old line about
  commit `ab3683480`. Nothing else.
- The controls of suite 1 show that the ten program shapes round-trip and build today when no
  name collides, so the red comes from the collision alone.

**Not verified:**

- That the 12 red tests pass on a correct implementation: there is none. The expected Mode B of
  suite 1 (the own name in English letters, the entry's name as the compound) is derived from
  D-0158, not produced by code.
- That the mutants are the review's own edits.
- `scripts/check.sh` was not run.

**Failed or odd:**

- One run of mutant m29 printed 21 of its 34 per-test result lines; cause unknown. Kept in
  `evidence/spurious/20261215T1415Z-t0206-m29-missing-summary-lines.log`; the rerun was complete.
- No command was refused by the permission system.
- Found while writing, not a defect of this lane: an invisible character between a letter and a
  maqaf of the same name counts as inside the name today and is deleted. I first declared it an
  edge and the control failed; the case was taken out and is not pinned either way.

Cleaned up: the test's temporary directories are removed by the tests; my scratch files are in
the job's own directory. Four older `gikh-w08r-t0189-program-*` directories in the temporary
folder predate this lane and were left. `.build` of the workspace is kept.
