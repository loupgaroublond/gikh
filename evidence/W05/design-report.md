# W05 design report

Designer: design-w05. Workspace `.worktrees/w05-design` (based on an older main; nothing in it was
edited, only new files added). Waypoint W05: `gikh fmt`, the bidi annotator, `gikh verify`, C→B
and the byte-exact B→C→B.

## 1. Files created

| File | What |
|---|---|
| `docs/fmt-and-verify.md` | the design: official form line kind by line kind, annotator algorithm, fmt's steps and their order, idempotence proof, damaged input, C→B and the round-trip argument, verify (checks, exact messages, command), build form for the plugin, effects on existing fixtures, compiled spelling table, CLI, W05.7, questions |
| `docs/w05-test-plan.md` | tests for W05.1–W05.6 (+ proposed W05.8): 20 line-kind fixtures with inputs and expected outputs byte for byte (in the ⟨…⟩ notation), the W04 corpus in fmt form, 6 verify fixtures with exact problem lines, a showcase file, a raw unformatted build fixture, Swift suites `W05_1_…`–`W05_6_…`, `W05_8_…`, scripts `scripts/checks/W05.1.sh`–`W05.6.sh`, `W05.8.sh` |
| `Sources/GikhCore/ModeBFormatter.swift` | `ModeBFormatter.format(_:spellings:)`, `FormattedModeB`, `FormatChange`, `BuildForm.firstDifference(_:)`, `BuildForm.errorLine(input:position:)` |
| `Sources/GikhCore/SpellingTable.swift` | `SpellingTable` (`init(rows:)`, `none`, `generate(from:)`, `compiled`, `official(forVariant:)`, `swiftSource()`), `SpellingRow`, `SpellingTableError` |
| `Sources/GikhCore/RepairingLexer.swift` | `ModeBLexer.lexRemovingMarkersInsideTokens(_:)`, `RepairedLexing`, `RemovedMarker` (task 0043) |
| `Sources/GikhCore/CToB.swift` | `CToB.transpile(_:sourceMap:keywords:)`, `CToBError` |
| `Sources/GikhCore/Verify.swift` | `Verifier`, `VerifyProblem` (kinds and `message`) |
| `Sources/GikhCore/ModeBErrorMessages.swift` | `ModeBError.message`, `ModeBError.position` |
| `Sources/gikh/FormatCommands.swift` | `fmtCommand`, `verifyCommand`, `toYiddishCommand`, `requireBuildForm` |
| `evidence/W05/design-report.md` | this report |

All bodies are `fatalError("unimplemented: W05")`. `swift build --build-tests -Xswiftc
-warnings-as-errors` is clean and `swift test` passes 238 tests in 21 suites (both run in the
workspace).

**Reference implementation** (scratch, outside the repository):
`/Users/yankee/.claude/jobs/7b2fa5e1/tmp/w05/` — `ref/` (a copy of GikhCore plus
`RefFormat.swift`: fmt, the annotator, the repairing lexer, verify; `RefBToC.swift`: a B→C and the
C→B), `py/notation.py` (encode/decode the fixture notation), `render/render.swift` (CoreText
visual order), `w05fx/` (all W05 fixtures), `w04fx/` (copy of the locked W04 fixtures). Results:

- its B→C reproduces all six locked W04 golden Mode C files byte for byte;
- fmt is idempotent on the 27 W03 and 6 W04 lexable fixtures and on all W05 inputs;
- B→C→B is byte-exact on all 27 texts of the W05 round-trip corpus, and on the fmt form of every
  W03/W04 fixture;
- verify gives exactly the problem lines in the plan, and none on any fmt output;
- the six spike files, formatted with the real lexicon, transpile to Mode C that type-checks with
  Swift 6.4.2 (`-swift-version 6`), the two error spikes with exactly their deliberate error on the
  same line;
- the four locked W04 build fixtures are already in build form (byte for byte).

**Invisible characters** in docs and fixtures are written `⟨RLM⟩ ⟨RLI⟩ ⟨LRI⟩ ⟨FSI⟩ ⟨PDI⟩ ⟨U+XXXX⟩`,
trailing spaces `⟨U+0020⟩` (new), Swift `\u{…}`, YAML `"\U0000XXXX"`; never the four-digit
`\uXXXX`. Every plan listing was generated from the scratch fixture files and checked to decode to
the same scalars (40 fmt listings compared programmatically).

