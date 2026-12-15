# Task 0189, implementation: final forms, compound entries, the string escape, reserved words, invisible characters

Lane: implementation, in the jj workspace `.worktrees/t0189-impl`, on parent `8562d619`
(D-0156). Tests: the 39 held tests of `evidence/W09/0189-tests-report.md`, activated unchanged.
Swift 6.4.4. All commands below were run from the workspace root.

## 1. Result

| Run | Result |
|---|---|
| `swift build` | `Build complete!` |
| `swift test` | 1165 tests in 167 suites: 1144 pass, 21 fail, 76 issues. All 21 are in the `T0157_*` and `T0158_*` suites |
| `swift test --skip-build --filter '\.T0189_'` | `Test run with 39 tests in 5 suites passed` |
| `swift test --skip-build --skip 'T015[78]_'` | `Test run with 1132 tests in 160 suites passed` |
| `swift test --skip-build --filter 'T015[78]_'` | 33 tests in 7 suites, 21 fail, the same 76 issues |
| `gikh verify Examples` | `verified 47 files: no problems` (exit 0) |
| `gikh lexicon --check lexicon` | `lexicon: 1043 entries, 1100 candidates, no conflicts` (exit 0) |
| `gikh lexicon --keyword-table lexicon` | 115 rows (44 canonical, 71 suggested) of 115 keywords, 0 issues |
| `gikh bridge --generate --check` | `15 files identical` (nothing of ביבליאָטעק depends on the changed word) |
| The six held files against `Tests/GikhCoreTests/` | `cmp`: identical, all six |
| to-english of each app against its Mode A original | identical, all five (section 5) |
| `python3 -I scripts/testlock.py verify` | `lock: 23 problem(s)`: the 5 locked files changed as proposed (section 3), the 6 new test files not yet locked, each of the 11 also counted as uncommitted at the time of the run, and 1 old commit (`ab3683480`, PROGRESS.md with tests) that was there before. Nothing else |

Tail of `swift test`:

```
✘ Test run with 1165 tests in 167 suites failed after 37.655 seconds with 76 issues.
Note: Some test targets reported failures:
  - GikhCoreTests (Swift Testing)
```

## 2. What changed

### A5, final forms (D-0144 item 1, D-0156 items 1 and 2)

- **Lexicon.** An entry of the canonical or suggested tier may carry `non-final: true`
  (`LexiconEntry.nonFinal`). Rule Y4 then expects the last letter non-final and everything else as
  before. The key on a word whose last letter is no bare כ מ נ פ צ is refused
  (`invalidValue`, key `non-final`, problem `wrongFinalForms`); a value that is no boolean is
  `wrongType`. Files: `LexiconLoader.swift`, `Lexicon.swift`.
- **A→B.** `NameConverter.toYiddish` writes a marked entry as spelled, every other with final forms.
- **Spelling table.** `SpellingTable.generate` adds, per marked entry, the row (last word typed
  with a final letter → as the entry spells it). `gikh lexicon --check` refuses a marked entry
  whose final typing is another entry's word or variant (`LexiconCheck.nonFinalClashes`).
- **`fmt`.** Every Yiddish word of a name (the words end at a maqaf, `_`, a digit, a leading ״)
  that has two letters or more and ends in a bare כ מ נ פ צ gets the final letter, unless it is a
  marked entry's word. The change is reported as `spellingVariant`, so `verify` says
  `non-official spelling "נעצ"; the official spelling is "נעץ"` at the word's line and column.
  `ModeBFormatter.swift`.
- **The build form** (`SpellingTable.none`) applies no final forms, as it applies no spellings.

### A6, compound entries (D-0144 item 2)

- A maqaf is allowed in an entry's `yiddish` between two words (not at an end, not doubled, not
  in a variant). `fallthrough` is now `דורך־פֿאַלן`.
- A→B writes it; B→A (`NameConverter.toEnglish`) joins the longest run of words that is an
  entry before it looks words up (`joiningCompounds`), any number of words.
- The report: `to-yiddish`, `to-english` and `to-hybrid` warn on standard error for each name of
  the project dictionary that is written like a compound entry or holds one
  (`LexiconCheck.namesWrittenLikeCompoundEntries`); the exit status does not change.

### B2, the string escape (D-0144 item 6)

