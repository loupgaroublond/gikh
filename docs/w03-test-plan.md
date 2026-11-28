# W03 test plan

For the test writer. For each acceptance criterion W03.1–W03.6 it says which API calls prove it,
which inputs to use and what must come out. The behaviour is specified in
[`mode-b-lexer.md`](mode-b-lexer.md) (cited as ML §N) and in the doc comments of
`Sources/GikhCore/{TextPosition,KeywordTable,ModeBLexer,ModeBParser}.swift`. Tests use Swift
Testing (D-0008). The W02 conventions of [`w02-test-plan.md`](w02-test-plan.md) §0 still hold.

**Every Yiddish word in this plan is a placeholder** for testing only. The YAML, `.roles` and
`.keywords` fixtures say so in a comment; `.gikh` and `.expected` files carry no comment, because
one would change their tokens and line numbers.

Every fixture in this plan was checked before it was written down: each `.gikh` file was run
through a reference implementation of ML §3–§5 and gives exactly its `.expected` file; every
`.expected` file parses with swift-syntax 604.0.0 with no errors; every `.roles` and `.keywords`
file is swift-syntax 604.0.0's tree classified by ML §8.5; every `.gikh` file round-trips
through the two `SlashFlip` directions.

---

## 0. Ground rules

1. **Escapes.** Fixture files and the listings below write invisible and combining characters as
   `⟨RLM⟩ ⟨RLI⟩ ⟨LRI⟩ ⟨FSI⟩ ⟨PDI⟩` and `⟨U+XXXX⟩` (ML legend). Fixture files are stored in that
   notation and **decoded by a test helper** before use: `⟨RLM⟩`→U+200F, `⟨RLI⟩`→U+2067,
   `⟨LRI⟩`→U+2066, `⟨FSI⟩`→U+2068, `⟨PDI⟩`→U+2069, `⟨U+` 4–6 uppercase hex digits `⟩`→that
   scalar. After decoding, a `⟨` or `⟩` left in the text is a test failure (a typo in a fixture).
   `⟨` is U+27E8 and `⟩` is U+27E9. In Swift source use `\u{…}`; in YAML use `"\U0000XXXX"` (eight
   digits). **Never write `\uXXXX` (four digits, no braces) in any file**: the agent file tools in
   this repository silently replace it with the literal character. Check every fixture with a
   byte dump after writing it.
2. **Compare scalars.** As in W02: `Array(a.unicodeScalars) == Array(b.unicodeScalars)` for
   anything Yiddish, never `String ==`. `TextPosition`, `KeywordRow` and the error enums may be
   compared with `==` only where no Yiddish field could differ by canonical equivalence;
   otherwise compare fields, Yiddish ones by scalars.
3. **Locations.** Fixtures live under `Tests/Fixtures/W03/` (D-0011: nothing compiled there).
   Find them as in W02: `URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../Fixtures/W03/…")`.
   Read them as UTF-8.
4. **The fixture lexicon** `Tests/Fixtures/W03/lexicon/` (§1.1) is loaded with
   `Lexicon.load(canonical:suggested:candidates:)` and labels `"canonical.yaml"`,
   `"suggested.yaml"`, `"candidates.yaml"`, so expected locations are
   `SourceLocation(file: "canonical.yaml", line: N)`. Its table is
   `try KeywordTable.generate(from: lexicon).table`, called **T** below. Every lexer and parser test
   uses `ModeBLexer(keywords: T)` or `ModeBParser.parse(_:keywords: T)`.
5. **Nothing reads `lexicon/` or calls `KeywordTable.compiled`.** The real lexicon changes; the
   proposed check W03.7 covers it (ML §7.3).
6. **The tests do not import swift-syntax.** `ModeBParser` is the only way in.
7. **Do not extend `GikhError`** or any W02 enum: W02's locked support code switches over them.
8. **Lexer invariants**, asserted for **every** `.gikh` fixture in §1 (a shared helper, one
   parameterized test):
   - the tokens' `text`s concatenated have exactly the scalars of the decoded input;
   - the tokens' `output`s concatenated equal `lexed.output` (scalars);
   - each token's `range.start` equals the previous token's `range.end` (the first starts at
     `TextPosition(offset: 0, utf8Offset: 0, line: 1, column: 1)`), and `range.end.offset −
     range.start.offset` is the token text's scalar count, `utf8Offset` likewise in UTF-8 bytes;
   - `outputUTF8Range`s are contiguous from 0 and each has the UTF-8 length of the token's output;
   - every `.marker` token is one of the five markers and has empty output.
9. **Files end with one `\n`.** Every fixture file below ends with a single line end after its
   last line; no other trailing whitespace. Line N in a `.roles` file means the Nth line of the
   `.gikh` file (and of the `.expected` file, which has the same lines).

---

## 1. Fixtures

### 1.1 `Tests/Fixtures/W03/lexicon/` — the fixture lexicon

YAML flow style, one entry per line, as in W02. The line number of each entry matters (W03.1
errors and issues name entries). Line 1 is `format: 1`; the first entry is line 4; the last
line of each file is a comment.

`canonical.yaml`:

```yaml
format: 1
tier: canonical
entries:
  - {yiddish: פונקציע, english: func, keyword: true, note: placeholder}
  - {yiddish: לאז, english: let, keyword: true, note: placeholder}
  - {yiddish: בייטל, english: var, keyword: true, note: placeholder}
  - {yiddish: צוריק, english: return, keyword: true, note: placeholder}
  - {yiddish: אויב, english: if, keyword: true, note: placeholder}
  - {yiddish: אנדערש, english: else, keyword: true, note: placeholder}
  - {yiddish: פאר, english: for, keyword: true, note: placeholder}
  - {yiddish: אין, english: in, keyword: true, note: placeholder}
  - {yiddish: סטרוקטור, english: struct, keyword: true, note: placeholder}
  - {yiddish: קלאס, english: class, keyword: true, note: placeholder}
  - {yiddish: רשימה, english: enum, keyword: true, note: placeholder}
  - {yiddish: פראטאקאל, english: protocol, keyword: true, note: placeholder}
  - {yiddish: פארלענגערונג, english: extension, keyword: true, note: placeholder}
  - {yiddish: אימפארט, english: import, keyword: true, note: placeholder}
  - {yiddish: וועקסל, english: switch, keyword: true, note: placeholder}
  - {yiddish: פאל, english: case, keyword: true, note: placeholder}
  - {yiddish: שטאנדארט, english: default, keyword: true, note: placeholder}
  - {yiddish: ברעכן, english: break, keyword: true, note: placeholder}
  - {yiddish: ווייטער, english: continue, keyword: true, note: placeholder}
  - {yiddish: זיך, english: self, keyword: true, note: placeholder}
  - {yiddish: אנהייב, english: init, keyword: true, note: placeholder}
  - {yiddish: אמת, english: "true", keyword: true, note: placeholder}
  - {yiddish: פאלש, english: "false", keyword: true, note: placeholder}
  - {yiddish: גארנישט, english: nil, keyword: true, note: placeholder}
  - {yiddish: קריג, english: get, keyword: true, note: placeholder}
  - {yiddish: שטעל, english: set, sense: assign, keyword: true, note: placeholder}
  - {yiddish: סכום, english: set, sense: collection, note: placeholder}
  - {yiddish: אסינכראן, english: async, keyword: true, note: placeholder}
  - {yiddish: ווארט, english: await, keyword: true, note: placeholder}
  - {yiddish: ווארפט, english: throws, keyword: true, note: placeholder}
  - {yiddish: "\U000005D5\U000005D5\U000005D0\U000005B7\U000005E8\U000005E3", english: throw, keyword: true, note: placeholder}
  - {yiddish: פרוביר, english: try, keyword: true, note: placeholder}
  - {yiddish: טאן, english: do, keyword: true, note: placeholder}
  - {yiddish: פאנג, english: catch, keyword: true, note: placeholder}
  - {yiddish: היטער, english: guard, keyword: true, note: placeholder}
  - {yiddish: סטאטיש, english: static, keyword: true, note: placeholder}
  - {yiddish: פריוואט, english: private, keyword: true, note: placeholder}
  - {yiddish: עפעס, english: some, keyword: true, note: placeholder}
  - {yiddish: וועלכער, english: any, keyword: true, note: placeholder}
  - {yiddish: וואו, english: where, keyword: true, note: placeholder}
  - {yiddish: ענדערנדיק, english: mutating, keyword: true, note: placeholder}
  - {yiddish: טיפנאמען, english: typealias, keyword: true, note: placeholder}
  - {yiddish: צוגעטיילט, english: associatedtype, keyword: true, note: placeholder}
  - {yiddish: סארט, english: type, note: placeholder}
  - {yiddish: סוף, english: endif, note: placeholder}
# Placeholder words for the W03 tests only. None of them is a translation.
```