## 2. Decisions the design doc does not settle

1. **Line kinds.** A code line starts at the file start or after a line end at string depth 0;
   a continuation line starts inside a multi-line token. RLM only at the start of code lines.
   Alt: RLM after the token on continuation lines — rejected after rendering (better in an RTL
   editor, worse in fixed-LTR viewers). (FV §2.2, §2.8)
2. **Blank lines carry `⟨RLM⟩` alone; whitespace-only lines `⟨RLM⟩` + whitespace.** Alt: nothing
   on blank lines. Why: rule 1 "every line", the user's "not wrapped in a RTL marker is invalid",
   and an RTL editor then starts typing at the right. (Already in the locked W04 fixtures.)
3. **The empty text after the last line end is not a line; an empty file stays empty.**
4. **A line ending in a `//` comment, or inside a multi-line token, gets no closing PDI**; the
   isolate is closed by the end of the paragraph (UAX #9). Alt: PDI before the comment. Why:
   verified with CoreText — only this keeps right-to-left order in fixed-LTR viewers when the
   comment has English (`TODO:`, `MARK:`). Comment-only lines get `⟨RLM⟩` + indentation + `⟨RLI⟩`.
5. **Whitespace and line ends are never changed** (trailing whitespace stays, after the PDI; no
   final newline added or removed; CR LF and lone CR copied). Alt: strip trailing whitespace.
   Why: fewer changes, nothing for B→C→B to lose.
6. **Left-to-right run = one word token containing a left-to-right letter** (Alphabetic and not
   in a right-to-left script range), plus a `#` or `@` written directly before it. Alt: one
   isolate around a whole English expression. Why: FV §2.5 (consistent RTL reading order; the
   alternative renders the same as no marker; simplest rule).
7. **Numbers are never wrapped** (hex and exponents included). Alt: wrap every number. Why: the
   design says LTR runs appear only while something is untranslated. Cost: `1+2` without spaces
   reads left to right.
8. **Regex literals are wrapped in LRI…PDI.** Why: without it `#/[a-z]+/#` renders scrambled.
9. **Interpolation code is code:** Latin words in it get LRI, nested strings FSI; line markers
   never go inside a string.
10. **Multi-line strings get FSI before the opening `"""` and PDI after the closing one**, though
    they are in different paragraphs (the PDI is then inert). Why: rule 5 applied literally,
    symmetric, harmless.
11. **Normalization and spelling apply to code words only**, never to string text, comments or
    regex literals. Why: the design ("never touched"); normalizing a string changes program
    behaviour (`unicodeScalars`, `utf8.count`).
12. **`fmt` does not flip slashes** (input and output are both Mode B); A→B and C→B flip.
13. **`fmt` does not apply final forms** (not in its list; changes a name without lexicon
    evidence).
14. **All code markers are dropped and re-placed**; markers inside string text, comments and
    regexes are text (the lexer's token kinds decide).
15. **A marker inside a token: `fmt` rejects it with its position** (the design doc: fmt rejects
    any name containing a format character). Alt: repair by deleting it. `verify` reports every
    such marker, using the new repairing lexer.
16. **A BOM is not accepted** (forbidden invisible character in code, reported at 1:1). Alt:
    strip it.
17. **The repairing lexer is built on the public `lex` (retry loop), with no change to
    `ModeBLexerCore`.** Alt: a `.repair` mode in the core. Why: no edit to locked-tested code; cost
    only with many bad markers.
18. **The annotator and spell step lex with an empty keyword table**, so the token structure does
    not depend on keywords or change when a spelling is rewritten.
19. **The spelling table is compiled into the binary** (`Generated/CompiledSpellingTable.swift`,
    `gikh lexicon --spelling-table`, proposed check W05.8), first variant wins in entry order, exact
    scalars. Why: `fmt` runs in projects without `lexicon/`; same mechanism as the keyword table.
20. **C→B uses the Mode C text, the keyword table, and only the `module` and `fallback` entries of
    the source map.** Alt: a module table (needs the package graph; still ambiguous); reverse the
    fallback table (ambiguous when two members share an English name); the whole map (makes the
    round trip a tautology). (FV §5.2)
21. **C→B finds keywords by swift-syntax's token kinds on Mode C** (keyword tokens and `#`
    keyword tokens whose text is a row's English), plus `Type`/`Protocol` as a member name.
22. **C→B ends with `fmt` with the empty spelling table** (normalization + annotator).
23. **`verify` = fmt-form diagnosis (repairing lex, spelling, marker gaps) and then B→C→B**, the
    round trip only when the file is otherwise in fmt form. Pass/fail of the round trip is a byte
    comparison; a token walk only names the first difference.
24. **"Unformatted" vs "misplaced marker":** a file with no code marker at all → one
    `not formatted` problem at 1:1; otherwise one `misplaced markers` problem per line (first gap
    that differs), with found and expected marker lists.
25. **Exact messages and exit codes** for verify and fmt (FV §6.2, §6.3, §6.5, §10); verify's
    summary line; exit 0/1/64.
26. **The build tools check build form (markers + normalization), not full fmt form.** Alt: full
    fmt form. Why: FV §7 — builds must not break when the lexicon gains a variant; the locked W04
    build fixtures contain seven words that are variants in today's lexicon and would fail;
    `verify` checks spellings.
27. **`gikh compile` checks build form too**, so the three build paths accept the same files.
28. **Error line of the build check:** `<input>:<line>:<column>: error: this file is not in gikh
    fmt form; run: gikh fmt <input>`, at the first differing scalar.
29. **CLI:** `gikh fmt <path>...` in place (only changed files written), `gikh fmt -` for
    stdin/stdout, no `--check` (verify is the check); directories recursed for `*.gikh`, skipping
    `.build` and dot-directories; `gikh to-yiddish <file.swift>` handles Mode C with its
    `.gikhmap` (W06 adds Mode A).
30. **verify uses the fallback table the build would use** (built-in + nearest
    `gikh-fallbacks.yaml`, BC §9.1).
31. **Repository-wide `verify` must leave out `Tests/Fixtures/` and `Spikes/`** (deliberately
    broken test data; spikes keep English keywords).
32. **W05.5's "unchanged apart from markers" is tested by an exact golden plus an insertion-only
    walk**, never by removing markers before comparing.
33. **New fixture notation for trailing spaces, `⟨U+0020⟩`**, so editors cannot strip them.

## 3. Questions for the user (each with the answer in effect)

1. **A stray marker inside a name: reject (in effect, as the design doc says) or repair?**
   Repairing deletes an invisible character, giving exactly what the reader sees. Changing the
   answer is one line in `fmt`; the repairing lexer already exists.
2. **Builds check markers and stored form, not spelling variants (in effect).** Otherwise every
   new lexicon variant can break builds and locked fixtures.
3. **Numbers are not isolated (in effect).** Alternative: LRI around every number, so `1+2`
   without spaces also reads right to left.
4. **Lines ending in a `//` comment leave the line isolate to the end of the line (in effect)**
   rather than a PDI before the comment (which fixed-LTR viewers render in the wrong order).
5. **Each English word is its own isolate (in effect)**, so code reads right to left throughout;
   alternative: one isolate per English expression, read left to right.
6. **Regex literals are wrapped in LRI (in effect).** Part of the parked regex question.
7. **Blank lines carry RLM (in effect).**

None blocks anything.

## 4. Contradictions and gaps in the design doc

1. **Rule 3 ("RLI…PDI around the rest of the line") cannot hold** where the line ends in a `//`
   comment or inside a multi-line string, comment or regex: the PDI would be comment or string
   text (rule 6). Resolved by leaving the isolate to the end of the paragraph (decision 4).
2. **Rule 1 ("every line starts with RLM") cannot hold** for lines that start inside a multi-line
   string or comment: the RLM would be string or comment text. Resolved: no marker there.
3. **`fmt` "flips slashes"** — its input is already Mode B. Resolved: `fmt` does not flip
   (decision 12).
4. **"Mode C keeps no markers" vs B10** — unchanged from W04 (markers in string text stay).
5. **"The build plugin rejects unformatted files" vs "the compiler workflow needs only the keyword
   dictionary, ביבליאטעק and dictionary 5"**: a full fmt check needs the lexicon's spellings.
   Resolved by build form (decision 26).
6. **Module-name mangling is not injective** (״, ־, ׳ all become `_`), so B→C→B cannot be done from
   Mode C text alone. Resolved by the source map (decision 20).
7. **The design doc's "left-to-right run" and "Latin text in code"** are undefined; defined in
   FV §2.5–§2.7.
8. **`verify` over every `.gikh` in CI** would fail on test fixtures that are broken on purpose
   and on the spikes; scope must be decided when that check is written (decision 31).

## 5. Required changes to existing files and APIs

1. **`Sources/gikh/main.swift`:** add `case "fmt": exit(fmtCommand(rest))`,
   `case "verify": exit(verifyCommand(rest))`, `case "to-yiddish": exit(toYiddishCommand(rest))`
   and their usage lines; in `transpile-for-build` and `compile`, call
   `requireBuildForm(source, input:)` after reading the input and before B→C (with W04's
   implementation in place; the current main.swift in this workspace is still the W01 stub).
2. **`Sources/gikh/LexiconCommand.swift`:** `--spelling-table <dir>` printing
   `SpellingTable.generate(from:).swiftSource()` (like `--keyword-table`).
3. **New generated file** `Sources/GikhCore/Generated/CompiledSpellingTable.swift` (run the
   command); `SpellingTable.compiled` builds from its `compiledRows`.
4. **`Spikes/` (locked, D-0028): a reviewed lock change** replacing these six files by their
   `gikh fmt` output, after W04's `\(` → `/(` change in the first two:
   `Spikes/plugin-hello/Sources/hello/main.gikh`, `Spikes/compile-hello/hello.gikh`,
   `Spikes/plugin-error/Sources/hello/main.gikh`, `Spikes/xcode-hello/Sources/hello.gikh`,
   `Spikes/xcode-error/Sources/error.gikh`, `Spikes/xcode-yiddish/Sources/אפליקאציע.gikh`; and
   `Spikes/README.md` saying the files are in fmt form. Without it W01.4–W01.8 fail once the build
   check lands. Line numbers do not change (W01.7's `// DELIBERATE-ERROR` lines still end with
   it). Variant names inside them are renamed consistently by `fmt` (`נאמען`, `צאל`, `אפ`).
5. **No change** to the locked W04 fixtures (already build form), the W04 corpus, W03 fixtures,
   the plugin source, `ModeBLexerCore`, or any W02–W04 enum.
6. **W07:** every B→C rewrite of a name into English (dictionary-5 macros, selectors,
   `#Predicate` arguments) must be recorded in the source map as a `fallback` entry, or C→B
   (and `verify`) cannot undo it (FV §5.2). `bibliotek-generator.md` does not say how they are
   recorded.
7. Task 0043 is answered by FV §4 (fmt names the position; the repairing lexer serves verify).
   Task 0042 (bare regex in `toModeB`) is unchanged: C→B only reads Mode C that B→C wrote, which
   has no bare regex.

## 6. What the test writer must know

- Use the W05 fixture lexicon (W04's plus three variants) in Swift tests; never the real lexicon
  or compiled tables. Scripts may use the real tool but must not depend on real spellings (the
  W05.2 script's letter-replacement trick, the W05.4 script reads a variant from the generated
  table).
- W05.3/W05.4 need W04's `BToC` implementation (merging on the main line).
- Compare bytes; never remove anything before comparing (plan §0.3).
- Write trailing spaces as `⟨U+0020⟩`; dump scalars after writing each fixture.
- The build fixture `Tests/Fixtures/W05/builds/unformatted/main.gikh` is stored raw.
- W05.7 is GUI evidence on hold (FV §11).

## 7. Rendering evidence (CoreText, for FV §2.8)

Fixed-LTR paragraph versus first-strong paragraph, the chosen forms: every code line of the
showcase reads in the same order in both; Latin names, strings with English text, `#selector` and
regex literals stay intact; comment lines with English text keep the comment to the left of the
code only with the chosen no-PDI form. The renderer and its inputs are in the scratch directory
(`render/`).

VERDICT: DESIGN COMPLETE