- Lexer (`ModeBLexerCore.lexString`): in a string body `\` + the literal's `#`s + `(` is text; in
  the parse text (Mode C) it is `/` + `#`s + `(`. `SlashFlip.toModeB` does the reverse.
- A→B no longer rewrites `/(` to `\u{2F}(` and no longer warns. The enum cases
  `backslashInterpolation`, `unrepresentableSlashParen` and `slashParenRewritten` remain (locked
  test support switches over them) and are never produced.

### B5, reserved words (D-0144 item 8)

- `gikh lexicon --check` refuses an entry whose `yiddish` is exactly the word of a reserved
  keyword and whose English is another word (`LexiconCheck.reservedWordSharings`), one error line
  per entry, exit 1.
- **The real lexicon has no such sharing.** The check runs and passes on it; nothing blocks it.
  No word was picked or changed for this item.

### E1, invisible characters (D-0146 item 1)

- `fmt` deletes a marker or forbidden invisible character that has letters of the same name on
  both sides (or stands between the backticks of a backticked name), prints
  `<file>:<line>:<col>: warning: removed the invisible character U+2066 (LRI) from inside a name`
  on standard error, and goes on; exit 0. `FormattedModeB.removed` lists them.
- `verify` reports as before and fails. The build form is strict as before:
  `transpile-for-build` and `compile` refuse the file.

### The lexicon

- `lexicon/suggested.yaml`: the `fallthrough` entry is `דורך־פֿאַלן` (was `דורכפֿאַלן` with the
  variant `דורכפאלן`). **The entry lives in the suggested tier, not the canonical one**, so no
  canonical file was edited; the brief called it a canonical edit. The old word is not kept as a
  variant: no test expects one. If the user wants `דורכפֿאַלן` rewritten to the new word by `fmt`, it is one line.
- `lexicon/candidates.yaml`: the candidate records follow (the new word marked as placed, the
  old one as not placed).

### Derived files

| File | Command |
|---|---|
| `Sources/GikhCore/Generated/CompiledKeywordTable.swift` | `gikh lexicon --keyword-table lexicon > …` |
| `Sources/GikhCore/Generated/CompiledSpellingTable.swift` | `gikh lexicon --spelling-table lexicon > …` |
| `Sources/GikhCore/Generated/CompiledLexiconText.swift` | `gikh lexicon --compiled-lexicon lexicon > …` |
| `Examples/viewer/Resources/Keywords.txt` | `python3 -I Examples/viewer/tools/make-keywords.py` (one line: the new word) |

No `.gikh` file of the five apps changed: `gikh fmt` leaves all 47 as they are, and none uses
`fallthrough`. The copies of the lexicon under `Tests/Fixtures/W08/apps/*/lexicon/` still hold
the old word; they are locked fixture data, no test or check fails on them, and I left them.

### Documents

