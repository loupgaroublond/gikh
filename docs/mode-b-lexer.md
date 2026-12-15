# The Mode B lexer, the keyword table and parsing (W03)

This document specifies how Gikh turns Mode B text (a `.gikh` file) into a swift-syntax tree in
which every name's syntactic role is known: design doc, "The transpiler → Parsing", steps 1–3.
The Swift API is in `Sources/GikhCore/` (`TextPosition.swift`, `KeywordTable.swift`,
`ModeBLexer.swift`, `ModeBParser.swift`); their doc comments point back here. The tests are planned
in [`w03-test-plan.md`](w03-test-plan.md). It builds on [`lexicon-format.md`](lexicon-format.md)
(cited as LF §N).

**Yiddish words in this document are placeholders**, chosen to show the rules. None is a
translation, approved or suggested.

**Writing invisible and pointed characters.** In this document and in the W03 fixtures:

| Written | Scalar |
|---|---|
| `⟨RLM⟩` | U+200F RIGHT-TO-LEFT MARK |
| `⟨RLI⟩` | U+2067 RIGHT-TO-LEFT ISOLATE |
| `⟨LRI⟩` | U+2066 LEFT-TO-RIGHT ISOLATE |
| `⟨FSI⟩` | U+2068 FIRST STRONG ISOLATE |
| `⟨PDI⟩` | U+2069 POP DIRECTIONAL ISOLATE |
| `⟨U+XXXX⟩` | that scalar (any invisible or combining character, e.g. `⟨U+05B7⟩` patah) |

In Swift source the same scalars are written `\u{200F}`; in YAML, `"\U0000200F"` (eight hex
digits). **Never the four-digit `\uXXXX` form:** the agent tooling in this repository silently turns
`\uXXXX` into the literal character when it writes a file (verified while writing this document);
`\u{…}`, `\U0000XXXX` and `⟨U+XXXX⟩` survive.

---

## 1. The pipeline and the one decision everything follows from

```
.gikh text ──ModeBLexer──► tokens + parse text ──swift-syntax──► tree ──roles──► ParsedModeB
```

1. **The lexer** (`ModeBLexer.lex`) splits the text into tokens and writes the **parse text**:
   every word that is a key of the keyword table is replaced by its English spelling, bidi
   markers in code are removed, and slashes are unflipped. Names, string text, comments and regex
   literals are copied. The lexer is closed and mechanical, as the design doc asks: it knows the
   keyword table and Swift's character classes, nothing about grammar.
2. **swift-syntax** parses the parse text (`Parser.parse(source:)`).
3. **Roles** (`ModeBParser.parse`): every identifier token of the tree is mapped back to its Mode B
   token and given a syntactic role (§8).

**Decision: the lexer converts every occurrence of a keyword word, in every position, and lets
swift-syntax decide whether it is used as a keyword or as a name.** It never classifies up front.

- The design doc says translation is lexical ("plain `default` and `.default` get the same
  translation, and the parser tells them apart") and that whether a keyword's Yiddish word may be
  used as a name "follows Swift's own rules for that keyword". If the lexer rewrites the Yiddish
  word to the English spelling everywhere, the parse text has exactly the keyword spellings the
  equivalent English Swift would have, so swift-syntax applies Swift's own rules, including
  every contextual-keyword rule, with no second implementation of them in Gikh (W03.6).
  `לאז קריג = 1` becomes `let get = 1`: `get` is a name. `קריג { 0 }` inside a property becomes an
  accessor. `לאז פאר = 1` becomes `let for = 1`: a syntax error, as in Swift.
- Classifying in the lexer would mean re-implementing Swift's contextual-keyword grammar (where
  `get`, `set`, `some`, `any`, `async`, `willSet`, `open`, `Type` … are keywords). That is neither
  closed nor mechanical, and every mistake would be a silent mis-parse.
- swift-syntax already tells the uses apart: a keyword used as a name comes out as an
  `identifier` token (`x.default`, `func f(in x: Int)`, `let get = 1` all give
  `identifier("…")`; verified with swift-syntax 604.0.0). So "is this converted word a name?" is
  "did swift-syntax make it an identifier?" (§8.4).
- For W04 (B→C) every token keeps its Mode B text, so a converted word that turned out to be a
  name is written back in Yiddish in Mode C (`func עפעס(אין װעלכער: …)` stays Yiddish), and one
  used as a keyword is written in English. For W05 (B→C→B), C→B is then a plain table lookup on
  English keyword tokens. Nothing in the lexer is lossy: the tokens cover the source exactly
  (§3.3).

---

## 2. Positions

`TextPosition` gives every position in four units, so later waypoints never recount:

| Field | Meaning |
|---|---|
| `offset` | 0-based, in Unicode scalars from the start of the text (W02's unit; markers and points count) |
| `utf8Offset` | 0-based, in UTF-8 bytes (swift-syntax's and the compiler's unit) |
| `line` | 1-based |
| `column` | 1-based, in Unicode scalars from the start of the line |

A line ends after `\n`, after `\r\n` (one line end), or after a `\r` not followed by `\n`. No
other scalar (U+2028, U+0085 …) ends a line. `TextRange` is half-open (`start ..< end`).

Every token records its range in the source (`range`) and the UTF-8 range of its output in the
parse text (`outputUTF8Range`). That pair is the per-token source map W04 needs: a compiler
position in the parse text (and so in Mode C, which W04 builds token by token) maps to the Mode B
token and its exact line and column. `#sourceLocation` directives need only `line`.

---

## 3. Tokens

### 3.1 Kinds

| Kind | What | Output |
|---|---|---|
| `word` | identifier-shaped: a name or a keyword spelling; `$`-words; backticked words | text, or the English keyword spelling (§6) |
| `poundKeyword` | `#` + word, when that is a keyword table key (`#אױב`) | English spelling (`#if`) |
| `number` | numeric literal | text |
| `operator` | run of operator characters | text with every `\` → `/` |
| `punctuation` | one of `( ) [ ] { } , : ; @ # . $` | text |
| `keyPathSlash` | a `/` in code that is not a comment delimiter | `\` |
| `stringOpen` | `#`ⁿ `"` or `#`ⁿ `"""` | text |
| `stringText` | literal text inside a string, escapes included | text |
| `interpolationOpen` | `/` `#`ⁿ `(` inside a string (n = the literal's `#` count) | `\` `#`ⁿ `(` |
| `interpolationClose` | the `)` that ends an interpolation | `)` |
| `stringClose` | `"` `#`ⁿ or `"""` `#`ⁿ | text |
| `regex` | a whole extended regex literal `#`ⁿ`/ … /#`ⁿ (n ≥ 1) | text |
| `whitespace` | maximal run of U+0020, U+0009, U+000B, U+000C | text |
| `newline` | `\n`, `\r\n` or `\r` | text |
| `marker` | one bidi marker scalar in code | empty |
| `lineComment` | `//` up to (not including) the line end | text |
| `blockComment` | `/*` … matching `*/`, nesting counted | text |

Doc comments (`///`, `/** */`) are line and block comments. Markers inside string text,
comments and regex literals are part of those tokens' text, not `marker` tokens.

### 3.2 Character classes

- **Word-start scalars:** `_`, `A`–`Z`, `a`–`z`, and every non-ASCII scalar in Swift's
  *identifier-head* set (The Swift Programming Language, "Lexical Structure → Identifiers"),
  **minus** every scalar that is Default_Ignorable_Code_Point or Bidi_Control. The range
  U+0370–U+167F (which holds the whole Hebrew block) and U+F900–U+FD3D (which holds the Hebrew
  presentation forms) are in identifier-head, so Hebrew letters, points, maqaf ־ (U+05BE),
  gershayim ״ (U+05F4), geresh ׳ (U+05F3) and presentation forms are all word scalars, exactly as
  for Swift. The set Swift uses, verbatim: U+00A8, U+00AA, U+00AD, U+00AF, U+00B2–U+00B5, U+00B7–U+00BA, U+00BC–U+00BE,
  U+00C0–U+00D6, U+00D8–U+00F6, U+00F8–U+00FF, U+0100–U+02FF, U+0370–U+167F, U+1681–U+180D,
  U+180F–U+1DBF, U+1E00–U+1FFF, U+200B–U+200D, U+202A–U+202E, U+203F–U+2040, U+2054,
  U+2060–U+206F, U+2070–U+20CF, U+2100–U+218F, U+2460–U+24FF, U+2776–U+2793, U+2C00–U+2DFF,
  U+2E80–U+2FFF, U+3004–U+3007, U+3021–U+302F, U+3031–U+303F, U+3040–U+D7FF, U+F900–U+FD3D,
  U+FD40–U+FDCF, U+FDF0–U+FE1F, U+FE30–U+FE44, U+FE47–U+FFFD, and U+10000–U+EFFFD except
  U+xFFFE–U+xFFFF of each plane.
- **Word scalars:** word-start scalars, `0`–`9`, and U+0300–U+036F, U+1DC0–U+1DFF,
  U+20D0–U+20FF, U+FE20–U+FE2F (minus default-ignorables, as above).
- **`$`** continues a word, as in Swift's lexer: `א$ב`, `א$` and `זיך$ב` are each one word (and
  `זיך$ב` is not a keyword). `$` starts a word only before a word scalar (rule 13: `$0`, `$צאל`).
- **Operator scalars (Mode B):** `= - + ! * % < > & | ^ ~ ?` and **`\`** (not `/`), U+00A1–U+00A7,
  U+00A9, U+00AB, U+00AC, U+00AE, U+00B0–U+00B1, U+00B6, U+00BB, U+00BF, U+00D7, U+00F7,
  U+2016–U+2017, U+2020–U+2027, U+2030–U+203E, U+2041–U+2053, U+2055–U+205E, U+2190–U+23FF,
  U+2500–U+2775, U+2794–U+2BFF, U+2E00–U+2E7F, U+3001–U+3003, U+3008–U+3020, U+3030 (Swift's
  operator-head, with `/` and `\` swapped). After the first scalar an operator may also contain
  U+0300–U+036F, U+1DC0–U+1DFF, U+20D0–U+20FF, U+FE20–U+FE2F. Swift's operator-character set
  also has the variation selectors U+FE00–U+FE0F and U+E0100–U+E01EF; Gikh leaves them out:
  they are default-ignorable, so in code they are `forbiddenCharacter` (§4.1), never part of an
  operator (D-0025 point 2).
- **Whitespace:** U+0020, U+0009, U+000B, U+000C. **Line ends:** §2.

The lexer does **not** check orthography: geresh, a presentation form, a pointed letter outside
the sixteen, or a Latin name are all lexed as word scalars, because Swift would lex them so and
token boundaries must agree with Swift's (§3.3). Orthography is `gikh fmt`'s and `gikh verify`'s
job (W05). The lexer also does not normalize and does not rewrite variants: `fmt` must be able to
lex unformatted input.

### 3.3 Invariants

1. The tokens cover the source exactly: concatenating every token's `text` gives the source's
   scalars.
2. `LexedModeB.output` is the concatenation of every token's `output`, and each token's
   `outputUTF8Range` is where its output lies in it.
3. Every `word` token's boundaries are the boundaries swift-syntax gives the identifier it
   becomes, so each identifier token of the tree starts exactly where one `word` token's output
   starts (§8.3).

---

## 4. Lexing

The lexer reads left to right in one of three states: **code** (the start state, and the inside
of an interpolation), **string body**, and inside a comment or regex literal (copied verbatim).

### 4.1 Markers and other invisible characters in code

- **A bidi marker in code** (one of the five in the legend, in code state) becomes a `marker`
  token with empty output: it is removed from the parse text. Any number may appear between
  tokens, at the start of a line, before or after indentation.
- **A marker inside a token is an error** (`ModeBError.markerInsideToken`). Exactly: while the
  lexer scans a multi-scalar code token (a word, a backticked word, `$`-word, number, operator,
  `#` + word, the `#`s and quote of a string opening, the `#`s and `/` of a regex opening, a
  `//` or `/*` comment opener, a dot operator), it looks past markers to the next scalar; if that
  scalar would continue the token, the first skipped marker is the error, at that marker's
  position. In other words: a marker **in code state** is an error exactly when deleting it would
  join the scalars on its two sides into one token. `דאט⟨RLM⟩ן` (a name), `לא⟨RLM⟩ז` (a keyword),
  `1⟨RLM⟩2`, `=⟨PDI⟩=`, `#⟨LRI⟩אױב`, `#⟨FSI⟩"…"#`, `/⟨RLM⟩/` and `ב⟨LRI⟩Foo⟨PDI⟩` are all
  errors. So are a marker between the `#`s of a delimiter (`#⟨RLM⟩#"…"##`), between the dots of
  `..` or `...` (`.⟨RLM⟩.`), and between the parts of a decimal number (`1⟨RLM⟩.5`, `1.⟨RLM⟩5`)
  (D-0025 point 4). W03.2's "a marker inside a name" is the word case.
