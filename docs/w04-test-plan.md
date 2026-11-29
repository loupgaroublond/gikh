# W04 test plan

For the test writer. For each acceptance criterion W04.1–W04.6 it says which API calls or builds
prove it, which inputs to use and what must come out. The behaviour is specified in
[`b-to-c.md`](b-to-c.md) (cited as BC §N) and in the doc comments of
`Sources/GikhCore/{ModeC,SourceMap,Fallbacks,Diagnostics}.swift`. Swift tests use Swift Testing
(D-0008); script checks follow `scripts/checks/W01.*.sh`. The W02 and W03 conventions
([`w02-test-plan.md`](w02-test-plan.md) §0, [`w03-test-plan.md`](w03-test-plan.md) §0) still hold.

**Every Yiddish word in this plan is a placeholder** for testing only, and so is every word in the
build fixtures' wrapper modules. The only real words are the keywords of the build fixtures
(§1.6), which must be the real canonical spellings because those fixtures are built by the real
`gikh` tool.

**How the fixtures were checked.** Every `.expected` file below was produced by a reference
implementation of BC §2–§5 built on the W03 code (outside the repository), and each one
type-checks with Swift 6.4.2 (`-swift-version 6 -warnings-as-errors`) against the prelude modules
of §1.4. The source maps, `gikhPosition` results and rewritten diagnostics below were computed by
the same implementation. The build fixtures of §1.6 were built and run in Mode C form through
SwiftPM, `swiftc` and xcodebuild (Xcode 27.2), with the errors reported at the lines and columns
given in §6.

---

## 0. Ground rules

1. **Escapes.** Fixtures under `Tests/Fixtures/W04/corpus/`, `lexicon/` and `fallbacks/` are stored
   in the escaped notation of the W03 plan §0.1 and decoded by the same rules before use (`⟨RLM⟩`
   U+200F, `⟨RLI⟩` U+2067, `⟨LRI⟩` U+2066, `⟨FSI⟩` U+2068, `⟨PDI⟩` U+2069, `⟨U+XXXX⟩` that scalar;
   a `⟨` or `⟩` left after decoding is a failure). Write the decoder for W04 in `W04Support.swift`;
   do not import or edit W03's support code (it is locked; copying the function is fine).
   **The build fixtures of §1.6 are different: they are read by the real `gikh` tool, so they are
   stored decoded (raw scalars).** Write each one in the notation into a scratch file, decode it
   with a script, and verify the result by a scalar dump (for example
   `python3 -I -c 'import sys; print([hex(ord(c)) for c in open(sys.argv[1]).read()])' F`).
   In Swift source write invisible scalars as `\u{200F}`; in YAML as `"\U0000200F"` (eight
   digits). **Never write `\u` followed by four hex digits without braces in any file:** the
   agent file tools silently turn it into the literal character.
2. **Compare scalars.** `Array(a.unicodeScalars) == Array(b.unicodeScalars)` for anything that
   holds Yiddish, never `String ==`. `SourceMapEntry`, `FallbackEntry`, `LineColumn` and the error
   enums may be compared with `==` only where no Yiddish field could differ by canonical
   equivalence; otherwise compare field by field, Yiddish fields by scalars.
3. **Locations.** Swift-test fixtures live under `Tests/Fixtures/W04/` and are found as in W03:
   `URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../Fixtures/W04/…")`.
   Read as UTF-8. The `.swift` files under `Tests/Fixtures/W04/` (prelude and build fixtures) are
   never compiled by the root package (D-0011's compile rule allows them there).
4. **The fixture lexicon** (§1.1) is loaded with `Lexicon.load(canonical:suggested:candidates:)`,
   labels `"canonical.yaml"`, `"suggested.yaml"`, `"candidates.yaml"`. Its table
   `try KeywordTable.generate(from: lexicon).table` is called **T**.
5. **The fixture fallback table** (§1.2) is `try FallbackTable.load(SourceText(text: <table.yaml>,
   file: "table.yaml"))`, called **F**. **D** is `ModeCDictionaries(keywords: T, fallbacks: F)`.
6. **Nothing in a Swift test reads `lexicon/`, `tasks/` or calls `KeywordTable.compiled`.** The
   real lexicon and task list change; the script checks (§2.3, §3.5, §4.5, §5, §6.3, §7) use the real
   tool and the real `tasks/`.
7. **Do not extend `GikhError`, `ModeBError` or any W02/W03 enum.** Do not import swift-syntax.
8. **Suites and file names:** `W04_1_Golden`, `W04_2_Fallbacks`, `W04_3_SourceMap`,
   `W04_5_Diagnostics` (files `Tests/GikhCoreTests/W04_N_*.swift`), so `swift test --filter
   '\.W04_N_'` selects one criterion. W04.4 and W04.6 have no Swift tests. Add
   `scripts/test-counts/W04` with the number of tests you lock.
9. **Files end with one `\n`.** Every fixture file ends with a single line end after its last line.
   Line N of a `.gikh` file is Mode C line N + 1 of its `.expected` file.
10. **The `gikhPath` label** for corpus fixture `X` is `"/fixtures/X.gikh"`.

---

## 1. Fixtures

### 1.1 `Tests/Fixtures/W04/lexicon/`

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
  - {yiddish: זיך, english: self, keyword: true, note: placeholder}
  - {yiddish: אנהייב, english: init, keyword: true, note: placeholder}
  - {yiddish: אמת, english: "true", keyword: true, note: placeholder}
  - {yiddish: פאלש, english: "false", keyword: true, note: placeholder}
  - {yiddish: גארנישט, english: nil, keyword: true, note: placeholder}
  - {yiddish: קריג, english: get, keyword: true, note: placeholder}
  - {yiddish: שטעל, english: set, keyword: true, note: placeholder}
  - {yiddish: עפעס, english: some, keyword: true, note: placeholder}
  - {yiddish: סטאטיש, english: static, keyword: true, note: placeholder}
  - {yiddish: טיפנאמען, english: typealias, keyword: true, note: placeholder}
  - {yiddish: ענדערנדיק, english: mutating, keyword: true, note: placeholder}
  - {yiddish: סארט, english: type, note: placeholder}
  - {yiddish: סוף, english: endif, note: placeholder}
# Placeholder words for the W04 tests only. None of them is a translation.
```

`suggested.yaml`:

```yaml
format: 1
tier: suggested
entries:
  - {yiddish: ווען, english: when, note: placeholder}
  - {yiddish: קוואל, english: source, note: placeholder}
  - {yiddish: ארט, english: location, note: placeholder}
# Placeholder words for the W04 tests only. None of them is a translation.
```

`candidates.yaml`:

```yaml
format: 1
tier: candidates
entries:
  - {yiddish: בשעת, english: while, note: placeholder, origin: hebrew, register: common, etymology: placeholder}
# Placeholder words for the W04 tests only. None of them is a translation.
```

Rows of T that the fixtures use (W03 generates them; this plan does not re-test the table):
`import` אימפארט, `struct` סטרוקטור, `class` קלאס, `enum` רשימה, `protocol` פראטאקאל,
`extension` פארלענגערונג, `func` פונקציע, `let` לאז, `var` בייטל, `return` צוריק, `if` אויב,
`else` אנדערש, `in` אין, `case` פאל, `default` שטאנדארט, `self` זיך, `get` קריג, `set` שטעל,
`some` עפעס, `Type` ״סארט, `Protocol` ״פראטאקאל, `#if` #אויב, `#else` #אנדערש, `#endif` #סוף,
`#sourceLocation` #קוואל־ארט.

### 1.2 `Tests/Fixtures/W04/fallbacks/`

`table.yaml` (F):

```yaml
format: 1
fallbacks:
  - {kind: requirement, protocol: ״בליק, english-protocol: Probe.View, member: גוף, english-member: body, task: "9001"}
  - {kind: requirement, protocol: ״סצענע, english-protocol: Probe.Scene, member: גוף, english-member: body, task: "9002"}
  - {kind: requirement, protocol: ״לויפער, english-protocol: Probe.Runner, member: לויפן, english-member: run, task: "9003"}
# Placeholder words for the W04 tests only. None of them is a translation.
```

`problems.yaml`:

```yaml
format: 1
fallbacks:
  - {kind: requirement, protocol: ״א, english-protocol: Probe.A, member: ב, english-member: b, task: "9001"}
  - {kind: requirement, protocol: ״א, english-protocol: Probe.A, member: ג, english-member: c, task: "9004"}
  - {kind: requirement, protocol: ״א, english-protocol: Probe.A, member: ד, english-member: d, task: "9005"}
  - {kind: requirement, protocol: ״א, english-protocol: Probe.A, member: ה, english-member: e, task: "9006"}
  - {kind: requirement, protocol: ״א, english-protocol: Probe.A, member: ו, english-member: f, task: "9007"}
  - {kind: requirement, protocol: ״א, english-protocol: Probe.A, member: ז, english-member: g, task: "9008"}
# Placeholder words for the W04 tests only. None of them is a translation.
```

`tasks/` (a stand-in for the repository's `tasks/`; the real task validator never sees it). Each file
is a TOML frontmatter between `+++` lines and one line of body. Exactly these files:

| File | Frontmatter `kind` line |
|---|---|
| `9001-view-body.md` | `kind = "fallback"` |
| `9002-scene-body.md` | `kind = "fallback"` |
| `9003-runner-run.md` | `kind = "fallback"         # trailing comment` |
| `90010-decoy.md` | `kind = "bug"` (its name starts with `9001` but not with `9001-`) |
| `9005-not-a-fallback.md` | `kind = "bug"` |
| `9006-a.md`, `9006-b.md` | `kind = "fallback"` |
| `9007-no-kind.md` | no `kind` line |
| `9008-kind-outside.md` | no `kind` line in the frontmatter; the line `kind = "fallback"` appears in the body, after the closing `+++` |

Use `tasks/TEMPLATE.md`'s field lines for the rest of each frontmatter (`id`, `title`, `status`,
…), with `id` matching the file's number.

### 1.3 Shared expectations

`F.entries` is exactly (in order; Yiddish compared by scalars):

| # | protocolName | englishProtocol | member | englishMember | task | location |
|---|---|---|---|---|---|---|
| 1 | ״בליק | Probe.View | גוף | body | 9001 | table.yaml:3 |
| 2 | ״סצענע | Probe.Scene | גוף | body | 9002 | table.yaml:4 |
| 3 | ״לויפער | Probe.Runner | לויפן | run | 9003 | table.yaml:5 |

all with `kind == .requirement`.

### 1.4 `Tests/Fixtures/W04/prelude/` (for the W04.1 script only)

Mode C Swift, one module per file, the module name being the file's stem. Stored raw (no
invisible characters in them).

