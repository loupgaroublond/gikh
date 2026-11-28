# W03 locked tests: report (tests-w03)

All 75 new files are untracked/added only; nothing outside `Tests/GikhCoreTests/W03*.swift` and `Tests/Fixtures/W03/` was touched. No jj/git state-changing commands were run.

## Files created

Test sources, `Tests/GikhCoreTests/`:
- `W03Support.swift` (fixture location from `#filePath`; strict escape decoder; fixture-lexicon helpers; line editing for the lexicon variants; `.roles`/`.keywords` parsers; fingerprints `fp(...)` for every W03 type; `expectModeBError`/`expectTableError`; an independent position oracle; the lexer-invariant checker of plan 0.8)
- `W03ExpectedTable.swift` (the 50 rows of table T, extracted from the plan's table by script; the pointed letter as `\u{05B7}` escapes)
- `W03_0_Lexer.swift`, `W03_1_KeywordTable.swift`, `W03_2_Markers.swift`, `W03_3_Slashes.swift`, `W03_4_Strings.swift`, `W03_5_Corpus.swift`, `W03_6_ContextualKeywords.swift`

Fixtures, `Tests/Fixtures/W03/` (66 files, extracted verbatim from the plan's fenced blocks by script, then byte-checked; identical to the designer's scratch copies):
- `lexicon/` (3): canonical, suggested, candidates
- `corpus/` (25): functions, types, closures, control, accessors, effects, imports, contextual, each `.gikh`/`.expected`/`.roles`, plus `contextual.keywords`
- `slashes/` (12): division, keypath, interpolation, string-text, comments, regex
- `strings/` (26): the 13 string fixtures

Extraction scripts (scratch, not deliverables): `$CLAUDE_JOB_DIR/tmp/tests-w03/extract.py`, `scan.py`.

## Tests per suite (`swift test list`, test functions; parameterized ones expand at run time)

| Suite | Functions |
|---|---|
| W03_0_Lexer | 12 |
| W03_1_KeywordTable | 25 |
| W03_2_Markers | 13 |
| W03_3_Slashes | 12 |
| W03_4_Strings | 7 |
| W03_5_Corpus | 4 |
| W03_6_ContextualKeywords | 8 |
| **Total** | **81** |

Parameter counts at run time: fixture files 66, directories 4, malformed escapes 30, `.gikh` fixtures 27 (invariants), table rows 50, corpus 8, role corpus 7, slash fixtures 6, string fixtures 13, W03.2 error cases 12 + 7, slash error cases 6 (+5 flip), string error cases 2.

Build: `swift build --build-tests -Xswiftc -warnings-as-errors` is clean. `swift test --filter 'W02_|versionIsSet'`: 112 tests in 9 suites pass, unaffected. Total `swift test list` entries: 196 (115 existing + 81 new).
Tests that do not depend on `fatalError` bodies were also run and pass: fixture directory/file hygiene, decoder (incl. 30 malformed escapes), roles/keywords file parsing, `isMarker`, fixture-lexicon load (49 entries, no conflicts), `SwiftKeywords.all`. All others crash on `fatalError("unimplemented: W03")` as expected; nothing disabled or skipped, no stubs.

## Invisible-character scan

Command: `python3 -I $CLAUDE_JOB_DIR/tmp/tests-w03/scan.py Tests/Fixtures/W03 Tests/GikhCoreTests/W03*.swift` (decodes every file as UTF-8; flags any scalar of category Cf/Cc(except LF)/Zl/Zp/Co/Cn/Cs, any non-ASCII space, any default-ignorable (U+034F, U+115F-1160, U+17B4-17B5, U+180B-180F, U+FE00-FE0F, U+3164, U+FFA0, U+E0000-E0FFF), any tab or CR, and U+FB1D-FB4F; for fixtures also EOL hygiene, trailing whitespace and the escape syntax). Result: zero `BAD CHAR` for all 75 files; fixtures: `problems: 0`. The scanner's escape-syntax check also reported "bad escape/stray bracket" lines for `W03_0_Lexer.swift`, `W03_2_Markers.swift` and `W03Support.swift`: expected, those are the deliberately malformed escape strings of the decoder tests, the `\(name)` interpolation and doc comments (the check is meant for fixtures). Also `grep -rnE '\\u[0-9A-Fa-f]{4}'` over the tests and fixtures: no match (no four-digit escapes anywhere). Every Hebrew word in the Swift sources was checked to occur in the plan or design doc (0 unknown). At runtime `fixtureFileIsWellFormed` re-asserts the same for all 66 fixtures (single final LF, no trailing whitespace, no raw invisible/format/default-ignorable/bidi scalar, no U+FB1D-FB4F, escapes decode).

## Skipped (by instruction)

Nothing in the plan is a bare `/…/` regex literal (plan section 9 is explicitly not locked; the `regex` fixture uses only `#/…/#`). Skipped because they depend on how a literal `/(` in string text is written (ML 5.3, S0 vs S1), five rows of plan section 5's error table:
1. Mode B `"ב \(ג)"` lexed: `.backslashInterpolation(position: (3, 4, 1, 4))`
2. Mode B `#"ב \#(ג)"#` lexed: `.backslashInterpolation(position: (4, 5, 1, 5))`
3. `SlashFlip.toModeB` of Mode C `"א/(ב)"`: `.unrepresentableSlashParen(position: (2, 2, 1, 3))`
4. `SlashFlip.toModeB` of Mode C `#"א/#(ב)"#`: `.unrepresentableSlashParen(position: (3, 3, 1, 4))`
5. `SlashFlip.toModeC` of Mode B `"ב \(ג)"`: `.backslashInterpolation(position: (3, 4, 1, 4))`

Consequence: the error cases `backslashInterpolation` and `unrepresentableSlashParen` have no test at all. If you consider S0 settled, those five rows can be added as written in the plan. (The `slash-escape` fixture `"א\u{2F}(ב)"` is kept: it holds under S0 and S1.)

## Plan ambiguities and disagreements

No disagreement between the plan and the handover's criterion wording that I could find; points worth knowing:
- Handover W03.5 names five roles (type, value, argument label, member, attribute); the plan/design have ten (adds tupleLabel, module, macro, compilationCondition, other). The corpus uses `module` (imports) and `compilationCondition` (control), so those are locked too.
- Plan 2.2 says "parameterized over T's rows". The test is parameterized over indices 0..<50 (named by the English keyword), reads the row from the generated T, requires the generated row count to be 50 and checks the row equals the plan's row. Separately, rows/issues are compared against the plan's literal tables (built from the plan by script, not from the code).
- Plan 2.3: "append ... line 50" is implemented as text + line + "\n" (the file ends with a comment line and a final LF, so the entry is line 50, matching the plan's line numbers in the expected errors).
- Plan 3.4 `לאז א = "⟨U+200B⟩⟨U+061C⟩"`: also run through the lexer invariants.
- W03.3 fixtures: asserted exactly as the plan's three bullets (lex output, no diagnostics, `toModeB(toModeC(x)) == x`); `toModeC(x)` itself is not compared with `.expected` there because the slash fixtures contain keywords (the plan says so too).
- `TextRange` is also a C struct that Foundation/CoreServices exports on macOS: any file that imports both Foundation and GikhCore and writes `TextRange` is ambiguous (my support file needs `import struct GikhCore.TextRange`, as W02 did for `SourceLocation`). Not blocking; a rename (for instance `SourceRange`) in the skeleton would avoid it for every later waypoint, but the tests are written against `TextRange` as it is.

## Anything in the skeleton that blocked a test

Nothing. `KeywordTable` is not Equatable, so it is compared through rows; `ModeBError`, `KeywordTableError`, `KeywordIssue`, `TextPosition` are Hashable and are compared through scalar fingerprints. All initializers needed exist.

## Cases the plan is missing for a criterion (recommended before the lock)

- W03.1/lexer: whole-token matching (ML 6): `שטעל־ווערט` is a name not `set`; `$שטעל` is one word with no keyword; a backticked keyword word keeps its backticks in the output (only covered through the `contextual` corpus fixture); `#` followed by a non-keyword word is punctuation `#` plus a word; Latin keyword spellings (`func`) get no `keywordSpelling`.
- Tokenisation not exercised by any fixture: numbers (`0x1p-3`, `1.5e+3`, `x.0.1`), dot operators (`...`, `..<`), `unterminatedString` inside an interpolation, `forbiddenCharacter`/`markerInsideToken` inside a backticked word, markers inside an interpolation (code state), a `\r\n` inside a string and inside a block comment, `#sourceLocation`-style `#`-words.
- W03.5: nothing tests a parse error in the middle of a file beyond the one `לאז פאר = 1` case (diagnostic position mapping for a diagnostic at the end of the parse text; a diagnostic inside a multi-scalar token).
- W03.6: `Type`/`Protocol` in type position as keywords is only in the keywords file (line 17); no test of `x.Protocol`.
- Table: no test that the table is independent of lexicon entry order, nor of `Self`/`Any` building from an acronym entry.

## Cases beyond the plan that the implementer may contest

Each follows from the design doc, none changes a locked number from the plan:
- W03_0: exact directory contents; fixture hygiene; strict decoder tests; `.roles`/`.keywords` file well-formedness; empty text gives no tokens/output; invariants additionally require non-empty text for every token and non-empty output for every non-marker token; U+2028/U+2029/U+0085 inside a string do not end a line (closing quote at (8, 13, 1, 9), mine, computed by hand); `\r\n` never split into two newline tokens; positions are checked against an independent oracle in all four units for every token of every fixture.
- W03_1: all 114 spellings appear exactly once as a row or an issue (`for` is both); lookups of non-keywords are nil and English lookups are case-exact; at token level for the corpus, the reverse direction too (every whole word equal to a table key, backticked or `#`, is converted, and nothing else is); `swiftSource()` is pure ASCII, deterministic and has 50 row lines; `dictionaryEntries` compared with entries built from the plan's rows.
- W03_2: each of the five markers removed between tokens; a marker inside a string's closing delimiter gives `unterminatedString` at the string start (ML 4.1, (8, 12, 1, 9)); markers inside a block comment are kept; `ModeBParser.parse` throws the same marker error; the first error in text order wins; every corpus line has a marker and the marker-token count equals the marker-scalar count.
- W03_3: token-level facts for each fixture (keyPathSlash count 5, interpolationOpen/Close count 4, four stringText tokens, two block comments with the nested one as one token, exactly four regex tokens with their exact texts); `SlashFlip.toModeC` throws the same `slashFormsComment`/`unterminatedBlockComment`/`unterminatedRegex` errors as the lexer (ML 5.4; the backtick case left out because the flip's backtick handling is not specified); `toModeB` rejects `\*` as well as `\/`.
- W03_4: full text and output of every token for `nested-interpolation` and `raw` (the plan gives kinds plus a few texts); the plan's four table-position assertions otherwise unchanged.
- W03_5: names are `word` tokens with the same range and text and keyword spelling as their token, in source order, no token named twice (ML 8.3).
- W03_6: for all 8 corpus fixtures every converted token is exactly one name or one keyword use, counts add up, and every `poundKeyword` is a keyword use (ML 8.4); `for`/`before` sharing is checked through the table (`english(forYiddish: "פאר") == "for"`, the `sharedYiddish` issue).