- **The rule stops at a string's opening quote.** Once the quote of a string opening is read,
  the lexer is in string body state, where markers are text (next point): a marker right after
  the opening quote (`"⟨RLM⟩…"`) is string text, not an error, even though deleting it could
  make `"` and a following `""` read as `"""` (D-0025 point 3). Only the markers before the quote
  (between `#`s, or between the last `#` and the quote) are part of the opening.
- **Markers inside string text, comments and regex literals are text**: copied to the output,
  never errors (the design doc's rule 6 keeps `fmt` from placing them there; one that is there
  was typed by a person). Consequence: a marker inside a string's *closing* delimiter
  (`#"…"⟨RLM⟩#`) is text, so the string does not close (`unterminatedString`).
- **Every other invisible formatting character in code is an error**
  (`ModeBError.forbiddenCharacter`, at its position): any scalar whose Unicode properties are
  Default_Ignorable_Code_Point or Bidi_Control, other than the five markers (ZWSP, ZWNJ, ZWJ, LRM,
  LRE…RLO, the U+2060 block, ALM U+061C, soft hyphen U+00AD, U+FEFF anywhere including offset 0,
  variation selectors, Mongolian free variation selectors, …). This is checked before word
  scanning, so such a scalar inside a name is `forbiddenCharacter`, not part of the name. This
  folds in task 0026's proposed default for code (W02's `Orthography.validateName` now applies
  the same set to names, D-0026; see §11).
- Any other scalar in code that starts no token (`'`, U+00A0 no-break space, a control character
  other than whitespace and line ends, …) is `ModeBError.unexpectedCharacter`.

### 4.2 Code state

At each position, the first rule that applies:

| # | Next scalars | Token |
|---|---|---|
| 1 | a marker | `marker` (§4.1) |
| 2 | a default-ignorable or bidi-control scalar | error `forbiddenCharacter` |
| 3 | whitespace | `whitespace` (maximal run) |
| 4 | `\r\n`, `\n`, `\r` | `newline` |
| 5 | `//` | `lineComment` to the line end |
| 6 | `/*` | `blockComment`; `/*` inside increments depth, `*/` decrements; no match → `unterminatedBlockComment` at the `/` |
| 7 | `/` | `keyPathSlash` (§5) |
| 8 | `#`ⁿ `"` (n ≥ 0) | string (§4.3) |
| 9 | `#`ⁿ `/` (n ≥ 1) | `regex` (§4.4) |
| 10 | `#` + word-start | if `#` + the word is a keyword table key: `poundKeyword`; else `punctuation` `#` (the word is lexed next) |
| 11 | `#` otherwise | `punctuation` |
| 12 | `` ` `` | backticked `word`: up to the next `` ` `` on the same line, backticks included; a line end or end of text first → `unterminatedBacktick` at the opening backtick; a marker inside → `markerInsideToken`; a forbidden character inside → `forbiddenCharacter` |
| 13 | word-start, or `$` followed by a word scalar | `word` (maximal run of word scalars and `$`) |
| 14 | `0`–`9` | `number` (§4.5) |
| 15 | `.` followed by `.` or an operator scalar | `operator` (dot operator: `.` then a maximal run of `.` and operator scalars) |
| 16 | operator scalar | `operator` (maximal run of operator scalars; `.` is not one) |
| 17 | `( ) [ ] { } , : ; @ . $` | `punctuation`; inside an interpolation, `(` and `)` count depth (§4.3) |
| 18 | anything else | error `unexpectedCharacter` |

Rule 8 is checked before 10–11 and rule 9 before 10–11, so `#"` and `#/` are never punctuation.

**Operators and comments.** An `operator` token's output (with `\` → `/`) must not contain `//`,
`/*` or `*/`, and must not end in `/` when the next code token is a comment; otherwise
`ModeBError.slashFormsComment` at the operator's first scalar. (Mode B `\\` would become `//`, a
comment; `\//` would become `///`.)

### 4.3 Strings

A string literal starts at `#`ⁿ followed by `"` (n ≥ 0). If the quote is followed by two more
quotes it is multi-line (`"""`), otherwise single-line. The opening delimiter (`#`ⁿ + quote(s)) is a
`stringOpen` token. The closing delimiter is the same quote(s) followed by exactly n `#`, and
no further `#`: a quote followed by more than n `#` does not close the string (it is text), so
`#"a"##` with nothing after it is `unterminatedString` (D-0025 point 1; Swift's own lexer closes
at `"#` and then reports the extra `#`; either way it is an error).

In the **string body**, at each position:

1. The closing delimiter → `stringClose`; the string ends.
2. A line end in a single-line string, or the end of the text → `unterminatedString`, at the
   string's first scalar.
3. `/` + n `#` + `(` → `interpolationOpen`, output `\` + n `#` + `(`. The lexer enters code state
   until a `)` at paren depth 0, which is `interpolationClose`. Inside, everything in §4.2 applies,
   including nested strings, comments, markers and keywords. Reaching the end of the text first is
   `unterminatedString` of the enclosing string.
4. `\` + n `#` + `(` → string text; these scalars are written `/` + n `#` + `(` in the output
   (§5.3, D-0144 item 6; until task 0189 the error `backslashInterpolation`). The body's text
   stays one `stringText` token, whose output differs from its text in those `\` only.
5. `\` + n `#` → an escape: the `\`, the `#`s and the next scalar are text (so `\"`, `\\`, a
   line-continuation `\` before a line end, and `\u{…}`'s first scalar never end the string).
6. Anything else is text.

Consecutive text scalars form one `stringText` token (cut at interpolations and at the
delimiters). Its output equals its text. In a raw string (n ≥ 1) a `\` not followed by n `#` is
plain text, and `/(` with fewer than n `#` is plain text.

### 4.4 Extended regex literals

`#`ⁿ `/` (n ≥ 1) in code opens an extended regex literal. If the `/` is immediately followed by a
line end, it is multi-line; otherwise a line end before the closing delimiter is
`unterminatedRegex`. The literal ends at the first `/` followed by exactly n `#`, where a `\` and
the scalar after it are skipped as a pair (so `\/` never closes). End of text first →
`unterminatedRegex` at the first `#`. The whole literal is one `regex` token, copied verbatim
(design doc: "kept exactly as they are, delimiters and contents alike"). Bare `/…/` regex literals:
§5.2.

### 4.5 Numbers