`_פרוב.swift`:

```swift
public typealias ״צאל = Int
public typealias ״שורה = String
public func דרוקן(_ טעקסט: ״שורה) { print(טעקסט) }
public protocol ״בליק { var body: ״שורה { get } }
public protocol ״סצענע { var body: ״צאל { get } }
public protocol ״לויפער { func run() -> ״צאל }
```

`_פרוב_צוגאב.swift`:

```swift
public struct ״קעסטל {
    public init() {}
    public var ״פרוב = 1
}
```

`פראסט.swift`:

```swift
public let פראסט־ווערט = 0
```

### 1.5 `Tests/Fixtures/W04/corpus/` — Mode B in, Mode C out

Each fixture `X` is `X.gikh` (Mode B, escaped notation) and `X.expected` (the complete Mode C
file, escaped notation). Markers imitate `fmt` (RLM, indentation, RLI … PDI; FSI … PDI around
strings) but W04 only needs them between tokens; comment-only lines carry none.

#### `basics` — keywords, names with ״ and ־, markers, slashes, strings, comments, regex

`basics.gikh`:

```text
⟨RLM⟩⟨RLI⟩אימפארט ״פרוב⟨PDI⟩
// הערה: גארנישט ווערט דא געביטן, אויך ניט / און \ און אויב
⟨RLM⟩⟨RLI⟩סטרוקטור ״פונקט {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩בייטל איקס: ״צאל⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩בייטל ווייט־ווערט: ״צאל = 0⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩פונקציע העלפט() -> ״צאל {⟨PDI⟩
⟨RLM⟩        ⟨RLI⟩צוריק איקס \ 2⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩}⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩

⟨RLM⟩⟨RLI⟩לאז פונקט = ״פונקט(איקס: 8)⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז וועג = /״פונקט.איקס⟨PDI⟩
⟨RLM⟩⟨RLI⟩בייטל רעזולטאט = פונקט.איקס \ 4⟨PDI⟩
⟨RLM⟩⟨RLI⟩רעזולטאט \= 2⟨PDI⟩
⟨RLM⟩⟨RLI⟩אויב רעזולטאט > 1 {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩דרוקן(⟨FSI⟩"גרויס: /(רעזולטאט) /(פונקט.העלפט())"⟨PDI⟩)⟨PDI⟩
⟨RLM⟩⟨RLI⟩} אנדערש {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩דרוקן(⟨FSI⟩"⟨RLM⟩קליין \\ / און אויב"⟨PDI⟩)⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז מוסטער = #/א+/#⟨PDI⟩ /* א / ב */
```

`basics.expected` (note the RLM kept inside the string on line 19, the keyword word אויב kept in
the comment and in string text, and `\\` kept in string text):

```text
#sourceLocation(file: "/fixtures/basics.gikh", line: 1)
import _פרוב
// הערה: גארנישט ווערט דא געביטן, אויך ניט / און \ און אויב
struct ״פונקט {
    var איקס: ״צאל
    var ווייט־ווערט: ״צאל = 0
    func העלפט() -> ״צאל {
        return איקס / 2
    }
}

let פונקט = ״פונקט(איקס: 8)
let וועג = \״פונקט.איקס
var רעזולטאט = פונקט.איקס / 4
רעזולטאט /= 2
if רעזולטאט > 1 {
    דרוקן("גרויס: \(רעזולטאט) \(פונקט.העלפט())")
} else {
    דרוקן("⟨RLM⟩קליין \\ / און אויב")
}
let מוסטער = #/א+/# /* א / ב */
```

#### `names` — keyword words used as names, backticks, `Type`/`Protocol` after a dot, accessors, `#if`

`names.gikh`:

```text
⟨RLM⟩⟨RLI⟩אימפארט ״פרוב⟨PDI⟩

⟨RLM⟩⟨RLI⟩רשימה ״מצב {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩פאל `שטאנדארט`, אנדער⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩
⟨RLM⟩⟨RLI⟩פראטאקאל ״געשטאלט {}⟨PDI⟩

⟨RLM⟩⟨RLI⟩לאז מ = ״מצב.שטאנדארט⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז קריג = 1⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז עפעס = קריג + 1⟨PDI⟩
⟨RLM⟩⟨RLI⟩פונקציע מאך(אין צאל: ״צאל) -> ״צאל { צאל }⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז ז = מאך(אין: עפעס)⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז מעטא = ״מצב.״סארט.זיך⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז פראטא = ״געשטאלט.״פראטאקאל.זיך⟨PDI⟩
⟨RLM⟩⟨RLI⟩פונקציע נאמען(פון ט: ״מצב.״סארט) -> ״שורה { ⟨FSI⟩"/(ט)"⟨PDI⟩ }⟨PDI⟩

⟨RLM⟩⟨RLI⟩סטרוקטור ״קאסטן {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩בייטל ווערט = 0⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩בייטל טאפל: ״צאל {⟨PDI⟩
⟨RLM⟩        ⟨RLI⟩קריג { ווערט * 2 }⟨PDI⟩
⟨RLM⟩        ⟨RLI⟩שטעל(נייע) { ווערט = נייע \ 2 }⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩}⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩

⟨RLM⟩⟨RLI⟩#אויב טעסט⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז מאדע = 1⟨PDI⟩
⟨RLM⟩⟨RLI⟩#אנדערש⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז מאדע = 2⟨PDI⟩
⟨RLM⟩⟨RLI⟩#סוף⟨PDI⟩
```

`names.expected`:

```text
#sourceLocation(file: "/fixtures/names.gikh", line: 1)
import _פרוב

enum ״מצב {
    case `שטאנדארט`, אנדער
}
protocol ״געשטאלט {}

let מ = ״מצב.שטאנדארט
let קריג = 1
let עפעס = קריג + 1
func מאך(אין צאל: ״צאל) -> ״צאל { צאל }
let ז = מאך(אין: עפעס)
let מעטא = ״מצב.Type.self
let פראטא = ״געשטאלט.Protocol.self
func נאמען(פון ט: ״מצב.Type) -> ״שורה { "\(ט)" }

struct ״קאסטן {
    var ווערט = 0
    var טאפל: ״צאל {
        get { ווערט * 2 }
        set(נייע) { ווערט = נייע / 2 }
    }
}

#if טעסט
let מאדע = 1
#else
let מאדע = 2
#endif
```

#### `modules` — D-0022

`modules.gikh`:

```text
⟨RLM⟩⟨RLI⟩אימפארט ״פרוב⟨PDI⟩
⟨RLM⟩⟨RLI⟩אימפארט ״פרוב־צוגאב⟨PDI⟩
⟨RLM⟩⟨RLI⟩אימפארט סטרוקטור ״פרוב־צוגאב.״קעסטל⟨PDI⟩
⟨RLM⟩⟨RLI⟩אימפארט פראסט⟨PDI⟩

⟨RLM⟩⟨RLI⟩לאז א: ״פרוב.״צאל = פראסט.פראסט־ווערט⟨PDI⟩
⟨RLM⟩⟨RLI⟩״פרוב.דרוקן(⟨FSI⟩"שלום /(א)"⟨PDI⟩)⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז ק = ״פרוב־צוגאב.״קעסטל()⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז ב = ק.״פרוב⟨PDI⟩
```

