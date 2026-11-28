# W03 independent review (Mode B lexer and parsing) at commit 5c5b0d4

Reviewer: reviewer-w03. I wrote none of the W03 work. Everything I ran, I ran in a throwaway clone
(`$CLAUDE_JOB_DIR/tmp/rv`, detached at 5c5b0d4). I did not modify the repository.

## Verdict

**W03 MUST NOT BE TAGGED until M1 is done.** M1 is documentation only: the decisions the
implementation made where the doc was open go into `DECISIONS.md`. Nothing in the code, tests or
evidence blocks the tag. Every criterion W03.1–W03.6 is proven by locked tests that I read and
re-ran, the checks are real, and the compiled table is honest. W03 still waits on W01 and W02, but
that is not counted here. Once M1 lands, W03 MAY BE TAGGED. S1 should become a task before W04
starts relying on `names`.

## 1. Order and independence: verified by running

- Order: design 4ebe694, then tests c727d6e (Tests/ only), lock 2a24818, checks ea325de, check
  lock 3a196b2, implementation 9e424f0, test count b10d0e9 and its lock 84d03c4.
- `git log 2a24818..5c5b0d4 -- Tests scripts`: only the checks and the test-count file were added
  (new files). No locked test or fixture changed after c727d6e (`git diff --stat c727d6e 5c5b0d4 --
  Tests/GikhCoreTests Tests/Fixtures` is empty).
- 9e424f0 touches nothing under `Tests/` or `scripts/`. It does not change the public API (no
  `public` line in its diff of KeywordTable/ModeBLexer/ModeBParser). It has no Hebrew literals in
  hand-written code and nothing that names fixtures, `corpus`, test names or `W03`.
- `python3 -I scripts/testlock.py verify`: "142 locked file(s) verified".
- `git diff w00-done 5c5b0d4 -- scripts/check.sh scripts/testlock.py scripts/validate_tasks.py`:
  empty.
- The test count file (81) came after the implementation. That is harmless: I counted `@Test` in
  the seven W03 files (12+25+13+12+7+4+8 = 81), and the files are locked. The parameterized tests'
  argument lists are all static (`W03.corpusNames`, the hard-coded `W03ExpectedTable.rows`, inline
  cases), so none can silently have zero cases.

## 2. Per criterion

### W03.1: AGREE
- Every one of the 50 rows of the fixture table T is its own parameterized case.
  - **Yiddish → English:** `lex(row.yiddish)` must give exactly one token of the right kind, with
    output and `keywordSpelling` equal to the English.
  - **English → Yiddish:** `yiddish(forEnglish:)` must return the Yiddish scalars exactly. All
    comparisons go through `expectScalars`/`fp` (hex scalars).
- The expected rows and the 65 expected issues are hard-coded from the plan, not derived from code.
- "Adding a keyword to a fixture lexicon changes the generated table" is covered by
  `addingWhileAsAKeywordAddsItsRow` and `addingAWordForElseifAddsTheHashElseifRow`. Both compare the
  whole rows and issues lists. A deletion test and an ambiguity test add coverage, and the error
  cases are exact.
- Reservations (notes, not blocking):
  - "Back" is a table lookup. There is no C→B path yet; that is W05.
  - The real 100-row compiled table is never exercised by a test. It is covered only through W03.7
    (same generator code) and my independent check in section 6.

### W03.2: AGREE
- Both parts are proven:
  - The design doc example checks every token's kind, text, output and position.
  - Every marker kind is tested between tokens.
  - Every non-empty corpus line must carry a marker, and the parse text must have none.
  - The marker-inside-a-name error is tested for all five markers, with exact positions.
- The cases go beyond the criterion: numbers, operators, `#`+word, string openers, comment openers,
  first-error order, and markers kept inside strings and comments.

### W03.3: AGREE
- Six fixtures, one per case: division, keypath, interpolation, string-text, comments, regex.
- Each one is checked three ways:
  - the exact lexer output against `.expected`;
  - zero swift-syntax diagnostics;
  - an exact `toModeB(toModeC(x))` round trip.
- Token-level assertions show:
  - string text, comments and regex tokens have output == text;
  - nested block comments are one token;
  - `\=` becomes `/=`.
- The bare-regex and literal-`/(` cases are excluded on purpose (section 4).

### W03.4: AGREE
- 13 one-literal fixtures cover single-line, escapes, simple/nested/deep-nested interpolation,
  multi-line (with a line continuation), raw with 1 and 2 `#`, raw multi-line, empty,
  `\u{2F}(` and markers in text.