A `number` is: a digit, then a maximal run of `[0-9A-Za-z_]`; then, unless the previous token is
`.` punctuation (tuple index `x.0.1`), a `.` followed by a digit and a maximal run of
`[0-9A-Za-z_]`; then, if the token so far is decimal (does not start with `0x`/`0X`) and ends in
`e`/`E`, or is hexadecimal and ends in `p`/`P`, a `+`/`-` followed by a digit and a maximal run of
`[0-9A-Za-z_]`. Markers inside are `markerInsideToken`. Numbers are never changed; their exact
boundaries matter only for markers.

---

## 5. Slashes

### 5.1 The mapping

| | Mode B | Mode C |
|---|---|---|
| division and every operator containing a slash | `\` (`א \ ב`, `\=`) | `/` (`א / ב`, `/=`) |
| key path | `/` (`/״מענטש.נאמען`, `/.נאמען`) | `\` |
| interpolation | `/(…)`, in a raw string `/#(…)` | `\(…)`, `\#(…)` |
| comment delimiters `//`, `/*`, `*/` | unchanged | unchanged |
| string text, escapes (`\n`, `\\`, `\"`, `\u{…}`) | unchanged | unchanged |
| comment text | unchanged | unchanged |
| extended regex literal `#/…/#` | unchanged | unchanged |

The design doc lists division only; every operator containing `/` is included because Mode B's
`/` is no longer an operator scalar, and `\=` must mean `/=` (decision 5 in §12).

### 5.2 Decision table for `/` and `\`

| State | Scalars | Meaning |
|---|---|---|
| code | `//` | line comment |
| code | `/*` | block comment |
| code | `/` otherwise | key-path backslash (`keyPathSlash`, output `\`) |
| code | `\` | operator scalar (output `/`) |
| code | `#`ⁿ`/` | extended regex literal |
| string body | `/` `#`ⁿ `(` | interpolation |
| string body | `\` `#`ⁿ `(` | error (§5.3) |
| string body | `\` `#`ⁿ + scalar | escape, unchanged |
| string body | any other `/` or `\` | text, unchanged |
| comment, regex | any | unchanged |

**The ambiguous case: bare regex literals (`/abc/`).** In Swift, a `/` where an operand can start
begins a bare regex literal if Swift's heuristics find a closing `/`; otherwise it is an operator.
In Mode B, key paths begin with `/` in exactly those positions, and a key path's text can also be
read as a regex: `f(/.א,/.ב)` is either two key paths (Mode C `f(\.א,\.ב)`) or one regex `/.א,/`
followed by `.ב` (swift-syntax 604.0.0 parses the second reading of `f(/.a,/.b)` with no error).
No rule on the text alone can recover which one the writer meant, so this is **genuinely
undecidable** and a contradiction between two design rules (the slash flip; regex literals kept
exactly as they are). Options:

- **R1 (adopted provisionally):** in Mode B, every `/` in code that is not a comment delimiter is
  the key-path backslash. Regex literals in Mode B use the extended form `#/…/#`, which is
  unambiguous and kept exactly. A Mode A file with a bare regex literal cannot be imported as is:
  A→B (W06) reports it and the author writes `#/…/#` in Mode A. The lexer stays closed and
  mechanical, and B↔C slash flipping is an exact involution (`SlashFlip`).
- **R2:** apply Swift's bare-regex heuristics to Mode B text, and read `/` as a key path only where
  Swift would not lex a regex. Bare regexes then survive A→B, but some key path lines silently
  become regexes (the example above); A→B would have to detect and reject them, and the lexer
  must reproduce Swift's heuristics.

This is a **question for the user** (§13). The W03 tests are planned so that nothing locked
depends on the answer: the regex fixture uses only `#/…/#` (§W03.3 in the test plan), and a bare
`/abc/` fixture is to be added after the answer.

### 5.3 A literal `/(` in string text

Mode B writes interpolation `/(`. What, then, is Mode C's literal text `/(` (a slash followed by a
parenthesis, not an interpolation) in Mode B? The design doc says string text is never changed, so
it cannot be rewritten, and written unchanged it would read as an interpolation. Options:

**S1 is in effect** (the user's ruling B2, "option 2", D-0144 item 6; task 0189): in a Mode B
string body `\` + n `#` + `(` is the literal text `/` + n `#` + `(`, and `SlashFlip.toModeB`
writes that literal text of a Mode C string so. A→B needs no rewrite and gives no warning, and
A→B→A, B→C→B are byte-exact for such strings. `\u{2F}(` stays a valid way to write the same
text. The cases `backslashInterpolation` and `unrepresentableSlashParen` are no longer thrown.
What follows is the record of the choice as it stood before.

- **S0 (adopted until task 0189):** in Mode B, `\(` (with the literal's `#`s) in a string body is an error
  (`backslashInterpolation`), and literal text `/(` is not writable as such; write `\u{2F}(`
  instead (an ordinary Swift escape, unchanged by every step). No string text is ever changed,
  which is what W03.3 says, and B→C→B is exact. Cost: A→B of a Mode A string containing `/(`
  must rewrite it to `\u{2F}(` (W06 reports it), so A→B→A is not byte-exact for such strings.
- **S1:** swap: Mode B `\(` means the literal text `/(`. Every round trip is exact, but the text
  `\(`/`/(` changes between modes, which contradicts "string text is never changed" and W03.3.

Engineering choice S0; listed for the user as a low-priority question (§13).

### 5.4 `SlashFlip`

`SlashFlip.toModeC` and `SlashFlip.toModeB` apply the slash mapping alone, using the same state
machine as the lexer, without touching keywords or markers (markers are copied like any other
scalar and never checked). Neither direction reports character or marker errors
(`forbiddenCharacter`, `unexpectedCharacter`, `markerInsideToken`): those belong to the lexer
(D-0025 point 6). Both directions track backticks: a backticked name is copied as it is, its
contents are not re-read as code, so one containing no slash is unchanged (D-0025 point 5). They exist so the round trip can be tested (W03.4) and so W05's C→B
can reuse the reverse.

- `toModeC(b)`: code `/` (not a comment delimiter) → `\`; code `\` → `/`; string body
  `/`+n`#`+`(` → `\`+n`#`+`(` and `\`+n`#`+`(` → `/`+n`#`+`(`; everything else copied. Errors:
  `slashFormsComment`, the `unterminated…` errors.
- `toModeB(c)`: the inverse. Code `\` → `/`; code `/` that is not a comment delimiter and not part
  of a `#`ⁿ`/` regex opening → `\`; string body `\`+n`#`+`(` → `/`+n`#`+`(`; string body
  `/`+n`#`+`(` → error `unrepresentableSlashParen` (§5.3); a code `\` immediately followed by `/`
  or `*` → `slashFormsComment`. Input must not contain bare `/…/` regex literals (§5.2, R1).
- For every `b` that `toModeC` accepts: `toModeB(toModeC(b))` has exactly the scalars of `b`.
- For a text with no markers in code and no keyword words, `lex(b).output == toModeC(b)`.

---

## 6. Keywords in the lexer

- A `word` token whose text, compared **scalar by scalar** (never with Swift `String ==`, task
  0029), equals a row's `yiddish` gets `keywordSpelling = row.english` and output `row.english`.
  Rows whose `english` starts with `#` are matched only by rule 10 (`poundKeyword`), whose text is
  `#` + the word.
- **Whole tokens only.** `װעט־שטעל` (one word, with maqaf) matches the row for `willSet`;
  `שטעל־װערט` does not match `set`. `$שטעל` is one word and never matches.
- **Backticked words** match on the text between the backticks; the output keeps the backticks:
  `` `קלאס` `` → `` `class` ``, `keywordSpelling = "class"`. (Mode A's `` `class` `` is the
  same token; swift-syntax makes it an identifier either way.)
- **A presentation form or a variant spelling does not match** (`ווא⟨U+FB2E⟩רף` is a name, not
  `throw`). `gikh fmt` (W05) normalizes and rewrites variants before B→C; the build plugin rejects
  unformatted files (W05.6).
- **Latin keyword spellings in Mode B** (`func` typed in English) are words with no
  `keywordSpelling`; swift-syntax still reads them as keywords. They break "Mode B is 100%
  Yiddish" and B→C→B (C→B writes the Yiddish), so W05's `verify` should report them; W03 does not.
- **Unknown words pass through**: a word that is not a table key is never an error.

What the lexer does not convert: attribute names after `@` (they are names; dictionary 5),
`#name` macro names that are not `#` keywords, availability platform names, compilation-condition
names. See §10 for what W04 must do with them.

---

## 7. The keyword table

### 7.1 Which spellings are keywords

`SwiftKeywords.all` (in `KeywordTable.swift`) is the closed list of the 115 spellings the table can
hold, in table order: the Swift reference's keywords used in declarations, in statements, in
expressions and types, the `#` keywords, the reference's contextual keywords, and sixteen keywords
from Swift 5.5–6.2 that the reference's list omits (`actor`, `any`, `assignment`, `consume`,
`copy`, `discard`, `distributed`, `each`, `higherThan`, `isolated`, `lowerThan`, `macro`, `nonsending`,
`safe`, `sending`, `unsafe`).

Deliberately **not** in the list (each is a decision for the user to confirm, §13):

- `_` (punctuation in Gikh's orthography; Mode B keeps `_`).
- `#file`, `#fileID`, `#filePath`, `#line`, `#column`, `#function`, `#dsohandle`, `#warning`,
  `#error`, `#externalMacro`, `#isolation`: in Swift 6 these are macros, so they belong to
  dictionary 5 (macros and selectors).
- Attribute names (`escaping`, `autoclosure`, `discardableResult`, `MainActor`, `objc`, `main`, …):
  the design doc puts `@main` with the macros, so attributes go to dictionary 5.
- `getter:`/`setter:` inside `#selector(…)`, `@available`/`#available` arguments (platform names,
  `introduced`, `deprecated`, `message`, …), `#sourceLocation`'s `file:`/`line:`, underscored
  keywords (`_modify`, `__owned`, …): dictionary 5 or later waypoints.

Including a contextual word costs nothing when the word is used as a name: the lexer converts it,
swift-syntax makes it an identifier, and Mode C writes the Yiddish back (§1).

### 7.2 Rows

`KeywordTable.generate(from:)` builds the table from `Lexicon.entries` (canonical entries plus the
suggested entries that survived tier precedence, LF §4). Candidates never take part.

1. **Keyword entries are checked**, in `entries` order. An entry with `keyword: true` must have an
   `english` that is an all-lower-case spelling in `SwiftKeywords.all` (so `func`, `set`,
   `associatedtype`; not `elseif`, `Self` or `property`) → else `notASwiftKeyword`. No two such
   entries may share an `english` (two senses both marked) → else `conflictingKeywordEntries`
   (first = earlier entry).
2. **Each spelling K of `SwiftKeywords.all`**, in order. Let E be K without a leading `#`. E is
   converted to Yiddish with the casing round trip of LF §5.1 (`NameConversionAlgorithm.toYiddish`),
   with one change to the lookup: **for an English word w, if some entries with `english == w` have
   `keyword: true`, only those are candidates; otherwise all entries with `english == w` are.** If
   the conversion reports no issue, K gets the row (K, `#` if K has one + the Yiddish, tier);
   otherwise K gets `KeywordIssue.noRow(keyword: K, reasons: <the conversion's issues>)`.
   - `func` → the `func` entry; `Self` → ״ + the word for `self` (``״זיך``); `Any` → ״ + the word
     for `any`; `Type` → ״ + the word for `type` (an ordinary entry; `type` is not a keyword);
     `willSet` → the word for `will` ־ the word for `set` (`װעט־שטעל`); `#if` → `#` + the word
     for `if`; `#elseif` → `#` + the word for the English word `elseif` (one word, no hump);
     `#colorLiteral` → `#` + color ־ literal.
   - So compound and capitalized keywords need **no new lexicon fields**: they are names made of
     words, as LF §3.6 anticipated. Lower-case single-word keywords are best marked
     `keyword: true` (it picks the sense when the English word has several); the words of
     compounds are ordinary entries.
   - **Tier:** `.suggested` if any entry used is suggested, else `.canonical`. The design doc says
     the table is generated "from the canonical lexicon"; since most keywords are only suggested
     and translation never blocks, suggested entries count too and the tier is recorded (§13).
3. **Collisions:** two rows with the same Yiddish (exact scalars) → `duplicateYiddish(first:second:)`,
   first = earlier in `SwiftKeywords.all`. Two English spellings cannot collide (the list is
   unique). This is W02.6's rule for namespace `#keyword`; `dictionaryEntries` passed to
   `NameMap(entries:)` gives the same verdict.
4. **Shared words are reported, not rejected:** for each row, the other entries whose `yiddish`
   equals the row's Yiddish (exact scalars; Yiddish-only entries included), in `entries` order →
   `KeywordIssue.sharedYiddish`. Example: `for` ↔ פאר and `before` ↔ פאר. Such an English word
   then behaves like the keyword in Mode B: `לאז פאר = 1` is `let for = 1`, a syntax error, so a
   variable named `before` must be written `` `פאר` ``. The design doc allows one Yiddish word for
   several English words; this report is how the user sees the cost (§13).
   **Since D-0144 item 8 (task 0189)** `gikh lexicon --check` refuses such a sharing for a
   *reserved* keyword (`LexiconCheck.reservedWordSharings`: the spellings of `SwiftKeywords.all`
   before the `#` keywords). `KeywordTable.generate` still only reports it, for every keyword, so
   a table can be built from a fixture lexicon that shares a word; the contextual keywords
   (`get`, `set`, `some`, …) may still share theirs. For this check `open`, `borrowing`,
   `consuming` and `nonisolated` are reserved: they stand among the declaration keywords of
   `SwiftKeywords.all`, so a lexicon that shares the word of `open` is refused, although Swift
   reads `open` as a name where its grammar allows.

Issues are ordered by the keyword's position in `SwiftKeywords.all`; a keyword has at most one
issue (`noRow` or `sharedYiddish`).

`KeywordTable.init(rows:)` keeps rows in the given order and throws `duplicateYiddish` for the
first Yiddish clash. `english(forYiddish:)` and `yiddish(forEnglish:)` are exact lookups (scalar
comparison for the Yiddish). `dictionaryEntries` turns rows into dictionary 1 entries
(`namespace: .keywords`, plain signatures, `location: nil`); it supersedes
`Lexicon.keywordEntries` as dictionary 1 for `LexiconCheck` and `NameMap`.

### 7.3 The compiled table

The design doc: "The keyword table is compiled into the transpiler binary, generated from the
canonical lexicon." Mechanism (decision 9 in §12): **a checked-in generated Swift file**,
`Sources/GikhCore/Generated/CompiledKeywordTable.swift`, written by

```
swift run gikh lexicon --keyword-table lexicon > Sources/GikhCore/Generated/CompiledKeywordTable.swift
```

(`gikh lexicon --keyword-table <dir>` loads the lexicon directory, runs `generate`, prints
`table.swiftSource()` to standard output, prints each issue to standard error, and exits non-zero
on an error.) `KeywordTable.compiled` is built from the generated `compiledRows`.

`swiftSource()` writes, byte for byte (LF line ends, no trailing spaces, final newline):

```
// GENERATED by `gikh lexicon --keyword-table`. Do not edit.
// Dictionary 1, built from the canonical and suggested tiers (docs/mode-b-lexer.md).

extension KeywordTable {
    static let compiledRows: [KeywordRow] = [
        KeywordRow(english: "<english>", yiddish: "<escaped yiddish>", tier: .<canonical|suggested>),
        …one line per row, in row order…
    ]
}
```

`<escaped yiddish>` writes **every** scalar of the row's `yiddish` (including `#` and ״) as
`\u{XXXX}`: uppercase hex, at least four digits, no more than needed. `<english>` is written as is
(ASCII). With no rows, the three lines from `static let` to `    ]` are replaced by the single
line `    static let compiledRows: [KeywordRow] = []`, followed by `}` and the final newline.
Escapes keep the file pure ASCII, so no editor or tool can normalize it.

Why not the alternatives:

- **A SwiftPM build-tool plugin on `GikhCore`** would run a generator that needs Yams and the
  loader, i.e. most of `GikhCore`, which is circular, and it would add a second plugin (and a
  second Xcode trust prompt) inside every consumer's build of the `gikh` tool.
- **A bundled resource** read at run time depends on resource bundles being found when the tool
  is built by a plugin inside Xcode, and parses YAML on every invocation.

The generated file goes stale when `lexicon/` changes (the translation agent adds suggestions
continuously). Proposed check **W03.7** (also task 0030): regenerate into a temporary file and
fail if it differs from the checked-in one, or if generation throws; also run
`LexiconCheck.missingWords` on `table.dictionaryEntries` against the real lexicon and fail on any
missing word. Its log lists the `noRow` and `sharedYiddish` issues for the user.

---

## 8. Parsing and roles

### 8.1 swift-syntax

- **Version: 604.0.0**, the release matching Swift 6.4 (SwiftPM itself fetched the 604.0.0
  prebuilt macro-support bundle for `swiftlang-6.4.2.1.9` here). Pinned with
  `.package(url: "https://github.com/swiftlang/swift-syntax.git", exact: "604.0.0")`, products
  `SwiftSyntax`, `SwiftParser`, `SwiftParserDiagnostics`, and `Package.resolved` committed.
- **Kept out of the public API.** The public types (`ParsedModeB`, `NameUse`, `KeywordUse`,
  `ParseDiagnostic`) are Gikh's own, so the skeleton builds without the dependency and the test
  target never imports swift-syntax. The implementer adds the dependency to `GikhCore`; adding it
  changes `Package.resolved`, so the SwiftPM fixtures under `Spikes/` that resolve the root
  package (`plugin-hello`, `plugin-error`, D-0019) need their `Package.resolved` regenerated.
- Verified here: with `-Xswiftc -warnings-as-errors`, swift-syntax 604.0.0 builds cleanly.

### 8.2 Parsing

`ModeBParser.parse(text, keywords:)` lexes (throwing `ModeBError`), calls
`Parser.parse(source: lexed.output)`, and collects:

- `diagnostics`: `ParseDiagnosticsGenerator.diagnostics(for:)`, each placed at the start of the
  Mode B token whose `outputUTF8Range` contains the diagnostic's UTF-8 offset (the end of the
  source if the offset is the end of the parse text), in source order. Empty means the text
  parses (W03.5).
- `names` and `keywords` (§8.3–8.4), computed even when there are diagnostics.

### 8.3 Mapping tree tokens to Mode B tokens

Every tree token of kind `identifier` or `dollarIdentifier` starts (after its leading trivia)
exactly where one `word` token's output starts (§3.3); that word is the **name occurrence**.
So is a tree token of kind `keyword` that is a `DeclNameArgumentSyntax.name`, a label inside a
compound name (`ב(אין:פֿאַר:)`): swift-syntax keeps a reserved word there as a keyword, while the
same label of a declaration or of a call is an identifier (task 0197). Its role is rule 11 of §8.5.
Tree tokens that start inside a `poundKeyword` token's output (swift-syntax parses `#selector`,
`#keyPath` and the object literals as macro expansions with an identifier name) are not names.

