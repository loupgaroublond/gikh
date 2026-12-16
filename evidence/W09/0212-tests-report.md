# Task 0212: the held tests of the withdrawn build rule, corrected

Lane t0212-tests, 2026-12-15, in the jj workspace `.worktrees/rev-0206`, on parent `wvnvnxmx`
(`f3664049`). Tests only: nothing under `Sources/`, `lexicon/`, `docs/` or the documents was
changed, nothing was locked, no locked file was touched. The commit of the tests touches only
`Tests/`; this report and the red run are in a second commit.

Ruling (D-0162 item 1): the build (`gikh compile`, `gikh to-hybrid`, `gikh transpile-for-build`)
enforces no spelling style. `נעצ` and `נעץ` are two names to it. What stays: `gikh fmt` rewrites a
non-final last letter (unless the entry is marked `non-final: true`; a one-letter name keeps its
letter), `gikh verify` reports it, `gikh fmt` never joins two different names.

## 1. Held tests that pinned the withdrawn rule

| Test | What it pinned | Now |
|---|---|---|
| `T0206_2.compileRefusesAWordNotInItsFinalForm` (20) | `compile` exits non-zero, builds nothing, names the place | replaced by `compileAcceptsAWordNotInItsFinalForm` (20) |
| `T0206_2.toHybridRefusesAWordNotInItsFinalForm` (20) | the same for `to-hybrid` | replaced by `toHybridAcceptsAWordNotInItsFinalForm` (20) |
| `T0206_2.transpileForBuildRefusesAWordNotInItsFinalForm` (20) | the same for `transpile-for-build` | replaced by `transpileForBuildAcceptsAWordNotInItsFinalForm` (20) |
| `T0210_1.theBuildTakesAVariantThatFmtLeaves` (6) | build accepts what `fmt` leaves ("accepts ⇔ fmt leaves", one half) | kept as it is, renamed `control_…` (it passes on the tree with the check since task 0210, and is still true) |
| `T0210_1.theOfficialFormTheBuildNamesIsTheOneFmtWrites` (42) | the build refuses the seven bare-פ variants and its message names the form `fmt` writes | removed; replaced by `theBuildTakesAVariantThatFmtRewrites` (42): all three commands accept the name as typed, write their output, the program prints `1` |
| `T0210_1.theBuildAndFmtAgreeOnTheLastLetterOfEveryWord` | the property "agree" over about 1500 names (build refuses exactly what `fmt` rewrites, names its form) | replaced by `theBuildTakesEveryWordAsTyped` (same universe; `fmt` still asked first; `transpile-for-build` and `to-hybrid` accept each name as typed) |
| `T0210_1.control_theBuildAndFmtAgreeOnEveryOtherWord` | the same property for the words that were not red | now `control_theBuildTakesEveryOtherWordAsTyped`: the names that do not end in a bare letter are accepted as typed (green today) |
| `T0210_6.control_theBuildCheckTakesAMarkedEntrysWordAsItIsSpelled` (m16) | `BuildForm.firstWordNotInFinalForm(_:marks:)` honours marks | removed, no counterpart (the function goes; the build reads no mark) |
| `T0210_6.control_theBuildCheckRefusesAMarkedEntrysWordTypedWithAFinalLetter` (m17) | the same function refuses a marked entry's word typed final | removed, no counterpart |

Checked and not pinning the rule: `T0189_*` (all five suites: `T0189_1` is `fmt`, `verify`, lexicon
check; `T0189_5.control_theBuildStillRefusesTheFile` is about invisible characters, see 5);
`T0206_1`, `_3`, `_4`, `_5`; `T0210_2`, `_3`, `_4`; `T0210_5` (fmt only, comments corrected).

## 2. What changed in each file

- `Tests/Fixtures/T0206/held/T0206_2_BuildFormFinalLetters.swift.txt` (name kept): header
  rewritten. Three refuse tests replaced by three accept tests (20 typings each: alone, before a
  maqaf, after a maqaf, capitalized; the file is the `fmt`-form file with the name typed non-final;
  `compile` also runs the program: it prints `1 2`). New: `twoNamesThatDifferOnlyInTheLastLetterAreTwoNames` (20; a program
  declares the word as 1 and its non-final typing as 2, in `fmt` markers but not `fmt`'s text,
  since `fmt` would refuse it; `compile` builds it and prints `1 2`); the same with the typed spelling declared first
  (`…InEitherOrder`, 5); `theOtherBuildCommandsTakeTwoNames…` (5: `to-hybrid` and
  `transpile-for-build` accept that file and write). New control
  `control_fmtStillRewritesTheLastLetterToTheFinalForm` (20: `fmt` of the typed file gives
  the bytes of `fmt` of the official file, exit 0). Unchanged: `control_verifyReportsAWordNotInItsFinalForm`
  (20), `control_theOfficialFormIsBuilt`, `control_aWordOfOneLetterKeepsItsLetterAndIsBuilt`,
  `control_aMarkedEntryIsInOfficialFormAsItIsSpelled` (`Verifier` with marks),
  `control_theTypingsAreWhatTheySay`.