`modules.expected` (line 9: `ק.״פרוב` is a member, not a module):

```text
#sourceLocation(file: "/fixtures/modules.gikh", line: 1)
import _פרוב
import _פרוב_צוגאב
import struct _פרוב_צוגאב.״קעסטל
import פראסט

let א: _פרוב.״צאל = פראסט.פראסט־ווערט
_פרוב.דרוקן("שלום \(א)")
let ק = _פרוב_צוגאב.״קעסטל()
let ב = ק.״פרוב
```

#### `fallback` — W04.2

`fallback.gikh` (line numbers matter; they are listed in §3.1):

```text
⟨RLM⟩⟨RLI⟩אימפארט ״פרוב⟨PDI⟩

⟨RLM⟩⟨RLI⟩סטרוקטור ״באגריסונג: ״בליק {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩בייטל גוף: ״שורה { ⟨FSI⟩"שלום"⟨PDI⟩ }⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩סטרוקטור ״אינעווייניק {⟨PDI⟩
⟨RLM⟩        ⟨RLI⟩בייטל גוף = 1⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩}⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩

⟨RLM⟩⟨RLI⟩סטרוקטור ״סצענע־ביישפיל: ״פרוב.״סצענע, ״לויפער {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩בייטל גוף: ״צאל { 7 }⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩פונקציע לויפן() -> ״צאל { 0 }⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩

⟨RLM⟩⟨RLI⟩קלאס ״לויפער־קלאס: ״לויפער {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩פונקציע לויפן() -> ״צאל { 1 }⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩

⟨RLM⟩⟨RLI⟩סטרוקטור ״באדינגט: ״בליק {⟨PDI⟩
⟨RLM⟩⟨RLI⟩#אויב טעסט⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩בייטל גוף: ״שורה { ⟨FSI⟩"א"⟨PDI⟩ }⟨PDI⟩
⟨RLM⟩⟨RLI⟩#אנדערש⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩בייטל גוף: ״שורה { ⟨FSI⟩"ב"⟨PDI⟩ }⟨PDI⟩
⟨RLM⟩⟨RLI⟩#סוף⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩

⟨RLM⟩⟨RLI⟩סטרוקטור ״שפעטער {}⟨PDI⟩
⟨RLM⟩⟨RLI⟩פארלענגערונג ״שפעטער: ״בליק {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩בייטל גוף: ״שורה { ⟨FSI⟩"שפעטער"⟨PDI⟩ }⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩

⟨RLM⟩⟨RLI⟩סטרוקטור ״פשוט {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩בייטל גוף = ⟨FSI⟩"נישט"⟨PDI⟩⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩פונקציע לויפן() {}⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩

⟨RLM⟩⟨RLI⟩פונקציע מאכן(גוף: ״צאל) -> ״צאל {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩לאז לויפן = גוף + 1⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩צוריק לויפן⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז גוף = מאכן(גוף: 1)⟨PDI⟩
⟨RLM⟩⟨RLI⟩לאז אנדער = ״פשוט().גוף⟨PDI⟩
```

`fallback.expected`:

```text
#sourceLocation(file: "/fixtures/fallback.gikh", line: 1)
import _פרוב

struct ״באגריסונג: ״בליק {
    var body: ״שורה { "שלום" }
    struct ״אינעווייניק {
        var גוף = 1
    }
}

struct ״סצענע־ביישפיל: _פרוב.״סצענע, ״לויפער {
    var body: ״צאל { 7 }
    func run() -> ״צאל { 0 }
}

class ״לויפער־קלאס: ״לויפער {
    func run() -> ״צאל { 1 }
}

struct ״באדינגט: ״בליק {
#if טעסט
    var body: ״שורה { "א" }
#else
    var body: ״שורה { "ב" }
#endif
}

struct ״שפעטער {}
extension ״שפעטער: ״בליק {
    var body: ״שורה { "שפעטער" }
}

struct ״פשוט {
    var גוף = "נישט"
    func לויפן() {}
}

func מאכן(גוף: ״צאל) -> ״צאל {
    let לויפן = גוף + 1
    return לויפן
}
let גוף = מאכן(גוף: 1)
let אנדער = ״פשוט().גוף
```

#### `crlf` — line ends are copied

`crlf.gikh` (two file lines; decoded, the text has a CR LF, then a lone CR in the middle of the
second file line, then the final LF):

```text
⟨RLM⟩⟨RLI⟩לאז א = 1⟨PDI⟩⟨U+000D⟩
⟨RLM⟩⟨RLI⟩לאז ב = א \ 1⟨PDI⟩⟨U+000D⟩⟨RLM⟩⟨RLI⟩לאז ג = ב⟨PDI⟩
```

`crlf.expected` (the directive line ends in LF only):

```text
#sourceLocation(file: "/fixtures/crlf.gikh", line: 1)
let א = 1⟨U+000D⟩
let ב = א / 1⟨U+000D⟩let ג = ב
```

#### `sourcemap` — W04.3 and W04.5

`sourcemap.gikh`:

```text
⟨RLM⟩⟨RLI⟩אימפארט ״פרוב⟨PDI⟩
⟨RLM⟩⟨RLI⟩סטרוקטור ״ב: ״בליק {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩בייטל גוף: ״שורה { ⟨FSI⟩"/(1 \ 1)"⟨PDI⟩ }⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩
```

`sourcemap.expected`:

```text
#sourceLocation(file: "/fixtures/sourcemap.gikh", line: 1)
import _פרוב
struct ״ב: ״בליק {
    var body: ״שורה { "\(1 / 1)" }
}
```

The corpus is `basics`, `names`, `modules`, `fallback`, `crlf`, `sourcemap`.

### 1.6 `Tests/Fixtures/W04/builds/` — the build fixtures (stored raw)

These are built by the real `gikh` tool, so their keywords are the **real canonical spellings**
(only canonical words, which only the user changes; no suggested keyword is used). The pointed
letters are written below as `⟨U+05BC⟩` (dagesh), `⟨U+05B7⟩` (patah), `⟨U+05B8⟩` (kamatz),
`⟨U+05BF⟩` (rafe): `אימפ⟨U+05BC⟩א⟨U+05B8⟩רט` import, `סטרוקטור` struct, `לא⟨U+05B8⟩ז` let,
`בא⟨U+05B7⟩שטימען` var, `פ⟨U+05BF⟩ונקציע` func, `צוריק` return, `פ⟨U+05BF⟩א⟨U+05B7⟩ר` for, `אין`
in. Check them against `Sources/GikhCore/Generated/CompiledKeywordTable.swift` before writing.
Store every file decoded (§0.1).

```
builds/
  wrapper/                      stand-in for ביבליאטעק (BC §9.4); Swift, English allowed
    Package.swift
    Sources/״פרוב־יסוד/יסוד.swift
    Sources/״פרוב־בליקן/בליקן.swift
  hello-package/                W04.3, W04.4 (swift build and gikh compile), W04.6
    Package.swift
    Package.resolved            generate it: swift package resolve --package-path <dir>; commit it
    Sources/hello/main.gikh
    expected-output.txt
  hello-app/                    W04.4b, W04.6
    project.yml
    build.sh
    gikh-fallbacks.yaml
    Sources/main.gikh
  error-compile/                W04.5 (gikh compile), W04.6
    main.gikh
  error-app/                    W04.5 (xcodebuild), W04.6
    project.yml
    build.sh
    gikh-fallbacks.yaml
    Sources/main.gikh
```

Directory names with ״ and ־ are raw U+05F4 and U+05BE.

**Blank lines carry an RLM.** Every blank line of the four `.gikh` build fixtures holds exactly
one `⟨RLM⟩` and its line end, because `gikh fmt` form starts every line with RLM (design doc,
bidi rule 1) and from W05 the build plugin rejects unformatted `.gikh` files (W05.6); writing them
so now avoids a lock change then. A marker-only line produces no Mode C token, so the Mode C text,
the source maps, the program output and every position in §4.6 and §6.3 are the same as with empty
lines. The corpus fixtures of §1.5 are not built by the plugin and keep their empty lines.

#### `wrapper/Package.swift`

