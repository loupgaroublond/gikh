# `gikh fmt`, the bidi annotator, `gikh verify` and C→B (W05)

This document specifies the one official form of a `.gikh` file and the tools around it: `gikh fmt`
(which writes it), the bidi annotator (the part of `fmt` that places the invisible markers),
`gikh verify` (which checks a file is in that form and survives B→C→B byte for byte), C→B (Mode C
back to Mode B) and the check the build tools make before B→C. It builds on
[`mode-b-lexer.md`](mode-b-lexer.md) (cited as ML §N), [`b-to-c.md`](b-to-c.md) (BC §N) and
[`lexicon-format.md`](lexicon-format.md) (LF §N). The API is in `Sources/GikhCore/`
(`ModeBFormatter.swift`, `SpellingTable.swift`, `RepairingLexer.swift`, `CToB.swift`,
`Verify.swift`, `ModeBErrorMessages.swift`) and `Sources/gikh/FormatCommands.swift`; the tests
are planned in [`w05-test-plan.md`](w05-test-plan.md).

**Yiddish words in this document are placeholders**, chosen to show the rules. Invisible
characters are written as in ML: `⟨RLM⟩` U+200F, `⟨RLI⟩` U+2067, `⟨LRI⟩` U+2066, `⟨FSI⟩` U+2068,
`⟨PDI⟩` U+2069, `⟨U+XXXX⟩` any other scalar. `·` marks a trailing space where it matters.

**How the rules were checked.** Every rule and every expected output in this document and the
test plan was produced by a reference implementation built on the W03 code (outside the
repository): the formatter, verify, a B→C that reproduces all six W04 golden Mode C files byte for
byte, and C→B. Its fmt is idempotent on all 33 lexable `.gikh` fixtures of W03 and W04 and on
the W05 fixtures; B→C→B is byte-exact on all of them. The visual results quoted in §2.8 were
rendered with CoreText (the macOS text engine, which implements the Unicode bidi algorithm with
isolates), once with a fixed left-to-right paragraph (what GitHub, diffs and most terminals do)
and once with the paragraph direction taken from the first strong character (what an RTL-aware
editor such as TextEdit does).

---

## 1. Overview

```
            ┌────────────── gikh fmt ───────────────┐
.gikh text ─┤ 1 lex (markers inside tokens: error)  ├─► fmt form
            │ 2 spell code words (normalize, rewrite│
            │   recorded variants)                   │
            │ 3 drop every code marker; annotate     │
            └────────────────────────────────────────┘

fmt form ──B→C (W04)──► Mode C + source map ──C→B (§5)──► the same bytes   (W05.3)
```

`fmt` changes exactly three things and nothing else:

1. **Characters of code words**: normalization to the stored form (LF §2.2).
2. **Spellings of code words**: recorded variants become the official spelling (LF §3.5).
3. **Bidi markers in code**: every marker between code tokens is removed and the markers of the
   rule (§2) are placed.

It never changes whitespace, line ends, string text, comments, regex literals, numbers,
operators, punctuation, Latin text, ״ or `"`. It does not flip slashes (§3.4). Final forms are
part of step 2 (§3.5). It never writes two names of a file as one (§3.5a).

Two forms follow from this:

- **fmt form** = the output of `fmt` with the compiled spelling table (all three steps). What
  `gikh fmt` writes and what `gikh verify` requires.
- **build form** = the output of `fmt` with an empty spelling table (steps 1, 3 and
  normalization), in which every word also ends in its official last letter (§7.1, D-0158
  item 1). What `gikh transpile-for-build` (the build plugin), `gikh compile` and `gikh to-hybrid`
  require (§7). Every file in fmt form is in build form.

---

## 2. The official form: the bidi annotator

### 2.1 What the design rule leaves open, and the principle used

The design doc's rule (strategy 5): every line starts with RLM; indentation follows; the rest of
the line is wrapped in RLI…PDI; left-to-right runs in LRI…PDI; string literals in FSI…PDI;
markers only between tokens, never inside a name, a string's text or a comment.

It does not say what happens where a line cannot hold a marker: inside a multi-line string or
comment, and after a `//` comment, which runs to the end of the line (ML §10). The principle
used everywhere below: **a marker goes where the lexer reads it as a code marker (between code
tokens), and the result must display the same in an RTL-aware editor and in a fixed-LTR viewer**
(the reason the user chose strategy 5). The Unicode bidi algorithm (UAX #9) treats each line as
a paragraph and closes every isolate that is still open at the end of the paragraph (BD9, X6a,
X8); the rule relies on that in two places (§2.4).

### 2.2 Lines

A **line** is the text from a line start to the next line end (`\n`, `\r\n` or a lone `\r`,
ML §2), line end excluded. The empty text after the last line end is not a line: an empty file
has no lines, and a file ending in `\n` has as many lines as line ends.

The annotator works on the lexer's tokens with every `marker` token removed (the **bare
tokens**). Some tokens span line ends: a multi-line string's `stringText`, a block comment, a
multi-line regex literal. So a line is one of:

- a **code line**: it starts at the start of the file or right after a `newline` token **at
  string depth 0** (not inside any string literal, including an interpolation in one);
- a **continuation line**: it starts inside a token (a multi-line string, block comment or
  regex), or after a `newline` token inside an interpolation.

### 2.3 Markers, token by token

The annotator writes every bare token's text, in order, with markers added at these places and
no others. *Depth* is the number of string literals open around the token (0 in top-level code;
≥ 1 inside a string, including code inside an interpolation).

| # | Where | Writes |
|---|---|---|
| A1 | at the start of every code line | `⟨RLM⟩` |
| A2 | after A1, if the line's first token is `whitespace` | that whitespace (indentation) |
| A3 | before a token at depth 0 that is not `whitespace` or `newline`, when the line isolate is not open | `⟨RLI⟩` (the **line isolate** opens) |
| A4 | before a `newline` token, or before a `whitespace` token followed by a `newline` or by the end of the text, or at the end of the text — when the line isolate is open | `⟨PDI⟩` (it closes) |
| A5 | after a `lineComment` token, and after any token whose text contains a line end | nothing; the line isolate counts as closed (the paragraph ends inside or right after that token, which closes it) |
| B1 | before every `stringOpen` (at any depth), after A3 | `⟨FSI⟩` |
| B2 | after every `stringClose` | `⟨PDI⟩` |
| C1 | around every `word` that is a **left-to-right word** (§2.5), at any depth, after A3 | `⟨LRI⟩` before, `⟨PDI⟩` after |
| C2 | as C1, but when the word follows a `#` or `@` punctuation token directly (no whitespace) | `⟨LRI⟩` before the `#`/`@`, `⟨PDI⟩` after the word |
| C3 | around every `regex` token, after A3 | `⟨LRI⟩` before, `⟨PDI⟩` after |

Nothing else gets a marker: numbers, operators, punctuation, Yiddish words, `$0`, comments
(other than A3 before them), whitespace inside a line.

In words: **a code line is `⟨RLM⟩` + indentation + `⟨RLI⟩` + its code + `⟨PDI⟩` + trailing
whitespace + line end**, with `⟨FSI⟩…⟨PDI⟩` around each string literal and `⟨LRI⟩…⟨PDI⟩` around
each Latin word and each regex literal; the closing `⟨PDI⟩` is left out when the line ends in a
`//` comment or inside a multi-line token; a blank line is `⟨RLM⟩` alone; on a continuation line
nothing is written before the multi-line token ends, and code after it is wrapped in
`⟨RLI⟩…⟨PDI⟩` (A3/A4) without an `⟨RLM⟩`.

### 2.4 Every kind of line