- Each is checked as:
  - the exact lexer output;
  - `toModeC` == expected;
  - `toModeB(expected)` == input;
  - no parse diagnostics.
- Gaps (notes): no fixture combines raw or multi-line with *nested* interpolation. My probes show
  both work (`raw-ml-nested-no-bs`, `ml-nested-ml`, both round-trip exactly with no diagnostics).

### W03.5: AGREE
- `everyNameHasExactlyTheExpectedRole` compares the whole rendered list (line, role, occurrence,
  keyword spelling, name scalars) in order, with a count check. A missing, extra or reordered name
  fails.
- `swiftSyntaxParsesTheConvertedTextWithNoErrors` requires `diagnostics.isEmpty`.
- The corpus covers all five criterion roles: attribute ×2, member ×13, argumentLabel ×18, type ×54,
  value ×119; also module and compilationCondition.
- Weakness (note): positions are pinned by **line** only. The column and offset of each name are
  constrained only indirectly, by `everyNameIsAWordTokenOfTheSource` (each name's range equals a
  word token's range, starts are unique and in source order). Combined with the ordered text, I
  could not construct a wrong answer that passes, but the claim "same positions" in the file header
  is stronger than what is asserted.
- `tupleLabel`, `macro` and `other` have no corpus case. They are not in the criterion. My probes
  show tupleLabel and macro behave as documented.

### W03.6: AGREE
- One fixture covers `get`, `set`, `async`, `some`, `any` and `willSet` as names.
- It also covers `in`/`default` as argument labels and `willSet` as a member, a backticked `class`,
  and `Type` in both expression and type position, against an exact `.keywords` list and an exact
  `.roles` list.
- Every converted token must be exactly one of name or keyword use.
- `let for = 1` must give a diagnostic at פאר, and a backticked keyword must be a name.
- `.default` after a dot is in `control.gikh`.
- Not covered (my probes, all behave as Swift does): `for`/`in`/`default` as declaration labels and
  tuple labels; `x.for`, `x.class`, `x.return`; `let some`, `let any`, `var async`.

### Helpers: verified by reading
- `W03.decode` is strict: an unknown escape, lowercase hex, more than 6 digits, a surrogate, an
  out-of-range value, a stray, nested or unterminated bracket, or a bracket left over all throw. 30
  malformed inputs are tested.
- The decoder cannot hide raw invisible characters: `fixtureFileIsWellFormed` rejects any raw
  Cf/Cc/Co/Cn/bidi/default-ignorable scalar or presentation form in every fixture file. I also
  scanned the W03 test sources: no raw invisible scalars.
- Nothing strips, trims or normalizes before a comparison.
- A missing or empty fixture throws (`rawText`), and `fixtureDirectoryHasExactlyTheExpectedFiles`
  pins the file list.
- `String ==` appears only on ASCII (English spellings, file names) or on `fp(...)` hex renderings.

## 3. Implementation honesty and probes

I read all the W03 code: ModeBLexerCore, ModeBCharacters, SlashFlipToModeB, ModeBRoles,
KeywordTable(+Generator), ModeBParser and LexiconCommand. Nothing is keyed to fixtures or tests.
The lexer follows `docs/mode-b-lexer.md` §4 rule by rule. The roles follow the §8.5 table in order.

I probed in the clone with a throwaway test, `Tests/GikhCoreTests/ZZProbe.swift`. It uses the
public API with the fixture lexicon. Every probe also ran the locked independent invariant oracle,
`w03CheckInvariants` (exact four-unit positions, lossless tokens, contiguous output ranges), and an
exact SlashFlip round trip. All 80-odd probes kept the invariants and round-tripped exactly. I also
checked the positions of `positions-astral` by hand: `לאז א😀 = "😀"\r\nלאז ב = 2\r3`. ב is at
(18, 31, 2, 5), matching my count with the emoji as 4 UTF-8 bytes and `\r\n` as one line end.

Probes that behaved as specified:
- nested closures with generics;
- `\=`, `\-`, `-\`, `.\` (to `/=`, `/-`, `-/`, `./`);
- `\\`, `*\`, `\*` and `\⟨RLM⟩//` give `slashFormsComment`;
- a nested block comment with `/`, `\`, `//` and a marker inside is one token;
- markers between every pair of tokens, including inside an interpolation;
- markers inside `$0`, `1.⟨RLM⟩.<2`, `1⟨RLM⟩.5`, `1e⟨RLM⟩5`, a backticked name, and `#⟨LRI⟩` +
  a non-keyword macro name give `markerInsideToken`;
- a marker in `x.0⟨RLM⟩.1` is allowed, as the doc says;
- ZWJ, CGJ, VS16, a tag character and the Hangul filler in names give `forbiddenCharacter`;
- U+1680, U+2028 and U+3000 give `unexpectedCharacter`;
- the unterminated string, block comment and raw string errors;
- keyword words as labels, after a dot, as variables and as tuple labels;
- `#if`/`#else`/`#endif` conditions give `compilationCondition`;
- macros give `macro`;
- identifier-class edge scalars (U+00A8, U+00B2, U+00BC, U+2160, U+FE30, U+0660, U+05C3, U+05C6,
  U+2070, U+0378, U+1F3FB, U+FB4F, U+0591, U+2054) all agree with swift-syntax.

Surprises, ranked in the defect list below: S1, S2, N1, N2, N3.

## 4. The provisional rules R1 and S0

I probed both. Both are implemented as `docs/mode-b-lexer.md` §5.2–5.3 say:
- Mode B `"א \(ב)"` gives `backslashInterpolation` at the `\`, and the raw form `#"א \#(ב)"#` does
  too.
- Mode C `"a /(b)"` given to `toModeB` gives `unrepresentableSlashParen`.
- A raw `#"א /(ב)"#` is plain text in both modes.
- Mode B `/abc/` becomes a key-path slash (`\abc\`), and swift-syntax reports 2 diagnostics, so it
  is not silent in the lexer. `f(/.ב, /.ג)` gives two key paths.

**Leaving them untested is acceptable for tagging W03.** No criterion depends on them. They are
user questions B1 and B2, recorded with their defaults, and the plan says the fixtures come after
the answer. One hole I would close regardless: S2 below. Note too that the S0 error rows *are*
fully specified with positions in the test plan. They could have been locked now, because S0 is in
effect either way until answered. Leaving them out was the orchestrator's choice, and it is
recorded in the test files' headers.

## 5. Builds, tests, checks: verified by running

| Command | Result |
|---|---|
| `swift build --build-tests -Xswiftc -warnings-as-errors` | exit 0 |
| `swift test -Xswiftc -warnings-as-errors` | "Test run with 193 tests in 16 suites passed", exit 0 |
| `scripts/checks/W03.0.sh` … `W03.6.sh` | PASS: 12, 25, 13, 12, 7, 4, 8 tests ran and passed |
| `W03.7.sh` | PASS: "100 rows (32 canonical, 68 suggested) of 114 keywords, 14 issues" |

- The checks run the suites they claim: `--filter '\.W03_N_'` matches only `W03_N_…`, and the
  check requires a count > 0. A wrong filter gives 0 and FAIL. Exact per-suite counts are not
  enforced per check, but W00.7 enforces the exact total (1 + 111 + 81 = 193).
- **W03.7 is a real staleness check.** I changed `associatedtype`'s suggestion מיטטיפּ to
  מיטטיפן in the clone's `lexicon/suggested.yaml`. W03.7 then failed with
  "CompiledKeywordTable.swift is out of date". I restored the file afterwards.
  - An invalid spelling (wrong final form) also fails W03.7, through the loader.
  - The doc's extra condition (missing words) is enforced inside `gikh lexicon --keyword-table`
    (`LexiconCheck.missingWords`, exit 1), not in the script. That is fine.

## 6. The compiled keyword table: verified by running, plus an independent script

- It is byte-for-byte what the real lexicon generates (W03.7 passes).
- My own script (`$CLAUDE_JOB_DIR/tmp/tiers.py`, a crude YAML reader) decoded all 100 rows. For
  each row it split off a leading `#`/״ and split on the maqaf, then looked up every part in
  `lexicon/canonical.yaml` and `lexicon/suggested.yaml`:
  - **every part exists**;
  - **every row's tier equals "suggested if any part is suggested, else canonical"** (0
    mismatches);
  - 32 rows are canonical and 68 suggested.
- The header says "built from the canonical and suggested tiers". Nothing in the sources,
  PROGRESS, tasks, docs or evidence calls a suggested word approved.
- **14 missing keywords (task 0039).** They are represented honestly: PROGRESS says "100 of 114
  … the other 14 need words not drafted yet (task 0039)", and 0039 lists all 14 and the 18 words.
  What PROGRESS does not spell out, and the user should see: `#endif` and `#elseif` have no row
  while `#if` and `#else` do. So until 0039 is done, no `#if` block can be written 100% in Yiddish
  (a Latin `#endif` lexes and parses). The same holds for `willSet`/`didSet` (the 100%-Yiddish rule
  is broken by necessity).
- **`nonsending` (task 0038).** Its loss of `keyword: true` is described accurately in task 0038
  and in the 9e424f0 commit message. However:
  - It is not in `DECISIONS.md` (see M1).
  - The implementation report still says "W03.7 fails" and "Nothing under `lexicon/` … or `tasks/`
    was touched". That is true of the implementer's own work, but at 5c5b0d4 the same commit
    carries the lexicon edit and the new tasks (folded in by the orchestrator), and W03.7 passes.
    The report needs a one-line addendum (S4).

## 7. Accuracy of PROGRESS, tasks and DECISIONS

- PROGRESS's W03 numbers are correct:
  - 81 test functions;
  - 66 fixture files (3 + 25 + 12 + 26);
  - 37 of 37 passes in `evidence/W03/check.log`, a clean-tree run at d07dceb (5c5b0d4 changes only
    docs, evidence and tasks);
  - 100/114 rows, 32/68.
- Task 0035's acceptance criterion "`check.sh` wall time before and after is recorded" is **not
  met**. No such timing is in the evidence; the report has only clean-build times (S3).
- Task 0036 is in "review" with `evidence = []`. It should point at the check scripts and the
  check log.
- Timestamps in tasks and PROGRESS are later than the commits that contain them, for example:
  - 0038 says "created 08:40Z", but it was committed in 9e424f0 at 06:12Z;
  - PROGRESS says "Last updated 08:55Z", but it was committed at 06:23Z;
  - 0034–0037 say "created 07:10Z", but the tests commit is at 05:47Z.

  They are not reliable (N7).
- **Decisions missing from `DECISIONS.md`** (M1). Each needs an entry: what, alternative, why.
  1. **Closing delimiters need *exactly* n `#`.** `#"a"##` is `unterminatedString`, while Swift
     closes the string at `"#` and reports "too many '#' characters" (checked with `swiftc -parse`).
     This is a divergence from Swift's tokenization, which §3.3 says must agree.
  2. **Variation selectors and the other default-ignorables are `forbiddenCharacter` even as
     operator continuations.** §3.2 lists U+FE00–FE0F and U+E0100–E01EF as operator continuation,
     and §4.1 forbids them. The doc contradicts itself; record the reading and fix §3.2.
  3. **A marker after the first quote is string text.** So `"⟨RLM⟩""` is not a marker error, even
     though deleting the marker would form `"""`. This contradicts §4.1's "error exactly when
     deleting it would join". The probe gives `unterminatedString` at a later, confusing position.
  4. **`SlashFlip.toModeC`/`toModeB` track backticks** and throw `unterminatedBacktick`, which §5.4
     does not specify.
  5. **The `nonsending` flag was removed** (instead of a lock change adding it to
     `SwiftKeywords.all`).
  6. **`SlashFlip.toModeB` silently converts a Mode C bare regex `/abc/` to `\abc\`.** §5.4 says
     only "input must not contain" one. Record it, or better, fix it (S2).

  Readings 4, 5 and 7 of the report (markers between `#`s, an escape before a line end, the stable
  sort of diagnostics) follow the doc. They need no entry.

