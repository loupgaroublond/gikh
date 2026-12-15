# Task 0189: the held tests for the rulings A5, A6, B2, B5 and E1

Lane spell-b, 2026-12-15, on parent commit `9d82ac23`. Tests only; nothing under `Sources/`,
`lexicon/` or the documents was changed, nothing was locked, no locked file was touched.

- Held suites: `Tests/Fixtures/T0189/held/` (six files) and `Tests/Fixtures/T0189/README.md`.
- Red run: `evidence/W09/0189-red-run.log`.
- 39 tests: 23 fail today, 16 are controls (named `control_…`) and pass today.

To activate: copy the six files to `Tests/GikhCoreTests/` without `.txt`. They use only
declarations that exist at `9d82ac23` and the helpers `W08R` and `expectScalars` of locked
suites. There are no fixture files: every lexicon and source file is text in the test sources,
written to a temporary directory when a test runs.

## 1. What each test pins

Most tests go through the `gikh` of the build (`lexicon --check`, `fmt`, `verify`, `to-yiddish`,
`to-english`, `to-hybrid`, `compile`). Library calls are used where no command can show the
behaviour; they are named below.

### `T0189_1_FinalForms` (A5, D-0144 item 1)

| Test | Pins |
|---|---|
| `theLexiconCheckAcceptsAnEntryMarkedNonFinal` (5 words: ends in כ מ נ צ, and the acronym ק״מ) | `gikh lexicon --check` exits 0 on a lexicon with a marked entry; the loaded entry keeps its non-final last letter |
| `nameConversionWritesAMarkedEntryAsItIsSpelled` (library: `NameConverter`) | English to Yiddish writes a marked word non-final at the end of a name and before a maqaf; Yiddish to English reads it back; unmarked words beside it keep the default |
| `fmtGivesAWordInNoLexiconItsFinalForm` | `gikh fmt` rewrites כ מ נ פ צ at the end of a made-up word to ך ם ן ף ץ: alone, before a maqaf, after a leading ״; the result is byte for byte `fmt` of the file typed with final letters; `fmt` again changes nothing |
| `fmtGivesAnAcronymInNoLexiconItsFinalForm` | the same for a word with an inner ״ |
| `fmtRewritesALexiconWordTypedWithANonFinalLastLetter` | the same for five words of the real lexicon (chosen when the test runs: the first non-keyword word ending in each final letter) |
| `fmtRewritesAWordToItsOfficialNonFinalSpelling` (library: `ModeBFormatter.format` with `SpellingTable.generate(from:)` of a fixture lexicon) | the other direction: a marked word typed with a final letter is rewritten to its non-final official spelling, also before a maqaf, while an unmarked word in the same name goes to the final form; the official text and `fmt`'s own result are left alone |
| `verifyReportsANonFinalLastLetter` | `gikh verify` exits 1 and has a problem on the line of a name whose last letter is non-final, in a file otherwise in `fmt` form |
| `control_theLexiconCheckRefusesAnUnmarkedNonFinalLastLetter` (5 words) | an unmarked entry ending in a bare כ מ נ פ צ is refused, with its file and line |
| `control_theMarkDoesNotExcuseAFinalLetterInsideTheWord` (4 words) | a marked entry with a final letter inside the word is still refused (passes today because the key is unknown; afterwards it stops the mark from switching the rule off) |
| `control_fmtLeavesALastLetterThatCarriesAPoint` | a name ending in פּ, פֿ or כּ is not changed |
| `control_theMadeUpWordsEndInTheFiveFinalLetters` | the fixture words are what the comments say |

### `T0189_2_CompoundEntries` (A6, D-0144 item 2)

Fixture lexicon: `over` איבער, `take` נעמען, `count` מנין, `last` לעצט and the compound
`takeover` איבער־נעמען, which is written exactly as the name `overTake` would be.