(Line 34 is the only entry with a pointed letter: ווא⟨U+05B7⟩רף = U+05D5 U+05D5 U+05D0 U+05B7 U+05E8
U+05E3. Lines 25–26 quote `"true"`/`"false"` for clarity; W02 reads either form as text.)

`suggested.yaml`:

```yaml
format: 1
tier: suggested
entries:
  - {yiddish: וועט, english: will, note: placeholder}
  - {yiddish: האט, english: did, sense: past, note: placeholder}
  - {yiddish: געטאן, english: did, sense: performed, note: placeholder}
  - {yiddish: פאר, english: before, note: placeholder}
# Placeholder words for the W03 tests only. None of them is a translation.
```

`candidates.yaml`:

```yaml
format: 1
tier: candidates
entries:
  - {yiddish: בשעת, english: while, note: placeholder, origin: hebrew, register: common, etymology: placeholder}
# Placeholder words for the W03 tests only. None of them is a translation.
```

After loading: `conflicts == []`, 45 canonical + 4 suggested entries.

### 1.2 The table T

`KeywordTable.generate(from:)` on §1.1 must give exactly these 50 rows, in this order
(`c` = `.canonical`, `s` = `.suggested`; Yiddish as written; `ווא⟨U+05B7⟩רף` is the line-34 scalars):

| # | english | yiddish | tier |
|---|---|---|---|
| 1 | `associatedtype` | צוגעטיילט | c |
| 2 | `class` | קלאס | c |
| 3 | `enum` | רשימה | c |
| 4 | `extension` | פארלענגערונג | c |
| 5 | `func` | פונקציע | c |
| 6 | `import` | אימפארט | c |
| 7 | `init` | אנהייב | c |
| 8 | `let` | לאז | c |
| 9 | `private` | פריוואט | c |
| 10 | `protocol` | פראטאקאל | c |
| 11 | `static` | סטאטיש | c |
| 12 | `struct` | סטרוקטור | c |
| 13 | `typealias` | טיפנאמען | c |
| 14 | `var` | בייטל | c |
| 15 | `break` | ברעכן | c |
| 16 | `case` | פאל | c |
| 17 | `catch` | פאנג | c |
| 18 | `continue` | ווייטער | c |
| 19 | `default` | שטאנדארט | c |
| 20 | `do` | טאן | c |
| 21 | `else` | אנדערש | c |
| 22 | `for` | פאר | c |
| 23 | `guard` | היטער | c |
| 24 | `if` | אויב | c |
| 25 | `in` | אין | c |
| 26 | `return` | צוריק | c |
| 27 | `switch` | וועקסל | c |
| 28 | `throw` | ווא⟨U+05B7⟩רף | c |
| 29 | `where` | וואו | c |
| 30 | `Any` | ״וועלכער | c |
| 31 | `await` | ווארט | c |
| 32 | `false` | פאלש | c |
| 33 | `nil` | גארנישט | c |
| 34 | `self` | זיך | c |
| 35 | `Self` | ״זיך | c |
| 36 | `throws` | ווארפט | c |
| 37 | `true` | אמת | c |
| 38 | `try` | פרוביר | c |
| 39 | `#else` | #אנדערש | c |
| 40 | `#endif` | #סוף | c |
| 41 | `#if` | #אויב | c |
| 42 | `async` | אסינכראן | c |
| 43 | `get` | קריג | c |
| 44 | `mutating` | ענדערנדיק | c |
| 45 | `Protocol` | ״פראטאקאל | c |
| 46 | `set` | שטעל | c |
| 47 | `some` | עפעס | c |
| 48 | `Type` | ״סארט | c |
| 49 | `willSet` | וועט־שטעל | s |
| 50 | `any` | וועלכער | c |

and exactly these 66 issues, in this order: one `noRow` for every other spelling of
`SwiftKeywords.all` and one `sharedYiddish`. Reasons are `ConversionIssue.untranslated(word:)`
with the word shown, except `didSet`:

1. `borrowing`: `borrowing`
2. `consuming`: `consuming`
3. `deinit`: `deinit`
4. `fileprivate`: `fileprivate`
5. `inout`: `inout`
6. `internal`: `internal`
7. `nonisolated`: `nonisolated`
8. `open`: `open`
9. `operator`: `operator`
10. `precedencegroup`: `precedencegroup`
11. `public`: `public`
12. `rethrows`: `rethrows`
13. `subscript`: `subscript`
14. `defer`: `defer`
15. `fallthrough`: `fallthrough`
16. `for`: `sharedYiddish` (below)
17. `repeat`: `repeat`
18. `while`: `while`
19. `as`: `as`
20. `is`: `is`
21. `super`: `super`
22. `#available`: `available`
23. `#colorLiteral`: `color`, `Literal`
24. `#elseif`: `elseif`
25. `#fileLiteral`: `file`, `Literal`
26. `#imageLiteral`: `image`, `Literal`
27. `#keyPath`: `key`, `Path`
28. `#selector`: `selector`
29. `#sourceLocation`: `source`, `Location`
30. `#unavailable`: `unavailable`
31. `associativity`: `associativity`
32. `convenience`: `convenience`
33. `didSet`: ambiguous `did` (below)
34. `dynamic`: `dynamic`
35. `final`: `final`
36. `indirect`: `indirect`
37. `infix`: `infix`
38. `lazy`: `lazy`
39. `left`: `left`
40. `none`: `none`
41. `nonmutating`: `nonmutating`
42. `optional`: `optional`
43. `override`: `override`
44. `package`: `package`
45. `postfix`: `postfix`
46. `precedence`: `precedence`
47. `prefix`: `prefix`
48. `required`: `required`
49. `right`: `right`
50. `unowned`: `unowned`
51. `weak`: `weak`
52. `actor`: `actor`
53. `assignment`: `assignment`
54. `consume`: `consume`
55. `copy`: `copy`
56. `discard`: `discard`
57. `distributed`: `distributed`
58. `each`: `each`
59. `higherThan`: `higher`, `Than`
60. `isolated`: `isolated`
61. `lowerThan`: `lower`, `Than`
62. `macro`: `macro`
63. `nonsending`: `nonsending`
64. `safe`: `safe`
65. `sending`: `sending`
66. `unsafe`: `unsafe`

- `didSet`: `.noRow(keyword: "didSet", reasons: [.ambiguous(word: "did", candidates: [EntryReference(tier: .suggested, location: SourceLocation(file: "suggested.yaml", line: 5), yiddish: "האט", english: "did", sense: "past"), EntryReference(tier: .suggested, location: SourceLocation(file: "suggested.yaml", line: 6), yiddish: "געטאן", english: "did", sense: "performed")])])`.
- `for`: `.sharedYiddish(keyword: "for", yiddish: "פאר", entries: [EntryReference(tier: .suggested, location: SourceLocation(file: "suggested.yaml", line: 7), yiddish: "פאר", english: "before", sense: nil)])`.

### 1.3 Corpus fixtures (W03.5, W03.6)

Each corpus fixture `X` is three files in `Tests/Fixtures/W03/corpus/`:

- `X.gikh`: Mode B, in escaped notation, with markers placed between tokens. **The marker
  placement imitates `fmt` for realism but is not W05's rule**; W03 only needs markers to be
  between tokens.
- `X.expected`: the parse text `lex(X).output` must equal (after decoding).
- `X.roles`: the expected name occurrences, one per line, in source order. Lines starting with
  `#` and empty lines are ignored. Fields are separated by single spaces:
  `<line> <role> <occurrence> <keyword> <name>` where `<role>` is a `NameRole` raw value,
  `<occurrence>` is `decl` (`.declaration`) or `ref` (`.reference`), `<keyword>` is the expected
  `keywordSpelling` or `-` for nil, and `<name>` (the rest of the line, never containing a space)
  is the token's Mode B text, escaped as in §0.1.

`contextual` (W03.6) also has `contextual.keywords`: the expected `ParsedModeB.keywords`, one per
line, `<line> <english> <text>`.