## 8. Design-level concerns for W04/W05 (concrete only)

- **S1 (below) affects W04 and W06 directly.** `names` is what W04 and W06 translate. A Swift
  identifier containing `$` is split, and a keyword word inside it is converted.
- **`fmt` (W05) cannot use `ModeBLexer.lex` on text that has a marker inside a token, or any
  forbidden character.**
  - `lex` throws on the first such scalar, and the tolerant `.flip` mode of `ModeBLexerCore` is
    internal.
  - §3.2 says "fmt must be able to lex unformatted input". That holds for orthography, but not for
    a stray RLM pasted into a word: the very thing `fmt` should repair.
  - W05 will need a tolerant lexing entry point. It can be added without changing the token model.
- **The map from swift-syntax diagnostics goes to the *start* of the containing Mode B token.** A
  diagnostic inside a long string literal or comment lands at its first scalar. W04 can recompute
  the exact offset, because output == text for those tokens, but the current `ParseDiagnostic`
  loses it.
- `NameUse`/`KeywordUse` have no token index, and `TextRange` clashes with Foundation's (both
  noted by the implementer). These are minor; renaming is cheap now.

## Ranked defects

### Must fix before tagging W03

- **M1. Record the undocumented decisions in `DECISIONS.md`** (section 7, items 1–6), and amend
  `docs/mode-b-lexer.md` §3.2 for item 2. Why: CLAUDE.md, "Decisions the design doc doesn't settle
  are recorded in DECISIONS.md… never made silently."
  Reproduction: `grep -n nonsending DECISIONS.md` finds nothing. Implementation report, "Readings I
  chose", items 1–3 and 6, are in no D-entry.