### 8.4 Keyword uses

`ParsedModeB.keywords` lists, in source order, every Mode B token with a `keywordSpelling` that
is **not** a name occurrence: every `poundKeyword`, and every converted `word` whose tree token is
not an `identifier` or `dollarIdentifier` (in practice `keyword(…)`, such as `keyword(.get)`),
except the labels of compound names (§8.3).
Together with the `names` whose
`keywordSpelling` is set, these are exactly the converted tokens.

### 8.5 Roles

The role of a name occurrence is decided from its tree token by the first rule that applies. The
property names are swift-syntax 604's (`keyPathInParent` of the token, and of its parent node).

| # | Where the token is | Role | Occurrence |
|---|---|---|---|
| 1 | anywhere inside the `condition` of an `IfConfigClauseSyntax` | `compilationCondition` | reference |
| 2 | the `name` of the `IdentifierTypeSyntax`, or the `name` of the outermost `MemberTypeSyntax`, that is an `AttributeSyntax.attributeName` | `attribute` | reference |
| 3 | `ImportPathComponentSyntax.name` | `module` | reference |
| 4 | `MacroExpansionExprSyntax.macroName`, `MacroExpansionDeclSyntax.macroName` | `macro` | reference |
| 5 | `MacroDeclSyntax.name` | `macro` | declaration |
| 6 | `name` of `StructDeclSyntax`, `ClassDeclSyntax`, `EnumDeclSyntax`, `ProtocolDeclSyntax`, `ActorDeclSyntax`, `TypeAliasDeclSyntax`, `AssociatedTypeDeclSyntax`, `GenericParameterSyntax`, `PrimaryAssociatedTypeSyntax` | `type` | declaration |
| 7 | `IdentifierTypeSyntax.name`, `MemberTypeSyntax.name` (any other type position: annotations, inheritance, generic arguments and requirements, key-path roots, extended types, base types inside attribute names) | `type` | reference |
| 8 | `FunctionDeclSyntax.name`, `IdentifierPatternSyntax.identifier`, `EnumCaseElementSyntax.name`, `AccessorParametersSyntax.name`, `ClosureParameterSyntax.firstName`/`.secondName`, `ClosureShorthandParameterSyntax.name`, `ClosureCaptureSyntax.name`, `FunctionParameterSyntax.secondName`, `EnumCaseParameterSyntax.secondName` | `value` | declaration |
| 9 | `FunctionParameterSyntax.firstName`, `EnumCaseParameterSyntax.firstName` (with or without a second name) | `argumentLabel` | declaration |
| 10 | `TupleTypeElementSyntax.firstName`/`.secondName`, `TuplePatternElementSyntax.label` | `tupleLabel` | declaration |
| 11 | `DeclNameArgumentSyntax.name` (`טיילן(א:דורך:)`), `MultipleTrailingClosureElementSyntax.label` | `argumentLabel` | reference |
| 12 | `LabeledExprSyntax.label`, when the labeled expression is an element of a `TupleExprSyntax` | `tupleLabel` | reference |
| 13 | `LabeledExprSyntax.label` otherwise (calls, subscripts, macro arguments, attribute arguments) | `argumentLabel` | reference |
| 14 | `DeclReferenceExprSyntax.baseName`, when that `DeclReferenceExprSyntax` is the `declName` of a `MemberAccessExprSyntax` or a `KeyPathPropertyComponentSyntax` | `member` | reference |
| 15 | `DeclReferenceExprSyntax.baseName` otherwise | `value` | reference |
| 16 | anything else (statement labels, `break`/`continue` labels, precedence groups, availability arguments, …) | `other` | reference |