#### `functions`

`functions.gikh`:

```text
⟨RLM⟩⟨RLI⟩פונקציע צונויפלייגן(_ א: ״גאנץ, צו ב: ״גאנץ) -> ״גאנץ {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩צוריק א + ב⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩

⟨RLM⟩⟨RLI⟩פונקציע טיילן(א: ⟨LRI⟩Double⟨PDI⟩, דורך ב: ⟨LRI⟩Double⟨PDI⟩ = 2) -> ⟨LRI⟩Double⟨PDI⟩ {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩לאז רעזולטאט = א \ ב⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩צוריק רעזולטאט * 2 - 1⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩

⟨RLM⟩⟨RLI⟩לאז סומע = צונויפלייגן(1, צו: 2)⟨PDI⟩
⟨RLM⟩⟨RLI⟩בייטל העלפט = טיילן(א: 10, דורך: 4)⟨PDI⟩
⟨RLM⟩⟨RLI⟩העלפט \= 2⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז גלייך = סומע == 3 && !(העלפט < 1.5)⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז פונקציע־רעף = טיילן(א:דורך:)⟨PDI⟩
```

`functions.expected`:

```text
func צונויפלייגן(_ א: ״גאנץ, צו ב: ״גאנץ) -> ״גאנץ {
    return א + ב
}

func טיילן(א: Double, דורך ב: Double = 2) -> Double {
    let רעזולטאט = א / ב
    return רעזולטאט * 2 - 1
}

let סומע = צונויפלייגן(1, צו: 2)
var העלפט = טיילן(א: 10, דורך: 4)
העלפט /= 2
let גלייך = סומע == 3 && !(העלפט < 1.5)
let פונקציע־רעף = טיילן(א:דורך:)
```

`functions.roles`:

```text
# line role occurrence keyword name
# Placeholder words for the W03 tests only. None of them is a translation.
1 value decl - צונויפלייגן
1 value decl - א
1 type ref - ״גאנץ
1 argumentLabel decl - צו
1 value decl - ב
1 type ref - ״גאנץ
1 type ref - ״גאנץ
2 value ref - א
2 value ref - ב
5 value decl - טיילן
5 argumentLabel decl - א
5 type ref - Double
5 argumentLabel decl - דורך
5 value decl - ב
5 type ref - Double
5 type ref - Double
6 value decl - רעזולטאט
6 value ref - א
6 value ref - ב
7 value ref - רעזולטאט
10 value decl - סומע
10 value ref - צונויפלייגן
10 argumentLabel ref - צו
11 value decl - העלפט
11 value ref - טיילן
11 argumentLabel ref - א
11 argumentLabel ref - דורך
12 value ref - העלפט
13 value decl - גלייך
13 value ref - סומע
13 value ref - העלפט
14 value decl - פונקציע־רעף
14 value ref - טיילן
14 argumentLabel ref - א
14 argumentLabel ref - דורך
```

#### `types`

`types.gikh`:

```text
⟨RLM⟩⟨RLI⟩פראטאקאל ״פארעם {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩צוגעטיילט ״מאס⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩סטאטיש בייטל נאמען: ⟨LRI⟩String⟨PDI⟩ { קריג }⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩פונקציע שטח() -> ״מאס⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩

⟨RLM⟩⟨RLI⟩סטרוקטור ״פונקט<״ט>: ״פארעם וואו ״ט: ״צאל {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩טיפנאמען ״מאס = ״ט⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩סטאטיש בייטל נאמען: ⟨LRI⟩String⟨PDI⟩ { ⟨FSI⟩"פונקט"⟨PDI⟩ }⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩בייטל איקס: ״ט⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩אנהייב(איקס: ״ט) {⟨PDI⟩
⟨RLM⟩        ⟨RLI⟩זיך.איקס = איקס⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩}⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩פונקציע שטח() -> ״ט { איקס }⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩

⟨RLM⟩⟨RLI⟩קלאס ״מענטש {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩פריוואט בייטל נאמען: ⟨LRI⟩String⟨PDI⟩ = ⟨FSI⟩""⟨PDI⟩⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩

⟨RLM⟩⟨RLI⟩רשימה ״קאליר {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩פאל רויט, גרין⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩פאל מישונג(ערשט: ״קאליר, ״קאליר)⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩

⟨RLM⟩⟨RLI⟩פארלענגערונג ״מענטש: ״פארעם {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩פונקציע שטח() -> ״זיך { זיך }⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩
```

`types.expected`:

```text
protocol ״פארעם {
    associatedtype ״מאס
    static var נאמען: String { get }
    func שטח() -> ״מאס
}

struct ״פונקט<״ט>: ״פארעם where ״ט: ״צאל {
    typealias ״מאס = ״ט
    static var נאמען: String { "פונקט" }
    var איקס: ״ט
    init(איקס: ״ט) {
        self.איקס = איקס
    }
    func שטח() -> ״ט { איקס }
}

class ״מענטש {
    private var נאמען: String = ""
}

enum ״קאליר {
    case רויט, גרין
    case מישונג(ערשט: ״קאליר, ״קאליר)
}

extension ״מענטש: ״פארעם {
    func שטח() -> Self { self }
}
```

`types.roles`:

```text
# line role occurrence keyword name
# Placeholder words for the W03 tests only. None of them is a translation.
1 type decl - ״פארעם
2 type decl - ״מאס
3 value decl - נאמען
3 type ref - String
4 value decl - שטח
4 type ref - ״מאס
7 type decl - ״פונקט
7 type decl - ״ט
7 type ref - ״פארעם
7 type ref - ״ט
7 type ref - ״צאל
8 type decl - ״מאס
8 type ref - ״ט
9 value decl - נאמען
9 type ref - String
10 value decl - איקס
10 type ref - ״ט
11 argumentLabel decl - איקס
11 type ref - ״ט
12 member ref - איקס
12 value ref - איקס
14 value decl - שטח
14 type ref - ״ט
14 value ref - איקס
17 type decl - ״מענטש
18 value decl - נאמען
18 type ref - String
21 type decl - ״קאליר
22 value decl - רויט
22 value decl - גרין
23 value decl - מישונג
23 argumentLabel decl - ערשט
23 type ref - ״קאליר
23 type ref - ״קאליר
26 type ref - ״מענטש
26 type ref - ״פארעם
27 value decl - שטח
```

#### `closures`

`closures.gikh`:

```text
⟨RLM⟩⟨RLI⟩סטרוקטור ״בליק {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩@״צושטאנד בייטל צאל = 0⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩לאז העלפער: (״גאנץ) -> ״גאנץ⟨PDI⟩

⟨RLM⟩    ⟨RLI⟩פונקציע לויפן(_ ארבעט: ⟨LRI⟩@escaping⟨PDI⟩ () -> ⟨LRI⟩Void⟨PDI⟩) {⟨PDI⟩
⟨RLM⟩        ⟨RLI⟩לאז ווערטן = [1, 2, 3].⟨LRI⟩map⟨PDI⟩ { ⟨LRI⟩$0⟨PDI⟩ * 2 }⟨PDI⟩
⟨RLM⟩        ⟨RLI⟩לאז פילטער = ווערטן.⟨LRI⟩filter⟨PDI⟩ { א אין א > 1 }⟨PDI⟩
⟨RLM⟩        ⟨RLI⟩לאז שליסל = /״בליק.צאל⟨PDI⟩
⟨RLM⟩        ⟨RLI⟩לאז קורץ = /.צאל⟨PDI⟩
⟨RLM⟩        ⟨RLI⟩לאז לענג = מענטש?.נאמען?.⟨LRI⟩count⟨PDI⟩ ?? 0⟨PDI⟩
⟨RLM⟩        ⟨RLI⟩ארבעט()⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩}⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩
```

`closures.expected`:

```text
struct ״בליק {
    @״צושטאנד var צאל = 0
    let העלפער: (״גאנץ) -> ״גאנץ

    func לויפן(_ ארבעט: @escaping () -> Void) {
        let ווערטן = [1, 2, 3].map { $0 * 2 }
        let פילטער = ווערטן.filter { א in א > 1 }
        let שליסל = \״בליק.צאל
        let קורץ = \.צאל
        let לענג = מענטש?.נאמען?.count ?? 0
        ארבעט()
    }
}
```

`closures.roles`:

```text
# line role occurrence keyword name
# Placeholder words for the W03 tests only. None of them is a translation.
1 type decl - ״בליק
2 attribute ref - ״צושטאנד
2 value decl - צאל
3 value decl - העלפער
3 type ref - ״גאנץ
3 type ref - ״גאנץ
5 value decl - לויפן
5 value decl - ארבעט
5 attribute ref - escaping
5 type ref - Void
6 value decl - ווערטן
6 member ref - map
6 value ref - $0
7 value decl - פילטער
7 value ref - ווערטן
7 member ref - filter
7 value decl - א
7 value ref - א
8 value decl - שליסל
8 type ref - ״בליק
8 member ref - צאל
9 value decl - קורץ
9 member ref - צאל
10 value decl - לענג
10 value ref - מענטש
10 member ref - נאמען
10 member ref - count
11 value ref - ארבעט
```

#### `control`

`control.gikh`:

```text
⟨RLM⟩⟨RLI⟩רשימה ״מצב {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩פאל `שטאנדארט`⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩פאל אנדער⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩

⟨RLM⟩⟨RLI⟩פונקציע פרי(_ מ: ״מצב?, _ צאלן: [״גאנץ]) -> ⟨LRI⟩Bool⟨PDI⟩ {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩היטער לאז מ = מ אנדערש { צוריק פאלש }⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩וועקסל מ {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩פאל .שטאנדארט:⟨PDI⟩
⟨RLM⟩        ⟨RLI⟩ברעכן⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩שטאנדארט:⟨PDI⟩
⟨RLM⟩        ⟨RLI⟩ברעכן⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩}⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩פאר צ אין צאלן וואו צ > 0 {⟨PDI⟩
⟨RLM⟩        ⟨RLI⟩אויב צ == 1 { צוריק אמת } אנדערש { ווייטער }⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩}⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩לאז ב = מ == .שטאנדארט ? גארנישט : מ⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩צוריק ב != גארנישט⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩

⟨RLM⟩⟨RLI⟩#אויב טעסט⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז פראבע = אמת⟨PDI⟩
⟨RLM⟩⟨RLI⟩#אנדערש⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז פראבע = פאלש⟨PDI⟩
⟨RLM⟩⟨RLI⟩#סוף⟨PDI⟩
```

`control.expected`:

```text
enum ״מצב {
    case `default`
    case אנדער
}

func פרי(_ מ: ״מצב?, _ צאלן: [״גאנץ]) -> Bool {
    guard let מ = מ else { return false }
    switch מ {
    case .default:
        break
    default:
        break
    }
    for צ in צאלן where צ > 0 {
        if צ == 1 { return true } else { continue }
    }
    let ב = מ == .default ? nil : מ
    return ב != nil
}

#if טעסט
let פראבע = true
#else
let פראבע = false
#endif
```

`control.roles`:

```text
# line role occurrence keyword name
# Placeholder words for the W03 tests only. None of them is a translation.
1 type decl - ״מצב
2 value decl default `שטאנדארט`
3 value decl - אנדער
6 value decl - פרי
6 value decl - מ
6 type ref - ״מצב
6 value decl - צאלן
6 type ref - ״גאנץ
6 type ref - Bool
7 value decl - מ
7 value ref - מ
8 value ref - מ
9 member ref default שטאנדארט
14 value decl - צ
14 value ref - צאלן
14 value ref - צ
15 value ref - צ
17 value decl - ב
17 value ref - מ
17 member ref default שטאנדארט
17 value ref - מ
18 value ref - ב
21 compilationCondition ref - טעסט
22 value decl - פראבע
24 value decl - פראבע
```

#### `accessors`

`accessors.gikh`:

```text
⟨RLM⟩⟨RLI⟩סטרוקטור ״זאפאס {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩בייטל צאל: ״גאנץ = 0 {⟨PDI⟩
⟨RLM⟩        ⟨RLI⟩וועט־שטעל(נייע) {⟨PDI⟩
⟨RLM⟩            ⟨RLI⟩דרוקן(נייע)⟨PDI⟩
⟨RLM⟩        ⟨RLI⟩}⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩}⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩בייטל טאפל: ״גאנץ {⟨PDI⟩
⟨RLM⟩        ⟨RLI⟩קריג { צאל * 2 }⟨PDI⟩
⟨RLM⟩        ⟨RLI⟩שטעל { צאל = ⟨LRI⟩newValue⟨PDI⟩ \ 2 }⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩}⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩⟨LRI⟩subscript⟨PDI⟩(אינדעקס: ״גאנץ) -> ״גאנץ {⟨PDI⟩
⟨RLM⟩        ⟨RLI⟩קריג { צאל + אינדעקס }⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩}⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩ענדערנדיק פונקציע לייגן() {⟨PDI⟩
⟨RLM⟩        ⟨RLI⟩צאל += 1⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩}⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩
```

`accessors.expected`:

```text
struct ״זאפאס {
    var צאל: ״גאנץ = 0 {
        willSet(נייע) {
            דרוקן(נייע)
        }
    }
    var טאפל: ״גאנץ {
        get { צאל * 2 }
        set { צאל = newValue / 2 }
    }
    subscript(אינדעקס: ״גאנץ) -> ״גאנץ {
        get { צאל + אינדעקס }
    }
    mutating func לייגן() {
        צאל += 1
    }
}
```

`accessors.roles`:

```text
# line role occurrence keyword name
# Placeholder words for the W03 tests only. None of them is a translation.
1 type decl - ״זאפאס
2 value decl - צאל
2 type ref - ״גאנץ
3 value decl - נייע
4 value ref - דרוקן
4 value ref - נייע
7 value decl - טאפל
7 type ref - ״גאנץ
8 value ref - צאל
9 value ref - צאל
9 value ref - newValue
11 argumentLabel decl - אינדעקס
11 type ref - ״גאנץ
11 type ref - ״גאנץ
12 value ref - צאל
12 value ref - אינדעקס
14 value decl - לייגן
15 value ref - צאל
```

#### `effects`

`effects.gikh`:

```text
⟨RLM⟩⟨RLI⟩פונקציע לאדן(פון אדרעס: ⟨LRI⟩String⟨PDI⟩) אסינכראן ווארפט -> ⟨LRI⟩String⟨PDI⟩ {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩לאז טעקסט = פרוביר ווארט ברענגען(אדרעס)⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩אויב טעקסט.⟨LRI⟩isEmpty⟨PDI⟩ {⟨PDI⟩
⟨RLM⟩        ⟨RLI⟩ווא⟨U+05B7⟩רף ״פעלער.ליידיק⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩}⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩צוריק טעקסט⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩

⟨RLM⟩⟨RLI⟩פונקציע פרובירן() אסינכראן {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩טאן {⟨PDI⟩
⟨RLM⟩        ⟨RLI⟩לאז ט = פרוביר ווארט לאדן(פון: ⟨FSI⟩"א"⟨PDI⟩)⟨PDI⟩
⟨RLM⟩        ⟨RLI⟩דרוקן(ט)⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩} פאנג {⟨PDI⟩
⟨RLM⟩        ⟨RLI⟩דרוקן(⟨LRI⟩error⟨PDI⟩)⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩}⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩
```

`effects.expected`:

```text
func לאדן(פון אדרעס: String) async throws -> String {
    let טעקסט = try await ברענגען(אדרעס)
    if טעקסט.isEmpty {
        throw ״פעלער.ליידיק
    }
    return טעקסט
}

func פרובירן() async {
    do {
        let ט = try await לאדן(פון: "א")
        דרוקן(ט)
    } catch {
        דרוקן(error)
    }
}
```

`effects.roles`:

```text
# line role occurrence keyword name
# Placeholder words for the W03 tests only. None of them is a translation.
1 value decl - לאדן
1 argumentLabel decl - פון
1 value decl - אדרעס
1 type ref - String
1 type ref - String
2 value decl - טעקסט
2 value ref - ברענגען
2 value ref - אדרעס
3 value ref - טעקסט
3 member ref - isEmpty
4 value ref - ״פעלער
4 member ref - ליידיק
6 value ref - טעקסט
9 value decl - פרובירן
11 value decl - ט
11 value ref - לאדן
11 argumentLabel ref - פון
12 value ref - דרוקן
12 value ref - ט
14 value ref - דרוקן
14 value ref - error
```

#### `imports`

`imports.gikh`:

```text
⟨RLM⟩⟨RLI⟩אימפארט ״באזיס⟨PDI⟩
⟨RLM⟩⟨RLI⟩אימפארט ״באזיס.״טייל־מאדול⟨PDI⟩

⟨RLM⟩⟨RLI⟩פונקציע באגריסן(_ נאמען: ⟨LRI⟩String⟨PDI⟩, צאל: ״גאנץ) -> עפעס ״טעקסט {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩לאז באגריסונג = ⟨FSI⟩"שלום /(נאמען), /(צאל + 1) /(צאל > 0 ? "/(צאל)" : "קיין")"⟨PDI⟩⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩לאז ליסטע: [וועלכער ״טעקסט] = []⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩צוריק באגריסונג⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩
```

`imports.expected`:

```text
import ״באזיס
import ״באזיס.״טייל־מאדול

func באגריסן(_ נאמען: String, צאל: ״גאנץ) -> some ״טעקסט {
    let באגריסונג = "שלום \(נאמען), \(צאל + 1) \(צאל > 0 ? "\(צאל)" : "קיין")"
    let ליסטע: [any ״טעקסט] = []
    return באגריסונג
}
```

`imports.roles`:

```text
# line role occurrence keyword name
# Placeholder words for the W03 tests only. None of them is a translation.
1 module ref - ״באזיס
2 module ref - ״באזיס
2 module ref - ״טייל־מאדול
4 value decl - באגריסן
4 value decl - נאמען
4 type ref - String
4 argumentLabel decl - צאל
4 type ref - ״גאנץ
4 type ref - ״טעקסט
5 value decl - באגריסונג
5 value ref - נאמען
5 value ref - צאל
5 value ref - צאל
5 value ref - צאל
6 value decl - ליסטע
6 type ref - ״טעקסט
7 value ref - באגריסונג
```

#### `contextual`

`contextual.gikh`:

```text
⟨RLM⟩⟨RLI⟩לאז קריג = 1⟨PDI⟩
⟨RLM⟩⟨RLI⟩בייטל שטעל = קריג + 1⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז אסינכראן = 2⟨PDI⟩
⟨RLM⟩⟨RLI⟩פונקציע עפעס(אין וועלכער: ״גאנץ, שטאנדארט: ״גאנץ) -> ״גאנץ { וועלכער }⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז ווערט = עפעס(אין: 1, שטאנדארט: 2)⟨PDI⟩
⟨RLM⟩⟨RLI⟩סטרוקטור ״ה {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩בייטל וועט־שטעל: ״גאנץ {⟨PDI⟩
⟨RLM⟩        ⟨RLI⟩קריג { 0 }⟨PDI⟩
⟨RLM⟩        ⟨RLI⟩שטעל { }⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩}⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩בייטל צאל = 0 {⟨PDI⟩
⟨RLM⟩        ⟨RLI⟩וועט־שטעל { }⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩}⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז ב = ״ה().וועט־שטעל⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז `קלאס` = 3⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז מעטא: ״ה.״סארט = ״ה.״סארט.זיך⟨PDI⟩
⟨RLM⟩⟨RLI⟩פונקציע מאכן() -> ״זיך? { גארנישט }⟨PDI⟩
```

`contextual.expected`:

```text
let get = 1
var set = get + 1
let async = 2
func some(in any: ״גאנץ, default: ״גאנץ) -> ״גאנץ { any }
let ווערט = some(in: 1, default: 2)
struct ״ה {
    var willSet: ״גאנץ {
        get { 0 }
        set { }
    }
    var צאל = 0 {
        willSet { }
    }
}
let ב = ״ה().willSet
let `class` = 3
let מעטא: ״ה.Type = ״ה.Type.self
func מאכן() -> Self? { nil }
```

`contextual.roles`:

```text
# line role occurrence keyword name
# Placeholder words for the W03 tests only. None of them is a translation.
1 value decl get קריג
2 value decl set שטעל
2 value ref get קריג
3 value decl async אסינכראן
4 value decl some עפעס
4 argumentLabel decl in אין
4 value decl any וועלכער
4 type ref - ״גאנץ
4 argumentLabel decl default שטאנדארט
4 type ref - ״גאנץ
4 type ref - ״גאנץ
4 value ref any וועלכער
5 value decl - ווערט
5 value ref some עפעס
5 argumentLabel ref in אין
5 argumentLabel ref default שטאנדארט
6 type decl - ״ה
7 value decl willSet וועט־שטעל
7 type ref - ״גאנץ
11 value decl - צאל
15 value decl - ב
15 value ref - ״ה
15 member ref willSet וועט־שטעל
16 value decl class `קלאס`
17 value decl - מעטא
17 type ref - ״ה
17 value ref - ״ה
17 member ref Type ״סארט
18 value decl - מאכן
```

`contextual.keywords`:

```text
# line english text
# Placeholder words for the W03 tests only. None of them is a translation.
1 let לאז
2 var בייטל
3 let לאז
4 func פונקציע
5 let לאז
6 struct סטרוקטור
7 var בייטל
8 get קריג
9 set שטעל
11 var בייטל
12 willSet וועט־שטעל
15 let לאז
16 let לאז
17 let לאז
17 Type ״סארט
17 self זיך
18 func פונקציע
18 Self ״זיך
18 nil גארנישט
```


### 1.4 Slash fixtures (W03.3) — `Tests/Fixtures/W03/slashes/`

One fixture per case, each a `.gikh` and an `.expected` file.

#### `division`

`division.gikh`:

```text
לאז א = 10 \ 2
בייטל ב = א\3
ב \= 2
לאז ג = (א \ ב) \ (ב \ 1)
```

`division.expected`:

```text
let א = 10 / 2
var ב = א/3
ב /= 2
let ג = (א / ב) / (ב / 1)
```

#### `keypath`

`keypath.gikh`:

```text
לאז א = /״מענטש.נאמען
לאז ב = /.נאמען
לאז ג = /״מענטש.אדרעס.שטאט
לאז ד = ליסטע.מאפע(/.נאמען)
לאז ה = /[״מענטש].ציילונג
```

`keypath.expected`:

```text
let א = \״מענטש.נאמען
let ב = \.נאמען
let ג = \״מענטש.אדרעס.שטאט
let ד = ליסטע.מאפע(\.נאמען)
let ה = \[״מענטש].ציילונג
```

#### `interpolation`

`interpolation.gikh`:

```text
לאז א = "נאמען: /(נאמען)"
לאז ב = "/(א) און /(ב)"
לאז ג = "/(א \ 2)"
```

`interpolation.expected`:

```text
let א = "נאמען: \(נאמען)"
let ב = "\(א) און \(ב)"
let ג = "\(א / 2)"
```

#### `string-text`

`string-text.gikh`:

```text
לאז א = "א/ב\\ג"
לאז ב = "// ניט קיין הערה /* אויך ניט */"
לאז ג = "שורה\n"
לאז ד = "א / (ב)"
```

`string-text.expected`:

```text
let א = "א/ב\\ג"
let ב = "// ניט קיין הערה /* אויך ניט */"
let ג = "שורה\n"
let ד = "א / (ב)"
```

#### `comments`

`comments.gikh`:

```text
// הערה מיט / און \ און //
לאז א = 1 /* בלאק / \ */ \ 2
/* /* אינעווייניק / */ \ */
```

`comments.expected`:

```text
// הערה מיט / און \ און //
let א = 1 /* בלאק / \ */ / 2
/* /* אינעווייניק / */ \ */
```

#### `regex`

`regex.gikh`:

```text
לאז א = #/\d+/\w*/#
לאז ב = #/[a-z]+\/x/#
לאז ג = ##/a/#b/##
לאז ד = #/
  a/b \ c
  /#
```

`regex.expected`:

```text
let א = #/\d+/\w*/#
let ב = #/[a-z]+\/x/#
let ג = ##/a/#b/##
let ד = #/
  a/b \ c
  /#
```


### 1.5 String fixtures (W03.4) — `Tests/Fixtures/W03/strings/`

One string literal per fixture, with no keywords, so that the lexer's output and
`SlashFlip.toModeC` agree. Each a `.gikh` and an `.expected` file.

#### `single-line`

`single-line.gikh`:

```text
"שלום, וועלט"
```

`single-line.expected`:

```text
"שלום, וועלט"
```

#### `escapes`

`escapes.gikh`:

```text
"א\"ב\\ג\n\t\0\u{5D0}"
```

`escapes.expected`:

```text
"א\"ב\\ג\n\t\0\u{5D0}"
```

