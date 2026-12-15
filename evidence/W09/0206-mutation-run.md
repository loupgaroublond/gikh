# Task 0206: the held suites against the surviving mutants of the review of part 2

Lane t0206-tests, 2026-12-15, in the jj workspace `.worktrees/rev-0189`, on parent `b4c200c2`.
The review (`evidence/W09/0189-review.md` §3) names six surviving mutants that need a test:
m04, m06, m07, m09, m24, m29. It gives each in one line and not as a diff, so the edits below are
my reconstructions of them.

## How

For each mutant: one edit in `Sources/` (a script, exact text replaced once), `swift build
--build-tests`, `swift test --skip-build --filter '\.T0206_'` with the six held files active, then
`jj restore Sources`. The base is the same run without a mutant: 34 tests, 12 fail (the tests
declared red), 22 pass. A mutant is **killed** when a test that passes in the base fails.

After the last mutant: `jj diff --stat Sources` prints `0 files changed`, and the tree was built
again from the clean sources before the final red run and the run of the whole suite.

## Result: 6 of 6 killed (8 of 8 edits)

| # | The review's line | Edit | Result | Killed by (tests that pass in the base) |
|---|---|---|---|---|
| m04 | the mark accepted on a word with no bare last letter | `LexiconLoader.swift`, `readCommon`: the refusal under the key `non-final` never fires (`if false, nonFinal, …`) | **killed** | `T0206_5.control_theMarkIsRefusedOnAWordWithNoBareLastLetter`, all 5 words, 3 expectations each (exit status, the entry's line, the loader throws) |
| m06 | `nonFinalClashes` finds nothing | `LexiconCheck.swift`, `nonFinalClashes`: the loop runs over no entry | **killed** | `T0206_5.control_theLexiconCheckRefusesAMarkedEntryWhoseFinalTypingIsAnotherSpelling`, all 4 kinds of clash in all 3 arrangements (36 issues) |
| m07 | a keyword typed non-final is reported, not rewritten | `ModeBFormatter.swift`, `spellWord`: a word whose final form is a keyword's word is listed as a keyword variant and left (the condition `spellings.official(forVariantScalars: variant) != nil` removed) | **killed** | `T0206_5.control_theFormatterRewritesEveryKeywordTypedNonFinal` (27 of the 33 keyword rows that end in a final letter), `T0206_5.control_fmtRewritesAKeywordTypedNonFinalAndTheProgramRuns` |
| m07b | the same, for the word after `#` | `ModeBFormatter.swift`, `hashKeywordVariant`: the exception for a final-form typing removed | **killed** | `T0206_5.control_theFormatterRewritesEveryKeywordTypedNonFinal` (`#available`, the one `#` keyword that ends in a final letter) |
| m09 | only two-word compounds are joined | `NameConversionAlgorithm.swift`, `joiningCompounds`: `var length = 3` | **killed** | `T0206_1.control_yiddishToEnglishReadsACompoundOfThreeWords` (8 expectations) |
| m24 | nothing deleted in a backticked name | `ModeBLexerCore.swift`, `lexBacktick`: the repair branch never taken, so the character is the error it was | **killed** | `T0206_4.control_fmtDeletesAnInvisibleCharacterInABacktickedName`, all 6 characters, 3 names each; also `T0206_3.control_aFileInWhichNothingIsJoinedIsFormattedAsBefore` and `T0206_3.control_thePairsAreDifferentNamesThatComeOutAlike` (their backticked pair) |
| m29 | a character at a name's end is deleted too | `ModeBLexerCore.swift`, `wordEnd`: invisible characters after the last letter are recorded for deletion and taken into the word (`nameRepairs.append(contentsOf: j..<m); j = m; break`) | **killed** | `T0206_4.control_anInvisibleCharacterAtTheEdgeOfANameIsStillAnError`, all 9 characters (the two cases with the character after the name); `T0206_4.control_aMarkerAtTheEdgeOfANameIsReplacedAndNothingIsSaid`, all 5 markers |
| m29a | a weaker edit of the same | as m29 without `j = m`: recorded, not taken into the word | **killed** | `T0206_4.control_aMarkerAtTheEdgeOfANameIsReplacedAndNothingIsSaid`, all 5 markers (a removal line is printed for a marker that was only re-placed). The forbidden characters stay errors under this edit, so the other test does not see it |

Run lines, as printed: base 300 issues; m04 315; m06 336; m07 397; m07b 303; m09 308; m24 338;
m29 341; m29a 305. Each is `Test run with 34 tests in 5 suites failed`.

## What the run showed besides

- **m09 is hidden by the commands.** The three-word case of
  `T0206_1.control_theSameProgramWithAnotherNameRoundTripsAndRuns` (a program that declares
  `handover`, a compound of three words) still passes under m09: when a name does not read back,
  `to-yiddish --project` adds a project dictionary entry for it and `to-english` uses it. Only the
  test of `NameConverter` sees the mutant. The comment in the suite says so.
- **No red-declared test was turned green by a mutant** in a run with all its result lines. See the
  next item for the one run without them.
- **One unexplained output, kept before the rerun.** The first run of m29 ended normally
  (`34 tests`, `341 issues`) but 13 of the 34 per-test result lines were missing from the console
  output; every other run has all 34. The log is
  `evidence/spurious/20261215T1415Z-t0206-m29-missing-summary-lines.log`. The second run of the
  same mutant has all 34 lines and the same 341 issues; the row above is from it.

## Limits

- The edits are mine. A different edit under the same one-line description could behave
  differently (m29a shows it: one of the two tests does not see it).
- The mutants were run against the suites as they were at the base run. Afterwards two things
  changed in the held files: a comment in `T0206_1`, and one more pair (a presentation-form
  ligature) in `T0206_3`. Both were in the final red run (`evidence/W09/0206-red-run.log`); the
  mutants were not run again.
- Only the T0206 suites were run against the mutants, not the whole suite: the review already
  did that for its own mutants.
- No mutant was made for the four red items (F1, D-0158 items 1 and 2, F3): there is no
  implementation to mutate.