Notes, all verified with swift-syntax 604.0.0 on the W03 corpus:

- **Roles are syntactic.** `״דאטן()` is a `value` reference (a call of a declaration reference);
  `״ה.self` makes `״ה` a `value`. Whether a value-position name is a type is semantic; W04/W06
  get that from the index or the dictionaries.
- A function parameter written with one name (`func f(צו: …)`) is an `argumentLabel`
  declaration; that single token is also the local name. Closure parameters have no labels, so
  their names are `value` declarations.
- `x.Type` and `x.Protocol` in **expression** position are `identifier` tokens in swift-syntax
  (`״ה.״סארט.זיך` gives `member` with `keywordSpelling = "Type"`), although Swift treats them as
  the metatype keywords; in **type** position (`let מ: ״ה.״סארט`) they are keywords. W04 must
  write `Type`/`Protocol` in Mode C in both cases.
- Implicit names (`newValue`, `oldValue`, `error`, `$0`) are ordinary `value` references.

---

## 9. Errors

`ModeBError` (a separate family: `GikhError` cannot gain cases, because W02's locked test support
switches over it exhaustively):

| Case | When | Position |
|---|---|---|
| `markerInsideToken(marker:position:)` | §4.1 | the first marker inside the token |
| `forbiddenCharacter(scalar:position:)` | default-ignorable / bidi-control scalar in code, not a marker | that scalar |
| `unexpectedCharacter(scalar:position:)` | a code scalar that starts no token | that scalar |
| `unterminatedString(start:)` | §4.3 | the string's first scalar (first `#` or `"`) |
| `unterminatedBlockComment(start:)` | §4.2 rule 6 | the opening `/` |
| `unterminatedRegex(start:)` | §4.4 | the first `#` |
| `unterminatedBacktick(start:)` | §4.2 rule 12 | the opening backtick |
| `backslashInterpolation(position:)` | §4.3 rule 4, §5.3 | the `\` |
| `unrepresentableSlashParen(position:)` | `SlashFlip.toModeB` only, §5.3 | the `/` |
| `slashFormsComment(position:)` | §4.2, §5.4 | the operator's first scalar, or the `\` |

The first error in text order is thrown. Unknown words, Latin names and parse errors are not
lexer errors.

`KeywordTableError`: `notASwiftKeyword(EntryReference)`,
`conflictingKeywordEntries(first:second:)`, `duplicateYiddish(first:second:)` (§7.2).

---

## 10. What later waypoints get, and what they must still do

**W04 (B→C).** Mode C is written token by token from `ParsedModeB`: a `word` with a
`keywordSpelling` is written in English if it is a keyword use and in its Mode B text if it is a
name; a `poundKeyword` in English; every other token as its `output`. Then `#sourceLocation`
lines (from `range.start.line`) and the source map (`range` ↔ position in Mode C) follow. W04
must also handle what roles cannot see:
`Type`/`Protocol` in expression position (§8.5); `getter:`/`setter:` in `#selector`;
`#selector`, `#keyPath` and object literals' labels; attribute names (`@escaping`) and
`#if` condition names (`os(…)`, `canImport(…)`); availability arguments; implicit names
(`newValue`, `error`), which need their English spelling in Mode C. All of these are dictionary 5
or fallback material.