#### `simple-interpolation`

`simple-interpolation.gikh`:

```text
"א /(ב) ג /(ד + 1)"
```

`simple-interpolation.expected`:

```text
"א \(ב) ג \(ד + 1)"
```

#### `nested-interpolation`

`nested-interpolation.gikh`:

```text
"א /(ב + "ג /(ד) ה") ו"
```

`nested-interpolation.expected`:

```text
"א \(ב + "ג \(ד) ה") ו"
```

#### `deep-nesting`

`deep-nesting.gikh`:

```text
"/(א ? "/(ב ? "/(ג)" : "")" : "")"
```

`deep-nesting.expected`:

```text
"\(א ? "\(ב ? "\(ג)" : "")" : "")"
```

#### `multi-line`

`multi-line.gikh`:

```text
"""
    שורה /(א)
    "ציטאט" און ""
    המשך \
    ענדע
    """
```

`multi-line.expected`:

```text
"""
    שורה \(א)
    "ציטאט" און ""
    המשך \
    ענדע
    """
```

#### `raw`

`raw.gikh`:

```text
#"רוי \(ניט) /#(יא) "ציטאט" \n"#
```

`raw.expected`:

```text
#"רוי \(ניט) \#(יא) "ציטאט" \n"#
```

#### `raw-two`

`raw-two.gikh`:

```text
##"א "# /#(ניט) /##(יא)"##
```

`raw-two.expected`:

```text
##"א "# /#(ניט) \##(יא)"##
```

#### `raw-multi-line`

`raw-multi-line.gikh`:

```text
#"""
    רוי /#(א) "\(ניט)" """ ניט דער סוף
    """#
```

`raw-multi-line.expected`:

```text
#"""
    רוי \#(א) "\(ניט)" """ ניט דער סוף
    """#
```

#### `empty`

`empty.gikh`:

```text
""
```

`empty.expected`:

```text
""
```

#### `slash-escape`

`slash-escape.gikh`:

```text
"א\u{2F}(ב)"
```

`slash-escape.expected`:

```text
"א\u{2F}(ב)"
```

#### `markers-in-text`

`markers-in-text.gikh`:

```text
"א⟨RLM⟩ב⟨LRI⟩c⟨PDI⟩"
```

`markers-in-text.expected`:

```text
"א⟨U+200F⟩ב⟨U+2066⟩c⟨U+2069⟩"
```

#### `code-in-interpolation`

`code-in-interpolation.gikh`:

```text
"/(ליסטע.מאפע(/.נאמען)) /(א \ 2)"
```

`code-in-interpolation.expected`:

```text
"\(ליסטע.מאפע(\.נאמען)) \(א / 2)"
```


---

## 2. W03.1 — every keyword converts Yiddish → English and back; the table comes from the lexicon

### 2.1 The generated table (`W03_1_KeywordTable`)

1. `generate(from:)` on §1.1: `rows` equal the 50 rows of §1.2 (english equal, yiddish scalars
   equal, tier equal, order equal); `issues` equal the 66 issues of §1.2 in order.
2. `SwiftKeywords.all.count == 115`, no duplicates, and its first and last elements are
   `"associatedtype"` and `"unsafe"`. (The list's content is the specification; the test pins it
   so that a change is a visible lock change.)
3. Candidates do not count: `while` (only a candidate, `בשעת`) has a `noRow`.

### 2.2 Every row converts both ways (`W03_1_KeywordTable`, parameterized over T's rows)

For each row R of T:

- `try ModeBLexer(keywords: T).lex(R.yiddish)` has exactly one token. Its `kind` is
  `.poundKeyword` if `R.english` starts with `#`, else `.word`; its `output` and its
  `keywordSpelling` are `R.english`; `lexed.output == R.english`.
- `T.english(forYiddish: R.yiddish) == R.english`.
- `T.yiddish(forEnglish: R.english)` has exactly the scalars of `R.yiddish`.

And at token level, for **every** corpus fixture (§1.3): for every token with a
`keywordSpelling` k, `T.yiddish(forEnglish: k)` has exactly the scalars of the token's text (for a
backticked word, of the text between the backticks).

### 2.3 Adding to the fixture lexicon changes the table

Build a second lexicon from §1.1's three texts with one change, and compare with T. "Append" means
adding the line at the very end of `canonical.yaml`'s text (after the trailing comment), so the new
entry is on **line 50**.

| Change | Expected |
|---|---|
| append `  - {yiddish: בשעת, english: while, keyword: true, note: placeholder}` | rows = T's rows with `KeywordRow(english: "while", yiddish: "בשעת", tier: .canonical)` inserted directly after the `where` row (51 rows); the `noRow` for `while` is gone (65 issues) |
| append `  - {yiddish: אדער, english: elseif, note: placeholder}` | `#elseif` ↔ `#אדער` (`.canonical`) inserted directly after `#else`; its `noRow` gone |
| delete line 28 (`get`) | the `get` row is gone; issues gain `.noRow(keyword: "get", reasons: [.untranslated(word: "get")])` at `get`'s position (after `final`'s issue, before `indirect`'s) |
| change line 4 of `suggested.yaml` to `  - {yiddish: וועט, english: will, sense: future, note: placeholder}` and append to the end of `suggested.yaml` (line 9) `  - {yiddish: ווילן, english: will, sense: want, note: placeholder}` | `willSet` has no row: `.noRow(keyword: "willSet", reasons: [.ambiguous(word: "will", candidates: [<suggested.yaml:4 וועט will future>, <suggested.yaml:9 ווילן will want>])])` (the word is `will`, lower case, as it appears in `willSet`) |

### 2.4 Exact scalars (task 0029)

- `lex("\u{05D5}\u{05D5}\u{FB2E}\u{05E8}\u{05E3}")` (`throw`'s word with the presentation form
  U+FB2E for א⟨U+05B7⟩): one `.word` token, `keywordSpelling == nil`, output = input scalars.
  `T.english(forYiddish:)` of it is nil.
- `try KeywordTable(rows: [KeywordRow(english: "if", yiddish: "\u{05D0}\u{05B7}", tier: .canonical), KeywordRow(english: "else", yiddish: "\u{FB2E}", tier: .canonical)])`
  succeeds (different scalars are not duplicates), and `english(forYiddish: "\u{FB2E}") == "else"`.

### 2.5 Errors

Each from §1.1 with one line appended to `canonical.yaml` (line 50):

| Appended | Error |
|---|---|
| `  - {yiddish: אייגנשאפט, english: property, keyword: true, note: placeholder}` | `.notASwiftKeyword(EntryReference(tier: .canonical, location: SourceLocation(file: "canonical.yaml", line: 50), yiddish: "אייגנשאפט", english: "property", sense: nil))` |
| `  - {yiddish: אדער, english: elseif, keyword: true, note: placeholder}` | `.notASwiftKeyword(…line 50, yiddish: "אדער", english: "elseif", sense: nil)` |
| `  - {yiddish: באשטימען, english: set, sense: value, keyword: true, note: placeholder}` | `.conflictingKeywordEntries(first: EntryReference(tier: .canonical, location: …line 29, yiddish: "שטעל", english: "set", sense: "assign"), second: EntryReference(tier: .canonical, location: …line 50, yiddish: "באשטימען", english: "set", sense: "value"))` |
| `  - {yiddish: אין, english: inout, keyword: true, note: placeholder}` | `.duplicateYiddish(first: KeywordRow(english: "inout", yiddish: "אין", tier: .canonical), second: KeywordRow(english: "in", yiddish: "אין", tier: .canonical))` (`inout` comes first in `SwiftKeywords.all`) |

And `KeywordTable(rows: [KeywordRow(english: "in", yiddish: "אין", tier: .canonical), KeywordRow(english: "inout", yiddish: "אין", tier: .canonical)])`
throws `.duplicateYiddish(first: <the in row>, second: <the inout row>)`: `init(rows:)` keeps the
order it is given.

### 2.6 Dictionary 1

- `T.dictionaryEntries.count == 50`; entry i is `DictionaryEntry(dictionary: .keywords, namespace: .keywords, english: Signature(baseName: rows[i].english, argumentLabels: nil), yiddish: Signature(baseName: rows[i].yiddish, argumentLabels: nil), location: nil)`.
- `try NameMap(entries: T.dictionaryEntries)` succeeds.
- `LexiconCheck.missingWords(in: T.dictionaryEntries, lexicon: <§1.1>) == []`.