- `T0210_1_BuildAgreesWithFmt.swift.txt`: header; the three tests of the table above;
  `finding` now asks the build about the name as typed (for both `fmt` outcomes), `askTogether`
  asks `to-hybrid` for every file and `verify` only for the files `fmt` leaves; `Finding.refused`
  and `linesAtTheWord` removed; `isRedToday` = the name ends in a bare letter.
  `control_theListsAreWhatTheySay` and `control_theOfficialSpellingsAreBuilt` unchanged.
- `T0210_6_BuildFormMarks.swift.txt` removed; `T0210_6_FormatterMarks.swift.txt` added (same
  fixture, `control_theMarksAreWhatTheySay` unchanged, new
  `control_fmtAndVerifyHonourAMarkedEntrysSpelling`: for eight spellings of the marked words
  `fmt` leaves the entry's spelling and `verify` is silent; the final typing is rewritten to the
  entry's spelling and `verify` reports it; an ordinary word typed non-final is rewritten).
- `T0210_5_JoinRule.swift.txt`: comments only (the premise "the build refuses" is gone). No test
  changed, names kept (they appear in the mutation table).
- READMEs of `Tests/Fixtures/T0206/` and `Tests/Fixtures/T0210/`: tables corrected, a section
  "Corrected by task 0212" says what was replaced and removed.
- Active copies in `Tests/GikhCoreTests/` are byte-identical to the held files (`cmp` of every
  `T0189`, `T0206`, `T0210` file: no difference); the active `T0210_6_BuildFormMarks.swift` was deleted.

## 3. The red run (`evidence/W09/0212-red-run.log`, `swift test --filter 'T0206|T0210|T0189'`)

108 tests in 16 suites, 476 issues, about ten minutes. Failing: exactly eight tests, each in every
argument, all with the check still in the sources:

| Test | Arguments |
|---|---|
| `T0206_2.compileAcceptsAWordNotInItsFinalForm` | 20 |
| `T0206_2.toHybridAcceptsAWordNotInItsFinalForm` | 20 |
| `T0206_2.transpileForBuildAcceptsAWordNotInItsFinalForm` | 20 |
| `T0206_2.twoNamesThatDifferOnlyInTheLastLetterAreTwoNames` | 20 |
| `T0206_2.twoNamesThatDifferOnlyInTheLastLetterAreTwoNamesInEitherOrder` | 5 |
| `T0206_2.theOtherBuildCommandsTakeTwoNamesThatDifferOnlyInTheLastLetter` | 5 |
| `T0210_1.theBuildTakesAVariantThatFmtRewrites` | 42 |
| `T0210_1.theBuildTakesEveryWordAsTyped` | 1 (188 issues) |

Every other test of the three families passes, including all `control_…`
tests. No new or corrected test passes today.

Not a defect, but to know: after the first red run I changed two details (`compileAccepts…` no
longer throws when the program is missing; `control_theBuildTakesAVariantThatFmtLeaves` was
renamed) and ran the whole filter again; the log is of that second run.

**Passing on a correct implementation (checked).** I copied the workspace to a scratch directory
outside the repository, removed the two call sites of `BuildForm.firstWordNotInFinalForm` there
(`FormatCommands.swift:320`, `TranspileCommands.swift:558-566`), built, and ran: `T0206_2` (all 14
tests), `T0210_6` (2) and `T0210_1` (6) all pass. The scratch copy is deleted. `Sources/` of the
workspace is unchanged (`jj diff --stat Sources` empty).

## 4. `scripts/testlock.py verify`

Before the commit it also listed every changed or new `Tests/` file as "uncommitted change to a
locked path" (the verifier treats uncommitted work under `Tests/` so); after the commit it prints
only: 34 lines "file is not locked" (the T0189, T0206 and T0210 active suites and support files),
and five lines "locked file changed without a manifest update" for files of part 2 that this lane
did not touch: `Tests/Fixtures/W06/corpus/rewrites.gikh.expected`,
`Tests/GikhCoreTests/W02_0_LexiconLoading.swift`, `W05_2_Markers.swift`, `W06_1_Golden.swift`,
`W06_2_RoundTrip.swift`. No file of mine is locked.

## 5. What a wrong implementation could still pass

- **Which spelling the Swift identifier gets.** The tests do not look at the text of Mode C. An
  implementation that accepts `נעצ` but writes it into Mode C as `נעץ` (joining the two names
  there) is caught only by `twoNamesThatDifferOnlyInTheLastLetterAreTwoNames` (the program would
  not compile, or would print another value), and only through `compile`; `to-hybrid` and
  `transpile-for-build` are asked only whether they accept and write.
- **A marked entry and the build.** No command reads a mark from a fixture lexicon, so nothing
  shows that the build treats a marked word and its final typing as two names. The mark is only
  covered on `fmt` and `verify` (through the library) and by the lexicon check.
- **The shapes.** Only made-up words, and names in the shapes of `typings` (alone, before and
  after a maqaf, capitalized). Not tried in the build: a non-final last letter in backticks, after
  `#`, in an argument label, a member or a type name, or in a string interpolation. The property test
  covers about 1500 real names through `transpile-for-build` and `to-hybrid`, in backticks and bare
  (not every name through `transpile-for-build`: all that end in one of the ten letters and a
  tenth of the rest).
- **Order of other refusals.** An implementation that accepts the typed file but refuses the file
  for another reason after the first line would fail the program output check only for `compile`.
- **The invisible-character refusal** (`T0189_5.control_theBuildStillRefusesTheFile`, the
  fmt-form check `BuildForm.firstDifference`, locked `W05_6`) is untouched. If the user's ruling is
  read to include it, it is a separate decision (see 6).

## 6. For the implementer and the orchestrator

Where `Sources/` states or enforces the withdrawn rule (remove or reword; do not change what `fmt`
and `verify` do):

- `Sources/gikh/FormatCommands.swift:317-323` in `requireBuildForm`: the `else if let word = try BuildForm.firstWordNotInFinalForm(source)` branch and its comment (line 321). Used by `compile` (`BuildCommands.swift:163`) and `transpile-for-build` (`BuildCommands.swift:430`). Keep the `firstDifference` branch and the lexer error.
- `Sources/gikh/TranspileCommands.swift:558-566`: the loop that makes `to-hybrid` refuse (comment at 558-559, call at 562, `failed = true`); the `if failed, missing.isEmpty { return 1 }` at 567 stays for missing files, check that `failed` is still set where it must be.
- `Sources/GikhCore/ModeBFormatter.swift:813-862`: `BuildForm.WordNotInFinalForm`, `firstWordNotInFinalForm` and `errorLine(input:word:)`, with their comments (D-0158 item 1, D-0160 item 1). Nothing outside the two callers above uses them; the only tests that did (`T0210_6_BuildFormMarks`, `T0206_2`) are corrected. Check `rg firstWordNotInFinalForm` in `Tests/` again before deleting: the locked `W05_6_BuildForm.swift` does not use it (checked).
- `Sources/GikhCore/ModeBFormatter.swift:284` (comment: "a last letter not in final form" among what a careless spelling is): true of `fmt`, no change needed unless the reasoning cites the build.

In `docs/`:

- `docs/fmt-and-verify.md:57-60` (build form "also ends in its official last letter, §7.1"): drop the clause.
- `docs/fmt-and-verify.md:399-402` ("The build does not repair a last letter, it refuses it … otherwise the build would keep `נעצ` and `נעץ` apart"): reverse: the build keeps them apart, `fmt` refuses to join them.
- `docs/fmt-and-verify.md:439-441` (a spelling "that the build refuses as written (… a last letter not in final form …) is the same name typed carelessly"): the build no longer refuses a last letter; see the open question below.
- `docs/fmt-and-verify.md:823-852` (§7.1, whole section) and the list entry of Q2 near line 1027 if it speaks of it.
- `docs/fmt-and-verify.md:511-513` (the build form is strict about invisible characters): unaffected, only check the wording.
- `DECISIONS.md` D-0158 item 1, D-0160 item 1: already marked withdrawn.

**Open questions for the orchestrator (not decided here):**

1. **`fmt` and a spelling that is only used** (D-0159 item 4; `T0210_5.control_aSpellingTheBuildRefusesIsPutRightUnlessBothAreDeclared`, m11; `fmt-and-verify.md:439`). The reason given was that "the build refuses it anyway". Now `נעצ` used and `נעץ` declared are two names to the build, and `fmt` makes the first one the second. The test pins today's `fmt` behaviour (put right, exit 0) and I left it, since the brief says the no-join refusals are untouched; if `fmt` should refuse here, that test must change with the sources.
2. **The invisible-character refusal of the build** (`T0189_5.control_theBuildStillRefusesTheFile`, `W05_6`): a spelling rule in the same sense? Not touched; the ruling names only the last letter.
3. **`lexicon --check` refusing an unmarked word with a bare last letter** (`T0189_1.control_theLexiconCheckRefusesAnUnmarkedNonFinalLastLetter`, `T0206_5`): a rule for the lexicon, not for the build; untouched.