| Test | Pins |
|---|---|
| `theLexiconCheckAcceptsACompoundEntry` | `gikh lexicon --check` exits 0; the entry loads with its maqaf; `containsWord` knows it |
| `englishToYiddishWritesTheCompound` (library: `NameConverter`) | ten names: the compound alone, capitalized, first, last and in the middle of a name, twice in a name, after `_` |
| `yiddishToEnglishMatchesTheLongestEntryFirst` (library) | the same ten names back: `takeover`, never `overTake`; `overTakeover`, `takeoverOver`, `takeoverTake`; the other order (נעמען־איבער) is still two words |
| `theCommandsWriteTheCompoundAndReadItBack` | `to-yiddish --lexicon` writes the compound in four named lines and leaves no Latin letter; `to-english --lexicon` gives the English file back byte for byte |
| `aNameWrittenLikeACompoundEntryIsReported` | with a project dictionary that names the declaration `overTake` איבער־נעמען, `to-yiddish --project` prints a line naming that entry's file and line; with the declaration `takeover` under that name it exits 0 and names nothing |
| `fallthroughIsTheCompoundInTheLexiconAndTheKeywordTable` | the real lexicon has exactly one entry for `fallthrough`, a keyword, spelled דורך־פֿאַלן (by scalars); the compiled and the generated keyword tables map it both ways |
| `aProgramWithFallthroughRoundTripsAndRuns` | a program with `fallthrough`: A→B→A and B→C→B byte-exact, `verify` clean, the English program and the program compiled from Mode B print the same; Mode B writes the compound |
| `control_aMalformedCompoundIsRefused` (5 cases) | a maqaf at the start, at the end, doubled, alone; a compound whose first word ends in a non-final letter |
| `control_theRealLexiconPassesTheCheck` | `gikh lexicon --check lexicon` exits 0 |
| `control_theSameProgramWithoutFallthroughRoundTripsAndRuns` | the round-trip helper passes today on the same program without `fallthrough` |

### `T0189_3_StringEscape` (B2, D-0144 item 6)

| Test | Pins |
|---|---|
| `aStringWithALiteralSlashParenRoundTripsAndPrintsTheSame` (7 programs) | for strings holding a literal `/(`: A→B→A byte-exact, B→C→B byte-exact, `verify` clean, the English program and the program compiled from Mode B print the expected text. The programs: `/(` alone; beside interpolations and in a URL; after `\\`; raw with one `#` (`/#(`); raw with two; multi-line, ordinary and raw; a string inside an interpolation |
| `aToBWritesALiteralSlashParenAsBackslashParen` | Mode B of `print("a/(b")` holds `("a\(b")`, no `/(` and no `u{2F}` |
| `aToBMirrorsBothFormsInOneString` | `"/(\(count))"` is `"\(/(<count>))"` in Mode B |
| `backslashParenTypedInModeBIsALiteralSlashParen` | a hand-written `.gikh` with `\(` and `/(…)` in one string: `fmt` and `verify` accept it, Mode C and Mode A hold `/(` and `\(count)`, the compiled program prints `a/(b 3 /(` |
| `theSlashFlipMirrorsALiteralSlashParen` (8 literals; library: `SlashFlip`) | `toModeB` and `toModeC` give the stated text for ordinary, raw (one and two `#`), multi-line and nested literals |
| `control_aStringWithoutALiteralSlashParenRoundTripsAndPrintsTheSame` (4 programs) | interpolations, `\\(`, `\\\(x)`, `/\(x)`, raw strings whose `/(` is not their own opener: all of the above already hold |
| `control_aToBWritesAnInterpolationWithASlash` | an interpolation is still `/(` in Mode B |

### `T0189_4_ReservedKeywordWords` (B5, D-0144 item 8)

| Test | Pins |
|---|---|
| `theLexiconCheckRefusesAReservedKeywordsWordOnAnotherEnglishWord` (8 cases: `repeat`/`again` in all four tier pairs, `for`/`before`, `return`/`back`, `class`/`grade`, `nil`/`nothing`) | `gikh lexicon --check` exits 1 and names one of the two entries by file and line |
| `control_theLexiconCheckAcceptsTheSameLexiconWithoutTheSharing` (8) | the same lexicons with a word of its own for the other English word pass |
| `control_noKeywordOfTheRealLexiconSharesItsWord` | no `sharedYiddish` issue in the real lexicon |
| `control_theKeywordsOfTheCasesAreReservedWords` | the cases use reserved words, not contextual keywords |

### `T0189_5_InvisibleCharacters` (E1 and A8, D-0146 item 1)

The characters, 29 in all: the five markers `fmt` places (RLM, LRI, RLI, FSI, PDI); the design
document's three ranges (U+200B–U+200D, U+202A–U+202E, U+2060–U+206F); U+061C, U+00AD, U+FEFF of
question A8, and U+200E.