**W05 (fmt, bidi, verify).** The token stream is lossless and keeps every `marker` token with its
position, so `verify` can find misplaced markers and `fmt` can re-place them. Gaps for W05 in the
design doc's marker rule:
a line comment runs to the end of the line, so the line's closing PDI would be inside the comment;
lines inside a multi-line string or block comment cannot start with RLM (that would be string or
comment text); `#` and a following word must stay adjacent (an LRI goes before the `#`). B→C→B is
exact only for files whose keywords are all Yiddish and whose names are in stored form, so
`verify` should report Latin keyword spellings and non-stored-form keyword words.

**W06 (A↔B).** A→B must: report bare `/…/` regex literals (R1); rewrite a literal `/(` in string
text to `\u{2F}(` and report it (S0); backtick a name whose Yiddish is a reserved keyword's
Yiddish (`sharedYiddish`), which makes A→B→A inexact for that name unless B→A knows the backticks
were added.

---

## 11. Tasks folded in

- **0026** (other invisible characters): the lexer rejects every Default_Ignorable_Code_Point and
  Bidi_Control scalar in code except the five markers (§4.1) — the task's proposed default.
  Since D-0026, `Orthography.validateName` rejects the same set in names (W02.11, through a
  second predicate, so the locked W02.2 tests are unchanged).
- **0028** (״ inside a lower-case word): not needed for W03; the keyword table builds such words
  without trouble. Stays a W02 loader question.
- **0029** (canonical equivalence): every keyword-table lookup and every keyword match in the
  lexer compares scalars. `Lexicon.containsWord` (W02, locked) is unchanged.
- **0030** (real lexicon in `check.sh`): proposed check W03.7 (§7.3).

---

## 12. Decisions (for DECISIONS.md)

Each: what, alternatives, why.

1. **The lexer converts every whole-word occurrence of a keyword word; swift-syntax decides
   keyword vs name.** Alt: classify in the lexer. Why: §1 (Swift's own rules, closed lexer, W03.6,
   W05).
2. **Keyword uses vs names are read from swift-syntax's token kinds** (`identifier`/
   `dollarIdentifier` = name). Alt: a Gikh list of positions. Why: swift-syntax already remaps
   keywords to identifiers in name positions. **One position is an exception** (task 0197,
   D-0157; §8.3, §8.4): a label inside a compound name (`ב(אין:פֿאַר:)`, a
   `DeclNameArgumentSyntax.name`) is a name although swift-syntax keeps a reserved word there
   as a `keyword` token; it is told by its place in the tree, not by its token kind.
3. **Token model is lossless** (trivia, markers and comments are tokens; each token has source
   range and output range). Alt: strip trivia. Why: W04's source map, W05's verify.
4. **Positions in four units** (scalar offset, UTF-8 offset, line, scalar column). Alt: one unit.
   Why: W02 uses scalars, swift-syntax and compilers UTF-8.
5. **Every operator containing `/` is flipped, not just division.** Alt: division only. Why: `/`
   cannot be an operator scalar in Mode B once it starts key paths.
6. **Bare regex literals: R1** (§5.2), provisional, question for the user.
7. **Literal `/(` in string text: S0** (§5.3).
8. **Comment delimiters are not flipped.** Alt: flip `//` to `\\`. Why: comments are not code;
   the design doc flips slashes "in code".
9. **Compiled table = checked-in generated Swift file + check W03.7.** Alt: build-tool plugin;
   resource. Why: §7.3.
10. **The table's domain is a fixed list of 115 spellings in code; the Yiddish comes from the
    lexicon; compounds are built from words with the casing round trip; `keyword: true` selects
    the sense.** Alt: new lexicon fields for compounds; any `keyword: true` entry defines a row.
    Why: §7.2; no new format; compounds stay consistent with A→B's name conversion.
11. **Canonical and suggested tiers both feed the table; tier recorded per row.** Alt: canonical
    only. Why: translation never blocks; the design doc's "canonical" read as "the lexicon".
12. **Shared Yiddish between a keyword and another English word is reported, not an error.**
13. **Markers inside string text/comments/regex are kept as text; elsewhere a marker inside a
    token is an error; other invisible format characters in code are errors.** (0026's default.)
14. **The lexer accepts Swift's full identifier character set, does not normalize, and matches
    keywords by exact scalars.** Alt: Gikh's letters only; normalize first. Why: token boundaries
    must equal Swift's; `fmt` must lex unformatted input; 0029.
15. **Roles are syntactic, with ten roles** (the criterion's five plus `tupleLabel`, `module`,
    `macro`, `compilationCondition`, `other`) **and declaration/reference.** Alt: the five only.
    Why: W04 (conformance context, macros, `#if`) and W06 (labels vs tuple labels) need them.
16. **Single-name function parameters are `argumentLabel` declarations.**
17. **swift-syntax 604.0.0 pinned exactly, out of the public API.**
18. **New error families `ModeBError`, `KeywordTableError`.** Why: `GikhError` is switched over
    exhaustively by W02's locked tests.
19. **Excluded spellings** (§7.1): `_`, the `#file` family, attribute names, `#selector`'s
    `getter`/`setter`, availability arguments, underscored keywords.
20. **`#` + word with a marker between is an error** (Swift requires them adjacent).

## 13. Questions for the user

1. **Bare regex literals** (§5.2): R1 (Mode B uses only `#/…/#`; bare `/…/` in imported Swift is
   reported) or R2 (Swift's heuristics; some key-path lines would read as regexes)? R1 is in
   effect until you answer.
2. **Literal `/(` in strings** (§5.3): S0 (write `\u{2F}(`; nothing in string text ever changes)
   or S1 (Mode B `\(` means literal `/(`)? S0 is in effect.
3. **Which spellings are "all Swift keywords"** (§7.1): the 115 listed, with `_`, the `#file`
   family and attribute names left to dictionary 5? In particular: are attributes (`@escaping`,
   `@MainActor`) translated through dictionary 5?
4. **Compound keywords from words** (§7.2): `willSet` = (will)־(set), `Self` = ״(self),
   `#if` = #(if). Or do some compounds deserve their own single word?
5. **Words shared with a keyword** (§7.2 step 4): accept that an English word sharing a reserved
   keyword's Yiddish word must be backticked in Mode B, or forbid such sharing for reserved
   keywords?
6. **Task 0026**: forbid every default-ignorable and bidi-control character in names (the lexer
   already does so in code)?
7. **Suggested words in the compiled table** (§7.2): the design doc says "generated from the
   canonical lexicon"; suggested words are used where canonical has none. Confirm.
