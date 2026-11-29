# W05 test plan

For the test writer. For each acceptance criterion W05.1–W05.6 it says which API calls, commands
or builds prove it, with which inputs, and what must come out. The behaviour is specified in
[`fmt-and-verify.md`](fmt-and-verify.md) (cited as FV §N) and in the doc comments of
`Sources/GikhCore/{ModeBFormatter,SpellingTable,RepairingLexer,CToB,Verify,ModeBErrorMessages}.swift`.
Swift tests use Swift Testing (D-0008); script checks follow the W04 scripts. The conventions of
[`w03-test-plan.md`](w03-test-plan.md) §0 and [`w04-test-plan.md`](w04-test-plan.md) §0 still
hold unless this plan says otherwise.

**Every Yiddish word in this plan is a placeholder** for testing only.

**How the expected outputs were made.** Every `.expected` file, every problem line and every
position below was produced by the reference implementation of FV (outside the repository, built
on the W03 code with a B→C that reproduces the six W04 golden Mode C files byte for byte), and
checked again after the fixtures were written in the notation: decoding each `.gikh`, formatting
it and comparing with the decoded `.expected` gives identical bytes for all of them; formatting
each `.expected` gives it back (idempotence); B→C→B of each `.expected` gives it back.

---

## 0. Ground rules