| Test | Pins |
|---|---|
| `fmtDeletesAnInvisibleCharacterInsideAName` (29) | `gikh fmt` exits 0; the file is byte for byte `fmt` of the same file without the character; standard error has a line starting `<file>:<line>:<column>:` at the character's place in the input that names it (`U+XXXX`, or the marker's name) |
| `fmtDeletesEveryOneSaysEachAndGoesOn` | six characters in five names of one file (two in one name), a string and a comment that keep theirs, a second file in the same call that is formatted too; each removal is said at its place; afterwards `verify` is clean and the file compiles and prints `1 1 1` |
| `theFormatterItselfDeletesIt` (6; library: `ModeBFormatter.format(_:spellings:keywords:)`) | what `gikh fmt -` and `to-yiddish` on Mode B run does not throw and gives the clean result |
| `control_verifyReportsAnInvisibleCharacterInsideAName` (29) | `gikh verify` exits 1 with a problem line at the character's place |
| `control_theBuildStillRefusesTheFile` (4) | `gikh compile` exits 1 and builds nothing; the same file without the character builds |
| `control_fmtKeepsInvisibleCharactersInStringsAndComments` | such characters in string text and comments stay (B10) |
| `control_theNamesAreFreeAndTheListIsWhatTheHeaderSays` | the made-up names are in no table; the list has 29 distinct characters |

## 2. The red run

`evidence/W09/0189-red-run.log`: `swift test --skip-build --filter '\.T0189_'` with the six
files active, on `9d82ac23`.

- 39 tests in 5 suites, 148 issues. 23 tests fail, 16 pass; the 16 are exactly the `control_`
  tests. No test passes that is not a declared control.
- Every parameterized test that is expected to fail fails in every argument (8/8, 7/7, 29/29, 5/5,
  6/6, 8/8; counted in the log).
- The seven failing string programs each fail on one expectation only, "A→B→A is not
  byte-exact": today's A→B writes `\u{2F}(`, which compiles and prints the same. Their expected
  output was confirmed by the English programs, which print it today.
- With the six files removed, the whole suite has 1126 tests and 21 failures, all in `T0157_*` and
  `T0158_*` (each failing test name was looked up in those files).
- `python3 -I scripts/testlock.py verify`: the seven new files "not locked", and the known problem
  about commit ab3683480. Nothing else.

## 3. Existing locked tests that must change

Not edited. Each needs a reviewed lock change when the ruling is implemented.

### Must change

