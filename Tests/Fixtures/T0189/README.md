# Held suites of task 0189

`held/` holds six files to be activated by copying them to `Tests/GikhCoreTests/` without `.txt`
(the convention of `Tests/Fixtures/T0193/held/`): kept out of the build so the tree stays at its
21 red-by-design tests until the rulings are carried out.

| File | Ruling | What it holds |
|---|---|---|
| `T0189Support.swift.txt` | all | `T0189`: fixture lexicons, the `gikh` commands, scalar comparisons, programs and their round trips |
| `T0189_1_FinalForms.swift.txt` | A5 (D-0144 item 1) | final forms by default, an entry marked non-final, `fmt` both ways, `verify` |
| `T0189_2_CompoundEntries.swift.txt` | A6 (D-0144 item 2) | an entry with a maqaf for one English word, longest entry first, `fallthrough` |
| `T0189_3_StringEscape.swift.txt` | B2 (D-0144 item 6) | `\(` in a Mode B string is a literal `/(`; every round trip byte-exact |
| `T0189_4_ReservedKeywordWords.swift.txt` | B5 (D-0144 item 8) | a reserved keyword's word on another English word is refused |
| `T0189_5_InvisibleCharacters.swift.txt` | E1, A8 (D-0146 item 1) | `fmt` deletes an invisible character inside a name and says so |

They need no skeleton: only declarations that exist at `9d82ac23`, and the helpers of the locked
suites (`W08R`, `W02Support`'s `expectScalars`). There are no fixture files: every lexicon and
every source file is text inside the test sources, written into a temporary directory when a test
runs.

Each suite ends with a section "Controls": tests named `control_…`, which pass before the change and must pass after
it. Every other test fails before the change.

One line is a choice no ruling settles and is kept in one place so that it can be changed alone:
`T0189.nonFinalMark` in the support file, the YAML text by which an entry says that its last
letter is non-final on purpose.

Yiddish in these files: fixture words are made up and written with plain Hebrew letters (no point,
no ligature); every point, maqaf, gershayim and invisible character is a `\u{…}` escape; words of
the real lexicon are read from it when a test runs. The one word typed here is the user's
`fallthrough`, as scalars.

Report: `evidence/W09/0189-tests-report.md`; red run: `evidence/W09/0189-red-run.log`.