```swift
// swift-tools-version: 6.4
import PackageDescription

// W04 build fixtures: two wrapper modules standing in for ביבליאטעק until W07
// (docs/b-to-c.md §9.4). Renames only: @_exported import, typealiases, @_transparent forwarders.
// The targets are named with ״ and ־; SwiftPM and Xcode compile them as _פרוב_יסוד and
// _פרוב_בליקן (D-0022).
let package = Package(
    name: "wrapper",
    platforms: [.macOS("27.0")],
    products: [
        .library(name: "״פרוב־יסוד", targets: ["״פרוב־יסוד"]),
        .library(name: "״פרוב־בליקן", targets: ["״פרוב־בליקן"]),
    ],
    targets: [
        .target(name: "״פרוב־יסוד"),
        .target(name: "״פרוב־בליקן"),
    ]
)
```

#### `wrapper/Sources/״פרוב־יסוד/יסוד.swift`

```swift
@_exported import Foundation

public typealias ״שורה = String
public typealias ״צאל = Int

// A fixture simplification: print's variadic signature cannot be forwarded as is.
@_transparent public func דרוקן(_ טעקסט: ״שורה) { print(טעקסט) }
```

#### `wrapper/Sources/״פרוב־בליקן/בליקן.swift`

```swift
@_exported import SwiftUI

public typealias ״אפ = App
public typealias ״בליק = View
public typealias ״טעקסט = Text
public typealias ״יעדער־בליק = AnyView
public typealias ״פענצטער־גרופע = WindowGroup

extension App {
    @MainActor @_transparent public static func הויפט() { main() }
}

extension View {
    @_transparent public func אויספולונג(_ לענג: CGFloat) -> some View { padding(לענג) }
}
```

#### `hello-package/Package.swift`

```swift
// swift-tools-version: 6.4
import PackageDescription

// W04.3, W04.4, W04.6: an executable whose only source is a Mode B .gikh file, built through
// GikhPlugin, importing a Yiddish-named wrapper module.
let package = Package(
    name: "hello-package",
    platforms: [.macOS("27.0")],
    dependencies: [
        .package(name: "gikh", path: "../../../../.."),
        .package(name: "wrapper", path: "../wrapper"),
    ],
    targets: [
        .executableTarget(
            name: "hello",
            dependencies: [.product(name: "״פרוב־יסוד", package: "wrapper")],
            sources: ["main.gikh"],
            plugins: [.plugin(name: "GikhPlugin", package: "gikh")]
        ),
    ]
)
```

`Package.resolved` changes whenever the root package's dependencies change (D-0019 point 1); that
is then a lock change.

#### `hello-package/Sources/hello/main.gikh` (15 lines)

```text
⟨RLM⟩⟨RLI⟩אימפ⟨U+05BC⟩א⟨U+05B8⟩רט ״פרוב־יסוד⟨PDI⟩
⟨RLM⟩
⟨RLM⟩⟨RLI⟩סטרוקטור ״באגריסונג {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩לא⟨U+05B8⟩ז נאמען: ״שורה⟨PDI⟩
⟨RLM⟩
⟨RLM⟩    ⟨RLI⟩פ⟨U+05BF⟩ונקציע טעקסט() -> ״שורה {⟨PDI⟩
⟨RLM⟩        ⟨RLI⟩צוריק ⟨FSI⟩"שלום, /(נאמען)!"⟨PDI⟩⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩}⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩
⟨RLM⟩
⟨RLM⟩⟨RLI⟩לא⟨U+05B8⟩ז באגריסונג = ״באגריסונג(נאמען: ⟨FSI⟩"גיך"⟨PDI⟩)⟨PDI⟩
⟨RLM⟩⟨RLI⟩דרוקן(באגריסונג.טעקסט())⟨PDI⟩
⟨RLM⟩⟨RLI⟩פ⟨U+05BF⟩א⟨U+05B7⟩ר שלום־ווארט אין [⟨FSI⟩"א"⟨PDI⟩, ⟨FSI⟩"ב"⟨PDI⟩] {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩״פרוב־יסוד.דרוקן(שלום־ווארט)⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩
```

#### `hello-package/expected-output.txt`

```text
שלום, גיך!
א
ב
```