### Should fix (tasks now; before W04 relies on `names`)

- **S1. `$` inside an identifier is mis-tokenized silently. It breaks §3.3 invariant 3 and the
  "whole tokens only" keyword rule.**
  - Swift accepts `$` as an identifier continuation: `let a$b = 1; print(a$b)` and `let class$1 = 2`
    compile and run (`swiftc`, verified).
  - swift-syntax parses Mode B `לאז א$ב = 1` with **no diagnostic**. But the lexer emits word `א` +
    word `$ב`, and `names` reports `א`, with the range of `א` only. `$ב` is a word that is neither a
    name nor a keyword use.
  - `לאז זיך$ב = 1` converts the `זיך` *inside the identifier* to `self` (parse text
    `let self$ב = 1`). It is reported as the name `זיך` with `keywordSpelling = "self"`.
  - `לאז א$ = 1` reports the name `א`.
  - Fix: add `$` to word (continuation) scalars in §3.2 and in `ModeBCharacters.isWordScalar`, then
    add locked cases through the lock-change process (new tests in a new file).
- **S2. `SlashFlip.toModeB` returns garbage, not an error, for a Mode C bare regex.**
  `toModeB("let r = /abc/\n")` gives `"let r = \abc\\n"` with no error. Under R1 it should throw,
  or at least the behaviour must be recorded (M1 item 6). W06 will build on this function.
