# W06 test plan

For the test writer. For each acceptance criterion W06.1–W06.5 (and the proposed W06.6) it says
which API calls, commands or builds prove it, with which inputs, and what must come out. The
behaviour is specified in [`a-to-b.md`](a-to-b.md) (cited as AB §N) and in the doc comments of
`Sources/GikhCore/{ABDictionaries,AToB,CompilerIndex,ProjectDictionaryWriter,CompiledLexicon}.swift`.
Swift tests use Swift Testing (D-0008); script checks follow the W04/W05 scripts. The conventions
of [`w03-test-plan.md`](w03-test-plan.md) §0, [`w04-test-plan.md`](w04-test-plan.md) §0 and
[`w05-test-plan.md`](w05-test-plan.md) §0 hold unless this plan says otherwise.

**Every Yiddish word in this plan is a placeholder** for testing only.

**How the expected outputs were made.** Every expected Mode B text, Mode A text, dictionary text
and warning position below was produced by the W06 reference implementation (outside the
repository, built on the W03 code, W05's reference `fmt` and W05's reference B→C; its sources are
copied in `evidence/W06/prototype/`) and checked: each expected Mode B text decodes, parses with
`ModeBParser` with no diagnostic, and is a fixed point of `fmt`; B→A of it gives the Mode A input
back byte for byte where this plan says so; the W06.3 store was compiled with `swiftc` and its index
read through libIndexStore. **Byte-identical copies of every fixture** are in
`evidence/W06/prototype-fixtures/` (`mode-a/`, `mode-b/` in the notation, `lexicon/`, `store/`,
`broken/`, `prelude.swift`): copy them rather than retyping, then compare with the listings here.

---

## 0. Ground rules

