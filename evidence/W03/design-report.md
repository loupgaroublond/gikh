# W03 design report (design-w03)

## Files created (nothing else touched)

- `docs/mode-b-lexer.md`: the design. Pipeline and the central decision (§1), positions (§2), token model and character classes (§3), lexing rules incl. markers and forbidden characters (§4), slashes with the decision table and the two ambiguous cases (§5), keywords in the lexer (§6), the keyword table: domain, rows, issues, errors, compiled-table mechanism and exact generated-file format (§7), parsing and the role rules as a swift-syntax node table (§8), errors (§9), what W04/W05/W06 get and must still do (§10), tasks folded in (§11), decision list (§12), questions for the user (§13).
- `docs/w03-test-plan.md`: W03.1–W03.6 with API calls, every fixture's exact contents (fixture lexicon, 8 corpus fixtures with `.gikh`/`.expected`/`.roles`, `contextual.keywords`, 6 slash fixtures, 13 string fixtures, the compiled-source golden), and expected results including every error with its exact position.
- `Sources/GikhCore/TextPosition.swift`, `KeywordTable.swift`, `ModeBLexer.swift`, `ModeBParser.swift`: the API skeleton. Behaviour bodies are `fatalError("unimplemented: W03")`; data (`SwiftKeywords.all`, `BidiMarker`) and plain value inits are real. W02's public API is unchanged.

Verified: `swift build --build-tests -Xswiftc -warnings-as-errors` is clean (also after touching the new files); `swift test` runs 112 tests, all passing. **`Package.swift` is unchanged**: swift-syntax is kept out of the public signatures, so the implementer adds the dependency (then the `Package.resolved` files of `Spikes/plugin-hello` and `Spikes/plugin-error` need regenerating, as D-0019 says).

How the fixtures were verified (so the test writer can trust them): I built swift-syntax 604.0.0 in a scratch package, prototyped the role rules of ML §8.5 on it, wrote a Python reference implementation of the lexer spec (ML §3–§5) and of `SlashFlip`, and a Python model of the table generator. From the plan file itself: all 27 `.gikh` blocks lex to their `.expected` block, round-trip through both `SlashFlip` directions, and their `.expected` parses with swift-syntax with no errors; every `.roles`/`.keywords` block is swift-syntax's tree classified by the rules; the fixture lexicon and all six W03.1 variants load with the real W02 loader (`gikh lexicon --check`); the generated-table model gives exactly the 50 rows and 65 issues in the plan. Scratch copies (not deliverables, not reviewed): fixtures in `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/fixtures/`, scripts in `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/gen/`.

## Decisions (for DECISIONS.md; full wording in ML §12)