| Ruling | File and test | Today | To what |
|---|---|---|---|
| E1 | `Tests/GikhCoreTests/W05_2_Markers.swift`, `aMarkerInsideANameIsRejected` | `ModeBFormatter.format(_:spellings:)` throws `markerInsideToken(LRI, 1:8)` | it returns the text formatted without the marker (and the removal is reported) |
| B2 | `Tests/GikhCoreTests/W05_2_Markers.swift`, `aBackslashInterpolationIsRejected` | `format` throws `backslashInterpolation` for `"\(ב)"` | the text is accepted: the string holds a literal `/(` |
| B2 | `Tests/GikhCoreTests/W06_1_Golden.swift`, `expectedWarnings["rewrites"]` (lines 1 and 2) and the golden `Tests/Fixtures/W06/corpus/rewrites.gikh.expected` | A→B writes `\u{2F}(` and warns | Mode B holds `\(` (and `\#(` in the raw string); no warning for those two lines |
| B2 | `Tests/GikhCoreTests/W06_2_RoundTrip.swift`, `rewritesComeBackAsTheSameValuesWrittenDifferently` | A→B→A gives `a\u{2F}(b)` and `c\#u{2F}#(d)` | the original bytes come back (the third line, the regex, stays rewritten) |
| A6 | `Tests/GikhCoreTests/W02_0_LexiconLoading.swift`, `entryErrors`, case "yiddish with a maqaf" (test "entry-level rules") | `דאטן־זיצונג` is `disallowedCharacter` at offset 4 | the case goes: such an entry loads |
| A5 | fixtures with a name that ends in a bare כ מ נ פ צ, where a test formats them, expects `fmt` to leave them, or expects `verify` to pass: `Tests/Fixtures/W05/fmt/backticks.gikh`, `W05/hash-keywords/`, `W05/keyword-variants/`, `W05/w04-corpus/names.expected`, `W03/corpus/`, `W04/corpus/names.expected`, `W04/builds/hello-app` (`אפ`, `העלא־אפ`), `T0104/`, `T0120/held/`, `T0134/`, `W07/w07-6.*`, `W09/` (found by a scan for such names outside strings and comments; which tests actually break is for the implementer's run) | `fmt` leaves the last letter alone (D-0035 item 3) | the names in final form, or see question 4.1 on one-letter names: most of these are the single letters פ מ כ צ |

### May have to change, depending on how it is implemented

| Ruling | File and test | Why |
|---|---|---|
| E1 | `Tests/GikhCoreTests/W05_6_BuildForm.swift`, `aMarkerInsideATokenIsThrown` | `BuildForm.firstDifference` is specified as a comparison with `format(text, spellings: .none)`. If that `format` now repairs, `firstDifference` returns 3:16 instead of throwing. The build must refuse the file either way (`control_theBuildStillRefusesTheFile`) |
| B2 | `Tests/GikhCoreTests/W05_2_Markers.swift`, `everyLexerErrorHasItsMessage`, `everyLexerErrorHasItsPosition`; `W06_0_Parts.swift`, the message case `slashParenRewritten` | they pin the messages of `backslashInterpolation`, `unrepresentableSlashParen` and `slashParenRewritten`; they change only if the cases are removed |
| B5 | `Tests/GikhCoreTests/W03_1_KeywordTable.swift` (`W03ExpectedTable.issues[15]`, `sharedYiddish` of `for` and `before`) and `W03_6_ContextualKeywords.swift`, `aWordSharedWithAKeywordBehavesLikeTheKeyword` | the W03 fixture lexicon shares `for`'s word with `before`. They change if the refusal is put into `Lexicon.load` or `KeywordTable.generate`; they stay if only `gikh lexicon --check` refuses |
| A6 | `Tests/Fixtures/W08/apps/*/lexicon/` (five copies of the lexicon with דורכפֿאַלן) | fixture data, not compared with the real lexicon by any test I found; they change only if a test or check requires the copies to follow |

Not tests, for the implementer: `Examples/cli/Sources/FileLoader.gikh` and
`Examples/viewer/Resources/Keywords.txt` hold the old word of `fallthrough`; ten scripts under
`scripts/checks/` mention one of the pinned messages or words (`W03.3`, `W05.4`, `W06.3`, `W06.4`,
`W07.8`, `W09.0`, `W09.0b`, `W09a.1`, `W09a.10`, `W09a.11`) and were not read.

### Stay as they are

`W03_2_Markers` (the lexer rejects a marker inside a token), `W04_1_Golden.lexerErrorsAreWrapped`
(B→C), `W05_4_Verify` "inside-token" (`verify` reports it), `W05_2_Markers.aByteOrderMarkIsRejected`
(U+FEFF at the start of a file is not inside a name), `W02_3_FinalForms` (`applyingFinalForms` is a
function of text), `W03_3_Slashes`, `W03_4_Strings` and `Tests/Fixtures/W03/strings/slash-escape.*`
(`\u{2F}(` stays valid).

## 4. Choices no ruling settles

What I pinned, and what I left open on purpose.

1. **The YAML text of the mark** (pinned, in one place). `T0189.nonFinalMark = "non-final: true"`,
   a boolean key in the entry beside `keyword: true`. D-0144 says only that the entry "says so".
   Four tests depend on it through that one constant; another spelling is a one-line lock change.
2. **`fmt` learns the non-final words from the spelling table** (pinned by the shape of one test).
   `fmtRewritesAWordToItsOfficialNonFinalSpelling` calls `ModeBFormatter.format(text, spellings:
   SpellingTable.generate(from: lexicon), keywords:)`: no command formats with a fixture lexicon,
   and no word of the real lexicon is marked. So the table generated from a lexicon must carry
   what `fmt` needs. It can be done with the existing row shape (the final-form typing as a
   variant of the non-final official word).
3. **Where a name written like a compound entry is reported** (pinned narrowly). I took "the
   lexicon check reports a name" as the check the commands already run on the project dictionary
   (`--project`): a line naming the entry's file and line. I did not pin the exit status (the
   ruling says "reported") or the wording.