Its Mode C (for orientation; the scripts check the source map, §4.5, and the program's output):

```swift
#sourceLocation(file: "<absolute path of main.gikh>", line: 1)
import _פרוב_יסוד

struct ״באגריסונג {
    let נאמען: ״שורה

    func טעקסט() -> ״שורה {
        return "שלום, \(נאמען)!"
    }
}

let באגריסונג = ״באגריסונג(נאמען: "גיך")
דרוקן(באגריסונג.טעקסט())
for שלום־ווארט in ["א", "ב"] {
    _פרוב_יסוד.דרוקן(שלום־ווארט)
}
```

#### `hello-app/project.yml`

```yaml
# W04.4b, W04.6: a SwiftUI app whose only source is a Mode B .gikh file, built through GikhPlugin
# inside Xcode. build.sh generates the project into .build/xcode, so nothing is written outside
# .build/ (docs/b-to-c.md §9.2).
name: HelloW04
options:
  bundleIdPrefix: org.gikh.fixture
  deploymentTarget:
    macOS: "27.0"
packages:
  gikh:
    path: ../../../../../../..
  wrapper:
    path: ../../../wrapper
settings:
  base:
    SWIFT_VERSION: "6.0"
    SWIFT_TREAT_WARNINGS_AS_ERRORS: YES
    GCC_TREAT_WARNINGS_AS_ERRORS: YES
    CODE_SIGN_IDENTITY: "-"
    CODE_SIGN_STYLE: Manual
    DEVELOPMENT_TEAM: ""
    GENERATE_INFOPLIST_FILE: YES
    ENABLE_USER_SCRIPT_SANDBOXING: YES
targets:
  HelloW04:
    type: application
    platform: macOS
    sources:
      - path: ../../Sources
        buildPhase: sources
    settings:
      base:
        EXCLUDED_SOURCE_FILE_NAMES: "*.gikh"
    dependencies:
      - package: wrapper
        product: ״פרוב־בליקן
    buildToolPlugins:
      - plugin: GikhPlugin
        package: gikh
```

Paths in this file are relative to `.build/xcode`, the directory the project is generated into
(`build.sh` passes it as `--project-root`): xcodegen 2.49.0 rebases file references to the project
location but writes a local package's `relativePath` as written, so paths relative to the spec's own
directory break package resolution. `EXCLUDED_SOURCE_FILE_NAMES: "*.gikh"` keeps the `.gikh` file
in the Sources phase (so GikhPlugin receives it) while swift-build no longer warns that it has no
rule for it (D-0031, task 0018).

`error-app/project.yml` is the same with `HelloW04` replaced by `ErrorW04` (both places) and the
first comment line saying `W04.5, W04.6: … with one deliberate error`.

#### `hello-app/build.sh` (and `error-app/build.sh` with `PROJECT="ErrorW04"`)

The `Spikes/xcode-hello/build.sh` contract (no arguments; full xcodebuild output; exits with
xcodebuild's status; on success the last line is the absolute `.app` path), with the project
generated inside `.build/`:

```bash
#!/usr/bin/env bash
# Generate the Xcode project into .build/xcode, build it with warnings as errors (project.yml)
# into .build/DerivedData, and on success print the absolute path of the built .app as the last
# line. Exits with xcodebuild's status.
set -u
cd "$(dirname "$0")" || exit 1
FIXTURE="$(pwd -P)"
PROJECT="HelloW04"

mkdir -p "$FIXTURE/.build/xcode" || exit 1
xcodegen generate --spec "$FIXTURE/project.yml" --project "$FIXTURE/.build/xcode" --project-root "$FIXTURE/.build/xcode" || exit $?

# -skipPackagePluginValidation: a command-line build cannot answer Xcode's plugin trust prompt.
xcodebuild build \
    -project "$FIXTURE/.build/xcode/$PROJECT.xcodeproj" \
    -scheme "$PROJECT" \
    -configuration Debug \
    -destination "platform=macOS" \
    -derivedDataPath "$FIXTURE/.build/DerivedData" \
    -skipPackagePluginValidation
status=$?
[ "$status" -eq 0 ] || exit "$status"

APP="$FIXTURE/.build/DerivedData/Build/Products/Debug/$PROJECT.app"
[ -d "$APP" ] || { echo "build.sh: xcodebuild succeeded but $APP does not exist"; exit 1; }
echo "$APP"
```

#### `hello-app/gikh-fallbacks.yaml` (and `error-app/gikh-fallbacks.yaml`, identical)

```yaml
format: 1
fallbacks:
  - {kind: requirement, protocol: ״בליק, english-protocol: SwiftUI.View, member: גוף, english-member: body, task: "0059"}
  - {kind: requirement, protocol: ״אפ, english-protocol: SwiftUI.App, member: גוף, english-member: body, task: "0060"}
# The Yiddish words are fixture placeholders. Each entry is a real bug: tasks 0059 and 0060.
```

Tasks 0059 and 0060 (kind `fallback`) are created with the design (`tasks/0059-…`,
`tasks/0060-…`). If the orchestrator renumbers them, these two files change with them.

#### `hello-app/Sources/main.gikh` (19 lines)

```text
⟨RLM⟩⟨RLI⟩אימפ⟨U+05BC⟩א⟨U+05B8⟩רט ״פרוב־בליקן⟨PDI⟩
⟨RLM⟩
⟨RLM⟩⟨RLI⟩סטרוקטור ״העלא־אפ: ״אפ {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩בא⟨U+05B7⟩שטימען גוף: ״פענצטער־גרופע<״באגריסונג> {⟨PDI⟩
⟨RLM⟩        ⟨RLI⟩״פענצטער־גרופע {⟨PDI⟩
⟨RLM⟩            ⟨RLI⟩״באגריסונג()⟨PDI⟩
⟨RLM⟩        ⟨RLI⟩}⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩}⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩
⟨RLM⟩
⟨RLM⟩⟨RLI⟩סטרוקטור ״באגריסונג: ״בליק {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩לא⟨U+05B8⟩ז טעקסט = ⟨FSI⟩"שלום, גיך!"⟨PDI⟩⟨PDI⟩
⟨RLM⟩
⟨RLM⟩    ⟨RLI⟩בא⟨U+05B7⟩שטימען גוף: ״יעדער־בליק {⟨PDI⟩
⟨RLM⟩        ⟨RLI⟩״יעדער־בליק(״טעקסט(טעקסט).אויספולונג(80))⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩}⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩
⟨RLM⟩
⟨RLM⟩⟨RLI⟩״העלא־אפ.הויפט()⟨PDI⟩
```

Concrete body types (`״פענצטער־גרופע<…>`, `״יעדער־בליק` = `AnyView`) avoid `some`, whose Yiddish is
only suggested. The program starts through the forwarder for `App.main()` instead of `@main`
(BC §9.4). Its Mode C has `import _פרוב_בליקן` and `var body:` on lines 5 and 15.

#### `error-app/Sources/main.gikh` (19 lines)

`hello-app/Sources/main.gikh` with **line 13** (the blank line, `⟨RLM⟩` alone) replaced by:

```text
⟨RLM⟩    ⟨RLI⟩לא⟨U+05B8⟩ז צאל = ״פרוב־בליקן.ניט־דא()⟨PDI⟩
```

Xcode reports `…/main.gikh:13:18: error: module '_פרוב_בליקן' has no member named 'ניט־דא'`
(column 18 is Mode C's; only the line is checked).

#### `error-compile/main.gikh` (8 lines)

```text
⟨RLM⟩⟨RLI⟩אימפ⟨U+05BC⟩א⟨U+05B8⟩רט ״פרוב־יסוד⟨PDI⟩
⟨RLM⟩
⟨RLM⟩⟨RLI⟩פ⟨U+05BF⟩ונקציע רעכענען() -> ״צאל {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩לא⟨U+05B8⟩ז רעזולטאט = ״פרוב־יסוד.ניט־דא()⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩צוריק רעזולטאט⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩
⟨RLM⟩
⟨RLM⟩⟨RLI⟩דרוקן(⟨FSI⟩"/(רעכענען())"⟨PDI⟩)⟨PDI⟩
```

swiftc reports exactly one error, `…/main.gikh:4:28: error: module '_פרוב_יסוד' has no member
named 'ניט־דא'`. Mode C column 28 is Mode B **column 23** (RLM 1, four spaces 2–5, RLI 6, `לאָז` 7–10,
space, `רעזולטאט` 12–19, ` = `, `״פרוב־יסוד` from 23). Through `gikh compile` the line must read
`<path>:4:23: error: module '״פרוב־יסוד' has no member named 'ניט־דא'`.

---

## 2. W04.1 — B→C on the corpus matches the golden files byte for byte

### 2.1 Goldens (`W04_1_Golden`, parameterized over the corpus)

For each `X`: `let file = try BToC.transpile(decode(X.gikh), gikhPath: "/fixtures/X.gikh",
dictionaries: D)`; `file.text` has exactly the scalars of `decode(X.expected)`. Also the raw UTF-8
bytes are equal (`Array(file.text.utf8) == Array(expected.utf8)`).

### 2.2 Other B→C behaviour (`W04_1_Golden`)

1. **Directive.** `BToC.sourceLocationDirective(gikhPath: "/a \"b\"\\c.gikh")` (the path's scalars:
   `/a "b"\c.gikh`) is `#sourceLocation(file: "/a \"b\"\\c.gikh", line: 1)` + LF, i.e. the
   backslash doubled and each quote preceded by a backslash. `BToC.headerLineCount == 1`.
   `transpile("", gikhPath: "/e.gikh", dictionaries: D).text` is exactly that directive for
   `/e.gikh` (an empty file gives the directive alone, with its LF).
2. **Line structure.** For every corpus fixture, the number of line ends in `file.text` is one more
   than in the input (count `\n`, `\r\n` and lone `\r` as one each), and the first line is the
   directive.
3. **`ModuleName.compiled`:** `״פרוב־מאדול` → `_פרוב_מאדול`; `״ה׳` (U+05F4 U+05D4 U+05F3) → `_ה_`;
   `פראסט` → `פראסט`; `פ⟨U+05BC⟩ראסט` → itself (points kept); `` → ``; `abc_1` → `abc_1`.
4. **Lexer errors are wrapped.** `transpile("לאז א⟨RLM⟩ב = 1\n", …)` throws
   `.modeB(.markerInsideToken(marker: U+200F, position: TextPosition(offset: 5, utf8Offset: 9,
   line: 1, column: 6)))`.
5. **`#sourceLocation` in the source is refused.** `transpile("⟨RLM⟩⟨RLI⟩#קוואל־ארט()⟨PDI⟩\n", …)`
   throws `.sourceLocationDirective(position: TextPosition(offset: 2, utf8Offset: 6, line: 1,
   column: 3))`.
6. **Syntax errors are not B→C errors.** `transpile("⟨RLM⟩⟨RLI⟩לאז = ⟨PDI⟩\n", gikhPath:
   "/p.gikh", …).text` is `#sourceLocation(file: "/p.gikh", line: 1)` LF `let = ` LF.
7. **Names pass through even when they look English.** `transpile("לאז x = func\n", …)`
   (a Latin name and a Latin keyword typed in English): text after the directive is
   `let x = func` LF, and the map entries for `x` and `func` have kind `.name`.

### 2.3 Script `scripts/checks/W04.1.sh`

`# name: B→C on the fixture corpus matches the locked golden Mode C files, and every golden type-checks`

1. Run `swift test --filter '\.W04_1_' -Xswiftc -warnings-as-errors`, as `W03.1.sh` does (exit 0,
   at least one test ran).
2. In a temporary directory: build each prelude file of §1.4 as a module,
   `xcrun swiftc -parse-as-library -emit-module -module-name <stem> -emit-module-path
   <tmp>/<stem>.swiftmodule <file>`, in the order `_פרוב`, `_פרוב_צוגאב`, `פראסט`.
3. Decode each `X.expected` (a short inline `python3 -I` decoder, same rules as §0.1) to
   `<tmp>/X.swift` and run `xcrun swiftc -typecheck -swift-version 6 -warnings-as-errors -I <tmp>
   <tmp>/X.swift`. Every one must succeed. The failure reason names the fixture.

---

## 3. W04.2 — the `body` fallback

### 3.1 In the fixture (`W04_2_Fallbacks`)

`let map = try BToC.transpile(decode(fallback.gikh), gikhPath: "/fixtures/fallback.gikh",
dictionaries: D).sourceMap`.

1. **Conforming types get the English name.** The entries with `kind == .fallback` are exactly,
   in order (swiftLine, swiftColumn, gikhLine, gikhColumn, swiftText, gikhText):

   | swiftLine | swiftColumn | gikhLine | gikhColumn | swiftText | gikhText | why |
   |---|---|---|---|---|---|---|
   | 5 | 9 | 4 | 13 | body | גוף | struct conforming to ״בליק |
   | 12 | 9 | 11 | 13 | body | גוף | conforming to `״פרוב.״סצענע` (member type) |
   | 13 | 10 | 12 | 15 | run | לויפן | same type, second protocol ״לויפער |
   | 17 | 10 | 16 | 15 | run | לויפן | class |
   | 22 | 9 | 21 | 13 | body | גוף | inside `#if` |
   | 24 | 9 | 23 | 13 | body | גוף | inside `#else` |
   | 30 | 9 | 29 | 13 | body | גוף | extension with the conformance |

2. **The same Yiddish word elsewhere is unaffected.** The entries whose `gikhText` is גוף or
   לויפן and whose kind is `.name` are exactly (swiftLine, swiftColumn, gikhLine, gikhColumn,
   text): (7, 13, 6, 17, גוף) nested type; (34, 9, 33, 13, גוף) and (35, 10, 34, 15, לויפן)
   non-conforming type; (38, 15, 37, 16, גוף) label of a function; (39, 9, 38, 11, לויפן) and
   (39, 22, 38, 19, גוף) local and parameter; (40, 12, 39, 13, לויפן); (42, 5, 41, 7, גוף)
   global; (42, 23, 41, 18, גוף) argument label; (43, 31, 42, 23, גוף) member reference. Their
   `swiftText` equals their `gikhText`.
3. **The fallback comes from the table, not from the word.** With
   `ModeCDictionaries(keywords: T, fallbacks: try FallbackTable(entries: []))`, the same transpile
   has no `.fallback` entry and its text contains neither `body` nor `run`.
4. **Exact scalars.** A table whose one entry has `member` `ג⟨U+05BC⟩וף` (not גוף): transpiling
   `fallback.gikh` gives no `.fallback` entry for `body`.

### 3.2 Loading the table (`W04_2_Fallbacks`)

1. `table.yaml` loads to the three entries of §1.3.
2. `try FallbackTable.load(SourceText(text: "format: 1\nfallbacks: []\n", file: "f.yaml")).entries`
   is empty. `FallbackTable.builtIn.entries` is empty. `FallbackTable.projectFileName ==
   "gikh-fallbacks.yaml"`.
3. `task: 0059` unquoted loads as the task `"0059"`.
4. **Errors**, each with `file: "f.yaml"`; `E(k, p, …)` below means a one-entry file whose line 3
   is `  - {kind: requirement, protocol: ״ב, english-protocol: P.Q, member: ג, english-member: g,
   task: "0001"}` with the named change:

   | Input | Error |
   |---|---|
   | `format: 1\nfallbacks: [\n` | `.file(.yamlSyntax(file: "f.yaml", line: _, message: _))` (match the case and file only) |
   | `- 1\n` | `.file(.notAMapping(SourceLocation(file: "f.yaml", line: 1)))` |
   | `format: 1\nfallbacks: []\nextra: 1\n` | `.file(.unknownKey(f.yaml:3, key: "extra"))` |
   | `fallbacks: []\n` | `.file(.unsupportedFormat(file: "f.yaml", found: nil))` |
   | `format: 2\nfallbacks: []\n` | `.file(.unsupportedFormat(file: "f.yaml", found: "2"))` |
   | `format: 1\n` | `.file(.missingKey(f.yaml:1, key: "fallbacks"))` |
   | `format: 1\nfallbacks: {}\n` | `.file(.wrongType(f.yaml:2, key: "fallbacks", expected: .list))` |
   | `format: 1\nfallbacks:\n  - 5\n` | `.file(.notAMapping(f.yaml:3))` |
   | E with `note: x` added | `.file(.unknownKey(f.yaml:3, key: "note"))` |
   | E without `task` | `.file(.missingKey(f.yaml:3, key: "task"))` |
   | E without `kind` and without `task` | `.file(.missingKey(f.yaml:3, key: "kind"))` |
   | E with `task: [1]` | `.file(.wrongType(f.yaml:3, key: "task", expected: .string))` |
   | E with `kind: macro` | `.invalidValue(f.yaml:3, key: "kind")` |
   | E with `kind: macro` and `task: "1"` | `.invalidValue(f.yaml:3, key: "kind")` (first in key order) |
   | E with `protocol: "״ב ליק"` | `.invalidValue(f.yaml:3, key: "protocol")` |
   | E with `protocol: ""` | `.invalidValue(f.yaml:3, key: "protocol")` |
   | E with `member: גו.ף` | `.invalidValue(f.yaml:3, key: "member")` |
   | E with `member: "ג\U0000200Dף"` | `.invalidValue(f.yaml:3, key: "member")` |
   | E with `english-protocol: "P..Q"` | `.invalidValue(f.yaml:3, key: "english-protocol")` |
   | E with `english-member: 1g` | `.invalidValue(f.yaml:3, key: "english-member")` |
   | E with `english-member: גג` | `.invalidValue(f.yaml:3, key: "english-member")` |
   | E with `task: "49"` | `.invalidValue(f.yaml:3, key: "task")` |
   | E with `task: "00a9"` | `.invalidValue(f.yaml:3, key: "task")` |
   | E, then line 4 the same entry with `english-member: h` | `.duplicate(first: <line 3 entry>, second: <line 4 entry>)` |

   (`f.yaml:N` is `SourceLocation(file: "f.yaml", line: N)`. Write each input in full in the test;
   the shorthand is only for this table.)
5. **Merging.** `try F.merged(with: FallbackTable(entries: []))` has F's entries; merging the
   one-entry table of `E` (unchanged, file `f.yaml`) into F gives four entries, F's first;
   `F.merged(with: F)` throws `.duplicate(first: F.entries[0], second: F.entries[0])`.
6. **No silent deduplication, exact scalars.** `FallbackTable(entries:)` with two entries equal in
   every field throws `.duplicate`; two entries that differ only in `member` being `א⟨U+05B7⟩` versus
   `⟨U+FB2E⟩` (canonically equivalent, different scalars) give a table of two entries.

### 3.3 Task references (`W04_2_Fallbacks`)

With `tasks = <fixtures>/W04/fallbacks/tasks`:

1. `F.taskProblems(tasksDirectory: tasks)` is empty (9003's trailing comment is accepted;
   `90010-decoy.md` does not count for 9001).
2. `problems.yaml` loaded with label `"problems.yaml"`, then `taskProblems(tasksDirectory: tasks)`
   is exactly, in order: `.noTaskFile(<9004 entry>)`; `.notAFallbackTask(<9005 entry>, fileName:
   "9005-not-a-fallback.md", kind: "bug")`; `.severalTaskFiles(<9006 entry>, fileNames:
   ["9006-a.md", "9006-b.md"])`; `.notAFallbackTask(<9007 entry>, fileName: "9007-no-kind.md",
   kind: nil)`; `.notAFallbackTask(<9008 entry>, fileName: "9008-kind-outside.md", kind: nil)`.
   (The 9001 entry has no problem.)

### 3.4 What the plan does not lock

How the tree is walked; the order in which B→C applies its rules (they cannot overlap, BC §3).

### 3.5 Script `scripts/checks/W04.2.sh`

`# name: the body fallback applies only in conformance context, and every fallback-table entry references a task file of kind fallback`

1. Run `swift test --filter '\.W04_2_'` as in §2.3 step 1.
2. Build the `gikh` product of the root package. Run `gikh fallbacks --check "$ROOT/tasks"` followed
   by every tracked file named `gikh-fallbacks.yaml` (`git -C "$ROOT" ls-files -z -- '*gikh-fallbacks.yaml'`).
   It must exit 0, there must be at least two such files, and its last line must be
   `<n> fallback entries checked, no problems` with n ≥ 4.
3. Negative control: run the same command on `Tests/Fixtures/W04/fallbacks/problems.yaml` against
   the **fixture** tasks directory; it must exit 1.

(BC §8.3 gives the command; its success line is exactly `<n> fallback entries checked, no
problems`, with n the total over the built-in table and the files.)

---

## 4. W04.3 — `#sourceLocation` on every line; the source map

### 4.1 The directive maps every line (`W04_3_SourceMap`)

For every corpus fixture: line 1 of `file.text` is `BToC.sourceLocationDirective(gikhPath:)`, and
`file.text` with that line removed has exactly as many lines as the input (§2.2.2). Together with
the goldens this is "every Mode C line `L + 1` is Mode B line `L`".

### 4.2 The full map of `sourcemap` (`W04_3_SourceMap`)

`let map = try BToC.transpile(decode(sourcemap.gikh), gikhPath: "/fixtures/sourcemap.gikh",
dictionaries: D).sourceMap`. `map.gikhPath` is `/fixtures/sourcemap.gikh`; `map.entries` is exactly
(swiftLine, swiftColumn, gikhLine, gikhColumn, kind, swiftText, gikhText; texts shown as their
scalars, so `\(` is backslash + parenthesis):

| # | sL | sC | gL | gC | kind | swiftText | gikhText |
|---|---|---|---|---|---|---|---|
| 1 | 2 | 1 | 1 | 3 | keyword | `import` | אימפארט |
| 2 | 2 | 8 | 1 | 11 | module | `_פרוב` | ״פרוב |
| 3 | 3 | 1 | 2 | 3 | keyword | `struct` | סטרוקטור |
| 4 | 3 | 8 | 2 | 12 | name | ״ב | ״ב |
| 5 | 3 | 12 | 2 | 14 | text | `:` | `:` |
| 6 | 3 | 14 | 2 | 16 | name | ״בליק | ״בליק |
| 7 | 3 | 25 | 2 | 22 | text | `{` | `{` |
| 8 | 4 | 5 | 3 | 7 | keyword | `var` | בייטל |
| 9 | 4 | 9 | 3 | 13 | fallback | `body` | גוף |
| 10 | 4 | 13 | 3 | 16 | text | `:` | `:` |
| 11 | 4 | 15 | 3 | 18 | name | ״שורה | ״שורה |
| 12 | 4 | 26 | 3 | 24 | text | `{` | `{` |
| 13 | 4 | 28 | 3 | 27 | text | `"` | `"` |
| 14 | 4 | 29 | 3 | 28 | text | `\(` | `/(` |
| 15 | 4 | 31 | 3 | 30 | text | `1` | `1` |
| 16 | 4 | 33 | 3 | 32 | text | `/` | `\` |
| 17 | 4 | 35 | 3 | 34 | text | `1` | `1` |
| 18 | 4 | 36 | 3 | 35 | text | `)` | `)` |
| 19 | 4 | 37 | 3 | 36 | text | `"` | `"` |
| 20 | 4 | 39 | 3 | 39 | text | `}` | `}` |
| 21 | 5 | 1 | 4 | 3 | text | `}` | `}` |

### 4.3 The file format (`W04_3_SourceMap`)

1. `map.serialized()` (the map of §4.2) is exactly: `gikh-source-map 1` LF, `gikh` TAB
   `/fixtures/sourcemap.gikh` LF, then for each entry the seven fields of §4.2 joined by TAB and
   followed by LF, with `\` in a text written `\\` (entry 14's swiftText is written `\\(`, entry
   16's gikhText `\\`). Build the expected string in the test from the table; do not store a file
   with tabs.
2. `try SourceMap.parse(map.serialized())` equals `map` (field by field, scalars).
3. Escapes round-trip: a map with `gikhPath` `/a\tb\\c` (a real TAB and a backslash) and one entry
   `SourceMapEntry(kind: .text, swiftLine: 2, swiftColumn: 1, gikhLine: 1, gikhColumn: 1,
   swiftText: "\"x\ny\r\tz\\\"", gikhText: "\"x\ny\r\tz\\\"")`: `serialized()` is
   `gikh-source-map 1\ngikh\t/a\\tb\\\\c\n2\t1\t1\t1\ttext\t"x\\ny\\r\\tz\\\\"\t"x\\ny\\r\\tz\\\\"\n`
   (Swift literal syntax), and `parse` gives the map back.
4. `parse` rejects with `.malformed(line:)`: `""` (line 1); `"gikh-source-map 2\n"` (1);
   `"gikh-source-map 1\n"` (2: no `gikh` line); `"gikh-source-map 1\ngikh\t/x\n2\t1\t1\t1\ttext\ta\n"`
   (3: six fields); the same with `name2` as kind (3); with `0` as swiftLine (3); with `01`
   (3); with `a\\qb` as swiftText (3: unknown escape); with a lone `\` at the end of a field (3);
   `"gikh-source-map 1\ngikh\t/x"` (2: no final line end).
5. `SourceMap.fileName(forSwiftFile: "main.swift") == "main.gikhmap"`,
   `"a.b.swift"` → `"a.b.gikhmap"`, `"x"` → `"x.gikhmap"`, `"x.swift.txt"` → `"x.swift.txt.gikhmap"`.

### 4.4 Every corpus map (`W04_3_SourceMap`, parameterized)

For every corpus fixture, with `B` the decoded input and `C` the Mode C text, as scalar arrays and
UTF-8 arrays:

1. Entries are in increasing (swiftLine, swiftColumn) order and none overlaps the next.
2. Each `swiftText` is found in `C` at (swiftLine, swiftColumn) (lines split at `\n`, `\r\n`, lone
   `\r`; the column counted in UTF-8 bytes); each `gikhText` in `B` at (gikhLine, gikhColumn)
   (column in scalars).
3. `swiftLine == gikhLine + 1`.
4. Removing every entry's `swiftText` from `C` and dropping line 1 leaves only U+0020, U+0009 and
   line ends.
5. No entry's `swiftText` or `gikhText` is empty, and no `gikhText` is a marker.
6. kind is `.keyword` exactly where swiftText ≠ gikhText and swiftText is an English keyword
   spelling (T's `english` values); a `.text` or `.name` entry whose `gikhText` contains neither
   `/` nor `\` has `swiftText == gikhText` (scalars).

### 4.5 `gikhPosition` (`W04_3_SourceMap`)

On the map of §4.2, `map.gikhPosition(line:swiftColumn:)` gives:

| line | swiftColumn | result | rule (BC §6.2) |
|---|---|---|---|
| 1 | 1 | 1:3 | inside `import` (texts differ → token start) |
| 1 | 3 | 1:3 | same |
| 1 | 8 | 1:11 | `_פרוב` start |
| 1 | 10 | 1:11 | inside `_פרוב` (texts differ) |
| 2 | 1 | 2:3 | `struct` |
| 2 | 12 | 2:14 | `:` |
| 2 | 16 | 2:17 | inside ״בליק, after ״ (2 bytes = 1 scalar) |
| 3 | 9 | 3:13 | `body` |
| 3 | 10 | 3:13 | inside `body` |
| 3 | 17 | 3:19 | inside ״שורה, after ״ |
| 3 | 25 | 3:24 | the space before `{` → next entry |
| 3 | 29 | 3:28 | `\(` |
| 3 | 30 | 3:28 | inside `\(` (texts differ) |
| 3 | 33 | 3:32 | `/` |
| 3 | 45 | 3:40 | past the last entry → its Mode B end |
| 4 | 1 | 4:3 | `}` |
| 4 | 2 | 4:4 | after the last entry |
| 5 | 1 | nil | no such line |

### 4.6 Script `scripts/checks/W04.3.sh`

`# name: Mode C maps every line with #sourceLocation, and the source map in .build/ maps every Mode C token back to its .gikh position and Yiddish word`

1. Run `swift test --filter '\.W04_3_'`.
2. `rm -rf hello-package/.build`; `swift build --package-path <hello-package>` must succeed.
3. Under `hello-package/.build`, find every `main.gikhmap`; keep those whose sibling `main.swift`
   starts with `#sourceLocation(file: "<absolute path of Sources/hello/main.gikh>", line: 1)`.
   There must be at least one; if several, they must be byte-identical (use the first).
4. With `python3 -I` (read both files as UTF-8; `main.gikh` as scalars, `main.swift` as bytes for
   columns):
   - the map's first line is `gikh-source-map 1`; its second is `gikh` TAB the absolute path of
     `main.gikh` (compare `os.path.realpath` of both);
   - every entry line has seven TAB-separated fields; unescape `\\ \t \n \r` in the text fields;
   - every entry: `swiftText` is in `main.swift` at (swiftLine, byte column), `gikhText` in
     `main.gikh` at (gikhLine, scalar column), `swiftLine == gikhLine + 1`;
   - `main.swift` with line 1 dropped and every entry's `swiftText` removed holds only spaces,
     tabs and line ends; `main.swift` has one more line than `main.gikh`;
   - the entries of kind `keyword` and `module` are exactly these 10, in this order (swiftLine,
     swiftColumn, gikhLine, gikhColumn, kind, swiftText, gikhText), real keyword spellings with
     points written in the notation:
     (2, 1, 1, 3, keyword, import, אימפ⟨U+05BC⟩א⟨U+05B8⟩רט),
     (2, 8, 1, 13, module, _פרוב_יסוד, ״פרוב־יסוד),
     (4, 1, 3, 3, keyword, struct, סטרוקטור),
     (5, 5, 4, 7, keyword, let, לא⟨U+05B8⟩ז),
     (7, 5, 6, 7, keyword, func, פ⟨U+05BF⟩ונקציע),
     (8, 9, 7, 11, keyword, return, צוריק),
     (12, 1, 11, 3, keyword, let, לא⟨U+05B8⟩ז),
     (14, 1, 13, 3, keyword, for, פ⟨U+05BF⟩א⟨U+05B7⟩ר),
     (14, 26, 13, 20, keyword, in, אין),
     (15, 5, 14, 7, module, _פרוב_יסוד, ״פרוב־יסוד);
   - there are 65 entries in all, and every other one has kind `name` or `text`.

---

## 5. W04.4 — a Mode B hello builds and runs through all three paths

No Swift tests. Two scripts, because the GUI part can only run with the screen unlocked (the
W01.6 pattern; D-0015 point 8).

### 5.1 `scripts/checks/W04.4.sh`

`# name: a Mode B hello (Yiddish keywords, ״ and ־ in names, a Yiddish-named module) builds and runs through swift build and gikh compile`

1. **swift build.** `rm -rf <hello-package>/.build`; `swift build --package-path <hello-package>`
   succeeds; `$(swift build --package-path … --show-bin-path)/hello` prints exactly
   `expected-output.txt`. The generated `main.swift` (found as in §4.6 step 3) contains the line
   `import _פרוב_יסוד` (proof that B→C ran, not the W01 stub, and that D-0022's rename reached the
   compiler).
2. **gikh compile.** Build the root package's `gikh` product. In a fresh temporary directory
   `$W`: build the wrapper module from `wrapper/Sources/״פרוב־יסוד/יסוד.swift`:
   `xcrun swiftc -parse-as-library -emit-library -static -emit-module -module-name _פרוב_יסוד
   -emit-module-path $W/lib/_פרוב_יסוד.swiftmodule <file> -o $W/lib/lib_פרוב_יסוד.a`. Then, with
   working directory `$W/cwd` (empty) and `TMPDIR=$W/tmp/` (empty):
   `gikh compile <hello-package>/Sources/hello/main.gikh -o $W/out/hello -- -I $W/lib -L $W/lib
   -l_פרוב_יסוד`. It exits 0; `$W/out/hello` prints exactly `expected-output.txt`; afterwards
   `$W/cwd` and `$W/tmp` are empty and the fixture tree is unchanged (snapshot as in W01.5).

### 5.2 `scripts/checks/W04.4b.sh`

`# name: the Mode B SwiftUI hello builds with xcodebuild into a .app that launches and stays up 10s, screenshot saved`

As `W01.6.sh`, on `hello-app`: `rm -rf hello-app/.build`; `bash hello-app/build.sh` succeeds; the
log shows `-warnings-as-errors`; the last line is an existing `.app` inside the fixture; the
generated `main.swift` under `hello-app/.build/DerivedData` (the one whose first line is the
directive naming `hello-app/Sources/main.gikh`) contains `import _פרוב_בליקן` and contains
`    var body:` on lines 5 and 15 (the fallback reached Xcode); `scripts/launch-app.sh <app> 10
<shot>` succeeds; the PNG check of W01.6; with `GIKH_SAVE_EVIDENCE=1` the screenshot is copied to
`evidence/W04/hello-app.png`.

---

## 6. W04.5 — a deliberate error is reported at the `.gikh` position

### 6.1 The rewriter (`W04_5_Diagnostics`)

Let `map` be the map of §4.2 and `R = DiagnosticRewriter(sourceMaps: [map], keywords: T)`. `P`
stands for `/fixtures/sourcemap.gikh`. `R.rewrite(line:)`:

| Input | Output |
|---|---|
| `P:3:9: error: invalid redeclaration of 'body'` | `P:3:13: error: invalid redeclaration of 'גוף'` |
| `P:1:8: error: no such module '_פרוב'` | `P:1:11: error: no such module '״פרוב'` |
| `P:2:1: error: expected '{' in 'struct'` | `P:2:3: error: expected '{' in 'סטרוקטור'` |
| `P:3:17: warning: 'var' here; type '״שורה' and 'Type' and '#if'` | `P:3:19: warning: 'בייטל' here; type '״שורה' and '״סארט' and '#אויב'` |
| `P:3:25: note: 'body' 'body_x' 'xbody' 'body.body' '[body: in]'` | `P:3:24: note: 'גוף' 'body_x' 'xbody' 'גוף.גוף' '[גוף: אין]'` |
| `P:3:9: error: can't use 'body'` | `P:3:13: error: can't use 'body'` (quotes pair from the left; `body'` is unpaired) |
| `P:3:30: error: '_פרוב' is not 'import'` | `P:3:28: error: '״פרוב' is not 'אימפארט'` |
| `P:4:2: remark: 'body'` | `P:4:4: remark: 'גוף'` |
| `P:5:1: error: 'struct'` | `P:5:1: error: 'סטרוקטור'` (no entry on that line: column kept) |
| `/other/file.gikh:3:9: error: 'body'` | unchanged |
| `P:3:9: fatal error: 'body'` | unchanged (not one of the four severities) |
| `P:3: error: 'body'` | unchanged (no column) |
| `    var body: ״שורה { "\(1 / 1)" }` | unchanged |

Also:

1. **Ambiguous names are left alone.** A map for `/q.gikh` with two `.fallback` entries
   `body`←גוף and `body`←קערפער (any positions on lines 2 and 3): `'body'` in a `/q.gikh` diagnostic
   stays `'body'`.
2. **Map entries win over the keyword table.** A map for `/k.gikh` with one `.module` entry
   `in`←״אינ (swiftLine 2, swiftColumn 1, gikhLine 1, gikhColumn 1): `/k.gikh:1:1: error: 'in'` →
   `/k.gikh:1:1: error: '״אינ'`.
3. **Several maps.** `DiagnosticRewriter(sourceMaps: [map, <the fallback fixture's map>],
   keywords: T)` rewrites a line for `/fixtures/fallback.gikh` with that file's map:
   `/fixtures/fallback.gikh:4:9: error: 'body'` → `/fixtures/fallback.gikh:4:13: error: 'גוף'`
   (Mode B line 4 is Mode C line 5, whose `body` entry starts at byte column 9), and still rewrites
   `P` lines with `map`.
4. **`rewrite(output:)`** of `"a\r\nP:3:9: error: 'body'\rb\n"` (with `P` spelled out) is
   `"a\r\nP:3:13: error: 'גוף'\rb\n"`: line ends kept, each line rewritten.

### 6.2 What the plan does not lock

The exact text of compiler messages (the script checks below assert only positions and names).

### 6.3 Script `scripts/checks/W04.5.sh`

`# name: a deliberate error at line N, column M is reported as <file>.gikh:N:M with the Yiddish name through gikh, and as <file>.gikh:N through xcodebuild`

1. Run `swift test --filter '\.W04_5_'`.
2. **Through gikh.** Build `gikh` and the wrapper library as in §5.1 step 2. Run `gikh compile
   <error-compile>/main.gikh -o $W/out/e -- -I $W/lib -L $W/lib -l_פרוב_יסוד` (working directory
   and `TMPDIR` as in §5.1). It must exit non-zero. Its combined output must contain a line that
   starts with `<absolute path of error-compile/main.gikh>:4:23: error: ` and contains `״פרוב־יסוד`
   and `ניט־דא`; no line containing `error:` may contain `_פרוב_יסוד`; and no line may name a
   `main.swift` or the `$W/tmp` directory (every diagnostic was mapped to the `.gikh` file). Strip
   colour escapes before matching (W01.7). The compiler echoes the Mode C source line after the
   diagnostic (BC §6.3); that echo does not contain `error:`.
3. **Through xcodebuild.** `rm -rf error-app/.build`; `bash error-app/build.sh` must fail; its
   output must contain a line matching `(^|[/\s'"(])main\.gikh:13:[0-9]+: .*error:` whose path is
   `error-app/Sources/main.gikh` (the W01.7 pattern, with the line fixed at 13 rather than found by
   a marker comment, since Mode B comments are Yiddish too).

---

## 7. W04.6 — nothing generated outside `.build/`

### `scripts/checks/W04.6.sh`

`# name: no generated file exists outside .build/ after swift build, gikh compile or xcodebuild of the W04 fixtures`

1. **Snapshot** the repository: every regular file under `$ROOT`, pruning `.git`, `.jj` and every
   directory named `.build`, with its SHA-256 (ignored files included: `git status` would not show
   a stray `.xcodeproj` or `Package.resolved`). Empty directories are not files (Xcode creates
   an empty `.swiftpm/xcode/` in local packages; BC §9.2).
2. **Builds, each from clean** (`rm -rf <fixture>/.build` first): `swift build` of
   `hello-package`; `gikh compile` of `hello-package/Sources/hello/main.gikh` and of
   `error-compile/main.gikh` (the latter fails, as it should), with the working directory and
   `TMPDIR` as in §5.1; `bash hello-app/build.sh`; `bash error-app/build.sh` (fails, as it
   should).
3. **Snapshot again.** It must equal the first. After the `gikh compile` runs, `$W/cwd` and
   `$W/tmp` must be empty. Report the first difference (path) as the failure reason.

Builds that must succeed are checked to succeed and those that must fail to fail, so a broken
build cannot pass W04.6 by producing nothing.

---

## 8. Notes for the test writer

- **Real keywords in the build fixtures.** They are read by the real tool with the compiled
  keyword table. If the user respells a canonical keyword, these fixtures change (a lock change),
  as any `.gikh` file in the repository would through `fmt`.
- **W05 will reject unformatted files in the plugin (W05.6).** The build fixtures place markers as
  BC's example does; if W05's `fmt` form differs, W05 must update them (a lock change recorded
  there). Their lines were kept simple for that reason: no comments, no Latin text, no
  multi-line strings.
- **Timing.** Clean `swift build` of a fixture builds `gikh` with swift-syntax (about 20 s);
  `build.sh` about 30–60 s. W04.6 repeats every build from clean on purpose.
- **Checks never run each other.** Each script is standalone (D-0011); copy small helpers.
- Scripts are run from the repository root with `GIKH_ROOT` set; fixture paths are
  `$GIKH_ROOT/Tests/Fixtures/W04/builds/…`.