### 2.7 The compiled-table source

Lexicon (inline YAML, labels as in §0.4): canonical entries
`{yiddish: פונקציע, english: func, keyword: true, note: placeholder}` (line 4) and
`{yiddish: זיך, english: self, keyword: true, note: placeholder}` (line 5); suggested entry
`{yiddish: אויב, english: if, keyword: true, note: placeholder}` (line 4); candidates empty.
`generate(...).table.swiftSource()` is exactly (each line ends with `\n`, including the last):

```swift
// GENERATED by `gikh lexicon --keyword-table`. Do not edit.
// Dictionary 1, built from the canonical and suggested tiers (docs/mode-b-lexer.md).

extension KeywordTable {
    static let compiledRows: [KeywordRow] = [
        KeywordRow(english: "func", yiddish: "\u{05E4}\u{05D5}\u{05E0}\u{05E7}\u{05E6}\u{05D9}\u{05E2}", tier: .canonical),
        KeywordRow(english: "if", yiddish: "\u{05D0}\u{05D5}\u{05D9}\u{05D1}", tier: .suggested),
        KeywordRow(english: "self", yiddish: "\u{05D6}\u{05D9}\u{05DA}", tier: .canonical),
        KeywordRow(english: "Self", yiddish: "\u{05F4}\u{05D6}\u{05D9}\u{05DA}", tier: .canonical),
        KeywordRow(english: "#if", yiddish: "\u{0023}\u{05D0}\u{05D5}\u{05D9}\u{05D1}", tier: .suggested),
    ]
}
```

and `try KeywordTable(rows: []).swiftSource()` is exactly:

```
// GENERATED by `gikh lexicon --keyword-table`. Do not edit.
// Dictionary 1, built from the canonical and suggested tiers (docs/mode-b-lexer.md).

extension KeywordTable {
    static let compiledRows: [KeywordRow] = []
}
```

(Write these expected texts in the test with `\u{…}` escapes written as `\\u{…}` in a normal
Swift string, or in a raw string `#"…"#` where `\u{05E4}` is literal text.)

---

## 3. W03.2 — markers between tokens are removed; a marker inside a name is an error

Inline inputs (escaped notation, decoded by the helper). `lex` is `ModeBLexer(keywords: T).lex`.
Positions are `TextPosition(offset:utf8Offset:line:column:)`.

### 3.1 Removed between tokens