4. **What `fmt` says when it removes a character** (pinned loosely): a line on standard error
   starting `<file>:<line>:<column>:` at the character's place in the input, holding `U+XXXX` or
   the marker's name. Not pinned: "warning", the wording, the order of lines.
5. **Which characters** (pinned): the 29 listed above. U+200E is not in the design's ranges or in
   A8's three; I added it because the lexer already forbids it with them (D-0026 item 1).
6. **A marked entry with a final letter inside** is refused (control). Derived: the mark speaks of
   the last letter.
7. **`\\(` in Mode B stays `\\(`** (an escaped backslash, then a parenthesis), and a raw string's
   mirror pair is `\#(` and `/#(` with the literal's own `#`s. Both follow from "the mirror image
   of Swift" and are pinned by round trips and by `SlashFlip` texts.

Left open, not pinned:

- **4.1 One-letter names.** Read literally, A5 turns the names `מ`, `פ`, `כ`, `צ`, `נ` into `ם`,
  `ף`, `ך`, `ץ`, `ן`. Locked fixtures are full of such names. No test here uses a one-letter name.
  This needs a word from the user or a decision before the implementer starts.
- A final letter in the middle of a typed word (`fmt` towards non-final inside a word); a
  non-final letter before `_` or a digit.
- A keyword's word typed with a non-final last letter (`אינ` for `אין`): rewritten, or left and
  reported as D-0045 does for other variants.
- Whether `verify`'s problem for a non-final letter stands at the letter or at the word, and its
  message. Only the line is pinned.
- Whether the build refuses a non-final last letter (D-0035 item 7 keeps spelling out of the
  build form).
- `to-yiddish --lexicon` with a marked entry: the commands format with the compiled spelling table,
  which does not know a fixture's marks. Pinned only at the level of `NameConverter`.
- A name that contains a compound entry's words inside a longer name (`overTakeCount`), and a name
  in plain source with no project dictionary: neither is reported by any test.
- The old spelling דורכפֿאַלן: variant, or gone.
- B5 for contextual keywords (`get`, `set`, `open`): the ruling says "reserved".
- B5 on `gikh lexicon --keyword-table`, and the removal of backtick handling.
- An invisible character at the edge of a name, between tokens, inside a number or operator, or
  inside a keyword's word.

## 5. What a wrong implementation could still pass

- **A5:** an implementation that hard-codes the five made-up words cannot pass (words of the real
  lexicon are used too), but one that applies final forms only to a name's last word and to words
  before a maqaf, and not before `_` or digits, passes. One that finalizes one-letter names, or
  does not, passes. One whose `verify` reports the line but the wrong column passes.
- **A6:** longest-first is tested with one two-word compound. An implementation limited to
  two-word compounds, or one that matches greedily from the left without preferring the longest
  among overlapping entries, passes. The report of a clashing name is tested only through the
  project dictionary.
- **B2:** the round trips are strong (bytes and program output). Not covered: `\(` in a Mode B
  string inside a regex literal or comment (text, unchanged by rule), and the column that an
  error inside such a string reports.
- **B5:** only `--check` is tested; an implementation that refuses there and still lets the build
  tables share a word passes. Variants are not tested (a reserved keyword's word as another
  entry's variant).
- **E1:** the "says so" check accepts any line at the right place that names the character, so an
  error-shaped line passes if the exit status is 0 and the file is right. A formatter that deletes
  such characters from string text fails (`control_fmtKeeps…`, and the clean file compared byte
  for byte), but one that deletes them between tokens passes.

## 6. Verified, not verified, failed

Verified: the red run as above; the whole suite at 1126 tests and 21 red-by-design failures with
the held files inactive; `testlock.py verify` as required; every expected program output by the
English program's own output; the fixture words are in no compiled table (checked by the tests
themselves with `requireFree`, after one was found to be a recorded variant: `קלאפ`, replaced by
`גרעפ`).

Not verified: that the 23 tests pass on a correct implementation (there is none). The expected
Mode B texts of B2 and the names of A6 were derived by hand from the rulings, not produced by
code. The list in section 3 comes from reading and searching, not from a run against changed code.

Failed: nothing. No command was refused by the permission system. No spurious failure.

Cleaned up: the workspace's `.build` and the scratch directories of this job are deleted.