- **S3. Task 0035's acceptance criterion is unmet.** No `check.sh` wall time before and after
  swift-syntax is recorded. Record it, or change the criterion with a reason.
- **S4. The implementation report is stale against 5c5b0d4.** It says W03.7 fails and that
  `lexicon/` and `tasks/` were untouched. Add an addendum saying the orchestrator removed the flag
  (task 0038) and that W03.7 now passes. Point task 0036's `evidence` at the checks and the log.

### Notes

- **N1.** A line end inside an interpolation of a single-line string is lexed as code; Swift ends
  the string there. `"א /(ב +⏎ ג)"` lexes, and swift-syntax reports 4 diagnostics, so it is never
  silent, but the token stream diverges from Swift's for this invalid input. Record it with M1 or
  leave it.
- **N2.** `"⟨RLM⟩""` (see M1 item 3) gives `unterminatedString` at offset 11, not a marker error
  at the marker.
- **N3.** Mode B `/* */ */` lexes the stray `*/` as `*` plus a key-path slash, and swift-syntax
  reports "expected root in key path". Swift would say "unexpected end of block comment". Error
  either way.
- **N4.** Raw-with-nested and multi-line-with-nested interpolation have no fixture (they work).
  The roles `tupleLabel`, `macro` and `other` have no corpus case (they work).
- **N5.** The W03.5 roles pin the line, not the column (see W03.5 above).
- **N6.** `#endif`, `#elseif`, `willSet` and `didSet` have no Yiddish row (task 0039). Say in
  PROGRESS that `#if` blocks and property observers cannot be 100% Yiddish until then.
- **N7.** Task and PROGRESS timestamps are later than their commits (section 7).

## What I verified by running and what by reading

- **Running** (in the clone):
  - the lock verify and the git diffs for order and independence;
  - the build with tests, warnings as errors; the full `swift test` (193 passed);
  - W03.0–W03.7 one at a time; W03.7 failing on a lexicon edit, then restored;
  - the tier and word-source audit of all 100 compiled rows;
  - about 80 lexer, parser and SlashFlip probes through the public API, each with the locked
    invariant oracle and a round trip;
  - `swiftc` on Mode C equivalents (`$` identifiers, `"##` and the newline inside an
    interpolation).
- **Reading:**
  - every W03 test and support file, every fixture `.gikh` and the contextual and closures
    `.roles`/`.keywords`;
  - `docs/mode-b-lexer.md` in full and the relevant parts of the handover;
  - D-0021, QUESTIONS.md, PROGRESS.md, tasks 0033–0039, the implementation report and the W03
    source files.
- **Not done:**
  - a full `scripts/check.sh` run (the W01 GUI checks are outside this review);
  - a hand-check of every expected role in all 8 `.roles` files (I spot-checked closures and
    contextual against swift-syntax's rules);
  - a check of the test plan's 1,600 lines line by line against the tests.