| Input | `lexed.output` |
|---|---|
| `⟨RLM⟩    ⟨RLI⟩לאז ארט = ⟨LRI⟩Locale⟨PDI⟩(״קענונג: קאד)⟨PDI⟩` (the design doc's example) | `    let ארט = Locale(״קענונג: קאד)` |
| `⟨RLM⟩⟨RLI⟩⟨LRI⟩⟨PDI⟩לאז⟨PDI⟩ ⟨RLI⟩א⟨PDI⟩` | `let א` |

For the first: the `.marker` tokens are exactly five, at (offset, utf8Offset, line, column)
(0, 0, 1, 1) U+200F; (5, 7, 1, 6) U+2067; (16, 26, 1, 17) U+2066; (23, 35, 1, 24) U+2069;
(38, 62, 1, 39) U+2069. The token kinds in order are: marker, whitespace, marker, word (`לאז`,
output `let`, keywordSpelling `let`), whitespace, word (`ארט`), whitespace, operator (`=`),
whitespace, marker, word (`Locale`), marker, punctuation `(`, word (`״קענונג`), punctuation `:`,
whitespace, word (`קאד`), punctuation `)`, marker.

Also: every corpus fixture (§1.3) has markers on every non-empty line, and W03.5 requires its
output to equal `.expected`, which has none.

### 3.2 Inside a token: errors

| Input | Error |
|---|---|
| `לאז דאט⟨RLM⟩ן = 1` | `.markerInsideToken(marker: "\u{200F}", position: (7, 13, 1, 8))` |
| same with `⟨LRI⟩`, `⟨RLI⟩`, `⟨FSI⟩`, `⟨PDI⟩` in place of `⟨RLM⟩` | the same, with that marker |
| `לא⟨RLM⟩ז א = 1` (inside a keyword word) | `.markerInsideToken(marker: "\u{200F}", position: (2, 4, 1, 3))` |
| `לאז א = ב⟨LRI⟩Foo⟨PDI⟩` (would join `ב` and `Foo` into one name) | `.markerInsideToken(marker: "\u{2066}", position: (9, 14, 1, 10))` |
| `לאז א = 1⟨RLM⟩2` | `.markerInsideToken(marker: "\u{200F}", position: (9, 13, 1, 10))` |
| `לאז א = ב =⟨PDI⟩= ג` | `.markerInsideToken(marker: "\u{2069}", position: (11, 16, 1, 12))` |
| `#⟨LRI⟩אויב טעסט` | `.markerInsideToken(marker: "\u{2066}", position: (1, 1, 1, 2))` |
| `לאז א = #⟨FSI⟩"ב"#` | `.markerInsideToken(marker: "\u{2068}", position: (9, 13, 1, 10))` |
| `לאז א = 1 /⟨RLM⟩/ הערה` | `.markerInsideToken(marker: "\u{200F}", position: (11, 15, 1, 12))` |

### 3.3 Inside string text and comments: kept

| Input | `lexed.output` |
|---|---|
| `לאז א = ⟨FSI⟩"א⟨RLM⟩ב"⟨PDI⟩` | `let א = "א⟨RLM⟩ב"` (the RLM is still there) |
| `לאז א = 1 // הערה⟨RLM⟩ ⟨LRI⟩x⟨PDI⟩` | `let א = 1 // הערה⟨RLM⟩ ⟨LRI⟩x⟨PDI⟩` (all three kept, inside the comment) |

String fixture `markers-in-text` (§1.5) checks the same through W03.4.

### 3.4 Other invisible characters (task 0026's default)

| Input | Result |
|---|---|
| `לאז א⟨U+200B⟩ = 1` | `.forbiddenCharacter(scalar: "\u{200B}", position: (5, 9, 1, 6))` |
| `לאז א = 1⟨U+200E⟩` (LRM is not one of the five) | `.forbiddenCharacter(scalar: "\u{200E}", position: (9, 13, 1, 10))` |
| `לאז⟨U+061C⟩ א = 1` | `.forbiddenCharacter(scalar: "\u{061C}", position: (3, 6, 1, 4))` |
| `לאז א⟨U+00AD⟩ב = 1` (inside a name) | `.forbiddenCharacter(scalar: "\u{00AD}", position: (5, 9, 1, 6))` |
| `⟨U+FEFF⟩לאז א = 1` | `.forbiddenCharacter(scalar: "\u{FEFF}", position: (0, 0, 1, 1))` |
| `לאז א = "⟨U+200B⟩⟨U+061C⟩"` | no error; output `let א = "⟨U+200B⟩⟨U+061C⟩"` |
| `לאז⟨U+00A0⟩א = 1` | `.unexpectedCharacter(scalar: "\u{00A0}", position: (3, 6, 1, 4))` |
| `לאז א = 'ב'` | `.unexpectedCharacter(scalar: "'", position: (8, 12, 1, 9))` |

---

## 4. W03.3 — slashes

For each fixture of §1.4 (each its own `@Test` or parameterized case, as the criterion asks
"each case in its own fixture"):

- `try lex(decoded .gikh).output` has exactly the scalars of the decoded `.expected`;
- `try ModeBParser.parse(decoded .gikh, keywords: T).diagnostics.isEmpty`;
- `SlashFlip.toModeB(SlashFlip.toModeC(x)) == x` (scalars).

What each one shows:

| Fixture | Shows |
|---|---|
| `division` | `\` → `/` for division, with and without spaces, and `\=` → `/=` |
| `keypath` | `/` → `\` for key paths with an explicit root, an implicit root, a nested path, as an argument, and an array-type root |
| `interpolation` | `/(` → `\(` in strings, including an interpolation whose code contains division |
| `string-text` | `/`, `\\`, `//`, `/*`, `\n` and `/ (` in string text are unchanged |
| `comments` | `/` and `\` in line comments, block comments and nested block comments are unchanged; the code `\` between them becomes `/` |
| `regex` | extended regex literals `#/…/#`, `##/…/##` and a multi-line one are unchanged, delimiters and contents (including `\/`, `/` and `\`) |

Bare `/…/` regex literals are **not** in the locked W03.3 tests: their meaning waits for the
user's answer (ML §5.2, R1 vs R2). See §9.

Errors (inline):

| Input | Error |
|---|---|
| `לאז א = ב \\ ג` (Mode B `\\` would be `//`) | `.slashFormsComment(position: (10, 15, 1, 11))` |
| `לאז א = ב \// הערה` | `.slashFormsComment(position: (10, 15, 1, 11))` |
| `לאז א = ב *\ ג` (`*/`) | `.slashFormsComment(position: (10, 15, 1, 11))` |
| `לאז א = 1 /* /* */` | `.unterminatedBlockComment(start: (10, 14, 1, 11))` |
| `לאז א = #/ab` | `.unterminatedRegex(start: (8, 12, 1, 9))` |
| `` לאז `א = 1 `` | `.unterminatedBacktick(start: (4, 7, 1, 5))` |

`SlashFlip.toModeB` with a code `\` directly before `/` or `*`: `SlashFlip.toModeB(#"א \/ ב"#)`
throws `.slashFormsComment(position: (2, 3, 1, 3))`.

---

## 5. W03.4 — every string-literal form round-trips exactly

For each fixture of §1.5 (parameterized), with `b` = decoded `.gikh` and `c` = decoded
`.expected`:

1. `try lex(b).output` has exactly the scalars of `c`.
2. `try SlashFlip.toModeC(b)` has exactly the scalars of `c`.
3. `try SlashFlip.toModeB(c)` has exactly the scalars of `b` (the round trip).
4. `try ModeBParser.parse(b, keywords: T).diagnostics.isEmpty`.

Token kinds, for two fixtures (asserted in order, the whole list):

- `nested-interpolation`: stringOpen, stringText, interpolationOpen, word, whitespace, operator,
  whitespace, stringOpen, stringText, interpolationOpen, word, interpolationClose, stringText,
  stringClose, interpolationClose, stringText, stringClose, newline. The two `interpolationOpen`
  tokens have text `/(` and output `\(`.
- `raw`: stringOpen (`#"`), stringText (`רוי \(ניט) `), interpolationOpen (text `/#(`, output
  `\#(`), word (`יא`), interpolationClose, stringText (` "ציטאט" \n`), stringClose (`"#`),
  newline.

Errors (inline):

| Call | Error |
|---|---|
| `lex("\"ב \\(ג)\"")`, i.e. Mode B `"ב \(ג)"` | `.backslashInterpolation(position: (3, 4, 1, 4))` |
| Mode B `#"ב \#(ג)"#` | `.backslashInterpolation(position: (4, 5, 1, 5))` |
| Mode B `"ב` + `\n` | `.unterminatedString(start: (0, 0, 1, 1))` |
| Mode B `"""` + `\n` + `ב` + `\n` | `.unterminatedString(start: (0, 0, 1, 1))` |
| `SlashFlip.toModeB` of Mode C `"א/(ב)"` | `.unrepresentableSlashParen(position: (2, 2, 1, 3))` |
| `SlashFlip.toModeB` of Mode C `#"א/#(ב)"#` | `.unrepresentableSlashParen(position: (3, 3, 1, 4))` |
| `SlashFlip.toModeC` of Mode B `"ב \(ג)"` | `.backslashInterpolation(position: (3, 4, 1, 4))` |

(In the UTF-8 offsets above, Hebrew letters are two bytes each; `"`, `#`, `/`, `\`, `(` and space
are one.)

---

## 6. W03.5 — the corpus parses, and every name has its expected role

For each corpus fixture `functions`, `types`, `closures`, `control`, `accessors`, `effects`,
`imports` (parameterized), with `p = try ModeBParser.parse(decoded .gikh, keywords: T)`:

1. `p.lexed.output` has exactly the scalars of the decoded `.expected`.
2. `p.diagnostics.isEmpty`.
3. `p.names`, mapped to `(range.start.line, role, occurrence, keywordSpelling, text scalars)`,
   equals the `.roles` file's lines, in order, with the same count.

Coverage of the corpus (the criterion's list):

| Topic | Where |
|---|---|
| functions with labels; `_`; default argument; function reference `f(א:דורך:)` | `functions` |
| operators, compound assignment `\=`, division | `functions` |
| struct, class, enum (with associated values), protocol, extension, `associatedtype`, `typealias`, `static`, `private`, `init`, `self`, `Self` | `types` |
| generics with a constraint and a `where` clause | `types` |
| closures, `$0`, a named closure parameter, trailing closures | `closures` |
| property wrapper `@״צושטאנד`, attribute `@escaping` | `closures` |
| key paths (explicit and implicit root) | `closures` |
| optional chaining `?.`, `??` | `closures` |
| `switch`/`case`/`default` and `.default` (enum case `` `שטאנדארט` ``), `guard`, `for … in … where`, `if`/`else`, `continue`, `break`, `true`/`false`/`nil`, `#if`/`#else`/`#endif` | `control` |
| `get`/`set`, `willSet(…)`, computed property, `subscript` with `get`, `mutating`, `newValue` | `accessors` |
| `async`, `await`, `throws`, `try`, `throw` (the pointed keyword word), `do`/`catch` | `effects` |
| imports of Yiddish-named modules (`״באזיס`, `״באזיס.״טייל־מאדול`), `some`, `any`, interpolation with nested expressions and a nested string | `imports` |
| contextual keywords used as names | `contextual` (W03.6) |

---

## 7. W03.6 — contextual keywords used as names are handled as Swift handles them

### 7.1 `contextual` (§1.3)

`p = try ModeBParser.parse(decoded contextual.gikh, keywords: T)`:

1. `p.lexed.output` equals `contextual.expected`; `p.diagnostics.isEmpty`.
2. `p.names` equals `contextual.roles` (as in §6).
3. `p.keywords`, mapped to `(range.start.line, english, text scalars)`, equals
   `contextual.keywords`, in order.
4. Every token of `p.lexed.tokens` with a `keywordSpelling` appears exactly once in `p.names`
   (with that `keywordSpelling`) or in `p.keywords` (compare by `range`), never both.

What it shows, line by line: `get`, `set`, `async` as variable names (1–3); `some` as a function
name, `in` and `default` as argument labels, `any` as a parameter name (4–5); `willSet` as a
property name (7) next to `get`/`set` accessors (8–9) and a real `willSet` observer (12);
`willSet` after `.` (15); a backticked reserved word `` `קלאס` `` (16); `Type` as a keyword in
type position and as a `member` identifier in expression position (17; ML §8.5); `Self` and
`nil` (18).

### 7.2 Where Swift does not allow it

- `לאז פאר = 1` + `\n` (`for` as a variable name; `let for = 1` is an error in Swift):
  `p.diagnostics` is not empty and `p.diagnostics[0].position == TextPosition(offset: 4, utf8Offset: 7, line: 1, column: 5)`
  (the start of `פאר`).
- `` לאז `פאר` = 1 `` + `\n`: no diagnostics; `p.names` is exactly one occurrence: line 1,
  `.value`, `.declaration`, `keywordSpelling == "for"`, text `` `פאר` ``.
- A word shared with a keyword (§1.2's `before` ↔ פאר) behaves exactly like the keyword: the same
  `לאז פאר = 1` input is the error case above. (This is the cost reported by `sharedYiddish`.)

---

## 8. Supporting tests

- The lexer invariants of §0.8 on every `.gikh` fixture in §1.3–§1.5 (one parameterized test).
- Positions across lines: lex `"לאז א = 1\r\nלאז ב = 2\rלאז ג = 3\n"`; the word token `לאז` on
  the second line starts at (11, 15, 2, 1) and the one on the third line at (21, 29, 3, 1); the
  `newline` tokens have texts `\r\n`, `\r`, `\n` and start at (9, 13, 1, 10), (20, 28, 2, 10),
  (30, 42, 3, 10).
- `BidiMarker.isMarker` is true for exactly U+200F, U+2066, U+2067, U+2068, U+2069 (sweep
  U+2000–U+206F and U+200E).

---

## 9. Not locked yet: bare regex literals

Write after the user answers ML §13 question 1, as a separate test file. Under R1: `lex("לאז ר = /אב/\n")`
gives tokens `keyPathSlash`, word `אב`, `keyPathSlash` (output `let ר = \אב\` + `\n`), and
`ModeBParser.parse` reports diagnostics. Under R2 it would be one regex token. Until then nothing
locked may depend on it.