1. The lexer converts every whole-word occurrence of a keyword word, in every position; swift-syntax decides keyword vs name. Alt: classify in the lexer. Why: Swift's own rules apply unchanged (W03.6), the lexer stays closed and mechanical, nothing is lossy for W05.
2. "Keyword use vs name" is read from swift-syntax's token kinds (`identifier`/`dollarIdentifier` = name; verified: `.default`, `f(in:)`, `let get` all come out as identifiers).
3. Lossless token stream (trivia, markers, comments are tokens; each token has source range and parse-text UTF-8 range) = W04's per-token source map, W05's marker checks.
4. Positions in four units: scalar offset (W02's unit), UTF-8 offset (swift-syntax/compiler), line, scalar column.
5. Every operator containing `/` is flipped, not only division (`\=` ↔ `/=`).
6. Bare regex literals: R1, provisional (see questions).
7. Literal `/(` in string text: S0 (Mode B `\(` in a string is an error; write `\u{2F}(`).
8. Comment delimiters are not flipped.
9. Compiled table = checked-in generated Swift file `Sources/GikhCore/Generated/CompiledKeywordTable.swift` (pure ASCII, `\u{…}` escapes), written by `gikh lexicon --keyword-table lexicon`, plus a staleness check. Alt: build-tool plugin (circular, second plugin in every consumer build), resource bundle (fragile in plugin-built tools).
10. The table's domain is a fixed list of 114 spellings in code (`SwiftKeywords.all`); Yiddish comes from the lexicon; compound/capitalized/`#` keywords are built from words by W02's casing round trip (`willSet` = will־set, `Self` = ״self, `#if` = #if); `keyword: true` selects the sense. No new lexicon fields.
11. Canonical and suggested tiers both feed the table; tier recorded per row.
12. A keyword's Yiddish shared with another English word is reported (`sharedYiddish`), not an error.
13. Markers inside string text/comments/regex are text; a marker inside any code token is an error; every other default-ignorable or bidi-control scalar in code is an error (task 0026's default, applied in the lexer only).
14. The lexer accepts Swift's full identifier set, does not normalize or rewrite variants (fmt must lex unformatted input), and matches keywords by exact scalars (task 0029).
15. Roles are syntactic: ten roles (criterion's five + `tupleLabel`, `module`, `macro`, `compilationCondition`, `other`) × declaration/reference.
16. Single-name function parameters are `argumentLabel` declarations.
17. swift-syntax 604.0.0 pinned exactly; products SwiftSyntax, SwiftParser, SwiftParserDiagnostics; not in the public API.
18. New error families `ModeBError`, `KeywordTableError` (W02's locked test support switches exhaustively over `GikhError`, `ValueProblem` and `ConversionIssue`, so none of them may gain cases).
19. Excluded from the keyword list: `_`, the `#file`/`#line`/`#function` family (macros in Swift 6 → dictionary 5), attribute names (→ dictionary 5, as the design doc does with `@main`), `getter`/`setter` in `#selector`, availability arguments, underscored keywords.
20. `#` + word with a marker between is an error (Swift requires adjacency).

## Questions only the user can answer (ML §13)

1. **Bare regex literals.** The slash flip makes Mode B `/` both the key-path backslash and the regex delimiter, and the two cannot be told apart from the text: `f(/.א,/.ב)` is two key paths or one regex (swift-syntax parses the regex reading of `f(/.a,/.b)` with no error). R1 (in effect): Mode B regexes use only `#/…/#`; A→B reports bare regexes. R2: Swift's heuristics decide; some key-path lines silently become regexes. Nothing locked in W03 depends on the answer.
2. **Literal `/(` in string text.** S0 (in effect): write `\u{2F}(`; string text never changes; A→B→A inexact for such strings. S1: Mode B `\(` means literal `/(`; all round trips exact but string text changes between modes (contradicts W03.3's wording).
3. **Which spellings are "all Swift keywords"**: the 114, with `_`, the `#file` family and attribute names left to dictionary 5? Are attributes (`@escaping`, `@MainActor`) translated through dictionary 5?
4. **Compound keywords from words** (`willSet` = (will)־(set), `Self` = ״(self), `#if` = #(if)), or single words for some?
5. **Words shared with a reserved keyword**: accept that such a name must be backticked in Mode B, or forbid the sharing?
6. **Task 0026**: forbid all default-ignorable and bidi-control characters in names (the lexer already does in code)?
7. **Suggested words in the compiled table**: the design doc says "generated from the canonical lexicon".

## Contradictions and gaps in the design doc

1. Slash flip vs "regex literals kept exactly as they are" → genuinely undecidable for bare regexes (Q1).
2. Interpolation flip vs "string text is never changed" → literal `/(` cannot be written (Q2).
3. Bidi rule vs "never inside a comment or a string's text": a line comment runs to the end of the line, so the line's closing PDI falls inside it; lines inside multi-line strings and block comments cannot start with RLM. W05 must decide.
4. "Generated from the canonical lexicon" vs translations never blocking (Q7).
5. Attributes are not Swift keywords and the design doc never says where they are translated; it lists `@main` with the macros (Q3).
6. "One Yiddish word may serve several English words" + "a keyword's word follows Swift's rules as a name" ⇒ a non-keyword English word sharing a reserved keyword's word becomes unusable as a plain name in Mode B, and A→B→A suffers (Q5).
7. Syntactic roles cannot see some keyword uses: `x.Type`/`x.Protocol` in expressions are identifiers in swift-syntax; `#selector`, `#keyPath` and object literals parse as macro expansions; `getter:`/`setter:` in `#selector`, `#if` condition names (`os(macOS)`), availability platform names, implicit names (`newValue`, `error`, `$0`) need English in Mode C. All are W04/dictionary-5 work, listed in ML §10.
8. "Type" as a role is semantic in the criterion's list; syntactically `״דאטן()` is a value reference. W03's roles are syntactic and say so.
9. `#file`, `#line`, `#function` etc. are macros in Swift 6, not keywords.
10. "Every tool that reads .gikh normalizes first" vs byte positions and fmt needing to lex unformatted input: the lexer does not normalize; B→C requires fmt form (W05.6).

## swift-syntax build cost and proposal

Measured here (Swift 6.4.2, this Mac), a clean build of SwiftSyntax + SwiftParser + SwiftParserDiagnostics 604.0.0 in a fresh package: **debug ≈ 17–24 s wall (≈ 60–70 s CPU); release ≈ 3 min wall**. SwiftPM downloaded the 604.0.0 prebuilt bundle, but it only serves macro targets; an ordinary target still compiles swift-syntax from source. It builds cleanly with `-Xswiftc -warnings-as-errors`.

Once `GikhCore` depends on it, every package or Xcode project that builds the root package's `gikh` through the plugin compiles swift-syntax once per scratch directory: each W01 SwiftPM fixture (`plugin-hello`, `plugin-error`, `compile-hello` if it builds the tool) and each Xcode fixture (`xcode-*`, whose checks clear DerivedData, D-0015 item 9) pays ≈ 20–25 s debug on its first build, so a full `check.sh` grows by roughly 2–3 minutes; release/archive builds of the example apps pay ≈ 3 min once per DerivedData.

Proposal, in order:
1. **Accept it now, and measure.** Record `check.sh` wall time before and after the dependency lands (evidence in W03). It is a one-time cost per scratch directory, not per file.
2. **Do not split the tool to avoid it.** A lightweight plugin tool without the parser only postpones the cost: B→C needs roles from W04 on (keyword vs name for converted words, `body` fallbacks).
3. **Keep fixture builds incremental where checks allow:** SwiftPM fixtures keep their `.build/`; only clear what a check must prove is fresh.
4. **Later (W09+), if Xcode builds become painful:** ship `gikh` to consumers as a prebuilt `.artifactbundle` binary target for the plugin (the SwiftLint/SwiftGen pattern), keeping the source-built tool for development in this repository. Not before the tool is stable: every change would need a new artifact.
5. Each fixture's `Package.resolved` must pin swift-syntax too (D-0019), so builds stay offline after the first fetch.

## What the test writer must know that is not obvious

- **Never write `\uXXXX` (four digits, no braces) in any file you write with agent tools:** it is silently turned into the literal character (verified). Use `\u{…}` in Swift, `\U0000XXXX` in YAML, `⟨U+XXXX⟩` in fixtures, and check with a byte dump.
- Fixtures are stored in the `⟨…⟩` escaped notation and decoded by a helper (plan §0.1); a leftover `⟨`/`⟩` after decoding is a failure.
- Do not add cases to `GikhError` or other W02 enums; W02's locked `fp(...)` helpers switch over them exhaustively. W03 errors are `ModeBError` and `KeywordTableError`.
- Tests never import swift-syntax and never read `lexicon/` or `KeywordTable.compiled`.
- Compare Yiddish by scalars; `TextPosition` values are given as (offset, utf8Offset, line, column) — Hebrew letters are 2 UTF-8 bytes, markers 3.
- Line numbers in the fixture lexicon matter (W03.1 errors name entries); variants are built by appending one line at the end of the text (line 50 in canonical, line 9 in suggested).
- `inout` comes before `in` in `SwiftKeywords.all`, so the duplicate-Yiddish error names `inout` first.
- The corpus marker placement imitates fmt but is not W05's rule.
- Bare `/…/` regex tests wait for the user's answer (plan §9); do not lock them.
- `didSet` deliberately has no row in the fixture table (ambiguous `did`); the corpus uses `willSet` only.
- Proposed extra check for the orchestrator: **W03.7** (generated table up to date with `lexicon/`, generation does not throw, `LexiconCheck` on dictionary 1 passes) — covers task 0030.