1. **Notation.** Fixtures under `Tests/Fixtures/W05/` (except `builds/`) are stored in the
   W03 notation and decoded before use: `⟨RLM⟩` U+200F, `⟨RLI⟩` U+2067, `⟨LRI⟩` U+2066, `⟨FSI⟩`
   U+2068, `⟨PDI⟩` U+2069, `⟨U+XXXX⟩` (4–6 uppercase hex digits) that scalar; a `⟨` or `⟩` left
   after decoding is a failure. **New in W05: trailing spaces are written `⟨U+0020⟩`** (one per
   space), so that no editor can strip them; tabs are `⟨U+0009⟩`, CR is `⟨U+000D⟩`, and points
   and presentation forms are `⟨U+05B7⟩`, `⟨U+FB2E⟩` etc. Write the decoder in `W05Support.swift`
   (copy W04's; do not import locked support code). In Swift source write scalars as `\u{200F}`;
   in YAML as `"\U000005B8"` (eight digits). **Never write `\u` followed by four hex digits
   without braces in any file**: the agent file tools silently turn it into the literal
   character. After writing each fixture, decode it and dump its scalars
   (`python3 -I -c 'import sys; print([hex(ord(c)) for c in open(sys.argv[1]).read()])' F`) and
   compare with the listing.
2. **Markers inside string text in the listings.** The notation does not distinguish a marker in
   code from one in string text or a comment: `markers-in-text` has markers inside a string and
   a comment, which stay there (FV §3.3). The decoded scalars are what count.
3. **Compare bytes.** Every fmt output, round-trip result and expected file is compared as
   `Array(a.utf8) == Array(b.utf8)`. **Nothing is ever removed from either side before comparing**
   (the handover's "what went wrong before": round trips were once made to pass by stripping bidi
   characters). The one place a test looks at output minus something is W05.5's insertion check
   (§6), which is an extra assertion next to an exact comparison, not a replacement for it.
4. **Tables.** The fixture lexicon `Tests/Fixtures/W05/lexicon/` (§1.1) is loaded with
   `Lexicon.load(canonical:suggested:candidates:)` (labels `"canonical.yaml"`, …) and called
   **L5**. **T5** = `try KeywordTable.generate(from: L5).table`; **S5** =
   `SpellingTable.generate(from: L5)`; **F** = the W04 fixture fallback table,
   `try FallbackTable.load(SourceText(text: <Tests/Fixtures/W04/fallbacks/table.yaml>, file:
   "table.yaml"))`; **D** = `ModeCDictionaries(keywords: T5, fallbacks: F)`; **V** =
   `Verifier(keywords: T5, spellings: S5, fallbacks: F)`. `fmt(x)` below means
   `try ModeBFormatter.format(x, spellings: S5).text`.
5. **Nothing in a Swift test reads `lexicon/` or uses `KeywordTable.compiled` or
   `SpellingTable.compiled`.** The scripts use the real tool.
6. **Do not extend** `GikhError`, `ModeBError`, `BToCError` or any W02–W04 enum. Do not import
   swift-syntax.
7. **Suites and files:** `W05_1_Idempotence`, `W05_2_Markers`, `W05_3_RoundTrip`,
   `W05_4_Verify`, `W05_5_Gershayim`, `W05_6_BuildForm`, `W05_8_SpellingTable`
   (`Tests/GikhCoreTests/W05_N_*.swift`), so `swift test --filter '\.W05_N_'` selects one
   criterion. Add `scripts/test-counts/W05` with the number of tests you lock.
8. **Files end with one `\n`** unless the listing says otherwise. Positions are 1-based line and
   column, columns in Unicode scalars of the input (markers and points count, B8).
9. **Locations:** `URL(filePath: #filePath).deletingLastPathComponent().appending(path:
   "../Fixtures/W05/…")`, read as UTF-8.

---

## 1. Fixtures

### 1.1 `Tests/Fixtures/W05/lexicon/`

The three files of `Tests/Fixtures/W04/lexicon/` with exactly these changes (and `W04` replaced by
`W05` in each closing comment line):

- `canonical.yaml`: the `switch` entry becomes
  `  - {yiddish: וועקסל, english: switch, keyword: true, variants: [װעקסל], note: placeholder}`
  (the variant begins with U+05F0, the ligature װ).
- `suggested.yaml`: after the `location` entry, two entries:

  ```yaml
    - {yiddish: ווערט, english: value, variants: [װערט], note: placeholder}
    - {yiddish: נאמען, english: name, variants: ["נא\U000005B8מען"], note: placeholder}
  ```
- `candidates.yaml`: unchanged apart from the comment.

S5's rows, in order: (װעקסל → וועקסל), (װערט → ווערט), (נא⟨U+05B8⟩מען → נאמען).

### 1.2 `Tests/Fixtures/W05/fmt/` — one fixture per line kind (W05.1, W05.2, W05.3, W05.5)

Each `X` is `X.gikh` (input, no markers in code except `remark`) and `X.expected` (`fmt` output
with S5). The line kinds: `code`, `tabs`, `blank` (empty and whitespace-only lines), `trailing`
(trailing whitespace), `comment-only`, `trailing-comment`, `block-comment` (one-line, several
lines, code after `*/`, a comment opened after code), `string` (several per line, interpolation,
a string nested in an interpolation, Latin in an interpolation, empty string), `raw-string`,
`multi-line-string` (with interpolation, closed before `)`, raw), `ltr-runs` (Latin names, member
access, `$foo`, `$0`, backticked Latin and Yiddish, `@objc`, a Yiddish attribute, `#selector`,
Greek and Cyrillic, a Hebrew word with a digit), `numbers`, `regex` (one-line, two `#`, multi-line),
`pound-if`, `backticks`, `crlf` (CR LF and a lone CR), `markers-in-text`, `remark` (wrong markers
between tokens, re-placed), `spelling` (presentation form, mark order, variant inside a compound
name, keyword variant, variant in a string and a comment left alone, variant inside backticks,
presentation form in a Latin-containing word), `gershayim` (W05.5).

#### `code`

`fmt/code.gikh`:

```text
אימפארט ״פרוב
סטרוקטור ״פונקט {
    בייטל איקס: ״צאל
    פונקציע העלפט() -> ״צאל {
        צוריק איקס \ 2
    }
}
```

`fmt/code.expected`:

```text
⟨RLM⟩⟨RLI⟩אימפארט ״פרוב⟨PDI⟩
⟨RLM⟩⟨RLI⟩סטרוקטור ״פונקט {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩בייטל איקס: ״צאל⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩פונקציע העלפט() -> ״צאל {⟨PDI⟩
⟨RLM⟩        ⟨RLI⟩צוריק איקס \ 2⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩}⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩
```

#### `tabs`

`fmt/tabs.gikh`:

```text
סטרוקטור ״א {
⟨U+0009⟩בייטל ב = 1
⟨U+0009⟩⟨U+0009⟩⟨U+0020⟩
⟨U+0009⟩ פונקציע ג() {}
}
```

`fmt/tabs.expected`:

```text
⟨RLM⟩⟨RLI⟩סטרוקטור ״א {⟨PDI⟩
⟨RLM⟩⟨U+0009⟩⟨RLI⟩בייטל ב = 1⟨PDI⟩
⟨RLM⟩⟨U+0009⟩⟨U+0009⟩⟨U+0020⟩
⟨RLM⟩⟨U+0009⟩ ⟨RLI⟩פונקציע ג() {}⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩
```

#### `blank`

`fmt/blank.gikh`:

```text
לאז א = 1

⟨U+0020⟩⟨U+0020⟩⟨U+0020⟩⟨U+0020⟩
לאז ב = 2

```

`fmt/blank.expected`:

```text
⟨RLM⟩⟨RLI⟩לאז א = 1⟨PDI⟩
⟨RLM⟩
⟨RLM⟩⟨U+0020⟩⟨U+0020⟩⟨U+0020⟩⟨U+0020⟩
⟨RLM⟩⟨RLI⟩לאז ב = 2⟨PDI⟩
⟨RLM⟩
```

#### `trailing`

`fmt/trailing.gikh`:

```text
לאז א = 1⟨U+0020⟩⟨U+0020⟩⟨U+0020⟩
לאז ב = 2⟨U+0009⟩
}⟨U+0020⟩⟨U+0020⟩
```

`fmt/trailing.expected`:

```text
⟨RLM⟩⟨RLI⟩לאז א = 1⟨PDI⟩⟨U+0020⟩⟨U+0020⟩⟨U+0020⟩
⟨RLM⟩⟨RLI⟩לאז ב = 2⟨PDI⟩⟨U+0009⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩⟨U+0020⟩⟨U+0020⟩
```

#### `comment-only`

`fmt/comment-only.gikh`:

```text
// הערה אויבן
/// דאקומענטאציע
סטרוקטור ״א {
    // אינעווייניק
    //
}
```

`fmt/comment-only.expected`:

```text
⟨RLM⟩⟨RLI⟩// הערה אויבן
⟨RLM⟩⟨RLI⟩/// דאקומענטאציע
⟨RLM⟩⟨RLI⟩סטרוקטור ״א {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩// אינעווייניק
⟨RLM⟩    ⟨RLI⟩//
⟨RLM⟩⟨RLI⟩}⟨PDI⟩
```

#### `trailing-comment`

`fmt/trailing-comment.gikh`:

```text
לאז א = 1 // הערה
לאז ב = ״ב()   // TODO: מער
בייטל ג = 3// נאענט
```

`fmt/trailing-comment.expected`:

```text
⟨RLM⟩⟨RLI⟩לאז א = 1 // הערה
⟨RLM⟩⟨RLI⟩לאז ב = ״ב()   // TODO: מער
⟨RLM⟩⟨RLI⟩בייטל ג = 3// נאענט
```

#### `block-comment`

`fmt/block-comment.gikh`:

```text
לאז א = 1 /* הערה */
/* א
   ב */ לאז ב = 2
/*
 * לאנג
 */
לאז ג = /* אינעווייניק */ 3
לאז ד = 4 /* פאנגט אן
   ענדיקט */
```

`fmt/block-comment.expected`:

```text
⟨RLM⟩⟨RLI⟩לאז א = 1 /* הערה */⟨PDI⟩
⟨RLM⟩⟨RLI⟩/* א
   ב */ ⟨RLI⟩לאז ב = 2⟨PDI⟩
⟨RLM⟩⟨RLI⟩/*
 * לאנג
 */
⟨RLM⟩⟨RLI⟩לאז ג = /* אינעווייניק */ 3⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז ד = 4 /* פאנגט אן
   ענדיקט */
```

#### `string`

`fmt/string.gikh`:

```text
לאז א = "שלום"
דרוקן("א", "ב")
דרוקן("גרויס: /(א) /(פונקט.העלפט())")
דרוקן("/(צונויף("אינעווייניק", 2))")
לאז ב = ""
דרוקן("Hello, /(name)!")
```

`fmt/string.expected`:

```text
⟨RLM⟩⟨RLI⟩לאז א = ⟨FSI⟩"שלום"⟨PDI⟩⟨PDI⟩
⟨RLM⟩⟨RLI⟩דרוקן(⟨FSI⟩"א"⟨PDI⟩, ⟨FSI⟩"ב"⟨PDI⟩)⟨PDI⟩
⟨RLM⟩⟨RLI⟩דרוקן(⟨FSI⟩"גרויס: /(א) /(פונקט.העלפט())"⟨PDI⟩)⟨PDI⟩
⟨RLM⟩⟨RLI⟩דרוקן(⟨FSI⟩"/(צונויף(⟨FSI⟩"אינעווייניק"⟨PDI⟩, 2))"⟨PDI⟩)⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז ב = ⟨FSI⟩""⟨PDI⟩⟨PDI⟩
⟨RLM⟩⟨RLI⟩דרוקן(⟨FSI⟩"Hello, /(⟨LRI⟩name⟨PDI⟩)!"⟨PDI⟩)⟨PDI⟩
```

#### `raw-string`

`fmt/raw-string.gikh`:

```text
לאז א = #"רוי "ציטאט" /#(ב) /(ניט)"#
לאז ג = ##"א "# /##(ד)"##
```

`fmt/raw-string.expected`:

```text
⟨RLM⟩⟨RLI⟩לאז א = ⟨FSI⟩#"רוי "ציטאט" /#(ב) /(ניט)"#⟨PDI⟩⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז ג = ⟨FSI⟩##"א "# /##(ד)"##⟨PDI⟩⟨PDI⟩
```

#### `multi-line-string`

`fmt/multi-line-string.gikh`:

```text
לאז טעקסט = """
    שורה איינס
    /(נאמען) אין מיטן
    """
דרוקן("""
    צוויי
    """)
לאז רוי = #"""
    /#(א)
    """#
```

`fmt/multi-line-string.expected`:

```text
⟨RLM⟩⟨RLI⟩לאז טעקסט = ⟨FSI⟩"""
    שורה איינס
    /(נאמען) אין מיטן
    """⟨PDI⟩
⟨RLM⟩⟨RLI⟩דרוקן(⟨FSI⟩"""
    צוויי
    """⟨PDI⟩⟨RLI⟩)⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז רוי = ⟨FSI⟩#"""
    /#(א)
    """#⟨PDI⟩
```

#### `ltr-runs`

`fmt/ltr-runs.gikh`:

```text
לאז ארט = Locale(״קענונג: קאד)
לאז א = Foo.bar(baz)
לאז ב = $foo + `class` + `קלאס` + $0
@objc פונקציע ג() {}
@״צושטאנד בייטל ד = #selector(foo)
לאז ו = x.count
לאז ז = Ελλάδα + Москва + איקס1
```

`fmt/ltr-runs.expected`:

```text
⟨RLM⟩⟨RLI⟩לאז ארט = ⟨LRI⟩Locale⟨PDI⟩(״קענונג: קאד)⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז א = ⟨LRI⟩Foo⟨PDI⟩.⟨LRI⟩bar⟨PDI⟩(⟨LRI⟩baz⟨PDI⟩)⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז ב = ⟨LRI⟩$foo⟨PDI⟩ + ⟨LRI⟩`class`⟨PDI⟩ + `קלאס` + $0⟨PDI⟩
⟨RLM⟩⟨RLI⟩⟨LRI⟩@objc⟨PDI⟩ פונקציע ג() {}⟨PDI⟩
⟨RLM⟩⟨RLI⟩@״צושטאנד בייטל ד = ⟨LRI⟩#selector⟨PDI⟩(⟨LRI⟩foo⟨PDI⟩)⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז ו = ⟨LRI⟩x⟨PDI⟩.⟨LRI⟩count⟨PDI⟩⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז ז = ⟨LRI⟩Ελλάδα⟨PDI⟩ + ⟨LRI⟩Москва⟨PDI⟩ + איקס1⟨PDI⟩
```

#### `numbers`

`fmt/numbers.gikh`:

```text
לאז א = 1_000 + 0x1F + 1.5e3 + 0b101
לאז ב = 0..<3
לאז ג = א.0
```

`fmt/numbers.expected`:

```text
⟨RLM⟩⟨RLI⟩לאז א = 1_000 + 0x1F + 1.5e3 + 0b101⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז ב = 0..<3⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז ג = א.0⟨PDI⟩
```

#### `regex`

`fmt/regex.gikh`:

```text
לאז א = #/[a-z]+/#
לאז ב = ##/\d+ "/" /##
לאז ג = #/
  [א-ת]+
  /#
```

`fmt/regex.expected`:

```text
⟨RLM⟩⟨RLI⟩לאז א = ⟨LRI⟩#/[a-z]+/#⟨PDI⟩⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז ב = ⟨LRI⟩##/\d+ "/" /##⟨PDI⟩⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז ג = ⟨LRI⟩#/
  [א-ת]+
  /#⟨PDI⟩
```

#### `pound-if`

`fmt/pound-if.gikh`:

```text
#אויב טעסט
לאז א = 1
#אנדערש
    לאז א = 2
#סוף
```

`fmt/pound-if.expected`:

```text
⟨RLM⟩⟨RLI⟩#אויב טעסט⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז א = 1⟨PDI⟩
⟨RLM⟩⟨RLI⟩#אנדערש⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩לאז א = 2⟨PDI⟩
⟨RLM⟩⟨RLI⟩#סוף⟨PDI⟩
```

#### `backticks`

`fmt/backticks.gikh`:

```text
רשימה ״מצב {
    פאל `שטאנדארט`, אנדער
}
לאז מ = ״מצב.`שטאנדארט`
```

`fmt/backticks.expected`:

```text
⟨RLM⟩⟨RLI⟩רשימה ״מצב {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩פאל `שטאנדארט`, אנדער⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז מ = ״מצב.`שטאנדארט`⟨PDI⟩
```

#### `crlf`

`fmt/crlf.gikh`:

```text
לאז א = 1⟨U+000D⟩
לאז ב = א \ 1  ⟨U+000D⟩לאז ג = ב⟨U+000D⟩
// הערה⟨U+000D⟩
```

`fmt/crlf.expected`:

```text
⟨RLM⟩⟨RLI⟩לאז א = 1⟨PDI⟩⟨U+000D⟩
⟨RLM⟩⟨RLI⟩לאז ב = א \ 1⟨PDI⟩  ⟨U+000D⟩⟨RLM⟩⟨RLI⟩לאז ג = ב⟨PDI⟩⟨U+000D⟩
⟨RLM⟩⟨RLI⟩// הערה⟨U+000D⟩
```

#### `markers-in-text`

`fmt/markers-in-text.gikh`:

```text
לאז א = "⟨RLM⟩טעקסט⟨LRI⟩b⟨PDI⟩"
// הערה ⟨RLI⟩ מיט ⟨PDI⟩ מארקערס
לאז ב = /* ⟨FSI⟩ */ 1
```

`fmt/markers-in-text.expected`:

```text
⟨RLM⟩⟨RLI⟩לאז א = ⟨FSI⟩"⟨RLM⟩טעקסט⟨LRI⟩b⟨PDI⟩"⟨PDI⟩⟨PDI⟩
⟨RLM⟩⟨RLI⟩// הערה ⟨RLI⟩ מיט ⟨PDI⟩ מארקערס
⟨RLM⟩⟨RLI⟩לאז ב = /* ⟨FSI⟩ */ 1⟨PDI⟩
```

#### `remark`

`fmt/remark.gikh`:

```text
⟨RLI⟩לאז א = 1⟨PDI⟩⟨RLM⟩
⟨RLM⟩⟨RLM⟩    ⟨LRI⟩בייטל⟨PDI⟩ ב = ⟨FSI⟩2⟨PDI⟩
⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז ג = ⟨FSI⟩"ג"⟨PDI⟩⟨PDI⟩
```

`fmt/remark.expected`:

```text
⟨RLM⟩⟨RLI⟩לאז א = 1⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩בייטל ב = 2⟨PDI⟩
⟨RLM⟩
⟨RLM⟩⟨RLI⟩לאז ג = ⟨FSI⟩"ג"⟨PDI⟩⟨PDI⟩
```

#### `spelling`

`fmt/spelling.gikh`:

```text
לאז ⟨U+FB2E⟩לף = 1
לאז ש⟨U+05C2⟩⟨U+05BC⟩ = 2
בייטל ווייט־װערט = 3
װעקסל א {
פאל ב: צוריק
}
לאז נא⟨U+05B8⟩מען = "װערט ⟨U+FB2E⟩"
// װערט נא⟨U+05B8⟩מען
לאז װערטער = `װערט`
לאז x = ⟨U+FB2E⟩b
```

`fmt/spelling.expected`:

```text
⟨RLM⟩⟨RLI⟩לאז א⟨U+05B7⟩לף = 1⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז ש⟨U+05BC⟩⟨U+05C2⟩ = 2⟨PDI⟩
⟨RLM⟩⟨RLI⟩בייטל ווייט־ווערט = 3⟨PDI⟩
⟨RLM⟩⟨RLI⟩וועקסל א {⟨PDI⟩
⟨RLM⟩⟨RLI⟩פאל ב: צוריק⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז נאמען = ⟨FSI⟩"װערט ⟨U+FB2E⟩"⟨PDI⟩⟨PDI⟩
⟨RLM⟩⟨RLI⟩// װערט נא⟨U+05B8⟩מען
⟨RLM⟩⟨RLI⟩לאז װערטער = `ווערט`⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז ⟨LRI⟩x⟨PDI⟩ = ⟨LRI⟩א⟨U+05B7⟩b⟨PDI⟩⟨PDI⟩
```

#### `gershayim`

`fmt/gershayim.gikh`:

```text
לאז ״א = ״ב(ור״ל: "״")
לאז ג = "\"״\"" // "ציטאט" און ״
לאז ד = #"״"״"#
/* ״ " ״ */
לאז ה = ״ור״ל.ג
```

`fmt/gershayim.expected`:

```text
⟨RLM⟩⟨RLI⟩לאז ״א = ״ב(ור״ל: ⟨FSI⟩"״"⟨PDI⟩)⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז ג = ⟨FSI⟩"\"״\""⟨PDI⟩ // "ציטאט" און ״
⟨RLM⟩⟨RLI⟩לאז ד = ⟨FSI⟩#"״"״"#⟨PDI⟩⟨PDI⟩
⟨RLM⟩⟨RLI⟩/* ״ " ״ */⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז ה = ״ור״ל.ג⟨PDI⟩
```

### 1.3 `Tests/Fixtures/W05/w04-corpus/` — fmt form of the W04 corpus (W05.1, W05.3)

`X.expected` = `fmt(decode(Tests/Fixtures/W04/corpus/X.gikh))` for the six W04 corpus fixtures
(their inputs are read from W04's locked files, not copied).

#### `w04-corpus/basics.expected`

```text
⟨RLM⟩⟨RLI⟩אימפארט ״פרוב⟨PDI⟩
⟨RLM⟩⟨RLI⟩// הערה: גארנישט ווערט דא געביטן, אויך ניט / און \ און אויב
⟨RLM⟩⟨RLI⟩סטרוקטור ״פונקט {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩בייטל איקס: ״צאל⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩בייטל ווייט־ווערט: ״צאל = 0⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩פונקציע העלפט() -> ״צאל {⟨PDI⟩
⟨RLM⟩        ⟨RLI⟩צוריק איקס \ 2⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩}⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩
⟨RLM⟩
⟨RLM⟩⟨RLI⟩לאז פונקט = ״פונקט(איקס: 8)⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז וועג = /״פונקט.איקס⟨PDI⟩
⟨RLM⟩⟨RLI⟩בייטל רעזולטאט = פונקט.איקס \ 4⟨PDI⟩
⟨RLM⟩⟨RLI⟩רעזולטאט \= 2⟨PDI⟩
⟨RLM⟩⟨RLI⟩אויב רעזולטאט > 1 {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩דרוקן(⟨FSI⟩"גרויס: /(רעזולטאט) /(פונקט.העלפט())"⟨PDI⟩)⟨PDI⟩
⟨RLM⟩⟨RLI⟩} אנדערש {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩דרוקן(⟨FSI⟩"⟨RLM⟩קליין \\ / און אויב"⟨PDI⟩)⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז מוסטער = ⟨LRI⟩#/א+/#⟨PDI⟩ /* א / ב */⟨PDI⟩
```

#### `w04-corpus/names.expected`

```text
⟨RLM⟩⟨RLI⟩אימפארט ״פרוב⟨PDI⟩
⟨RLM⟩
⟨RLM⟩⟨RLI⟩רשימה ״מצב {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩פאל `שטאנדארט`, אנדער⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩
⟨RLM⟩⟨RLI⟩פראטאקאל ״געשטאלט {}⟨PDI⟩
⟨RLM⟩
⟨RLM⟩⟨RLI⟩לאז מ = ״מצב.שטאנדארט⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז קריג = 1⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז עפעס = קריג + 1⟨PDI⟩
⟨RLM⟩⟨RLI⟩פונקציע מאך(אין צאל: ״צאל) -> ״צאל { צאל }⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז ז = מאך(אין: עפעס)⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז מעטא = ״מצב.״סארט.זיך⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז פראטא = ״געשטאלט.״פראטאקאל.זיך⟨PDI⟩
⟨RLM⟩⟨RLI⟩פונקציע נאמען(פון ט: ״מצב.״סארט) -> ״שורה { ⟨FSI⟩"/(ט)"⟨PDI⟩ }⟨PDI⟩
⟨RLM⟩
⟨RLM⟩⟨RLI⟩סטרוקטור ״קאסטן {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩בייטל ווערט = 0⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩בייטל טאפל: ״צאל {⟨PDI⟩
⟨RLM⟩        ⟨RLI⟩קריג { ווערט * 2 }⟨PDI⟩
⟨RLM⟩        ⟨RLI⟩שטעל(נייע) { ווערט = נייע \ 2 }⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩}⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩
⟨RLM⟩
⟨RLM⟩⟨RLI⟩#אויב טעסט⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז מאדע = 1⟨PDI⟩
⟨RLM⟩⟨RLI⟩#אנדערש⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז מאדע = 2⟨PDI⟩
⟨RLM⟩⟨RLI⟩#סוף⟨PDI⟩
```

#### `w04-corpus/modules.expected`

```text
⟨RLM⟩⟨RLI⟩אימפארט ״פרוב⟨PDI⟩
⟨RLM⟩⟨RLI⟩אימפארט ״פרוב־צוגאב⟨PDI⟩
⟨RLM⟩⟨RLI⟩אימפארט סטרוקטור ״פרוב־צוגאב.״קעסטל⟨PDI⟩
⟨RLM⟩⟨RLI⟩אימפארט פראסט⟨PDI⟩
⟨RLM⟩
⟨RLM⟩⟨RLI⟩לאז א: ״פרוב.״צאל = פראסט.פראסט־ווערט⟨PDI⟩
⟨RLM⟩⟨RLI⟩״פרוב.דרוקן(⟨FSI⟩"שלום /(א)"⟨PDI⟩)⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז ק = ״פרוב־צוגאב.״קעסטל()⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז ב = ק.״פרוב⟨PDI⟩
```

#### `w04-corpus/fallback.expected`

```text
⟨RLM⟩⟨RLI⟩אימפארט ״פרוב⟨PDI⟩
⟨RLM⟩
⟨RLM⟩⟨RLI⟩סטרוקטור ״באגריסונג: ״בליק {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩בייטל גוף: ״שורה { ⟨FSI⟩"שלום"⟨PDI⟩ }⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩סטרוקטור ״אינעווייניק {⟨PDI⟩
⟨RLM⟩        ⟨RLI⟩בייטל גוף = 1⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩}⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩
⟨RLM⟩
⟨RLM⟩⟨RLI⟩סטרוקטור ״סצענע־ביישפיל: ״פרוב.״סצענע, ״לויפער {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩בייטל גוף: ״צאל { 7 }⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩פונקציע לויפן() -> ״צאל { 0 }⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩
⟨RLM⟩
⟨RLM⟩⟨RLI⟩קלאס ״לויפער־קלאס: ״לויפער {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩פונקציע לויפן() -> ״צאל { 1 }⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩
⟨RLM⟩
⟨RLM⟩⟨RLI⟩סטרוקטור ״באדינגט: ״בליק {⟨PDI⟩
⟨RLM⟩⟨RLI⟩#אויב טעסט⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩בייטל גוף: ״שורה { ⟨FSI⟩"א"⟨PDI⟩ }⟨PDI⟩
⟨RLM⟩⟨RLI⟩#אנדערש⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩בייטל גוף: ״שורה { ⟨FSI⟩"ב"⟨PDI⟩ }⟨PDI⟩
⟨RLM⟩⟨RLI⟩#סוף⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩
⟨RLM⟩
⟨RLM⟩⟨RLI⟩סטרוקטור ״שפעטער {}⟨PDI⟩
⟨RLM⟩⟨RLI⟩פארלענגערונג ״שפעטער: ״בליק {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩בייטל גוף: ״שורה { ⟨FSI⟩"שפעטער"⟨PDI⟩ }⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩
⟨RLM⟩
⟨RLM⟩⟨RLI⟩סטרוקטור ״פשוט {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩בייטל גוף = ⟨FSI⟩"נישט"⟨PDI⟩⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩פונקציע לויפן() {}⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩
⟨RLM⟩
⟨RLM⟩⟨RLI⟩פונקציע מאכן(גוף: ״צאל) -> ״צאל {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩לאז לויפן = גוף + 1⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩צוריק לויפן⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז גוף = מאכן(גוף: 1)⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז אנדער = ״פשוט().גוף⟨PDI⟩
```

#### `w04-corpus/crlf.expected`

```text
⟨RLM⟩⟨RLI⟩לאז א = 1⟨PDI⟩⟨U+000D⟩
⟨RLM⟩⟨RLI⟩לאז ב = א \ 1⟨PDI⟩⟨U+000D⟩⟨RLM⟩⟨RLI⟩לאז ג = ב⟨PDI⟩
```

#### `w04-corpus/sourcemap.expected`

```text
⟨RLM⟩⟨RLI⟩אימפארט ״פרוב⟨PDI⟩
⟨RLM⟩⟨RLI⟩סטרוקטור ״ב: ״בליק {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩בייטל גוף: ״שורה { ⟨FSI⟩"/(1 \ 1)"⟨PDI⟩ }⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩
```

### 1.4 `Tests/Fixtures/W05/verify/` — W05.4

#### `verify/unformatted.gikh`

Identical to `fmt/code.gikh`.

#### `verify/misplaced.gikh`

```text
⟨RLM⟩⟨RLI⟩אימפארט ״פרוב⟨PDI⟩
⟨RLI⟩סטרוקטור ״פונקט {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩בייטל איקס: ⟨PDI⟩״צאל
⟨RLM⟩    ⟨RLI⟩פונקציע העלפט() -> ״צאל {⟨PDI⟩
⟨RLM⟩        ⟨RLI⟩צוריק ⟨LRI⟩איקס⟨PDI⟩ \ 2⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩}⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩
```

#### `verify/inside-token.gikh`

```text
⟨RLM⟩⟨RLI⟩אימפארט ״פרוב⟨PDI⟩
⟨RLM⟩⟨RLI⟩סטרוקטור ״פונקט {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩בייטל איק⟨LRI⟩ס: ״צאל⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩פונקציע העלפט() -> ״צאל {⟨PDI⟩
⟨RLM⟩        ⟨RLI⟩צוריק איקס \ 2⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩}⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩
```

#### `verify/variant.gikh`

```text
⟨RLM⟩⟨RLI⟩בייטל ווייט־װערט = 3⟨PDI⟩
⟨RLM⟩⟨RLI⟩װעקסל ווייט־ווערט {⟨PDI⟩
⟨RLM⟩⟨RLI⟩שטאנדארט: צוריק⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩
```

#### `verify/presentation-form.gikh`

```text
⟨RLM⟩⟨RLI⟩לאז ⟨U+FB2E⟩לף = 1⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז ש⟨U+05C2⟩⟨U+05BC⟩ = 2⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז ג = ⟨FSI⟩"⟨U+FB2E⟩"⟨PDI⟩⟨PDI⟩
```

#### `verify/latin-keyword.gikh`

```text
⟨RLM⟩⟨RLI⟩⟨LRI⟩func⟨PDI⟩ ה() {}⟨PDI⟩
⟨RLM⟩⟨RLI⟩⟨LRI⟩#if⟨PDI⟩ ⟨LRI⟩os⟨PDI⟩(⟨LRI⟩macOS⟨PDI⟩)⟨PDI⟩
⟨RLM⟩⟨RLI⟩⟨LRI⟩#endif⟨PDI⟩⟨PDI⟩
```

### 1.5 `Tests/Fixtures/W05/showcase/` — W05.7 and the round-trip corpus

`showcase.gikh`:

```text
// א ביישפיל: יעדער סארט שורה
אימפארט ״פרוב

/// א פונקט אויף א פלאך
סטרוקטור ״פונקט {
    בייטל איקס: ״צאל = 0 // האריזאנטאל
    בייטל ארט = Locale(״קענונג: קאד)
    פונקציע באשרייב() -> ״שורה {
        צוריק "פונקט /(איקס)"
    }
}

לאז טעקסט = """
    שורה איינס
    שורה צוויי
    """
לאז מוסטער = #/[a-z]+/#
#אויב טעסט
לאז מאדע = 1 /* פרובירן */
#סוף
```

`showcase.expected`:

```text
⟨RLM⟩⟨RLI⟩// א ביישפיל: יעדער סארט שורה
⟨RLM⟩⟨RLI⟩אימפארט ״פרוב⟨PDI⟩
⟨RLM⟩
⟨RLM⟩⟨RLI⟩/// א פונקט אויף א פלאך
⟨RLM⟩⟨RLI⟩סטרוקטור ״פונקט {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩בייטל איקס: ״צאל = 0 // האריזאנטאל
⟨RLM⟩    ⟨RLI⟩בייטל ארט = ⟨LRI⟩Locale⟨PDI⟩(״קענונג: קאד)⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩פונקציע באשרייב() -> ״שורה {⟨PDI⟩
⟨RLM⟩        ⟨RLI⟩צוריק ⟨FSI⟩"פונקט /(איקס)"⟨PDI⟩⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩}⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩
⟨RLM⟩
⟨RLM⟩⟨RLI⟩לאז טעקסט = ⟨FSI⟩"""
    שורה איינס
    שורה צוויי
    """⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז מוסטער = ⟨LRI⟩#/[a-z]+/#⟨PDI⟩⟨PDI⟩
⟨RLM⟩⟨RLI⟩#אויב טעסט⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז מאדע = 1 /* פרובירן */⟨PDI⟩
⟨RLM⟩⟨RLI⟩#סוף⟨PDI⟩
```

### 1.6 `Tests/Fixtures/W05/builds/unformatted/main.gikh` (stored raw, W05.6)

Read by the real tool, so stored **decoded**, with the real canonical keywords: the W04 file
`Tests/Fixtures/W04/builds/hello-package/Sources/hello/main.gikh` as it would be typed, with no
marker at all. In the notation (decode it, then store the raw scalars):

```text
אימפ⟨U+05BC⟩א⟨U+05B8⟩רט ״פרוב־יסוד

סטרוקטור ״באגריסונג {
    לא⟨U+05B8⟩ז נאמען: ״שורה

    פ⟨U+05BF⟩ונקציע טעקסט() -> ״שורה {
        צוריק "שלום, /(נאמען)!"
    }
}

לא⟨U+05B8⟩ז באגריסונג = ״באגריסונג(נאמען: "גיך")
דרוקן(באגריסונג.טעקסט())
פ⟨U+05BF⟩א⟨U+05B7⟩ר שלום־ווארט אין ["א", "ב"] {
    ״פרוב־יסוד.דרוקן(שלום־ווארט)
}
```

Check it before writing: its keyword spellings must equal those in
`Sources/GikhCore/Generated/CompiledKeywordTable.swift` (they are the ones the locked W04 fixture
uses).

---

## 2. W05.1 — `fmt` is idempotent on the whole corpus

`W05_1_Idempotence`, one parameterized test over the **corpus**: the decoded `.gikh` of every
fixture in `fmt/` (20), every `.expected` in `fmt/`, `w04-corpus/` and `showcase/`, the six W04
corpus inputs `Tests/Fixtures/W04/corpus/*.gikh`, and every W03 fixture
`Tests/Fixtures/W03/{corpus,slashes,strings}/*.gikh` (all 27 are accepted by `fmt`). For each
input `x`: `let once = fmt(x)`, `let twice = fmt(once)`; `twice` has exactly the bytes of `once`.

Also, for every `.expected` file `y` in `fmt/`, `w04-corpus/`, `showcase/`: `fmt(y)` has exactly
the bytes of `y` (fmt output is a fixed point), and
`try ModeBFormatter.format(y, spellings: S5).changes` is empty.

Script `scripts/checks/W05.1.sh` (`# name: gikh fmt is idempotent: running it twice gives the
same bytes as running it once, on the whole corpus`): run `swift test --filter '\.W05_1_'
-Xswiftc -warnings-as-errors` (exit 0, at least one test ran); then build `gikh`, decode every
`.gikh` of the corpus above into a temporary directory (keeping relative paths), run
`gikh fmt <dir>` twice, snapshotting SHA-256 of every file after each run; the snapshots must be
equal, and the first run must have changed every decoded W05 `fmt/*.gikh` (they have no markers).

---

## 3. W05.2 — marker placement follows the rule for each line kind

`W05_2_Markers`:

1. **Goldens**, parameterized over the 20 fixtures of §1.2: `fmt(decode(X.gikh))` has exactly the
   bytes of `decode(X.expected)`.
2. **Never inside a name, string text or comment.** For every fixture of §1.2, lex the decoded
   input and the decoded `.expected` with `ModeBLexer(keywords: try KeywordTable(rows: []))`
   (neither throws). For each token kind `stringText`, `lineComment`, `blockComment`, `regex`,
   the number of marker scalars inside tokens of that kind is the same in the input and in the
   output (`fmt` added none there; `markers-in-text` is the fixture where they are not zero: 3 in
   string text, 2 in a line comment, 1 in a block comment). No `word` token of any output
   contains a marker scalar.
3. **The rule, checked line by line** on every `.expected` of §1.2 and §1.5 (decoded), with the
   bare tokens (markers dropped) of the lexed output:
   - every line that starts at the start of the text or after a `newline` token at string depth
     0 begins with U+200F;
   - after it, if the line has indentation, the indentation, then U+2067 unless the line is
     blank or whitespace only;
   - every `stringOpen` token is directly preceded by U+2068, every `stringClose` directly
     followed by U+2069;
   - every `word` token containing a Latin, Greek or Cyrillic letter is directly preceded by
     U+2066 (or by `#`/`@` that is preceded by U+2066) and directly followed by U+2069; every
     `regex` token likewise; no other word is next to U+2066.
4. **Edge inputs** (inline strings, `fmt` with S5):

   | Input | Output |
   |---|---|
   | `""` | `""` |
   | `"\n"` | `"\u{200F}\n"` |
   | `"לאז א = 1"` (no final newline) | `"\u{200F}\u{2067}לאז א = 1\u{2069}"` |
   | `"  "` | `"\u{200F}  "` |
   | `"// א"` | `"\u{200F}\u{2067}// א"` |
   | `"\r\n\r"` | `"\u{200F}\r\n\u{200F}\r"` |

5. **Rejected input.** `ModeBFormatter.format(_:spellings:)` throws, with these errors (inputs
   decoded): `לאז איק⟨LRI⟩ס = 1\n` → `.markerInsideToken(marker: U+2066, position: TextPosition(offset: 7, utf8Offset: 13, line: 1, column: 8))`;
   `⟨U+FEFF⟩לאז א = 1\n` → `.forbiddenCharacter(scalar: U+FEFF, position: TextPosition(offset: 0, utf8Offset: 0, line: 1, column: 1))`;
   `לאז א = "\(ב)"\n` → `.backslashInterpolation(position: TextPosition(offset: 9, utf8Offset: 13, line: 1, column: 10))`.
6. **Messages** (`ModeBError.message`, FV §6.3), one assertion per case, for example
   `ModeBError.markerInsideToken(marker: "\u{2066}", position: p).message == "bidi marker LRI inside a token"`
   and `.forbiddenCharacter(scalar: "\u{FEFF}", position: p).message == "invisible character U+FEFF in code"`.

Script `scripts/checks/W05.2.sh` (`# name: bidi markers follow the design rule for every line
kind; none inside a name, string text or comment`): run `swift test --filter '\.W05_2_'`. The
real tool cannot be compared with the `.expected` files directly, because its spelling table
comes from the real lexicon, which may rewrite a placeholder word. So for each fixture of §1.2
except `spelling` (spellings are tested in Swift with L5), the script decodes `X.gikh` and
`X.expected`, replaces every Hebrew letter U+05D0–U+05EA by `א` (U+05D0) in **both** (test data
prepared identically on both sides before formatting; the formatted output itself is compared
whole), runs `gikh fmt -` on the prepared input and requires exactly the bytes of the prepared
`.expected`. First it checks that no row of the generated `CompiledSpellingTable.swift` has a
variant made only of U+05D0 scalars, and fails with that reason if one does.

---

## 4. W05.3 — B→C→B reproduces fmt output byte for byte

`W05_3_RoundTrip`, parameterized over the **round-trip corpus**: the 20 `fmt/*.expected`, the six
`w04-corpus/*.expected` and `showcase/showcase.expected` (27 texts). For each decoded `y`, with
`path = "/fixtures/<name>.gikh"`:

1. `let file = try BToC.transpile(y, gikhPath: path, dictionaries: D)`;
   `let back = try CToB.transpile(file.text, sourceMap: file.sourceMap, keywords: T5)`;
   `Array(back.utf8) == Array(y.utf8)`.
2. **Through the map file:** the same with `try SourceMap.parse(file.sourceMap.serialized())`.
3. **Only module and fallback entries are used:** the same with
   `SourceMap(gikhPath: path, entries: file.sourceMap.entries.filter { $0.kind == .module || $0.kind == .fallback })`.
4. For `w04-corpus/modules.expected` and `w04-corpus/fallback.expected`, the filtered map of item 3
   is not empty (6 `module` entries; 7 `fallback` entries), so the restoring path is exercised.

Other C→B behaviour:

5. **Header.** `CToB.transpile("let a = 1\n", sourceMap: SourceMap(gikhPath: "/x.gikh", entries: []), keywords: T5)`
   throws `.headerMismatch`; so does a Mode C text whose header names `/y.gikh` with that map.
6. **Map mismatch.** Take `w04-corpus/modules.expected`'s B→C output and its map; replace the
   first `module` entry's `swiftText` with `_ניט`: `CToB.transpile` throws
   `.sourceMapMismatch(<that changed entry>)`.
7. **Latin keywords are not recoverable** (FV §5.4): for `latin-keyword.gikh` of §1.4 (decoded),
   B→C then C→B gives a text whose first line is `⟨RLM⟩⟨RLI⟩פונקציע ה() {}⟨PDI⟩` (decoded) — not
   the input; the test asserts the exact first line.

Script `scripts/checks/W05.3.sh` (`# name: B→C→B reproduces fmt output byte for byte, raw bytes,
nothing stripped`): run `swift test --filter '\.W05_3_'`; then, with the built `gikh` and the
**real** tables, for each of the four W04 build fixtures (`Tests/Fixtures/W04/builds/…/main.gikh`,
real keywords, modules `״פרוב־יסוד`/`״פרוב־בליקן`, and for `hello-app`/`error-app` the fallback
`גוף` → `body` through their `gikh-fallbacks.yaml`): copy the file into a temporary directory `$W`,
run `gikh transpile-for-build $W/main.gikh $W/out/main.swift [--fallbacks <fixture>/gikh-fallbacks.yaml]`,
then `gikh to-yiddish $W/out/main.swift > $W/back.gikh`; `cmp $W/back.gikh $W/main.gikh` must
succeed. Also `$W/out/main.gikhmap` must contain at least one `module` line, and for the two apps
at least one `fallback` line (so the map really carried them).

---

## 5. W05.4 — `verify` fails on each problem and names it; passes on fmt output

`W05_4_Verify` (all through `V.verify(text, gikhPath: "<name>.gikh")`, problems compared as
`(position.line, position.column, message)` in order):

1. **Each problem kind**, decoded inputs of §1.4:

   | File | Line | Column | Message |
   |---|---|---|---|
   | `unformatted.gikh` | 1 | 1 | `not formatted: the file has no bidi markers` |
   | `misplaced.gikh` | 2 | 1 | `bidi markers here are ⟨RLI⟩; gikh fmt writes ⟨RLM⟩⟨RLI⟩` |
   | `misplaced.gikh` | 3 | 19 | `bidi markers here are ⟨PDI⟩; gikh fmt writes none` |
   | `misplaced.gikh` | 5 | 17 | `bidi markers here are ⟨LRI⟩; gikh fmt writes none` |
   | `inside-token.gikh` | 3 | 16 | `bidi marker LRI inside a token` |
   | `variant.gikh` | 1 | 15 | `non-official spelling "װערט"; the official spelling is "ווערט"` |
   | `variant.gikh` | 2 | 3 | `"װעקסל" is a spelling variant of the keyword "וועקסל" (switch); write it as "וועקסל" if the keyword is meant, or in backticks if it is a name` (D-0045, D-0048) |
   | `presentation-form.gikh` | 1 | 7 | `presentation-form letter U+FB2E in a name; the stored form is U+05D0 U+05B7` |
   | `presentation-form.gikh` | 2 | 7 | `marks on a letter not in canonical order` |
   | `latin-keyword.gikh` | 1 | 4 | `B→C→B changes "func" to "פונקציע"` |

   Nothing else: each of these files has exactly the problems listed for it.

   The `latin-keyword` line is the B→C→B check (FV §6.1 step 5); `inside-token` reports only the
   marker (the rest of that file is in fmt form once it is removed).
2. **Passes on fmt output:** `V.verify(y, …)` is empty for every text of the round-trip corpus
   (§4) and for `fmt(x)` of every input of the W05.1 corpus.
3. **Kinds.** The problems of item 1 have kinds `.noMarkers`, `.misplacedMarkers(found: [U+2067],
   expected: [U+200F, U+2067])` (misplaced line 2), `.markerInsideToken(U+2066)`,
   `.spellingVariant(variant: "װערט", official: "ווערט")`, `.presentationForm(scalar: U+FB2E,
   storedForm: [U+05D0, U+05B7])`, `.markOrder`, `.roundTripChanges(from: "func", to: "פונקציע")`
   (Yiddish compared by scalars).
4. **Unreadable.** `V.verify("לאז א = \"ב\n", gikhPath: "u.gikh")` is one problem at 1:9,
   `cannot be read: unterminated string literal`.
5. **B→C refusal.** `V.verify("\u{200F}\u{2067}#קוואל־ארט()\u{2069}\n", gikhPath: "s.gikh")` is one
   problem at 1:3, `B→C fails: #sourceLocation is not allowed in a .gikh file`.
6. **The repairing lexer.** `try ModeBLexer(keywords: T5).lexRemovingMarkersInsideTokens(decode("לא⟨RLM⟩ז א⟨LRI⟩ב = 1\n"))`:
   `removed` is `[(U+200F, 1:3), (U+2066, 1:7)]` (positions in the input; offsets 2 and 6);
   `lexed.source` is `לאז אב = 1\n`; its first token is the word `לאז` with `keywordSpelling`
   `"let"`; `inputPosition(of:)` of the position of `אב` (offset 4 in `lexed.source`) is offset 5,
   column 6. An input with no marker inside a token gives `removed == []` and `lexed` equal (tokens)
   to `lex`'s. A lexer error other than `markerInsideToken` is thrown with its input position:
   `"א⟨RLM⟩ב \"\n"` throws `.unterminatedString(start: <offset 4, line 1, column 5>)`.

Script `scripts/checks/W05.4.sh` (`# name: gikh verify fails on an unformatted file, a misplaced
marker, a non-official spelling and a presentation-form letter, naming each; it passes on fmt
output`): run `swift test --filter '\.W05_4_'`; then with the real tool, in a temporary directory:

- decode `verify/unformatted.gikh`, `misplaced.gikh`, `inside-token.gikh`,
  `presentation-form.gikh`; `gikh verify <file>` exits 1 and its output contains the lines of
  item 1 for that file (with the temporary path), and its last line is
  `<m> problems in 1 of 1 files`;
- a non-official spelling with the real lexicon: write a file whose only line is
  `⟨RLM⟩⟨RLI⟩לאז <V> = 1⟨PDI⟩` + LF, where `<V>` is the first `variant` of the generated
  `CompiledSpellingTable.swift` (read by the script) and `<O>` its official spelling;
  `gikh verify` exits 1 with the line
  `<file>:1:7: non-official spelling "<V>"; the official spelling is "<O>"`; if the table is
  empty the check fails with that reason;
- passes: decode every `fmt/*.gikh` into a directory `D`, run `gikh fmt D`, then `gikh verify D`
  exits 0 and prints `verified 20 files: no problems`;
- usage: `gikh verify` with no argument exits 64; `gikh verify x.txt` exits 64.

---

## 6. W05.5 — ״ and `"` are never swapped

`W05_5_Gershayim`, on `fmt/gershayim` (decoded input `x`, expected `y`):

1. `fmt(x)` has exactly the bytes of `y`.
2. The number of U+05F4 scalars and of U+0022 scalars is the same in `x` and in `fmt(x)` (12 of
   each).
3. **Insertion only:** walking `fmt(x)` and `x` together, every scalar of `fmt(x)` that does not
   equal the next unmatched scalar of `x` is one of the five markers, and all of `x` is matched.
   (This is how "unchanged apart from markers" is stated without removing anything from either
   text; item 1 is the exact comparison.)
4. The same three assertions with S5 replaced by `SpellingTable.none`.

Script `scripts/checks/W05.5.sh` (`# name: gikh fmt never changes ״ into " or the reverse; a mixed
fixture comes out unchanged apart from markers`): run `swift test --filter '\.W05_5_'`; then
`gikh fmt -` on the decoded `gershayim.gikh` and the same counts and insertion check in
`python3 -I`.

---

## 7. W05.6 — the build plugin rejects an unformatted `.gikh`

`W05_6_BuildForm`:

1. `BuildForm.firstDifference(_:)` (decoded inputs): `verify/unformatted.gikh` → line 1, column 1;
   `verify/misplaced.gikh` → line 2, column 1; `verify/presentation-form.gikh` → line 1, column 7;
   `verify/variant.gikh` → nil (build form has no spelling step); `verify/latin-keyword.gikh` →
   nil; every round-trip-corpus text (§4) → nil; `""` → nil.
2. It throws the lexer error for `verify/inside-token.gikh`:
   `.markerInsideToken(marker: U+2066, position: <line 3, column 16>)`.
3. `BuildForm.errorLine(input: "/p/main.gikh", position: <line 2, column 1>)` is exactly
   `/p/main.gikh:2:1: error: this file is not in gikh fmt form; run: gikh fmt /p/main.gikh`.

Script `scripts/checks/W05.6.sh` (`# name: the build plugin rejects an unformatted .gikh with a
message that names the file and says to run gikh fmt`):

1. In a fresh temporary directory `$P` (outside the repository): `Package.swift` = the W04
   `hello-package/Package.swift` with the two dependency paths replaced by the absolute paths of
   the repository root and of `Tests/Fixtures/W04/builds/wrapper`; `Package.resolved` copied from
   the W04 fixture; `Sources/hello/main.gikh` = `Tests/Fixtures/W05/builds/unformatted/main.gikh`.
   `swift build --package-path $P` must fail, and its output must contain a line that starts with
   `<realpath of $P>/Sources/hello/main.gikh:1:1: error: this file is not in gikh fmt form; run: gikh fmt `
   followed by that same path (SwiftPM may print the path as given or resolved; accept either
   `$P` or its realpath, consistently in both places). Strip colour escapes first.
2. `gikh transpile-for-build <that file> $W/out/main.swift` exits 1, prints the same line to
   standard error, and creates neither `$W/out/main.swift` nor `$W/out/main.gikhmap`.
3. `gikh compile <that file> -o $W/x` exits 1 with the same line and creates no `$W/x`.
4. Control: `gikh transpile-for-build` on the locked W04 `hello-package/Sources/hello/main.gikh`
   exits 0 (a build-form file is accepted).
5. Nothing is written in the repository (snapshot as in W04.6).

W04.4, W04.4b, W04.5, W04.6 and W01.4–W01.8 keep passing (the W04 build fixtures are in build
form; the spikes need the lock change of FV §8.3); `check.sh` runs them anyway.

---

## 8. W05.7 — evidence for the user

Not a test. FV §11: `showcase.expected` (decoded, stored raw at
`evidence/W05/showcase.gikh`) shown in TextEdit and in a fixed-LTR viewer; screenshots and the
CoreText visual-order transcript in `evidence/W05/`. Queue it with the other GUI checks.

---

## 9. W05.8 (proposed) — the compiled spelling table is current; `SpellingTable`

`W05_8_SpellingTable`:

1. `SpellingTable.generate(from: L5).rows` is exactly the three rows of §1.1, in that order
   (scalars compared).
2. `S5.official(forVariant: "װערט") == "ווערט"`; for `"ווערט"` and for a presentation-form spelling
   of a variant it is nil (exact scalars).
3. `try SpellingTable(rows: [r, r2])` with two rows of the same variant throws
   `.duplicateVariant(first: r, second: r2)`; `SpellingTable.none.rows` is empty.
4. `S5.swiftSource()` is exactly:

   ```
   // GENERATED by `gikh lexicon --spelling-table`. Do not edit.
   // Spelling variants and their official spellings, from the canonical and suggested tiers (docs/fmt-and-verify.md).

   extension SpellingTable {
       static let compiledRows: [SpellingRow] = [
           SpellingRow(variant: "\u{05F0}\u{05E2}\u{05E7}\u{05E1}\u{05DC}", official: "\u{05D5}\u{05D5}\u{05E2}\u{05E7}\u{05E1}\u{05DC}"),
           SpellingRow(variant: "\u{05F0}\u{05E2}\u{05E8}\u{05D8}", official: "\u{05D5}\u{05D5}\u{05E2}\u{05E8}\u{05D8}"),
           SpellingRow(variant: "\u{05E0}\u{05D0}\u{05B8}\u{05DE}\u{05E2}\u{05DF}", official: "\u{05E0}\u{05D0}\u{05DE}\u{05E2}\u{05DF}"),
       ]
   }
   ```

   (written in the test as a Swift string whose backslashes are doubled, or as a raw string
   `#"…"#`), and `SpellingTable.none.swiftSource()` ends with
   `    static let compiledRows: [SpellingRow] = []\n}\n`.

Script `scripts/checks/W05.8.sh` (`# name: the compiled spelling table is generated from the
current lexicon`): `gikh lexicon --spelling-table lexicon` into a temporary file; it must exit 0
and equal `Sources/GikhCore/Generated/CompiledSpellingTable.swift` byte for byte.

---

## 10. Notes for the test writer

- **Real lexicon versus fixture lexicon.** Spellings depend on the lexicon, which changes all the
  time. Swift tests use L5 only; scripts check spellings only through what they read from the
  generated table (§5) and never hard-code a real word.
- **B→C is W04's.** W05.3 and W05.4 call `BToC.transpile`; they need W04's implementation, which
  is being merged. The reference implementation's B→C reproduces W04's goldens, and the round trip
  passed on all 27 texts with it.
- **The spikes** need a reviewed lock change before W05's build check lands (FV §8.3); the
  orchestrator schedules it with the W05 implementation, after W04's `\(` change.
- **Timing.** W05.6 builds a fresh package (about 20 s for `gikh` with swift-syntax).
- **Checks never run each other** (D-0011); scripts run from the repository root with
  `GIKH_ROOT` set.