1. **Notation.** Mode B fixtures (`*.gikh`, `*.gikh.expected`) are stored in the W03/W05 notation
   and decoded before use: `⟨RLM⟩` U+200F, `⟨RLI⟩` U+2067, `⟨LRI⟩` U+2066, `⟨FSI⟩` U+2068, `⟨PDI⟩`
   U+2069, `⟨U+XXXX⟩` that scalar; a `⟨` or `⟩` left after decoding is a failure. Mode A fixtures
   (`*.swift`) are plain text, stored as is (they contain no invisible character). Write the
   decoder in `W06Support.swift` (copy W05's; do not import locked support code). **Never write
   `\u` followed by four hex digits without braces in any file**: the agent file tools silently turn
   it into the literal character. The `rewrites` fixture contains the six characters `\u{2F}` as
   text; that form, with braces, is safe.
2. **Compare bytes.** `Array(a.utf8) == Array(b.utf8)`. Nothing is removed from either side before
   comparing (handover, "what went wrong before").
3. **Tables.** The fixture lexicon `Tests/Fixtures/W06/lexicon/` (§1.1) is loaded with
   `Lexicon.load(canonical:suggested:candidates:)` (labels `"canonical.yaml"`, …) and called **L6**.
   **T6** = `try KeywordTable.generate(from: L6).table`; **S6** = `SpellingTable.generate(from: L6)`
   (L6 has no variants, so S6 is empty). **B6** (dictionary 2), **M6** (dictionary 5) and **P6**
   (dictionary 3 for the corpus) are the `DictionaryEntry` arrays of §1.3, built in code.
   `D6(project:)` = `ABDictionaries(keywords: T6, lexicon: L6, bibliotek: B6, project: <project>,
   macrosAndSelectors: M6, spellings: S6)`.
4. **Nothing in a Swift test reads `lexicon/` or uses `KeywordTable.compiled`,
   `SpellingTable.compiled` or `CompiledLexicon.lexicon`.** The scripts use the real tool, with
   `--lexicon Tests/Fixtures/W06/lexicon` for words (keywords then come from the compiled table, AB
   §3.2).
5. **Do not extend** any W02–W05 enum. Do not import swift-syntax.
6. **Suites and files:** `W06_1_Golden`, `W06_2_RoundTrip`, `W06_3_Index`, `W06_4_BestEffort`,
   `W06_5_Missing`, `W06_0_Parts` (the smaller API pieces of §7) in
   `Tests/GikhCoreTests/W06_N_*.swift`, so `swift test --filter '\.W06_N_'` selects one criterion.
   Add `scripts/test-counts/W06` with the number of tests you lock.
7. **Files end with one `\n`.** Positions are 1-based line and column, columns in Unicode scalars
   of the input (in Mode B, markers count, B8).
8. **Locations:** `URL(filePath: #filePath).deletingLastPathComponent().appending(path:
   "../Fixtures/W06/…")`, read as UTF-8.
9. **Warnings are compared as lines**: `warnings.map { $0.line(file: <label>) }` equals the expected
   list, in order, where `<label>` is the fixture's file name as given in each section.

---

## 1. Fixtures (`Tests/Fixtures/W06/`)

### 1.1 `lexicon/`

`canonical.yaml`: the file `Tests/Fixtures/W04/lexicon/canonical.yaml` with its closing comment
line removed and these three lines appended:

```yaml
  - {yiddish: פריוואט, english: private, keyword: true, note: placeholder}
  - {yiddish: ענדגילטיק, english: final, keyword: true, note: placeholder}
# Placeholder words for the W06 tests only. None of them is a translation.
```

`candidates.yaml`: `Tests/Fixtures/W04/lexicon/candidates.yaml` with `W04` replaced by `W06`.

`suggested.yaml`, exactly:

```yaml
format: 1
tier: suggested
entries:
  - {yiddish: באניצער, english: user, note: placeholder}
  - {yiddish: נאמען, english: name, note: placeholder}
  - {yiddish: זיצונג, english: session, note: placeholder}
  - {yiddish: באזע, english: base, note: placeholder}
  - {yiddish: ור״ל, english: URL, note: placeholder}
  - {yiddish: ורל, english: url, note: placeholder}
  - {yiddish: דאטן, english: data, note: placeholder}
  - {yiddish: שפייכלער, english: storage, note: placeholder}
  - {yiddish: אידענט, english: id, note: placeholder}
  - {yiddish: קאדירט, english: encoded, note: placeholder}
  - {yiddish: איז, english: is, note: placeholder}
  - {yiddish: ליידיק, english: empty, note: placeholder}
  - {yiddish: הטטפ״ס, english: HTTPS, note: placeholder}
  - {yiddish: בלויז, english: only, note: placeholder}
  - {yiddish: מאכן, english: make, note: placeholder}
  - {yiddish: שטריקל, english: string, note: placeholder}
  - {yiddish: גאנץ, english: int, note: placeholder}
  - {yiddish: בול, english: bool, note: placeholder}
  - {yiddish: יסוד, english: foundation, note: placeholder}
  - {yiddish: פארעם, english: shape, note: placeholder}
  - {yiddish: אינהאלט, english: content, note: placeholder}
  - {yiddish: ברייט, english: width, note: placeholder}
  - {yiddish: ברייטן, english: widths, note: placeholder}
  - {yiddish: הייך, english: height, note: placeholder}
  - {yiddish: שטח, english: area, note: placeholder}
  - {yiddish: געמאסטן, english: scaled, note: placeholder}
  - {yiddish: מיט, english: by, note: placeholder}
  - {yiddish: מאסשטאב, english: scale, note: placeholder}
  - {yiddish: העלפט, english: half, note: placeholder}
  - {yiddish: סך, english: total, note: placeholder}
  - {yiddish: רעדוצירן, english: reduce, note: placeholder}
  - {yiddish: מאפע, english: map, note: placeholder}
  - {yiddish: מוסטער, english: pattern, note: placeholder}
  - {yiddish: טעקסט, english: text, note: placeholder}
  - {yiddish: דרוקן, english: print, note: placeholder}
  - {yiddish: מאדעל, english: model, note: placeholder}
  - {yiddish: טיר, english: door, note: placeholder}
  - {yiddish: טירן, english: doors, note: placeholder}
  - {yiddish: פילטער, english: filter, note: placeholder}
  - {yiddish: עפענען, english: open, sense: verb, note: placeholder (to open)}
  - {yiddish: אפן, english: open, sense: state, note: placeholder (not closed)}
  - {yiddish: צאל, english: count, note: placeholder}
  - {yiddish: ווערט, english: value, note: placeholder}
  - {yiddish: וועג, english: path, note: placeholder}
  - {yiddish: רוי, english: raw, note: placeholder}
  - {yiddish: ציפערן, english: digits, note: placeholder}
  - {yiddish: קעפל, english: header, note: placeholder}
  - {yiddish: רשימה, english: list, note: placeholder (shares the enum keyword's word)}
  - {yiddish: קעסטל, english: box, note: placeholder}
  - {yiddish: קאסטן, english: crate, note: placeholder}
  - {yiddish: לאדן, english: load, note: placeholder}
  - {yiddish: פון, english: from, note: placeholder (shares its word with of)}
  - {yiddish: פון, english: of, note: placeholder (shares its word with from)}
  - {yiddish: אנפאנג, english: start, note: placeholder}
  - {yiddish: גרייס, english: size, note: placeholder}
  - {yiddish: ערשט, english: first, note: placeholder}
  - {yiddish: צווייט, english: second, note: placeholder}
  - {yiddish: ביידע, english: both, note: placeholder}
# Placeholder words for the W06 tests only. None of them is a translation.
```

What the lexicon is for: `open` has two senses (an ambiguous English word, AB §4.2); `from` and
`of` share `פון` (a Yiddish word with two English readings, W06.3/W06.4); `list` shares `רשימה`
with the keyword `enum` (a keyword collision); `widget`, `frobnicate`, `http` are absent (W06.5).
All words are unpointed, so no fixture needs `⟨U+05B7⟩`-style escapes.

### 1.2 Mode A corpus (`corpus/`, plain text)

`corpus/names.swift` (casing, acronyms, `_`, digits, framework names through dictionary 2):

```swift
import Foundation

struct UserSession {
    var userName: String
    var baseURL: URL
    var url: URL
    var data: Data
    var _storage: [Int]
    var user_id: Int
    var base64Encoded: String
    var isEmpty: Bool
    var isHTTPSOnly: Bool
}

func makeSession(url: URL, data: Data) -> UserSession {
    UserSession(
        userName: "", baseURL: url, url: url, data: data, _storage: [], user_id: 0,
        base64Encoded: "", isEmpty: true, isHTTPSOnly: false)
}

let data = Data()
let urlSession = makeSession(url: URL(string: "https://example.com/a")!, data: data)
```

`corpus/syntax.swift` (comments, strings, slashes, key path, regex, `$0`, backticks, numbers,
generics, `private(set)`, `Self`/`self`, a contextual keyword as a name, an attribute through
dictionary 5, `#if` with a kept condition):

```swift
import Foundation

// A comment with / and \ and English words.
/* block / comment */

@Model
final class Shape<Content> {
    private(set) var width = 0x1F
    var height = 1_000
    var `default`: Int = 0
    var get = 1

    init(width: Int) {
        self.width = width
    }

    var area: Int { width * height / 2 }

    func scaled(by scale: Int) -> Self {
        let half = width / 2
        print("half: \(half), scale: \(scale)" + #"/\(x)"#)
        return self
    }
}

let widths = [Shape<Int>(width: 2)].map(\.width)
let total = widths.reduce(0) { $0 + $1 }
let pattern = #/[a-z]+\/x/#
let text = """
    multi / line \(total)
    """

#if DEBUG
let value = 1
#endif
```

`corpus/senses.swift` (sense choices through dictionary 3, one ambiguous name left):

```swift
struct Door {
    var isOpen = false

    mutating func open() {
        isOpen = true
    }
}

var door = Door()
door.open()
let openDoors = [door].filter { $0.isOpen }
```

`corpus/missing.swift` (W06.5):

```swift
struct Widget {
    var frobnicateCount = 0
    var httpHeader = ""
    var list = 0
}

let widget = Widget()
```

`corpus/rewrites.swift` (outside the byte-exact corpus, AB §4.1):

```swift
let path = "a/(b)"
let raw = #"c/#(d)"#
let digits = /[0-9]+/
```

### 1.3 Dictionaries 2, 3 and 5 for the corpus (built in code, `W06Support.swift`)

Each entry is `DictionaryEntry(dictionary: <kind>, namespace: Namespace(<ns>), english: try
Signature(parsing: <en>), yiddish: try Signature(parsing: <yi>), location: nil)`.

**B6** (`.bibliotek`), in this order:

| namespace | english | yiddish |
|---|---|---|
| `#module` | `Foundation` | `״יסוד` |
| `Foundation` | `URL` | `ור״ל` |
| `Foundation` | `Data` | `״דאטן` |
| `Swift` | `String` | `״שטריקל` |
| `Swift` | `Int` | `״גאנץ` |
| `Swift` | `Bool` | `״בול` |
| `Foundation.URL` | `init(string:)` | `(שטריקל:)` |

**M6** (`.macrosAndSelectors`): `#macro`, `Model`, `״מאדעל`.

**P6** (`.project`), the sense choices of `senses.swift` (a person's choice, AB §5.2):

| namespace | english | yiddish |
|---|---|---|
| `Shop.Door` | `isOpen` | `איז־אפן` |
| `Shop.Door` | `open()` | `עפענען()` |

The corpus uses `module: "Shop"` and `D6(project: P6)` for every file.

### 1.4 Golden Mode B (`corpus/<name>.gikh.expected`, notation)

`names.gikh.expected`:

```
⟨RLM⟩⟨RLI⟩אימפארט ״יסוד⟨PDI⟩
⟨RLM⟩
⟨RLM⟩⟨RLI⟩סטרוקטור ״באניצער־זיצונג {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩בייטל באניצער־נאמען: ״שטריקל⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩בייטל באזע־ור״ל: ור״ל⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩בייטל ורל: ור״ל⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩בייטל דאטן: ״דאטן⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩בייטל _שפייכלער: [״גאנץ]⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩בייטל באניצער_אידענט: ״גאנץ⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩בייטל באזע64־קאדירט: ״שטריקל⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩בייטל איז־ליידיק: ״בול⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩בייטל איז־הטטפ״ס־בלויז: ״בול⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩
⟨RLM⟩
⟨RLM⟩⟨RLI⟩פונקציע מאכן־זיצונג(ורל: ור״ל, דאטן: ״דאטן) -> ״באניצער־זיצונג {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩״באניצער־זיצונג(⟨PDI⟩
⟨RLM⟩        ⟨RLI⟩באניצער־נאמען: ⟨FSI⟩""⟨PDI⟩, באזע־ור״ל: ורל, ורל: ורל, דאטן: דאטן, _שפייכלער: [], באניצער_אידענט: 0,⟨PDI⟩
⟨RLM⟩        ⟨RLI⟩באזע64־קאדירט: ⟨FSI⟩""⟨PDI⟩, איז־ליידיק: אמת, איז־הטטפ״ס־בלויז: פאלש)⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩
⟨RLM⟩
⟨RLM⟩⟨RLI⟩לאז דאטן = ״דאטן()⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז ורל־זיצונג = מאכן־זיצונג(ורל: ור״ל(שטריקל: ⟨FSI⟩"https://example.com/a"⟨PDI⟩)!, דאטן: דאטן)⟨PDI⟩
```

`syntax.gikh.expected`:

```
⟨RLM⟩⟨RLI⟩אימפארט ״יסוד⟨PDI⟩
⟨RLM⟩
⟨RLM⟩⟨RLI⟩// A comment with / and \ and English words.
⟨RLM⟩⟨RLI⟩/* block / comment */⟨PDI⟩
⟨RLM⟩
⟨RLM⟩⟨RLI⟩@״מאדעל⟨PDI⟩
⟨RLM⟩⟨RLI⟩ענדגילטיק קלאס ״פארעם<״אינהאלט> {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩פריוואט(שטעל) בייטל ברייט = 0x1F⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩בייטל הייך = 1_000⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩בייטל `שטאנדארט`: ״גאנץ = 0⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩בייטל קריג = 1⟨PDI⟩
⟨RLM⟩
⟨RLM⟩    ⟨RLI⟩אנהייב(ברייט: ״גאנץ) {⟨PDI⟩
⟨RLM⟩        ⟨RLI⟩זיך.ברייט = ברייט⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩}⟨PDI⟩
⟨RLM⟩
⟨RLM⟩    ⟨RLI⟩בייטל שטח: ״גאנץ { ברייט * הייך \ 2 }⟨PDI⟩
⟨RLM⟩
⟨RLM⟩    ⟨RLI⟩פונקציע געמאסטן(מיט מאסשטאב: ״גאנץ) -> ״זיך {⟨PDI⟩
⟨RLM⟩        ⟨RLI⟩לאז העלפט = ברייט \ 2⟨PDI⟩
⟨RLM⟩        ⟨RLI⟩דרוקן(⟨FSI⟩"half: /(העלפט), scale: /(מאסשטאב)"⟨PDI⟩ + ⟨FSI⟩#"/\(x)"#⟨PDI⟩)⟨PDI⟩
⟨RLM⟩        ⟨RLI⟩צוריק זיך⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩}⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩
⟨RLM⟩
⟨RLM⟩⟨RLI⟩לאז ברייטן = [״פארעם<״גאנץ>(ברייט: 2)].מאפע(/.ברייט)⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז סך = ברייטן.רעדוצירן(0) { $0 + $1 }⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז מוסטער = ⟨LRI⟩#/[a-z]+\/x/#⟨PDI⟩⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז טעקסט = ⟨FSI⟩"""
    multi / line /(סך)
    """⟨PDI⟩
⟨RLM⟩
⟨RLM⟩⟨RLI⟩#אויב ⟨LRI⟩DEBUG⟨PDI⟩⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז ווערט = 1⟨PDI⟩
⟨RLM⟩⟨RLI⟩#סוף⟨PDI⟩
```

`senses.gikh.expected`:

```
⟨RLM⟩⟨RLI⟩סטרוקטור ״טיר {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩בייטל איז־אפן = פאלש⟨PDI⟩
⟨RLM⟩
⟨RLM⟩    ⟨RLI⟩ענדערנדיק פונקציע עפענען() {⟨PDI⟩
⟨RLM⟩        ⟨RLI⟩איז־אפן = אמת⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩}⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩
⟨RLM⟩
⟨RLM⟩⟨RLI⟩בייטל טיר = ״טיר()⟨PDI⟩
⟨RLM⟩⟨RLI⟩טיר.עפענען()⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז ⟨LRI⟩open־טירן⟨PDI⟩ = [טיר].פילטער { $0.איז־אפן }⟨PDI⟩
```

`missing.gikh.expected`:

```
⟨RLM⟩⟨RLI⟩סטרוקטור ⟨LRI⟩Widget⟨PDI⟩ {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩בייטל ⟨LRI⟩frobnicate־צאל⟨PDI⟩ = 0⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩בייטל ⟨LRI⟩http־קעפל⟨PDI⟩ = ⟨FSI⟩""⟨PDI⟩⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩בייטל ⟨LRI⟩list⟨PDI⟩ = 0⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩
⟨RLM⟩
⟨RLM⟩⟨RLI⟩לאז ⟨LRI⟩widget⟨PDI⟩ = ⟨LRI⟩Widget⟨PDI⟩()⟨PDI⟩
```

`rewrites.gikh.expected`:

```
⟨RLM⟩⟨RLI⟩לאז וועג = ⟨FSI⟩"a\u{2F}(b)"⟨PDI⟩⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז רוי = ⟨FSI⟩#"c\#u{2F}#(d)"#⟨PDI⟩⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז ציפערן = ⟨LRI⟩#/[0-9]+/#⟨PDI⟩⟨PDI⟩
```

### 1.5 The store project (`store/`, W06.3) and its broken copy (`broken/`, W06.4)

`store/main.swift` (Mode A):

```swift
struct Box {
    var count: Int

    func load(from start: Int) -> Int {
        start + count
    }
}

struct Crate {
    var count: Int

    func load(of size: Int) -> Int {
        size * count
    }
}

let box = Box(count: 2)
let crate = Crate(count: 3)
let first = box.load(from: 1)
let second = crate.load(of: 4)
let both = [box, box].map { $0.load(from: 5) } + [crate.load(of: 6)]
```

`store/main.gikh.expected` (A→B of it with `module: "Store"`, `D6(project: [])`):

```
⟨RLM⟩⟨RLI⟩סטרוקטור ״קעסטל {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩בייטל צאל: ״גאנץ⟨PDI⟩
⟨RLM⟩
⟨RLM⟩    ⟨RLI⟩פונקציע לאדן(פון אנפאנג: ״גאנץ) -> ״גאנץ {⟨PDI⟩
⟨RLM⟩        ⟨RLI⟩אנפאנג + צאל⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩}⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩
⟨RLM⟩
⟨RLM⟩⟨RLI⟩סטרוקטור ״קאסטן {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩בייטל צאל: ״גאנץ⟨PDI⟩
⟨RLM⟩
⟨RLM⟩    ⟨RLI⟩פונקציע לאדן(פון גרייס: ״גאנץ) -> ״גאנץ {⟨PDI⟩
⟨RLM⟩        ⟨RLI⟩גרייס * צאל⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩}⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩
⟨RLM⟩
⟨RLM⟩⟨RLI⟩לאז קעסטל = ״קעסטל(צאל: 2)⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז קאסטן = ״קאסטן(צאל: 3)⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז ערשט = קעסטל.לאדן(פון: 1)⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז צווייט = קאסטן.לאדן(פון: 4)⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז ביידע = [קעסטל, קעסטל].מאפע { $0.לאדן(פון: 5) } + [קאסטן.לאדן(פון: 6)]⟨PDI⟩
```

`store/לעקסיקאן.yaml.expected` (`ProjectDictionary.appending(<the store's projectAdditions>, to:
nil)`; plain text, file name with the Hebrew letters of `ProjectDictionary.fileName`):

```yaml
format: 1
names:
  - namespace: Store.Box
    english: "load(from:)"
    yiddish: "לאדן(פון:)"
    note: "Added by gikh to-yiddish: its Yiddish has more than one English reading."
  - namespace: Store.Crate
    english: "load(of:)"
    yiddish: "לאדן(פון:)"
    note: "Added by gikh to-yiddish: its Yiddish has more than one English reading."
```

Verified: it loads with `ProjectDictionary.load` (entries at lines 3 and 7) and
`LexiconCheck.missingWords` over it with L6 is empty.

`store/prelude.swift` (stands in for ביבליאטעק in the build; Mode C with Yiddish names, plain
Swift):

```swift
// Stands in for ביבליאטעק in the W06.3 build: Yiddish names for the two Swift symbols the fixture uses.
typealias ״גאנץ = Int

extension Sequence {
    @_transparent func מאפע<T>(_ transform: (Element) throws -> T) rethrows -> [T] {
        try self.map(transform)
    }
}
```

`broken/main.gikh` (notation): `store/main.gikh.expected` followed by one more line, a type error
(an `Int` initialized with a `Box`):

```
⟨RLM⟩⟨RLI⟩לאז סך: ״גאנץ = קעסטל⟨PDI⟩
```

`broken/main.swift.expected` (B→A of `broken/main.gikh` with no usable index): `store/main.swift`
with lines 20 and 21 replaced and a 22nd line:

```swift
let second = crate.load(from: 4)
let both = [box, box].map { $0.load(from: 5) } + [crate.load(from: 6)]
let total: Int = box
```

---

## 2. W06.1 — A→B matches the golden Mode B (`W06_1_Golden`)

For each `n` in `names`, `syntax`, `senses`, `missing`, `rewrites` (one parameterized test, or one
test per file), with `r = try AToB.transpile(<corpus/n.swift>, module: "Shop", dictionaries:
D6(project: P6))`:

1. `r.text` equals the decoded `corpus/n.gikh.expected`, byte for byte.
2. `r.text` is in fmt form: `try ModeBFormatter.format(r.text, spellings: S6).text == r.text`.
3. `r.warnings.map { $0.line(file: "n.swift") }` is exactly:
   - `names`: none;
   - `syntax`: `syntax.swift:33:5: warning: "DEBUG" is a compilation condition; it stays English`;
   - `senses`: `senses.swift:11:5: warning: "open" has several senses (עפענען, אפן) and no dictionary entry chooses one; it stays English in "openDoors"`;
   - `missing`: the six lines of §6;
   - `rewrites`:
     ```
     rewrites.swift:1:14: warning: "/(" in string text written with \u{2F} (Mode B reads "/(" as interpolation)
     rewrites.swift:2:14: warning: "/(" in string text written with \u{2F} (Mode B reads "/(" as interpolation)
     rewrites.swift:3:14: warning: bare regex literal written as #/…/# (Mode B has no bare regex literal)
     ```
4. `r.projectAdditions` is empty for all five; `r.untranslatedWords` is empty except for `missing`
   (§6).

Plus, on the decoded `names.gikh.expected` and `syntax.gikh.expected` (the criterion's named
properties, asserted separately so a failure says which): `״באניצער־זיצונג` (capital → ״, hump →
maqaf) and `באזע64־קאדירט` are present; every Yiddish word of every name token (lex with
`ModeBLexer(keywords: T6)`, split with `HebrewText.wordRanges`) is unchanged by
`Orthography.applyingFinalForms` (final forms everywhere).

And **A→B of `store/main.swift`** (`module: "Store"`, `D6(project: [])`): text equals the decoded
`store/main.gikh.expected`; no warning; `projectAdditions` are the two entries of
`store/לעקסיקאן.yaml.expected` in that order (compare namespace path and the two signatures' `text`
by scalars), and `ProjectDictionary.appending(r.projectAdditions, to: nil)` equals that file
byte for byte. With `D6(project: <those two entries>)`, A→B gives the same text and no additions
(an entry already present is not added again).

## 3. W06.2 — A→B→A is byte-exact on the covered corpus (`W06_2_RoundTrip`)

For each `n` in `names`, `syntax`, `senses`, `missing`: `b = AToB.transpile(...)` as in §2, then
`a = try BToA.transpile(b.text, gikhPath: "n.gikh", module: "Shop", dictionaries: D6(project: P6),
index: nil)`:

1. `a.text` equals `corpus/n.swift` byte for byte;
2. `a.warnings` is empty.

For `rewrites` (outside the covered corpus, AB §9): `a.text` is exactly

```swift
let path = "a\u{2F}(b)"
let raw = #"c\#u{2F}#(d)"#
let digits = #/[0-9]+/#
```

(the same values written differently) and `a.warnings` is empty.

**Script check `scripts/checks/W06.2.sh`** (the real tool, its compiled keywords, the fixture
words; the round trip of the example apps with the real lexicon is W09x.3's job): copy
`Tests/Fixtures/W06/corpus/{names,syntax,senses,missing}.swift` to a temporary directory, write
a `לעקסיקאן.yaml` with the two P6 entries (block style, as §1.5's format), run
`gikh to-yiddish <tmp>/a -o <tmp>/b --project <tmp> --module Shop --lexicon Tests/Fixtures/W06/lexicon`,
then `gikh verify <tmp>/b` (exit 0: fmt form and B→C→B; note B6 and M6 do not exist in the CLI
before W07, so `ור״ל`, `״מאדעל` come from the words alone, which give the same Yiddish), then
`gikh to-english <tmp>/b -o <tmp>/c --project <tmp> --module Shop --lexicon Tests/Fixtures/W06/lexicon`,
and `cmp` each `<tmp>/c/n.swift` with `<tmp>/a/n.swift`. PASS when all four are identical.

## 4. W06.3 — B→A with a project that builds resolves through the index (`W06_3_Index`)

### 4.1 Swift test

1. `modeB` = decoded `store/main.gikh.expected`; `entries` = `ProjectDictionary.load` of
   `store/לעקסיקאן.yaml.expected` (label `"לעקסיקאן.yaml"`), `.entries`.
2. In a new temporary directory `t`: `let c = try BToC.transpile(modeB, gikhPath:
   "/fixtures/W06/store/main.gikh", dictionaries: ModeCDictionaries(keywords: T6, fallbacks: try
   FallbackTable(entries: [])))`; write `c.text` to `t/main.swift`, `c.sourceMap.serialized()` to
   `t/main.gikhmap`, `store/prelude.swift` to `t/prelude.swift`.
3. Run `/usr/bin/xcrun swiftc -index-file -index-file-path <t>/main.swift <t>/main.swift
   <t>/prelude.swift -parse-as-library -swift-version 6 -module-name Store -index-store-path
   <t>/store` (a `Process`, absolute paths). Exit status 0. (Do not use `-typecheck` with several
   files: with no output file, all files share one unit name and only the last one's unit survives,
   R§2.4.)
4. `let index = try CompilerIndex.load(storePath: "<t>/store")`;
   `index.modeCFiles(forGikhPath: "/fixtures/W06/store/main.gikh")` has exactly one element, whose
   `swiftPath` is `<t>/main.swift` (compare standardized file URLs) and whose map equals
   `c.sourceMap`.
5. The two definitions differ: the occurrences of `index.occurrences` in `<t>/main.swift` with the
   definition role (bit 2) and name `לאדן(פון:)` are exactly two, at lines 5 and 13, with different
   `usr`s; the call-role occurrences named `לאדן(פון:)` are exactly four, at (20, 27), (21, 31),
   (22, 57), (22, 93) (Mode C lines and UTF-8 columns), and those at (20, 27) and (22, 57) have the
   first definition's USR, the others the second's.
6. `let a = try BToA.transpile(modeB, gikhPath: "/fixtures/W06/store/main.gikh", module: "Store",
   dictionaries: D6(project: entries), index: index)`: `a.text` equals `store/main.swift` byte for
   byte; `a.warnings` is empty.

The occurrence at (22, 57) is `$0.לאדן(פון: 5)` inside a closure: only the compiler knows `$0` is a
`״קעסטל` there. That is the point of W06.3.

### 4.2 Script check `scripts/checks/W06.3.sh` (CLI, SwiftPM, the build plugin)

1. Build `gikh` (`swift build --product gikh`).
2. Make a package in a temporary directory `p`: `Package.swift` (tools 6.4, macOS 27, a dependency
   `.package(name: "gikh", path: "<repo>")`, one library target `Store` with
   `plugins: [.plugin(name: "GikhPlugin", package: "gikh")]`), `Sources/Store/prelude.swift` =
   `store/prelude.swift`; and `a/main.swift` = `store/main.swift`.
3. `gikh to-yiddish p/a/main.swift -o p/Sources/Store --project p --module Store --lexicon
   Tests/Fixtures/W06/lexicon`: exit 0, no `warning:` line on standard error; `p/Sources/Store/main.gikh`
   exists; `p/לעקסיקאן.yaml` equals `store/לעקסיקאן.yaml.expected` byte for byte. (Keywords come
   from the compiled table, so this Mode B differs from §1.5's in its keyword words; names are the
   same.)
4. `swift build` in `p`: exit 0.
5. The store: the directory under `p/.build` that contains `v5` (`find p/.build -maxdepth 3 -type
   d -name v5`; with Swift 6.4 it is `p/.build/out`).
6. `gikh to-english p/Sources/Store/main.gikh -o p/back --project p --module Store --lexicon
   Tests/Fixtures/W06/lexicon --index-store <store>`: exit 0, no `warning:` line; `p/back/main.swift`
   equals `store/main.swift` byte for byte.
7. Control: the same without `--index-store` prints exactly four `warning:` lines (matching
   `main.gikh:(19|20|21):[0-9]+: warning: "פון" in "לאדן\(פון:\)" could be Store\.Box\.load\(from:\),
   Store\.Crate\.load\(of:\); wrote "from"`, at lines 19, 20, 21, 21; columns depend on the compiled
   keyword words and are not asserted) and its output differs from `store/main.swift`.

PASS when 3, 4, 6 and 7 hold. Log everything to `evidence/W06/W06.3.log`.

## 5. W06.4 — B→A with a project that does not build (`W06_4_BestEffort`)

### 5.1 Swift tests

1. **It does not build.** As §4.1 steps 2–3 with `modeB` = decoded `broken/main.gikh` (the same
   gikhPath) and `-typecheck` instead of `-index-file -index-file-path <t>/main.swift` (no store):
   exit status non-zero, and standard error contains `/fixtures/W06/store/main.gikh:22:`.
2. **No index.** `let a = try BToA.transpile(<decoded broken/main.gikh>, gikhPath:
   "/fixtures/W06/store/main.gikh", module: "Store", dictionaries: D6(project: entries), index:
   nil)`: `a.text` equals `broken/main.swift.expected` byte for byte, and
   `a.warnings.map { $0.line(file: "main.gikh") }` is exactly:

   ```
   main.gikh:19:25: warning: "פון" in "לאדן(פון:)" could be Store.Box.load(from:), Store.Crate.load(of:); wrote "from"
   main.gikh:20:27: warning: "פון" in "לאדן(פון:)" could be Store.Box.load(from:), Store.Crate.load(of:); wrote "from"
   main.gikh:21:45: warning: "פון" in "לאדן(פון:)" could be Store.Box.load(from:), Store.Crate.load(of:); wrote "from"
   main.gikh:21:69: warning: "פון" in "לאדן(פון:)" could be Store.Box.load(from:), Store.Crate.load(of:); wrote "from"
   ```

   (The two declarations, lines 4 and 12, are settled by their dictionary-3 entries and get no
   warning: their namespace is known from the text.)
3. **A stale index.** Build the index of the *good* text exactly as §4.1 steps 2–4, then run B→A on
   the broken text with that index: the same `a.text`, and the warnings are
   `main.gikh:1:1: warning: the index has no up-to-date Mode C for this file; names are resolved by the dictionaries only`
   followed by the four lines of step 2. (The map no longer covers the file: line 22 has names
   the map does not have, AB §6.3 step 1.)
4. **A syntax error.** Take the decoded `store/main.gikh.expected` and cut line 21 right after
   `.מאפע {` (an unclosed brace; the text then ends `.מאפע {` + `\n`; build it in the test).
   B→A with no index returns a text (no throw) whose lines 1–20 equal lines 1–20 of
   `broken/main.swift.expected` and whose line 21 is `let both = [box, box].map {`, and its
   warnings include the lines for 19:25 and 20:27 of step 2. (Checked with the reference: that is
   exactly what it gives. The test asserts no more than this, because what B→A does after a syntax
   error depends on swift-syntax's recovery.)

### 5.2 Script check `scripts/checks/W06.4.sh`

As W06.3.sh steps 1–3, then append the line `let total: Int = box` to `p/a/main.swift` before
converting (so the package is broken in Mode A and in Mode B alike). `swift build` in `p` fails
(non-zero) and its output contains `main.gikh:22:`. `gikh to-english p/Sources/Store/main.gikh -o
p/back --project p --module Store --lexicon Tests/Fixtures/W06/lexicon` (no index): exit 0;
`p/back/main.swift` equals `broken/main.swift.expected`; exactly four `warning:` lines, each
matching the pattern of W06.3.sh step 7, at lines 19, 20, 21, 21. PASS when all hold.

## 6. W06.5 — English words with no lexicon entry stay English and are reported (`W06_5_Missing`)

`r = AToB.transpile(<corpus/missing.swift>, module: "Shop", dictionaries: D6(project: P6))`:

1. `r.text` equals the decoded `missing.gikh.expected` (the Latin words are there, as written;
   their Yiddish neighbours are translated);
2. `r.warnings.map { $0.line(file: "missing.swift") }` is exactly:

   ```
   missing.swift:1:8: warning: no lexicon word for "Widget"; it stays English in "Widget"
   missing.swift:2:9: warning: no lexicon word for "frobnicate"; it stays English in "frobnicateCount"
   missing.swift:3:9: warning: no lexicon word for "http"; it stays English in "httpHeader"
   missing.swift:4:9: warning: "list" would be written "רשימה", the word of the keyword "enum"; the name stays English
   missing.swift:7:5: warning: no lexicon word for "widget"; it stays English in "widget"
   missing.swift:7:14: warning: no lexicon word for "Widget"; it stays English in "Widget"
   ```
3. `r.untranslatedWords == ["widget", "frobnicate", "http"]` (lookup keys, first use);
4. the warning kinds: four `.untranslatedWord`, one `.keywordCollision(name: "list", yiddish:
   "רשימה", keyword: "enum")`.

**Script check `scripts/checks/W06.5.sh`**: `gikh to-yiddish Tests/Fixtures/W06/corpus/missing.swift
--lexicon Tests/Fixtures/W06/lexicon` (single file, standard output): exit 0; standard error
contains the five `untranslatedWord` lines above with the file as given
(`Tests/Fixtures/W06/corpus/missing.swift:1:8: warning: …`); with the compiled keyword table,
`list` is not a collision (`רשימה` is not a real keyword word; check with `grep -c` that no
"keyword" warning appears) and its summary line ends `untranslated words: widget, frobnicate,
http`; standard output contains `Widget`, `frobnicate־צאל` and `http־קעפל`.

## 7. Smaller parts (`W06_0_Parts`)

1. **`ABWarning.message`** for one value of every kind, exactly as AB §7 (the five A→B kinds of
   §2/§6 plus `dictionaryDisagreement(name: "x", candidates: ["א", "ב"], wrote: "א")` →
   `dictionary entries give "x" several Yiddish names (א, ב); wrote "א"`,
   `untranslatedYiddish(word: "גלעקל", name: "גלעקל־טאן")` → `no English for "גלעקל"; it stays as
   written in "גלעקל־טאן"`, and `ambiguousYiddish(word: "פון", name: "פון", candidates: ["from",
   "of"], wrote: "from")` → `"פון" in "פון" could be from, of; wrote "from"`).
   `line(file: "f")` is `f:<line>:<column>: warning: <message>`.
2. **`SourceMode.detect`**: `("a.gikh", "", false)` → `.modeB`; `("a.swift", "let x = 1\n",
   false)` → `.modeA`; `("a.swift", "#sourceLocation(file: \"/a.gikh\", line: 1)\nx\n", true)` →
   `.modeC`; the same text with `mapExists: false` → `.modeA`; `("a.txt", "", false)` → nil.
3. **`ProjectDictionary.appending`**:
   - `([], to: nil)` → `"format: 1\nnames:\n"`;
   - the two store entries `to: nil` → `store/לעקסיקאן.yaml.expected`;
   - the second store entry `to:` the file's first six lines without the final `\n` → the whole
     file (a `\n` is added before the entry);
   - `to: "format: 1\nnames: []\n"` and `to: "names:\n  - {namespace: A, english: a, yiddish: א}\nformat: 1\n"`
     → `ProjectDictionaryWriteError.cannotAppend`;
   - an entry whose Yiddish contains a Latin letter → `.invalidResult(_)`.

## 8. W06.6 — the compiled lexicon is current (proposed; `scripts/checks/W06.6.sh`)

`gikh lexicon --compiled-lexicon lexicon > <tmp>` and `cmp` with
`Sources/GikhCore/Generated/CompiledLexiconText.swift` (the W03.7 / W05.8 pattern). PASS when equal.

## 9. What the test writer must know

- The Swift tests of §4 and §5 run `xcrun swiftc` (about 2–3 seconds each); they need no network and
  no GUI.
- `CompilerIndex` uses `dlopen`; nothing in the tests links libIndexStore.
- The expected positions in §5.1 and §6 were computed on the decoded fixtures; columns count
  markers in Mode B (`main.gikh:19:25` is the `פון` after `⟨RLM⟩⟨RLI⟩`).
- W06.3/W06.4 scripts need the build plugin, B→C (W04) and `fmt` (W05) to be implemented, and
  `gikh to-yiddish`, `to-english` with `--project`, `--module`, `--lexicon`, `--index-store` (AB §8).
- Lock the fixtures and the four scripts with the tests.