| Line kind | fmt form | Why |
|---|---|---|
| code | `⟨RLM⟩    ⟨RLI⟩בייטל איקס: ״צאל⟨PDI⟩` | the rule |
| first line | as any other line | no special case |
| blank (empty) | `⟨RLM⟩` | rule 1, "every line starts with RLM"; it also makes the line RTL in an RTL editor, so typing on it starts at the right |
| whitespace only | `⟨RLM⟩` + the whitespace | rule 2; nothing to wrap |
| tab indentation | `⟨RLM⟩⟨U+0009⟩⟨RLI⟩…` | indentation is copied, tabs and spaces alike |
| trailing whitespace | `⟨RLM⟩⟨RLI⟩לאז א = 1⟨PDI⟩···` | whitespace is never changed; the PDI goes after the last non-whitespace token, so trailing whitespace stays outside the isolate (UAX #9 L1 resets it to the paragraph level anyway) |
| `//` comment only | `⟨RLM⟩    ⟨RLI⟩// הערה` | RLI before the comment is between tokens; a PDI after it would be comment text, so the isolate is closed by the end of the paragraph (A5) |
| code then `//` comment | `⟨RLM⟩⟨RLI⟩לאז א = 1 // הערה` | the comment stays inside the line isolate; see §2.8 for why the PDI is not put before the comment |
| doc comment `///` | as a `//` comment | it is one |
| block comment on one line | `⟨RLM⟩⟨RLI⟩לאז א = 1 /* הערה */⟨PDI⟩` | the PDI after `*/` is between tokens |
| block comment over several lines | first line `⟨RLM⟩⟨RLI⟩/* א`; middle lines unchanged; last line `   ב */ ⟨RLI⟩לאז ב = 2⟨PDI⟩` (or just `   ב */`) | rule 6: nothing inside a comment; code after `*/` gets its own isolate |
| single-line string | `⟨RLM⟩⟨RLI⟩לאז א = ⟨FSI⟩"שלום"⟨PDI⟩⟨PDI⟩` | rule 5; the string's PDI, then the line's |
| raw string | `⟨FSI⟩#"רוי "ציטאט" /#(ב)"#⟨PDI⟩` | FSI before the first `#`, PDI after the last `#` |
| interpolation | `⟨FSI⟩"Hello, /(⟨LRI⟩name⟨PDI⟩)!"⟨PDI⟩`; a nested string gets its own FSI…PDI | code inside an interpolation is code (ML §4.3): Latin words get LRI (C1) and strings FSI (B1); line markers (A) never go inside a string |
| multi-line string | opening line `⟨RLM⟩⟨RLI⟩לאז ט = ⟨FSI⟩"""`; lines inside unchanged; closing line `    """⟨PDI⟩`, or `    """⟨PDI⟩⟨RLI⟩)⟨PDI⟩` when code follows | any marker inside would become part of the string's value (and one before the closing `"""` would break Swift's indentation rule); the FSI and the line isolate of the opening line are closed by the end of that paragraph, the PDI after the closing `"""` is unmatched in its paragraph and has no effect (UAX #9 X6a) but keeps "FSI…PDI around every string literal" literal and symmetric |
| line inside a multi-line string or comment | copied exactly, no marker | rule 6. An RTL editor takes the line's direction from its first strong letter (RTL for Yiddish text); a fixed-LTR viewer shows it as plain text. Nothing can be done without changing the string's value |
| left-to-right run | `⟨LRI⟩Locale⟨PDI⟩(״קענונג: קאד)` | §2.5 |
| numbers | `1_000 + 0x1F + 1.5e3`, `0..<3`, `א.0`: no markers | §2.6 |
| regex literal | `⟨LRI⟩#/[a-z]+/#⟨PDI⟩`, multi-line: `⟨LRI⟩#/` … `/#⟨PDI⟩` | §2.7 |
| `#if` lines | `⟨RLM⟩⟨RLI⟩#אױב טעסט⟨PDI⟩`; Latin `⟨LRI⟩#if⟨PDI⟩ ⟨LRI⟩os⟨PDI⟩(⟨LRI⟩macOS⟨PDI⟩)` | the markers before `#` are between tokens; Mode C has none, so the directive still begins its line for the compiler (W04 type-checked this form) |
| attributes | `@״צושטאנד` no markers; `⟨LRI⟩@objc⟨PDI⟩` | C2 |
| backticked names | `` `שטאנדארט` `` no markers; `` ⟨LRI⟩`class`⟨PDI⟩ `` | a backticked word is one word token |
| `$` names | `$0` none; `⟨LRI⟩$foo⟨PDI⟩` | `$0` has no letter |
| CR LF, lone CR | `⟨RLM⟩⟨RLI⟩לאז א = 1⟨PDI⟩⟨U+000D⟩` + LF | line ends are copied; A4 goes before the whole line end |
| final newline | kept if present, not added if absent | whitespace and line ends are never changed |
| UTF-8 BOM | not accepted: U+FEFF is a forbidden invisible character in code (ML §4.1), so `fmt` reports it at 1:1 and writes nothing | the design forbids invisible characters; LF §1 already says files have no BOM |
| empty file | empty | it has no lines |
| markers typed inside string text or a comment | kept exactly, as text | ML §4.1, B10; rule 6 forbids `fmt` placing them there, and removing them would change a string's value |

### 2.5 Left-to-right runs

**Decision: a left-to-right run is one `word` token that contains a left-to-right letter, together
with a `#` or `@` written directly before it.** A **left-to-right letter** is a scalar whose
Unicode property Alphabetic is true and that is not in a right-to-left script range:
U+0590–U+08FF, U+FB1D–U+FDFF, U+FE70–U+FEFF, U+10800–U+10FFF, U+1E800–U+1EFFF. (This is Bidi_Class
L for letters, without a bidi table, which Swift's standard library does not expose.) So Latin,
Greek and Cyrillic words are runs; Hebrew words, `_`, digits and `$0` are not; a word mixing
Hebrew and Latin is.

So `Foo.bar(baz)` is three runs: `⟨LRI⟩Foo⟨PDI⟩.⟨LRI⟩bar⟨PDI⟩(⟨LRI⟩baz⟨PDI⟩)`. The alternative,
one isolate around the whole `Foo.bar(baz)`, was rejected:

- Per word, the line's structure reads right to left like the Yiddish code around it (the
  rendered order is `(baz)bar.Foo`, read from the right: `Foo` `.` `bar` `(` `baz` `)`, the same
  reading order as `״א.ב(ג)`), and each English name is one unbroken island. One isolate around
  the expression turns it into an English sentence inside a Yiddish line (`Foo.bar(baz)`, read
  left to right), and the same tokens read in a different order depending on how many English
  names happen to be next to each other.
- Without any isolate the bidi algorithm already groups `Foo.bar(baz)` as an LTR run (neutrals
  between two L letters become L), so a whole-expression isolate would add markers without
  changing the display. Per-word isolates are the only choice that changes it.
- Per word is also the simplest rule to state and test: one token, one decision.

`#` and `@` join the run because the lexer forbids a marker between `#` and the word after it
(ML §4.1: `#⟨LRI⟩word` is a marker inside a token), and `@` is treated the same so that
`⟨LRI⟩@objc⟨PDI⟩` and `⟨LRI⟩#selector⟨PDI⟩` look alike. A Yiddish attribute (`@״צושטאנד`) gets no
marker.

### 2.6 Numbers

**Decision: numbers are never wrapped**, including hexadecimal and exponent forms that contain
Latin letters. The design doc says left-to-right runs "only appear in Mode B while something is
still untranslated"; numbers are never translated. The bidi algorithm already shows each number
as one left-to-right unit (`0x1F`, `1.5e3`, `1_000` render intact). Known display property:
two numbers joined by `+` or `-` **without spaces** (`1+2`) form one number-like run (UAX #9 W4)
and display left to right, so an RTL reader meets `2` first; with spaces (`1 + 2`) the
expression reads right to left like the rest of the line. Wrapping every number in LRI would fix
that at the cost of two markers per number; left as a question for the user (§12, Q3).

### 2.7 Regex literals

**Decision: every regex literal is a left-to-right run** (LRI before its first `#`, PDI after
its last `#`), whether or not it contains a Latin letter. Regex syntax is defined left to right
(the design doc's reason for keeping regexes exactly as they are), and without the isolate an
RTL line scrambles it: `#/[a-z]+/#` renders as `#/+[a-z]/#` (verified, §2.8). The markers are
outside the literal, so "kept exactly as they are, delimiters and contents alike" holds.

### 2.8 The comment PDI, verified

For a line that ends in a `//` comment, two placements were possible: `⟨RLI⟩code⟨PDI⟩ // comment`
(the isolate closed before the comment) or `⟨RLI⟩code // comment` (the isolate closed by the end
of the paragraph). Rendered with CoreText, left to right as they appear on screen:

| Stored | Fixed-LTR viewer | RTL editor |
|---|---|---|
| `⟨RLM⟩    ⟨RLI⟩בייטל ב = 1⟨PDI⟩ // TODO: תיקון` | `    1 = ב לטייב // TODO: ןוקית` (code on the left, comment on the right: wrong for a right-to-left reader) | `ןוקית :TODO // 1 = ב לטייב    ` |
| `⟨RLM⟩    ⟨RLI⟩בייטל ב = 1 // TODO: תיקון` | `    ןוקית :TODO // 1 = ב לטייב` | `ןוקית :TODO // 1 = ב לטייב    ` |
| `⟨RLM⟩    // MARK: - חלק` (no RLI) | `    // MARK: - קלח` | `קלח - :MARK //    ` |
| `⟨RLM⟩    ⟨RLI⟩// MARK: - חלק` | `    קלח - :MARK //` | `קלח - :MARK //    ` |

Only the forms chosen (rows 2 and 4) give the same reading order in both viewers, which is what
strategy 5 is for. Comments with English text (`MARK:`, `TODO:`, which the design keeps in
English) are where it matters.

Other renderings, all as intended (fixed-LTR viewer; the RTL editor gives the same order,
right-aligned):

| Stored | Fixed-LTR viewer |
|---|---|
| `⟨RLM⟩    ⟨RLI⟩לאז ארט = ⟨LRI⟩Locale⟨PDI⟩(״קענונג: קאד)⟨PDI⟩` | `    (דאק :גנונעק״)Locale = טרא זאל` |
| `⟨RLM⟩⟨RLI⟩לאז א = ⟨LRI⟩Foo⟨PDI⟩.⟨LRI⟩bar⟨PDI⟩(⟨LRI⟩baz⟨PDI⟩)⟨PDI⟩` | `(baz)bar.Foo = א זאל` |
| `⟨RLM⟩⟨RLI⟩דרוקן(⟨FSI⟩"Hello, /(⟨LRI⟩name⟨PDI⟩)!"⟨PDI⟩)⟨PDI⟩` | `("Hello, /(name)!")ןקורד` (without FSI: `("!(ןעמאנ)/ ,Hello")ןקורד`) |
| `⟨RLM⟩⟨RLI⟩לאז מוסטער = ⟨LRI⟩#/[a-z]+/#⟨PDI⟩⟨PDI⟩` | `#/[a-z]+/# = רעטסומ זאל` (without LRI: `#/+[a-z]/# = רעטסומ זאל`) |
| `⟨RLM⟩⟨RLI⟩לאז ט = ⟨FSI⟩"""` | `""" = ט זאל` |
| `⟨RLM⟩⟨RLI⟩⟨LRI⟩#selector⟨PDI⟩(⟨LRI⟩foo⟨PDI⟩)⟨PDI⟩` | `(foo)#selector` |

Known limits (no marker can be placed): a line inside a multi-line string or comment, and the
closing line of a multi-line string followed by code (`    """⟨PDI⟩⟨RLI⟩)⟨PDI⟩` renders
`    """(` in both viewers, because nothing strong precedes the isolate on that line). Putting an
RLM after the closing `"""` was tried: it helps the RTL editor and makes the fixed-LTR view of
`   ב */ ⟨RLM⟩⟨RLI⟩…` worse, so it is not done.

### 2.9 The annotator in terms of the W03 tokens

The annotator lexes with `ModeBLexer(keywords: <an empty table>)`: markers do not depend on which
words are keywords, and with an empty table every `#` + word is `punctuation` + `word`, so the
token structure does not change when a spelling is rewritten (`#אויב` → `#אױב` would otherwise
turn two tokens into one `poundKeyword`). Algorithm (state: `atLineStart = true`,
`isolateOpen = false`, `depth = 0`):

```
for each bare token t, index k:
  if depth == 0 and atLineStart:
      write RLM; atLineStart = false
      if t is whitespace: write t; continue                          (A1, A2)
  switch t.kind:
  newline:     if depth == 0 and isolateOpen: write PDI              (A4)
               isolateOpen = false; write t
               if depth == 0: atLineStart = true
  whitespace:  if depth == 0 and isolateOpen and (next is newline or none): write PDI; isolateOpen = false
               write t
  stringOpen:  open(); write FSI, t; depth += 1                      (B1)
  stringClose: write t, PDI; depth -= 1                              (B2)
  punctuation `#` or `@` followed directly by a left-to-right word w:
               open(); write LRI, t, w, PDI; skip w                  (C2)
  word, left-to-right: open(); write LRI, t, PDI                     (C1)
  lineComment: open(); write t; isolateOpen = false                  (A5)
  regex:       open(); write LRI, t, PDI; if t has a line end: isolateOpen = false   (C3, A5)
  stringText, interpolationOpen, interpolationClose:
               write t; if t has a line end: isolateOpen = false     (A5)
  otherwise:   open(); write t; if t has a line end: isolateOpen = false
at the end:   if depth == 0 and isolateOpen: write PDI               (A4)

open():  if depth == 0 and not isolateOpen: write RLI; isolateOpen = true    (A3)
```

---

## 3. `fmt`'s other steps, and their order

`ModeBFormatter.format(text, spellings:)`:

1. **Lex** with the empty table (§2.9). Every lexer error is thrown, including
   `markerInsideToken` (§4).
2. **Spell every `word` token** (names, keyword words, backticked words, the word after `#`, in
   any code, interpolations included): `Orthography.normalize`, then the spelling table on each
   Yiddish word of the result (`HebrewText.wordRanges`, LF §2.4: words are split at maqaf, `_`,
   digits, Latin and a leading ״), comparing exact scalars. Nothing else is spelled: not string
   text, comments, regex literals.
3. **Annotate** the bare tokens (§2.9) and return the text, plus the list of spelling changes
   with their input positions.

### 3.1 Normalization only in code

**Decision: string text, comments and regex literals are never normalized.** The design doc
(Orthography): "The text inside string literals and comments is never touched." Normalizing a
string would change the program: `"⟨U+FB2E⟩"` and `"א⟨U+05B7⟩"` compare equal with Swift's `==`
(canonical equivalence), but their `unicodeScalars`, `utf8.count` and file output differ, so the
program's behaviour changes. Names are different: the design requires the stored form for them
(spelling rule 4, the Y3 rules of LF §6.2), because Swift compares identifiers byte for byte.
`verify` reports presentation forms only in code (§6).

### 3.2 Spelling variants

Rewritten inside names word by word (`ווייט־װערט` → `ווייט־ווערט`) and inside backticks.

**A keyword's word is never created (D-0045, task 0085).** `gikh fmt` runs
`ModeBFormatter.format(text, spellings:, keywords:)` with the compiled keyword table: a Yiddish
word whose official spelling equals (exact scalars) a keyword row's Yiddish word
(`KeywordRow.yiddish`) is left as written, because rewriting it could turn a name into a keyword
(`פֿונקציע שאפן()` would become `init`) or a reference into `false` or `nil`. Unless its token is
backticked, each such word is listed in `FormattedModeB.keywordVariants` (position of its first
scalar, the keyword's English word, the message of §6.2) and `verify` reports it; in backticks it
is a name: neither rewritten nor reported. Every other variant is rewritten as above (inside
backticks too). So a keyword typed in another spelling (`װעקסל` for `וועקסל` in the placeholder table of the W05
fixtures, where the two-letter spelling is the official one) is no longer fixed
silently: the programmer is told and writes the exact spelling.

**One exception: the two-letter spelling of a keyword's ligatures is rewritten (D-0141, D-0152
item 3, task 0186).** When the variant is the official word with one or more of its ligatures
written as two letters (`אויב` for `אױב`, `וואַרטן` for `װאַרטן`; exactly: the variant differs
from the official word, and writing its digraphs as ligatures gives the official word: וו → װ,
וי → ױ, יי → ײ, ייַ → ײַ, greedily from the left, a letter with a point never the first half of
a pair), `fmt` rewrites it like any other variant, inside backticks too, records a
`spellingVariant` change and lists no keyword variant; `verify` reports it with the ordinary
message `non-official spelling "<v>"; the official spelling is "<o>"`. The official spelling
of every Gikh word writes the ligature and the keyboard types only the ligature, so the
two-letter spelling is never a different name on purpose. The same holds after `#`: a name
that is a `#` keyword's name in two letters (`#אויב`, `#ענדאויב`) is rewritten. The other
direction (a ligature where the official word has two letters) is not this case and stays
reported. The table-only overload
`format(text, spellings:)` keeps rewriting every variant (the build-form check and C→B use it
with the empty table `SpellingTable.none`, where the two overloads agree). Never inside string
text or comments.

**Nor a `#` keyword (D-0049, task 0088).** A `#` keyword's row holds `#` and its name
(`#פֿאַראַן`, `#קאָליר־ליטעראַל`), so the word rule above never sees it. The name is the `word` token
written directly after a `#` token (maqaf-joined words are one token; `#` + space + word and `#`
+ a backticked word are not `#` keywords and follow the ordinary rules). If `#` + the name with
every recorded variant rewritten (and normalized) is exactly a `#` row's Yiddish text, and `#` +
the name as written is not, the **whole** name stays as written (no word of it is rewritten or
normalized, no change is recorded) and one keyword variant is listed: `variant` = `#` + the name
as written, `official` and the keyword = the row's Yiddish and English texts (both with `#`),
position = the `#`, the message of §6.2. `#פאראן` stays, with `"#פאראן" is a spelling variant of
the keyword "#פֿאַראַן" (#available); …`; so do `#קאליר־ליטעראל` and `#קאליר־ליטעראַל` (only one
word a variant). Any other name after `#` (a macro's name, a name only part of which matches) is
spelled word by word as before. **Order:** the `#` rule is checked first, on the whole token; if
it does not apply, the token is spelled word by word with the D-0045 rule (so a name after `#`
that is a variant of a non-`#` keyword's word still stays as written and is listed). A→B applies
the same rule to the names it writes after `#` (a translated macro name whose official spelling
would make a `#` keyword's text is a keyword collision and stays English, AB D-0051 item 1).
The table comes from the lexicon, compiled into the binary (§9), first spelling wins in
`Lexicon.entries` order (the rule `VariantRewriter` already follows). Comparison is by exact
scalars, after normalization (task 0052's concern does not arise: the new code never uses
`String ==`).

### 3.3 Existing markers

All markers in code are dropped and placed again: `fmt`'s output depends only on the bare tokens.
Markers inside string text, comments and regex literals are text and are kept. So the question
"how does `verify` tell a misplaced marker from string text" has a mechanical answer: the lexer's
token kinds. A marker the lexer reads as a `marker` token (code) is subject to the rule; a marker
inside a `stringText`, comment or `regex` token is text and is never reported.

### 3.4 Slashes

**Decision: `fmt` does not flip slashes.** The design doc lists "flips slashes" among `fmt`'s
steps, but `fmt`'s input and output are both Mode B, where slashes are already flipped. Flipping
happens where text enters Mode B: A→B (W06) and C→B (§5). A `\(` typed into a string of
a `.gikh` file is the literal text `/(` (D-0144 item 6, ML §5.3; until task 0189 it was the lexer
error `backslashInterpolation`); `fmt` leaves it as it is, like all string text.

### 3.5 Final forms

**`fmt` applies final forms** (the user's ruling A5, D-0144 item 1; task 0189. It reverses the
earlier decision, D-0035 item 3, that `fmt` leaves them alone). In step 2, after the variant
lookup of §3.2, each Yiddish word of a `word` token (`HebrewText.wordRanges`: words end at a
maqaf, `_`, a digit, a leading ״ and the ends of the name) is treated so:

1. A word that is a recorded variant is rewritten to its official spelling (§3.2), as before.
2. Otherwise, if the word has two letters or more and its last scalar is a bare כ מ נ פ צ, that
   letter takes its final form (`נעצ` → `נעץ`, `אב״מ` → `אב״ם`). A last letter that carries a
   point (פּ, פֿ, כּ) has no final form and stays. **A word of one letter stays as it is**
   (D-0156 item 1: a lone מ is the letter itself); this is decided word by word, so `״מ` and
   `מ־1` keep their letter too.
3. Unless the word is the official spelling of an entry marked `non-final: true` (LF §3). The
   spelling table carries what is needed (§9): for such an entry it has the row (the entry's last
   word typed with a final letter → that word as the entry spells it). So `קמ` stays, and `קם`
   typed for it is rewritten to `קמ` by rule 1. If the final form of the typed word is itself a
   recorded variant, the word goes to that variant's official spelling.

Only the last letter is touched: a final letter typed in the middle of a word is left for
`verify`'s reader to see (no ruling asks for more). A keyword's word typed with a non-final last
letter (`אינ` for `אין`) is rewritten like any other word, as the two-letter spelling of a ligature
is (D-0152 item 3), also after a `#`; the exception of D-0045 stays for recorded variants.

Each rewrite is a `FormatChange` of kind `spellingVariant(variant:official:)` at the word's first
scalar, and `verify` reports it with that kind's message (§6.2).

`SpellingTable.none` gives no word a final form, and C→B, which formats with it, gives back
exactly the names of the Mode C file. Every other table, `SpellingTable(rows: [])` included,
applies the default. **The build does not repair a last letter, it refuses it** (§7.1, D-0158
item 1, which replaces the choice of task 0189 that final forms are no part of the build form):
otherwise the build would keep `נעצ` and `נעץ` apart as two names and `fmt` would make them one.

### 3.5a `fmt` never joins two names (D-0158 item 2)

Putting a file in official form can write two names alike that differ in the input: by a final
form (`בלאנ`, `בלאן`), a removed invisible character (§4.1), a presentation form, mark order or a
recorded variant. `ModeBFormatter.format(_:spellings:keywords:)` lists each such group in
`FormattedModeB.joinedNames` (`JoinedNames`: the official spelling, and one `Place` per different
spelling with its position in the input). When the list is not empty, `gikh fmt` writes nothing
for that file, prints one line per place on standard error,

```
<file>:<line>:<column>: error: formatting would join two names: "בלאנ" and "בלאן" (2:6) would both be written "בלאן"; the file is left as it is
```

(an invisible character in a name is shown as `<U+200B>`; a place in another file of the call is
shown as `(<file>:<line>:<column>)`), and exits 1. **The files of one `gikh fmt` call are one
program** (D-0160 item 3): every file is formatted before any is written, the names of all of
them are compared together (`ModeBFormatter.joinedNames(in:)`), and if there is one such group
anywhere, **no file of the call is written**, not even one that holds neither spelling or is
only unformatted. One more line then says so
(`gikh: fmt: no file was changed: the files of one call are formatted together or not at all`).
`gikh fmt -` writes nothing to standard output. `to-yiddish` and
`to-english` of a Mode B file, which format on their way, print the same lines, write no output
for that file and exit 1. The person decides which name is meant and types it so.

What counts as two names (the decision names no rule; this one is the implementer's, for
`DECISIONS.md`):

- A name is a whole `word` token, compared by exact scalars without its backticks, anywhere in
  the file. Scopes are not looked at: two local names of two functions count.
- Two spellings that come out alike are two names when **both are declared** (a variable,
  function, type, case, parameter, argument label, generic parameter …: the occurrences
  `ModeBParser` reads as declarations in the formatted text), in one file or in two files of the
  call; or when **both are spellings the build accepts** (they differ by a recorded variant only,
  §7), wherever they stand in the files of the call, since a program that builds today may hold
  both. A statement label and the name in an `import` are not declarations for this rule (a
  label joined with another is refused by Swift afterwards).
- A spelling that is only used, never declared, and that the build refuses as written (an
  invisible character inside it, a last letter not in final form, a presentation form) is the
  same name typed carelessly. It is put right as before. So a file that declares `אבגד` once and
  uses it with a pasted U+200B in one place is formatted, with the removal line of §4.1.
- A word that comes out as a keyword's word outside backticks (alone, or with the `#` directly
  before it) is never counted: `אינ` beside `אין` is the keyword typed two ways (D-0152 item 3).

Limits: files formatted in separate calls are not seen together. `gikh fmt main.gikh` alone
rewrites a recorded variant in it even when another file of the target declares the variant and
the official spelling as two names; give `fmt` the directory. Files of two unrelated programs
given in one call are treated as one program. `format(_:spellings:)` without a keyword table
lists nothing. A name spelled like a keyword without its final letter (`אינ`) is made the keyword
by `fmt` (the fourth point above); as a variable's name the file then no longer parses, and the
name must be renamed or put in backticks by hand: nothing tells the person so but the compiler.

### 3.6 ״ and `"`

`fmt` never changes either (W05.5). ״ (U+05F4) is a word scalar (ML §3.2) and `"` a string
delimiter; no step rewrites one into the other: normalization touches only presentation forms and
mark order, the spelling table holds only Hebrew-script words (Y3v), and the annotator only adds
markers.

### 3.7 Idempotence (W05.1)

Claim: `format(format(x).text).text == format(x).text`, byte for byte, for every `x` that
`format` accepts.

1. **The annotator's output lexes to the same bare tokens.** Every marker it writes stands
   between two code tokens, at a token boundary of the bare text; a marker there is never "inside
   a token" (the scalar after it does not continue the token before it, because tokens are
   maximal: after a word comes no word scalar or `$`; after a closing delimiter no extra `#`;
   C2 puts the LRI *before* `#`; nothing is written after a number except at a line end) and
   never inside string text, a comment or a regex (A–C write only in code). So lexing
   `annotate(b)` gives the tokens of `b` plus marker tokens.
2. **Spelling is idempotent.** `normalize` is idempotent (W02.1). An official spelling is never
   a variant (LF §6.4 `variantConflict`) and is in stored form (Y2), so the second pass changes no
   word.
3. **The annotator depends only on the bare tokens.** So
   `format(format(x)) = annotate(bare(spell(format(x)))) = annotate(bare(spell(x))) = format(x)`.

The reference implementation confirms it on 33 lexable W03/W04 fixtures and all W05 inputs.

---

## 4. Reading unformatted or damaged input (task 0043)

### 4.1 What `fmt` does with a marker inside a token

**`fmt` deletes an invisible format character that stands inside a name, says so, and goes on**
(the user's ruling E1, D-0146 item 1: "let's just lint those out, no need to be strict"; task
0189. It reverses D-0035 item 4, "reject and name its position").

- *Which characters:* the five markers, and every character the lexer forbids in code (ML §4.1:
  Default_Ignorable_Code_Point or Bidi_Control; U+200B–U+200E, U+202A–U+202E, U+2060–U+206F,
  U+061C, U+00AD, U+FEFF among them).
- *Inside a name:* in a `word` token (a name, a keyword's word, a `$`-word, the word after `#`)
  with a scalar of the same word on each side of it, several in a row included; or anywhere
  between the backticks of a backticked word.
- *What happens:* `ModeBFormatter.format` lexes with `ModeBLexerCore(repairingNames: true)`, which
  records such scalars instead of throwing, deletes them, and lexes the rest again. The result is
  byte for byte `fmt` of the text without them. They are listed in `FormattedModeB.removed`
  (`RemovedMarker`, positions in the input), and positions of changes and keyword variants refer
  to the input too. The CLI prints one line per character on standard error (once each, also
  for the word after `#`, which the lexer reads twice),
  `<file>:<line>:<column>: warning: removed the invisible character U+2066 (LRI) from inside a name`
  (the name in brackets only for the five markers), and the exit status stays 0. `gikh fmt -`,
  `to-yiddish` on a Mode B file and `to-english` print the same lines.
- *Anywhere else* it is the error it was, reported and not repaired: at the edge of a name or
  between tokens (`forbiddenCharacter`; a marker between tokens is simply re-placed), inside a
  number or an operator, in `#⟨LRI⟩word` (`markerInsideToken`). So is a BOM, and an unterminated
  literal. No ruling asks for more than names.
- *`verify`* reports the character as before (`markerInsideToken`, or `cannot be read:` for a
  forbidden character) and fails. *The build form is strict:* with `SpellingTable.none` nothing
  is deleted and the error is thrown, so `BuildForm.firstDifference`, `transpile-for-build` and
  `compile` refuse the file as before.
- *When deleting would join two names* (the name with the character and the name without it are
  both declared, in the files of the call), nothing is deleted and no file is written: §3.5a.

### 4.2 The repairing lexer (new API, for `verify`)

`verify` must name every misplaced marker, not only the first. The lexer throws at the first
error, so a new entry point lexes past markers inside tokens:

```swift
extension ModeBLexer {
    public func lexRemovingMarkersInsideTokens(_ text: String) throws(ModeBError) -> RepairedLexing
}
public struct RepairedLexing: Sendable {
    public let lexed: LexedModeB             // the text with those markers removed, lexed
    public let removed: [RemovedMarker]       // each removed marker and its position in `text`
    public func inputPosition(of position: TextPosition) -> TextPosition   // lexed.source → text
}
```

It is built on the public `lex` and needs **no change to `ModeBLexerCore`**: call `lex`; on
`markerInsideToken(marker, position)`, remove that one scalar (it is the first marker inside a
token in text order, by ML §4.1), record it with its position in the original text (kept by an
array from current offsets to original offsets), and lex again; any other error is rethrown with
its position mapped back to the original text. Each round removes one scalar, so it ends after at
most (number of markers + 1) lexes. Cost O(n·k) for k misplaced markers; k is small in practice,
and a `.repair` mode in `ModeBLexerCore` (record instead of throw in `follows` and the backtick
scan) is the optimization if it ever matters.

Removing the marker is the right reading: by ML §4.1's definition such a marker is one whose
deletion joins the scalars around it, and the reader, who cannot see it, sees them joined.

---

## 5. C→B and the round trip (W05.3)

### 5.1 What Mode C has lost

B→C (BC §3) keeps every token's text except:

| Lost in Mode C | How C→B gets it back |
|---|---|
| bidi markers in code | the annotator places them again (fmt form is required, §6) |
| keyword words (written in English) | dictionary 1 (the keyword table), by the token's role in Mode C (§5.3) |
| `Type`/`Protocol` after a dot (BC §3.4) | dictionary 1, by role (§5.3) |
| module names (`״פרוב־יסוד` → `_פרוב_יסוד`) | **the source map** (§5.2) |
| fallback names (`גוף` → `body`) | **the source map** (§5.2) |
| slashes (flipped) | `SlashFlip.toModeB` (ML §5.4) |
| the `#sourceLocation` header line | dropped; it must equal `BToC.sourceLocationDirective(gikhPath: map.gikhPath)` |

### 5.2 Why the source map, and only for two kinds

`ModuleName.compiled` maps ״, ־ and ׳ all to `_` and keeps `_`: it is not injective
(`״פרוב־יסוד`, `״פרוב_יסוד`, `_פרוב־יסוד` all compile to `_פרוב_יסוד`). No rule on the Mode C
text can choose. A module table (every target name of the project and of ביבליאטעק) would need
the package graph and would still be ambiguous for two targets whose names differ only in those
three scalars. The `.gikhmap` that B→C already writes next to every Mode C file records, for each
`module` entry, the Mode B text. Fallbacks are in the same position: reversing the fallback table
is ambiguous when two entries for one protocol share an English member, and W07 adds more such
rewrites (dictionary 5 macros, selectors, `#Predicate` arguments).

**Decision: C→B takes the Mode C text, its source map and the keyword table. From the map it
uses exactly the entries of kind `module` and `fallback`: the token at (`swiftLine`,
`swiftColumn`) must have the text `swiftText`, and is written as `gikhText`.** Everything else is
derived. Consequences:

- C→B works only on Mode C that B→C wrote (with its map). That is the only Mode C there is:
  Mode C is generated into `.build/`, never written by people.
- **W07 must record every rewrite of a name into English as a `fallback` entry** (or add its new
  kind to C→B's list), or C→B cannot undo it.
- The round trip still tests what it is for: that markers, keywords, `Type`/`Protocol`, slashes,
  names, whitespace, line ends, strings, comments and regexes survive B→C. Using the map's
  `gikhText` for every token would make B→C→B a tautology; C→B ignores the other entries (a test
  gives it a map holding only `module` and `fallback` entries and expects the same result).

### 5.3 The algorithm

`CToB.transpile(modeC, sourceMap:, keywords:)`:

1. The first line (up to the first `\n`) must equal
   `BToC.sourceLocationDirective(gikhPath: sourceMap.gikhPath)`, else `CToBError.headerMismatch`.
   The rest is the **body**.
2. `SlashFlip.toModeB(body)` (errors → `CToBError.slashes`). It maps scalars one to one, so
   offsets in the body are offsets in the result.
3. Parse the whole Mode C text with swift-syntax (internally, as `ModeBRoles` does). For each
   token on line ≥ 2, at Mode C line `L` and UTF-8 column `K`:
   1. if a `module` or `fallback` entry has (`swiftLine`, `swiftColumn`) = (`L`, `K`): the token's
      text must equal `swiftText` (else `CToBError.sourceMapMismatch(entry)`); replace it with
      `gikhText`;
   2. else if the token is a keyword token (swift-syntax `TokenKind.keyword(_)`, or a `#` keyword
      token: `poundIf`, `poundElse`, `poundElseif`, `poundEndif`, `poundAvailable`,
      `poundUnavailable`, `poundSourceLocation`) and its text is the `english` of a row of the
      table: replace it with that row's `yiddish`; **or** the token is a `pound` (`#`) with no
      trivia between it and the identifier or keyword token after it, and `#` + that token's text
      is the `english` of a row: replace both with the row's `yiddish`. (Implementation note:
      swift-syntax 604 reads `#selector`, `#keyPath`, `#colorLiteral`, `#fileLiteral` and
      `#imageLiteral` as a `pound` token and an identifier, a macro expansion, not as one keyword
      token. Without this rule a Yiddish `#סעלעקטאָר` in Mode B comes back as `#selector`, and
      §5.4's argument for step 3.2 fails for those five rows of the real table. With it, a
      `#selector` typed in Latin comes back in Yiddish, which is the "keyword typed in Latin"
      row of the table below);
   3. else if the token is an identifier `Type` or `Protocol` that is the `declName` of a member
      access expression (the reverse of BC §3.4): replace it with the table's `yiddish` for that
      spelling; **or** the token is an identifier that is the `detail` of a declaration
      modifier (`DeclModifierDetailSyntax`: the `set` of `private(set)`, the `unsafe` of
      `nonisolated(unsafe)`; the reverse of BC §3.4a) and its text is the `english` of a row:
      replace it with that row's `yiddish`. Like the `#` rule, this goes by role, not by the
      map's `keyword` entries (D-0043 item 1); a detail that is no row's `english` is kept;
   4. else keep it.
   Every `module` and `fallback` entry must have been used, else `sourceMapMismatch` for the first
   unused one.
4. Apply the replacements to the flipped body; the result is Mode B without markers.
5. Return `ModeBFormatter.format(result, spellings: .none).text`: normalization (a no-op on text
   that came from fmt form) and the annotator. (Implementation note: if that lex fails, which
   cannot happen for Mode C that B→C wrote, the lexer error is thrown as `CToBError.slashes`,
   the other text-level refusal; `CToBError` has no case of its own for it.)

### 5.4 Why B→C→B reproduces fmt output byte for byte

Let `y` be fmt output (or any build-form text) that B→C accepts. B→C writes, token by token:
nothing for markers; whitespace and line ends as they are; keyword uses in English; `Type`/
`Protocol` members in English; modules and fallbacks as the map records; every other name as its
text; every other token as its parse-text output, i.e. with slashes flipped (BC §3). Then:

- step 2 undoes the flip exactly, because `SlashFlip.toModeB(SlashFlip.toModeC(b)) == b` for
  every `b` the lexer accepts (ML §5.4), and markers play no part in the flip;
- step 3.1 restores modules and fallbacks exactly (the map holds the Mode B text);
- step 3.2 restores keywords: a token is a keyword token in Mode C exactly when its Mode B word
  was a keyword use (swift-syntax parses Mode C with the same keyword spellings in the same
  places as the parse text it saw in W03; names that were keyword words are Yiddish in Mode C and
  are never touched), and the table's `yiddish` is the Mode B text, because the lexer matched it
  by exact scalars (ML §6);
- step 3.3 restores `Type`/`Protocol` and the details of declaration modifiers the same way
  (swift-syntax gives the detail the same role in Mode C as in the parse text, where B→C made
  it a keyword use, BC §3.4a);
- so step 4 gives the bare tokens of `y`, and step 5 gives `annotate(bare(y))`, which is `y`
  because `y` is the annotator's output on the same bare tokens (§3.7) and `spell` is a no-op on
  it.

**What is not recoverable, and so must not be in a file that `verify` passes:**

| In Mode B | Mode C | C→B gives | Handled by |
|---|---|---|---|
| a marker anywhere `fmt` would not put it | gone | fmt's placement | `verify` requires fmt form |
| a keyword typed in Latin (`func`, `#if`) | `func` | the Yiddish keyword | `verify` reports `B→C→B changes "func" to "פונקציע"` |
| `Type`/`Protocol` typed in Latin after a dot | `Type` | ״סארט | same |
| a modifier detail typed in Latin (`פּריװאַט(set)`) | `set` | the Yiddish `set` | same |
| a non-stored-form or variant keyword word | a name | — | `fmt` normalizes and rewrites first; `verify` reports it |
| `#sourceLocation` in its Mode B spelling | B→C refuses (BC §1.1) | — | `verify` reports `B→C fails: …` |

**Assumption, tested by the corpus:** replacing names that were keyword words (English in the
W03 parse text, Yiddish in Mode C) does not change how swift-syntax classifies any other token.
No counterexample is known; the `names` and `contextual` fixtures exercise keyword words used as
names next to keyword uses.

---

## 6. `gikh verify`

### 6.1 What it checks, per file

`Verifier(keywords:spellings:fallbacks:).verify(text, gikhPath:)` returns the problems of one
file, in order of position and then of the kind order below:

1. Lex with `lexRemovingMarkersInsideTokens` (empty table). Any other lexer error: one problem
   `unreadable`, and nothing else is checked.
2. Each removed marker: `markerInsideToken`.
3. Each word token of the repaired text: each presentation form normalization changes
   (`presentationForm`, at that scalar), each letter whose marks are not in canonical order
   (`markOrder`, at the letter), then each recorded variant after normalization
   (`spellingVariant`, at the variant's first scalar). A variant of a keyword's word (§3.2,
   D-0045) is a `spellingVariant` with `VerifyProblem.keyword` set to the keyword's English word
   (its own message, §6.2), outside backticks only; a backticked one is not reported. A name
   after `#` that would become a `#` keyword's text (§3.2, D-0049) is one such problem, at the
   `#`, with `#` + the name as written, the row's Yiddish text and its English (`#available`).
4. Markers: let `f = ModeBFormatter.format(repaired text, spellings:)`. If the repaired text has
   no marker token and `f` has at least one: one problem `noMarkers` at 1:1. Otherwise compare
   the **marker gaps**: the bare tokens of the repaired text and of `f` correspond one to one
   (only words differ), so each gap (before the first bare token, between two, after the last)
   holds a sequence of markers in each; for each line, the first gap whose sequences differ is
   one `misplacedMarkers(found:expected:)` problem, at the first marker of the gap, or at the
   token after it when the gap has none.
5. If there is no problem so far: **B→C→B.** `BToC.transpile(text, gikhPath:, dictionaries:)`,
   then `CToB.transpile`. If the result's UTF-8 bytes differ from the file's: one problem
   `roundTripChanges(from:to:)` naming the first non-marker token that differs (the decision is
   the byte comparison; the token walk only locates and names the difference). A B→C error:
   `bToCFailed`; a C→B error: `cToBFailed`.

Implementation notes (what the code does where the above is silent):

- Item 3's mark-order check looks at the word after presentation forms are decomposed (the mark
  runs `Orthography.normalize` sorts), and reports at the input scalar the letter came from.
- Item 5's token walk lexes both texts with the empty table, so for `#selector` the token named is
  the word after `#` (`B→C→B changes "selector" to "סעלעקטאָר"`, at the word). If every non-marker
  token agrees and only markers differ, the problem is `roundTripChanges(from: "", to: "")` at
  the first scalar that differs (not reachable when items 1–4 found nothing).
- Positions: `bToCFailed` at the lexer error's position or the `#` of the directive;
  `cToBFailed(sourceMapMismatch(e))` at `e`'s `gikhLine`:`gikhColumn`; other `cToBFailed` at 1:1.

All positions are positions in the file as given (`TextPosition.line` and `.column`, scalars,
markers counted, B8).

### 6.2 Messages

Printed as `<file>:<line>:<column>: <message>`, exactly:

| Kind | Message |
|---|---|
| `unreadable(e)` | `cannot be read: <e.message>` (§6.3) |
| `markerInsideToken(m)` | `bidi marker <M> inside a token` — `<M>` is `RLM`, `LRI`, `RLI`, `FSI` or `PDI` |
| `presentationForm(s, stored)` | `presentation-form letter U+FB2E in a name; the stored form is U+05D0 U+05B7` (uppercase hex, at least four digits, scalars separated by one space) |
| `markOrder` | `marks on a letter not in canonical order` |
| `spellingVariant(v, o)` | `non-official spelling "<v>"; the official spelling is "<o>"` |
| `spellingVariant(v, o)` with `keyword` = `<k>` (D-0045: `o` is the Yiddish word of the keyword `<k>`, outside backticks; not when `v` is the two-letter spelling of `o`'s ligatures, §3.2) | `"<v>" is a spelling variant of the keyword "<o>" (<k>); write it as "<o>" if the keyword is meant, or in backticks if it is a name` |
| `noMarkers` | `not formatted: the file has no bidi markers` |
| `misplacedMarkers(found, expected)` | `bidi markers here are <found>; gikh fmt writes <expected>` — each list written as its markers' names in ⟨ ⟩ (U+27E8, U+27E9), `⟨RLM⟩⟨RLI⟩`, or the word `none` |
| `roundTripChanges(from, to)` | `B→C→B changes "<from>" to "<to>"` |
| `bToCFailed(e)` | `B→C fails: <message>`: `e.modeB` → its `message`; `sourceLocationDirective` → `#sourceLocation is not allowed in a .gikh file` |
| `cToBFailed(e)` | `C→B fails: <message>`: `headerMismatch` → `the first line is not the #sourceLocation header`; `slashes(m)` → `m.message`; `sourceMapMismatch` → `the source map does not match the Mode C text` |

### 6.3 Lexer error messages (`ModeBError.message`, new extension)

| Case | Message |
|---|---|
| `markerInsideToken(m, _)` | `bidi marker <M> inside a token` |
| `forbiddenCharacter(s, _)` | `invisible character U+XXXX in code` |
| `unexpectedCharacter(s, _)` | `unexpected character U+XXXX in code` |
| `unterminatedString` | `unterminated string literal` |
| `unterminatedBlockComment` | `unterminated block comment` |
| `unterminatedRegex` | `unterminated regex literal` |
| `unterminatedBacktick` | `unterminated backticked name` |
| `backslashInterpolation` | `\( in a string; Mode B writes interpolation as /(` |
| `unrepresentableSlashParen` | `/( in string text cannot be written in Mode B` |
| `slashFormsComment` | `operator would form a comment delimiter in Mode C` |

`ModeBError.position` (same extension) is the case's position.

### 6.4 It passes on fmt output

For `y = format(x)`: step 1 removes nothing (§3.7 point 1); step 3 finds nothing (point 2);
step 4: `format(y) == y`, so every gap matches; step 5: §5.4. Tested on every fixture (W05.4).

### 6.5 The command

```
gikh verify <path>...
```

- A path is a `.gikh` file or a directory, searched recursively for `*.gikh` files, skipping
  directories named `.build` and directories whose name starts with `.`. Files are checked in
  order of their path (Unicode scalar order of the path as printed). A directory's files are
  printed as `<the path as given>/<relative path>`.
- Tables: `KeywordTable.compiled`, `SpellingTable.compiled`, and the fallback table B→C would use
  for that file: `FallbackTable.builtIn` merged with the nearest `gikh-fallbacks.yaml` at or above
  the file's directory (the plugin's rule, BC §9.1). A fallback file that fails to load is one
  problem line `<yaml>:<line>:1: cannot load fallback table` for each file that uses it.
- Output (standard output): one line per problem, then a summary line:
  `verified <n> files: no problems` or `<m> problems in <k> of <n> files`.
- A file that is not valid UTF-8: problem `<file>:1:1: not valid UTF-8`. A path that does not
  exist: problem `<path>:1:1: no such file or directory`.
- Exit 0 with no problem, 1 with any, 64 for a usage error (no path; an option; a file not ending
  in `.gikh`).
- Implementation notes: a path that does not exist counts as one of the `<n>` files (and one of
  the `<k>`); a file whose fallback file cannot be loaded gets only that problem line and is not
  otherwise checked; `<line>` in that line is the line the YAML error names (1 when it names
  none); a file named twice (directly and through a directory, with the same printed path) is
  checked once.

Repository-wide `verify` (design doc, Code quality: "in CI") is a later check (W09x.6, W12). It
must leave out `Tests/Fixtures/` (test data, including deliberately broken files) and `Spikes/`
(W01 fixtures that keep English keywords, §8.3).

---

## 7. The build tools: build form (W05.6)

`gikh transpile-for-build` (what the plugin runs) and `gikh compile` first compute
`BuildForm.firstDifference(text)`: nil if `text` equals
`ModeBFormatter.format(text, spellings: .none).text`, else the input position of the first
scalar where they differ (or the end of the input). On a difference they write nothing and exit 1
with one line on standard error:

```
<input>:<line>:<column>: error: this file is not in gikh fmt form; run: gikh fmt <input>
```

where `<input>` is the absolute standardized path (as BC §8.1). If `format` throws, the lexer
error is reported as BC §8.1 already says (`<input>:<line>:<column>: error: <message>`). SwiftPM
and Xcode show the line against the `.gikh` file. The plugin itself does not change.

**Decision: the build tools check build form, not fmt form.** Build form leaves out the spelling
table. Reasons:

- The design doc: the compiler workflow "needs only the keyword dictionary, the ביבליאטעק
  mappings, and the macro and selector dictionary". Spelling variants are lexicon data of the
  developer workflow.
- The lexicon gains variants all the time (the translator records the unpointed and two-letter
  forms of every suggested word). If builds checked spellings, every new variant that matches a
  word in some project or locked fixture would break that build until someone runs `fmt`, without
  anything in the build having changed. Checked against the real lexicon, the W04 build fixtures
  already contain seven words that are now variants (`נאמען`, `צאל`, `אפ`, `פענצטער`, `גרופע`,
  `הויפט`, `רעזולטאט`): under fmt form they would fail to build today, and `fmt` would rename
  `״פענצטער־גרופע` to `״פֿענצטער־גרופּע`, which their wrapper module does not declare.
- What the build check is for is what the user asked: no `.gikh` file without its RTL markers
  ("any .gikh file that is not wrapped in a RTL marker is invalid"), and no keyword word in a
  form the lexer cannot match (normalization). Both are in build form. `gikh verify` checks the
  full fmt form.

`gikh compile` checks too, so all three build paths accept the same files.

### 7.1 The last letter of a word (D-0158 item 1)

After the check above, the build tools call `BuildForm.firstWordNotInFinalForm(text)` (the
compiled spelling and keyword tables). **It is `fmt`'s own step 2** (§3.2, §3.5:
`ModeBFormatter.spell` with those tables), so the build and `fmt` agree by construction
(D-0160 item 1): it returns the first Yiddish word in code (names, keyword words, backticked
words, the word after `#`, words in an interpolation; never string text, comments or regex
literals) that `fmt` would rewrite and that

- has two letters or more and ends in a bare כ מ נ פ צ; or
- is the word of an entry marked `non-final: true` typed with a final letter (`קם` for a marked
  `קמ`; the table's row for that entry, §9).

The official form it names is the one `fmt` writes: `נעץ` for `נעצ`, but `טיפּ` for `טיפ`, which
is a recorded variant. A word `fmt` leaves is never refused: the official spelling of a marked
entry, and a recorded variant of a keyword's word that `fmt` keeps as a name (D-0045; today
`מיטטיפ`, in backticks or not). What `verify` passes and `fmt` leaves unchanged, the build takes.

A word of one letter keeps its letter (D-0156 item 1), also inside a longer name (`נעץ־מ`). On a
find they write nothing and exit 1 with

```
<input>:<line>:<column>: error: "נעצ" is not in its official form "נעץ" (the last letter of a word takes its final form unless its lexicon entry is marked non-final); run: gikh fmt <input>
```

at the word's first scalar, where `gikh verify` reports the same word (§6.2). `gikh to-hybrid`
makes this check for every `.gikh` input before it writes anything (it prints the path as it
was given). Nothing is rewritten: the build form is still `fmt` with no spelling. Recorded
variants are still accepted by the build, for the reasons above.

The marks are those of the lexicon compiled into the binary. A command given `--lexicon <dir>`
still uses the compiled table for spelling (AB §3.2), so a mark that exists only in that
directory is not honoured: see `docs/a-to-b.md` §8.

---

## 8. Files already in the repository

### 8.1 W04 build fixtures (`Tests/Fixtures/W04/builds/`, locked)

The four `.gikh` files (hello-package, hello-app, error-app, error-compile) are in build form as
locked: their blank lines carry RLM alone and every other line already matched (checked with the
reference implementation, byte for byte). **No change.** They are not in fmt form (variants
against the real lexicon, §7), which no check requires.

### 8.2 W04 corpus and W03 fixtures

Read by B→C and the lexer through the API, never by the build tools: unaffected. `BToC.transpile`
does not check the form (the W04 corpus has comment lines without markers).

### 8.3 `Spikes/` (locked since D-0028): a reviewed lock change

Five spike `.gikh` files are built by the plugin and one by `gikh compile`; all six hold Mode C
text with no markers, so after W05 every build of them fails W01.4–W01.8. **Each must be replaced
by its fmt form** (generated by running the built `gikh fmt` on it, never by hand), in one
reviewed lock change:

| File | Built by | Check |
|---|---|---|
| `Spikes/plugin-hello/Sources/hello/main.gikh` | plugin | W01.4 |
| `Spikes/plugin-error/Sources/hello/main.gikh` | plugin | W01.7 |
| `Spikes/compile-hello/hello.gikh` | `gikh compile` | W01.5 |
| `Spikes/xcode-hello/Sources/hello.gikh` | plugin in Xcode | W01.6 |
| `Spikes/xcode-error/Sources/error.gikh` | plugin in Xcode | W01.7 |
| `Spikes/xcode-yiddish/Sources/אפליקאציע.gikh` | plugin in Xcode | W01.8 |

Order: after W04's change of `\(` to `/(` in `plugin-hello` and `compile-hello` (BC §9.5; still
`\(` on the main line), because `fmt` rejects `\(` in a string. What `fmt` does to them (checked
with the reference implementation and the real lexicon): every line gets its markers, English
keywords and names become left-to-right runs (`⟨RLM⟩⟨RLI⟩⟨LRI⟩struct⟨PDI⟩ ״באגריסונג {⟨PDI⟩`),
comment lines get `⟨RLM⟩⟨RLI⟩` (so W01.7's "line ends with `// DELIBERATE-ERROR`" still holds),
and recorded variants among their names are rewritten consistently inside each file (`נאמען` →
`נאָמען`, `צאל` → `צאָל`, `אפ` → `אַפּ`). The Mode C of all six type-checks (the two error spikes
with exactly their deliberate error, on the same line). Their names are local, so the renames are
safe; running `fmt` with the spelling step is preferred because it is the official form, and
the build check would accept either. Line numbers do not change. `Spikes/README.md`'s description
of the files gains "in fmt form". The spikes keep English keywords, so `verify` reports them
(B→C→B turns `struct` into Yiddish): that is why repository-wide `verify` leaves `Spikes/` out
(§6.5).

### 8.4 Any later fixture built by the plugin

Must be in build form, written by `gikh fmt`. The W07 fixture `w07-6.gikh` has no markers but is
read through the API only (its test plan says so), so it is unaffected.

---

## 9. The compiled spelling table

`fmt` runs in any project, where there is no `lexicon/` directory. Like the keyword table
(ML §7.3), the spelling table is a checked-in generated file,
`Sources/GikhCore/Generated/CompiledSpellingTable.swift`, written by

```
swift run gikh lexicon --spelling-table lexicon > Sources/GikhCore/Generated/CompiledSpellingTable.swift
```

`SpellingTable.generate(from:)`: for each entry of `Lexicon.entries` in order, for each of its
`variants` in order, a row (variant, the entry's `yiddish`), skipping a variant already taken by
an earlier row. Then, for each entry marked `non-final: true` (task 0189, §3.5), a row (the
entry's last word with its last letter in final form, that word as the entry spells it); the row
is left out when that typing is the official word of an entry (or a word of a compound entry) or
already a variant, and `gikh lexicon --check` refuses such a lexicon. `SpellingTable.none` is the
one table with `isSpelling == false`: the build form (§5.2), which applies no final forms and
deletes no invisible character. `swiftSource()` writes, byte for byte (LF line ends, final newline):

```
// GENERATED by `gikh lexicon --spelling-table`. Do not edit.
// Spelling variants and their official spellings, from the canonical and suggested tiers (docs/fmt-and-verify.md).

extension SpellingTable {
    static let compiledRows: [SpellingRow] = [
        SpellingRow(variant: "<escaped>", official: "<escaped>"),
        …one line per row, in row order…
    ]
}
```

Escapes as the keyword table's: every scalar as `\u{XXXX}`, uppercase hex, at least four digits.
With no rows the three lines from `static let` to `    ]` become
`    static let compiledRows: [SpellingRow] = []`. `SpellingTable.compiled` is
`try! SpellingTable(rows: compiledRows)`.

Proposed check **W05.8**: regenerate into a temporary file and fail if it differs from the
checked-in one (the W03.7 pattern). The orchestrator regenerates it whenever `lexicon/` changes.

---

## 10. The command line

New and changed commands (hand-parsed, D-0015):

```
gikh fmt <path>...                 rewrite .gikh files in place in fmt form
gikh fmt -                         standard input → standard output
gikh verify <path>...              §6.5
gikh to-yiddish <file.swift>       Mode C (with its .gikhmap) → Mode B on standard output
gikh lexicon --spelling-table <directory>
gikh transpile-for-build …         unchanged arguments; build-form check first (§7)
gikh compile …                     unchanged arguments; build-form check first (§7)
```

- **`gikh fmt <path>...`**: paths as for `verify`. A file is rewritten only if its bytes change
  (atomic write; others are not touched). A file that cannot be formatted is left alone and gets
  `<file>:<line>:<column>: error: <message>` on standard error (§6.3; `not valid UTF-8` at 1:1);
  the others are still formatted. Each keyword variant left as written (§3.2, D-0045, and the `#`
  keyword names of D-0049, at the `#`) gets
  `<file>:<line>:<column>: warning: <message>` on standard error (the message of §6.2; position in
  the input), in input order; the rest of the file is still formatted and warnings do not change
  the exit status. Nothing else is printed on success. Exit 0, or 1 if any file
  failed, 64 for usage. No `--check`: `gikh verify` is the check. (Implementation: a path that
  does not exist gets `<path>:1:1: error: no such file or directory` on standard error and makes
  the exit status 1; the other files are still formatted.)
  If formatting would join two names anywhere in the files of the call (§3.5a), no file of the
  call is written; one error line per place.
- **`gikh fmt -`**: reads standard input, writes the result to standard output (keyword-variant
  warnings as above on standard error, with `<stdin>` as the file); on an error
  writes nothing to standard output, the error line (with `<stdin>` as the file) to standard
  error, exit 1. For editors' format-on-save.
- **`gikh to-yiddish <file.swift>`**: the design doc's "any mode → Mode B". W05 implements the
  Mode C case: the file's first line starts with `#sourceLocation(file: "` and the map
  `SourceMap.fileName(forSwiftFile:)` exists next to it. Writes `CToB.transpile` to standard
  output, exit 0; errors exit 1 (`gikh: <message>`; the messages: `gikh: <file>: the first line is
  not the #sourceLocation header of <map>`, `gikh: <file>: <slash error message>`, `gikh: <file>:
  the source map does not match the Mode C text at <swiftLine>:<swiftColumn>`, `gikh: <map>:<line>:
  malformed source map`). Any other input exits 1 with
  `gikh: not Mode C (Mode A input arrives with W06)`. W06 adds Mode A and directories.
- **`gikh lexicon --spelling-table <dir>`**: loads the lexicon, prints
  `SpellingTable.generate(from:).swiftSource()`, exit 0 (errors as `--keyword-table`).

Changes to existing files (described here, made by the implementer): `Sources/gikh/main.swift`
gains the cases `fmt`, `verify`, `to-yiddish` (calling the functions in the new
`FormatCommands.swift`) and the usage lines; `transpile-for-build` and `compile` call
`requireBuildForm` before B→C; `Sources/gikh/LexiconCommand.swift` gains `--spelling-table`.

---

## 11. W05.7: evidence for the user (specified; GUI work is on hold)

- **File:** the decoded `Tests/Fixtures/W05/showcase/showcase.expected` (test plan §1.5), stored
  raw as `evidence/W05/showcase.gikh`: fmt output that has the main line kinds of §2.4 (code, blank, comment-only, trailing comment, multi-line string,
  Latin names, regex, `#if`).
- **RTL editor:** TextEdit, which takes each paragraph's direction from its first strong
  character: `open -a TextEdit <copy of the file renamed .txt>` (TextEdit opens `.txt` as plain
  text). Screenshot of the window with `scripts/launch-app.sh`'s `screencapture -l <window id>`
  method. Expected: every code line right-aligned, indentation from the right, English names in
  place, comments to the left of code.
- **Fixed-LTR viewer:** GitHub's file view of the same file on the pushed branch, in Safari
  (`open -a Safari <URL>`); if the repository is not reachable, a local page that imitates GitHub's
  code view: `evidence/W05/ltr-view.html`, one `<div dir="ltr" style="white-space: pre; font-family:
  Menlo">` per line holding the line's text (HTML-escaped, markers kept). Expected: lines
  left-aligned, each line's contents in right-to-left order as in the editor.
- Saved as `evidence/W05/showcase-rtl-editor.png` and `evidence/W05/showcase-ltr-viewer.png`,
  with `evidence/W05/showcase-visual-order.txt`: the CoreText rendering of every line in both
  directions (the tool used for §2.8, `scripts/` not needed: a short Swift script in the evidence
  folder), so the reviewer can compare the screenshots with a text record.

---

## 12. Questions for the user (each with the answer in effect)

- **Q1. A marker inside a name: reject or repair?** In effect: reject with the position (the
  design doc says `fmt` rejects such names). Alternative: `fmt` deletes it (it is invisible, so
  the result is what the reader sees) and `verify` still reports it.
- **Q2. The build tools check markers and stored form, not spelling variants** (§7). In effect.
  Alternative: full fmt form, at the cost of builds breaking whenever the lexicon gains a variant.
- **Q3. Numbers are not wrapped in LRI** (§2.6). In effect. Alternative: wrap every number, so
  `1+2` without spaces also reads right to left.
- **Q4. Comment lines and multi-line tokens leave the line isolate open to the end of the line**
  (§2.8) instead of a PDI the rule's letter asks for, because a PDI there would be comment or
  string text. In effect.
- **Q5. Each Latin word is its own isolate** (§2.5), not one isolate per English expression. In
  effect.
- **Q6. Regex literals are wrapped in LRI** (§2.7). In effect.
- **Q7. Blank lines carry RLM** (§2.4). In effect (already in the locked W04 fixtures).