`gikh-design_5.md` (five sentences: string text and the one escape, twice; final forms with the
mark and the one-letter name; invisible characters are deleted by `fmt`; compound entries and the
reserved keyword's word). `docs/fmt-and-verify.md` §3.4, §3.5, §4.1, §9; `docs/mode-b-lexer.md`
§4.3, §5.3, §5.4, §7.2; `docs/lexicon-format.md` §3, §5, §6.2, §9; `docs/a-to-b.md` §3, §8.
The test plans (`docs/w03-test-plan.md`, `docs/w06-test-plan.md`) still describe the old
`\u{2F}` goldens; they are records of what was planned then, and I did not change them.

## 3. Locked files changed: proposed lock changes (not re-locked)

Every one of these failed on the implementation before the change and for the ruling named. No
other locked test failed.

| # | File, test | Demanded | Demands now | Ruling |
|---|---|---|---|---|
| 1 | `Tests/GikhCoreTests/W05_2_Markers.swift`, `aMarkerInsideANameIsRejected` → renamed `aMarkerInsideANameIsRemoved` | `ModeBFormatter.format` of `לאז איק⟨LRI⟩ס = 1` with the lexicon's spelling table throws `markerInsideToken(LRI, 1:8)` | the result is byte for byte the format of the text without the marker; `removed` is exactly `[LRI at offset 7, 1:8]`; the clean text has nothing removed; **and** with `SpellingTable.none` the same input still throws `markerInsideToken(LRI, 1:8)` | E1, D-0146 item 1 |
| 2 | same file, `aBackslashInterpolationIsRejected` → renamed `aBackslashParenIsLiteralText` | `format` of `לאז א = "\(ב)"` throws `backslashInterpolation` at 1:10 | `format` succeeds and, without the markers, is the input byte for byte; the lexer's parse text is `לאז א = "/(ב)"`; the body is one `stringText` token `\(ב)`; there is no `interpolationOpen` token | B2, D-0144 item 6 |
| 3 | `Tests/GikhCoreTests/W06_2_RoundTrip.swift`, `rewritesComeBackAsTheSameValuesWrittenDifferently` | A→B→A of `rewrites.swift` gives `"a\u{2F}(b)"` and `#"c\#u{2F}#(d)"#` | gives `"a/(b)"` and `#"c/#(d)"#`, the bytes of the original; the regex line as before (`#/[0-9]+/#`) | B2 |
| 4 | `Tests/GikhCoreTests/W06_1_Golden.swift`, `expectedWarnings["rewrites"]` (test `warningsAreExactlyThePlannedLines`) | three warnings: two `"/(" in string text written with \u{2F}…` (1:14, 2:14) and the bare regex (3:14) | exactly one: the bare regex at 3:14 | B2 |
| 5 | `Tests/Fixtures/W06/corpus/rewrites.gikh.expected` (test `modeBIsTheGoldenFileByteForByte`) | lines 1 and 2 hold `"a\u{2F}(b)"` and `#"c\#u{2F}#(d)"#` | hold `"a\(b)"` and `#"c\#(d)"#`; every other byte, markers included, as before | B2 |
| 6 | `Tests/GikhCoreTests/W02_0_LexiconLoading.swift`, "entry-level rules", case "yiddish with a maqaf" | the entry `דאטן־זיצונג` is refused, `disallowedCharacter(offset 4, U+05BE)` | that case is replaced by "yiddish with a trailing maqaf": `דאטן־` is refused with the same error. That a maqaf between two words loads is pinned by the held tests (`T0189_2`). The case "a variant with a maqaf" is unchanged | A6, D-0144 item 2 |

Reproducing 5 mechanically: the golden is what the tool writes;
`swift test --filter W06_1_Golden` compares it byte for byte with A→B of
`Tests/Fixtures/W06/corpus/rewrites.swift` and passes. The edit itself was the two replacements
`a\u{2F}(b)` → `a\(b)` and `c\#u{2F}#(d)` → `c\#(d)`.

Test counts did not change (one test renamed twice, one case replaced by one case), so
`scripts/test-counts/` is unaffected. The test names appear in no script and no document.

Locked tests the tests report expected to change and that pass unchanged:
`W05_6_BuildForm.aMarkerInsideATokenIsThrown` (the build form stays strict), the message tests of
`W05_2` and `W06_0` (the cases stay in the enums), `W03_1`/`W03_6` (the generator still only
reports a shared word; only `--check` refuses), and the fixtures with non-final names (they are
one-letter names or go through the build form).

## 4. Scripted checks run

`scripts/check.sh --only <W>`: in each run the three LOCK rows fail with the 23 problems of
section 1 and nothing else, unless noted.

| Run | Result |
|---|---|
| W02 | 16 pass (W02.0 to W02.12 and the tag row) |
| W03 | 9 pass |
| W05 | 9 pass, W05.4, W05.9 and W05.10 (every keyword row, the compound one too, round-trips; `fmt` makes no keyword out of a variant) among them |
| W06 | 9 pass |
| W07.8, W09.0, W09.0b, W09a.1, W09a.10 | pass |
| W09a.11 | **fails**: `15 source lines resolve to other declarations in Mode C than in Mode A; first: Commands:145`. The same line stands in `evidence/W09/0156-impl-checks.log` from before this task (tasks 0160, 0184). Not touched |
| `scripts/examples/check-6.sh viewer` | pass (`Keywords.txt` equals the generator's output) |

A first run of W02 reported "this check changed files in the working tree" for W02.0 and W02.10.
The cause is known: I was editing `docs/` while it ran. The second run, with the tree at rest,
is the one in the table.

## 5. The apps

`GIKH_MODE_A_DIR=<main checkout>/.mode-a bash scripts/examples/check-3.sh <app>`, per app:

| App | to-english |
|---|---|
| cli | 7 files, every SHA-256 equals `mode-a.sha256`; 7 files `cmp`-identical to the original |
| swiftui | 8 and 8 |
| charts | 8 and 8 |
| swiftdata | 10 and 10 |
| viewer | 10; Sources 9 and Harness 1 identical |

Each script then stops at the comparison of `mode-a.sha256` with
`evidence/W09/<app>/mode-a-sources.sha256`, the known unrelated failure, so its part 3b does not
run. I ran 3b by hand with the same commands (`gikh to-yiddish <original> --project <copy>
--module <name>`, then `gikh fmt`): all 43 `.gikh` files come back byte for byte, and no project
dictionary copy changes.

## 6. "What a wrong implementation could still pass" (tests report, section 5)

| Item | How it is handled here |
|---|---|
| A5: final forms only at the end of a name and before a maqaf, not before `_` or digits | Every word gets it. Seen by hand: `נעצ_1` → `נעץ_1`, `אבנ2` → `אבן2`. No locked test |
| A5: one-letter names either way | Left alone (D-0156 item 1), decided per word: `מ`, and the `מ` of `נעצ־מ`, stay. The second is my reading; the decision speaks of a one-letter *name* |
| A5: `verify` with the right line and a wrong column | The column is the word's first scalar; seen by hand (`1:5`, and `5:13` for a use on an indented line) |
| A6: only two-word compounds; left-greedy instead of longest | Any number of words; the longest run first, the leftmost of equal ones. Seen by hand with a three-word entry overlapping two two-word ones: `אאא־בבב־גגג` → `zork`, `דדד־בבב־גגג` → `deeBlip`, `אאא־בבב־דדד` → `quuxDee`, `דדד־אאא־בבב־גגג־דדד` → `deeZorkDee` |
| A6: the clash report only through the project dictionary | Still only there. A name of the lexicon itself that reads like a compound entry is two entries for the same Yiddish text and is caught by the existing conflict rules only when both are entries; a compound and a pair of single words that spell it are not reported by `--check` |
| B2: `\(` in a regex literal or a comment | Unchanged text; seen by hand (`// \(c)` and `#/a\(b)/#` come through `to-hybrid` as written, the string beside them becomes `/(`) |
| B2: the column of an error inside such a string | Not examined |
| B5: refused in `--check` while the build tables still share | True by choice: only `--check` refuses, so locked fixtures that share a word still load and generate. The real lexicon has no sharing, so its tables have none |
| B5: a reserved keyword's word as another entry's variant | Already a conflict before this task: `--check` prints `spelling clash (official spelling vs variant)` and exits 1 (seen by hand) |
| E1: an error-shaped line passes | The line is a `warning:` and the exit status is 0 |
| E1: deleting between tokens | Not done: an invisible character between tokens or at the edge of a name is the error it was. Only inside a name is it deleted |

"By hand" means a run of the built `gikh` on a file in a temporary directory, not a test. A lane
that locks tests may want each as a test.

## 7. Choices made that no ruling or test settles

For DECISIONS.md, if the orchestrator agrees.

1. The build form applies no final forms and deletes nothing (it is `fmt` with no spelling at all).
2. Only the last letter of a word is corrected; a final letter in the middle of a word is left.
3. A keyword's word typed without its final letter (`אינ`) is rewritten to the keyword, also
   after `#`, by analogy with D-0152 item 3.
4. `non-final` is not accepted in `candidates.yaml`.
5. A maqaf is not accepted in a variant.
6. B5 covers the reserved keywords only (`SwiftKeywords.all` before the `#` keywords), not the
   contextual ones, and is enforced by `--check` only.
7. E1 repairs names only; the wording of the line; `to-yiddish` and `to-english` print it too.
8. The compound-name report is a warning, not an error.
9. `fallthrough`: no variant for the old word.

## 8. Not verified, open

- Commands given `--lexicon <dir>` still format with the compiled spelling table, so a marked
  entry that exists only in that directory is given a final letter by `fmt` there. The tests
  report names this; unchanged.
- No app was built or run and no GUI check was made; the official form of no `.gikh` file changed.
- `scripts/check.sh` was not run whole; only the rows of section 4.
- The column of a lexer error inside a string that holds `\(`.
- `docs/tooling.md` and the test plans were not brought up to date.

## 9. Failed

- W09a.11, as it failed before (section 4).
- The lock rows, by design, until the proposed changes are locked.
- Nothing went to `evidence/spurious/`; no command was refused by the permission system.
