# B→C, the source map, diagnostics, the build plugin and `gikh compile` (W04)

This document specifies how Gikh turns a `.gikh` file (Mode B) into the Swift the compiler reads
(Mode C), how compiler errors find their way back to the `.gikh` file, and the contracts of the
three build paths: the SwiftPM build plugin, the same plugin inside Xcode, and `gikh compile`. It
builds on [`mode-b-lexer.md`](mode-b-lexer.md) (cited as ML §N) and
[`lexicon-format.md`](lexicon-format.md). The API is in `Sources/GikhCore/` (`ModeC.swift`,
`SourceMap.swift`, `Fallbacks.swift`, `Diagnostics.swift`); the tests are planned in
[`w04-test-plan.md`](w04-test-plan.md).

**Yiddish words in this document are placeholders**, chosen to show the rules. None is a
translation, approved or suggested. Invisible characters are written as in ML (legend at the top
of that document): `⟨RLM⟩`, `⟨RLI⟩`, `⟨LRI⟩`, `⟨FSI⟩`, `⟨PDI⟩`, `⟨U+XXXX⟩`.

---

## 1. The pipeline

```
.gikh ──ModeBParser──► tokens + roles + tree ──token by token──► Mode C text + source map
                        (W03: keywords found,                     (§3)          (§5)
                         markers marked, slashes
                         unflipped)
```

1. **Lex and parse** with W03 (`ModeBParser.parse(text, keywords:)`). This gives every token
   with its Mode B text and range, its parse-text output (keywords in English, markers removed,
   slashes unflipped), the role of every name, and which converted words are keyword uses.
2. **Decide each `word` token's Mode C text** (§3): a keyword use is written in English; a name
   is written as in Mode B, except where the fallback table (§4), the module rule (§3.3) or the
   metatype rule (§3.4) says otherwise. Those three need the syntax tree, which the implementation
   reads from swift-syntax internally (as `ModeBRoles` does).
3. **Write Mode C**: the `#sourceLocation` line, then every token's Mode C text in order (§2).
4. **Write the source map** alongside (§5).

`BToC.transpile(_:gikhPath:dictionaries:)` does all four and returns a `ModeCFile` (`text` and
`sourceMap`).

### 1.1 Line structure is preserved one to one

**Decision: Mode B line `L` is Mode C line `L + 1`, always.** B→C never adds, removes or joins a
line end: markers vanish, words change spelling, line ends and every other token are copied. The
only extra line is the directive at the top. Reasons:

- One `#sourceLocation(file: …, line: 1)` before the text maps **every** line exactly (W04.3),
  including lines inside multi-line strings and block comments. No per-line directives, no
  bookkeeping, and nothing for a later pass to get wrong.
- The compiler's line is then already the `.gikh` line, in Xcode too (W04.5's line-level
  requirement needs nothing more). Only the column needs the source map.
- The column mapping becomes a lookup inside one line (§6.2).

Every rule below is a token-for-token substitution, so this holds by construction. A future rule
that needs to add text (for example, a forwarding declaration) must put it on an existing line or
in another file; it may not add a line.

**Consequence:** a `#sourceLocation` written in the Mode B source would break the mapping, so it is
an error: `BToCError.sourceLocationDirective(position:)` for a `poundKeyword` token whose English
spelling is `#sourceLocation` (ML §7.1 lists it among the 114 spellings).

---

## 2. What Mode C looks like

A Mode C file is, byte for byte:

1. `#sourceLocation(file: "<gikhPath>", line: 1)` followed by `\n`
   (`BToC.sourceLocationDirective(gikhPath:)`). In `gikhPath`, `\` is written `\\` and `"` is
   written `\"`; every other scalar is written as is (the W01 rule, `BuildOutput`). The build tools
   pass the absolute path of the `.gikh` file; tests pass a fixed label.
2. The Mode C text of every token of the Mode B text, in order (§3). Nothing else: no trailing
   directive, no added final newline (the file ends as the `.gikh` file ends), and line ends are
   copied as they are (`\r\n` stays `\r\n`, a lone `\r` stays `\r`; the directive line always ends
   in `\n`).

So Mode C has:

- **English keywords**, from dictionary 1, wherever swift-syntax used a converted word as a
  keyword (ML §1, §8.4).
- **Yiddish names exactly as written in Mode B** (with ״ and ־, final forms, points, backticks),
  except the fallbacks (§4), module names (§3.3) and `Type`/`Protocol` after a dot (§3.4).
- **No bidi markers in code.** A marker typed *inside* string text, a comment or a regex literal
  is part of that token's text and stays (ML §4.1; the design doc never changes string text).
- **Slashes flipped back** (ML §5): division and every operator containing `/`, key paths `\`,
  interpolation `\(`.
- **String text, comments and regex literals unchanged.**

Example (placeholder words; markers shown):

```
⟨RLM⟩⟨RLI⟩אימפארט ״פרוב⟨PDI⟩
⟨RLM⟩⟨RLI⟩סטרוקטור ״ב: ״בליק {⟨PDI⟩
⟨RLM⟩    ⟨RLI⟩בייטל גוף: ״שורה { ⟨FSI⟩"/(1 \ 1)"⟨PDI⟩ }⟨PDI⟩
⟨RLM⟩⟨RLI⟩}⟨PDI⟩
```

becomes, with a fallback table that has (״בליק, גוף → `body`):

```
#sourceLocation(file: "/fixtures/sourcemap.gikh", line: 1)
import _פרוב
struct ״ב: ״בליק {
    var body: ״שורה { "\(1 / 1)" }
}
```

---

## 3. Mode C, token by token

For each lexer token, in order:

| Token | Mode C text | Map kind |
|---|---|---|
| `marker` | nothing | (no entry) |
| `whitespace`, `newline` | its text | (no entry) |
| `poundKeyword` | its English spelling (`#if`) | `keyword` |
| `word` that is a keyword use (in `ParsedModeB.keywords`) | its English spelling | `keyword` |
| `word` that is a name occurrence, and §3.2–§3.4 apply | as those sections say | `fallback`, `module`, `keyword` |
| any other `word` (a name occurrence, or a word that is neither a name nor a converted keyword, such as a Latin keyword typed in English) | its Mode B text | `name` |
| every other token (numbers, operators, punctuation, key-path slash, string parts, comments, regex) | its parse-text output (ML §3.1: slashes flipped back, otherwise its text) | `text` |

The rules in §3.2–§3.4 never overlap: a module name is never a member after a dot, and a fallback
applies only to a declared member name.

### 3.1 Names stay as written

Every name is written in Mode C exactly as in Mode B unless a rule below says otherwise. This is
the design doc's "Mode C keeps Yiddish names wherever the compiler accepts them": a Yiddish name
compiles when something declares it, either the program itself or a module it imports. Before
ביבליאטעק exists (W07), the only modules that declare Yiddish names for Apple's APIs are the ones a
project or a test fixture supplies itself (§9.4).

A keyword word that swift-syntax made a name is a name: `פונקציע מאך(אין צאל: …)` keeps `אין`
(ML §1). Backticks are kept: `` `שטאנדארט` `` is a valid Swift identifier.

### 3.2 Fallbacks

A member name listed in the fallback table, in the conformance context the table describes, is
written in English: §4.

### 3.3 Module names (D-0022)

SwiftPM and Xcode compile a target named `״פרוב־יסוד` as the module `_פרוב_יסוד`
(D-0014). The user ruled (D-0022) that B→C writes that compiled name. `ModuleName.compiled(_:)`
replaces ״ (U+05F4), ־ (U+05BE) and ׳ (U+05F3) with `_` and leaves every other scalar unchanged.
(These are the only scalars of Gikh's orthography outside C99's extended-identifier set; Hebrew
letters and the allowed points are inside it. Verified: `import _פרוב_יסוד`,
`_פרוב_יסוד.דרוקן(…)` and `struct ״ב: _פרוב.״סצענע` compile with Swift 6.4.2.)

The rule rewrites, with kind `module`, only where the result differs from the Mode B text:

1. **The first path component of every `import` declaration**: `אימפארט ״פרוב־יסוד` →
   `import _פרוב_יסוד`; `אימפארט סטרוקטור ״פרוב־צוגאב.״קעסטל` → `import struct _פרוב_צוגאב.״קעסטל`
   (the declaration name after the module is a name, not a module).
2. **A qualification by an imported module**: a name occurrence that is the base of a member access
   expression (`״פרוב.דרוקן(…)`, the base being a plain declaration reference with no argument
   names) or the base identifier of a member type (`״פרוב.״צאל`, with no generic arguments), whose
   Mode B text equals (exact scalars) the first path component of an `import` in the same file.

Not rewritten: a name after a dot (`ק.״פרוב`), names in `#if canImport(…)` (dictionary 5 and later
waypoints), and a local declaration that shadows a module name (Swift's own rule is that the local
wins; B→C does not try to tell). Mode B module names without ״, ־ or ׳ (`פראסט`) are unchanged by
construction.

### 3.4 `Type` and `Protocol` after a dot

swift-syntax makes `Type` and `Protocol` after a dot in expression position identifiers (ML §8.5,
notes), so W03 reports `״מצב.״סארט.זיך` with `״סארט` as a `member` name whose `keywordSpelling` is
`Type`. Swift treats them as the metatype keywords. Rule: **a name occurrence whose role is
`member` and whose `keywordSpelling` is `Type` or `Protocol` is written in English**, kind
`keyword`: `״מצב.Type.self`. In type position they are already keyword uses.

### 3.4a The detail of a declaration modifier (D-0041, task 0075)

swift-syntax makes the detail of a declaration modifier an identifier: the `set` in `private(set)`,
`fileprivate(set)`, `internal(set)`, `public(set)`, `package(set)`, `open(set)`; `safe`/`unsafe` in
`unowned(…)`; `unsafe`/`nonsending` in `nonisolated(…)`. Left as a name, the Yiddish word stays in
Mode C and the compiler rejects it ("expected 'set' as subject of 'private' modifier"). Rule: **a
word that is the `detail` of a `DeclModifierDetailSyntax` in the parse text and has a
`keywordSpelling` is a keyword use**, not a name: `ModeBRoles` leaves it out of
`ParsedModeB.names`, so it is in `ParsedModeB.keywords` and the table's first row applies: Mode C
`private(set)`, kind `keyword`. This is the one exception to §3.1's "a keyword word that
swift-syntax made a name is a name". Not affected:

- a detail that is not a keyword row's word (`פּריוואַט(אנדערע)`) stays as written, kind `name`;
- the same word used as an ordinary name anywhere else (a variable, a member, an argument) is a
  name as before;
- `get`/`set` in accessor position are keyword tokens already.

C→B restores the detail by its role (fmt-and-verify §5.3 step 3.3), not from the map. A detail
typed in Latin in Mode B (`פּריוואַט(set)`) therefore comes back in Yiddish, and `verify` reports it
like any keyword typed in Latin. In diagnostics (§6) the new `keyword` entries mean a quoted `'set'`
in a message about a file that uses `private(set)` is shown with the Yiddish word, as for every
other keyword the file uses.

### 3.5 What W04 leaves as written (later waypoints)

These pass through as written and do not compile unless something declares the Yiddish name. Each
is dictionary 5 or fallback material (ML §10) and is out of W04's scope:

- attribute names (`@main`, `@escaping`, property wrappers from frameworks), macro names, `#if`
  condition names (`os(…)`, `canImport(…)`), availability arguments, `#selector`'s
  `getter:`/`setter:`;
- implicit names (`newValue`, `oldValue`, `error`); Mode B can name them explicitly
  (`שטעל(נייע) { … }`), which compiles;
- references to a fallback member by its Yiddish name (`x.גוף`): only the declaration is renamed
  (§4.3).

---

## 4. Fallbacks

### 4.1 What a fallback is

Design doc, "B→C in stages", step 2: where the compiler cannot accept Yiddish, B→C writes the
English name, and **each such fallback is recorded as a bug**. The fallback table is the one list
of those places. Every entry names a task file of kind `fallback` (W04.2); W11 removes them one
class at a time.

W04 has one kind, `requirement`: a protocol requirement that a conforming type must implement under
its English name (`body` of SwiftUI's `View` and `App`). The design doc explains why renaming in
conformance context, not a shadow protocol, is the mechanism (verified with Swift 6.4.2).

An entry (`FallbackEntry`):

| Field | Example | Meaning |
|---|---|---|
| `kind` | `requirement` | the only kind in W04 |
| `protocolName` | `״בליק` | the protocol's name as written in Mode B |
| `englishProtocol` | `SwiftUI.View` | its English name, module-qualified (a `Namespace` text) |
| `member` | `גוף` | the requirement's name as written in Mode B |
| `englishMember` | `body` | what Mode C writes |
| `task` | `"0059"` | the task file that records this fallback as a bug |

Entries are keyed by both the Yiddish names (what B→C matches) and the English ones (what the
entry is about). In W07 the ביבליאטעק generator produces the built-in entries, and a check that
`protocolName` ↔ `englishProtocol` agrees with dictionary 2 can be added without changing the
format.

### 4.2 The rule

For every struct, class, enum, actor or extension declaration with an inheritance clause: for each
inherited type that is an identifier type, or a member type (its last component, so
`״פרוב.״סצענע` counts as `״סצענע`), whose Mode B text equals an entry's `protocolName`: every
member **declared directly in that declaration's member block** whose name equals the entry's
`member` is written as `englishMember`, kind `fallback`. When several listed protocols have an entry
for the same member, the first protocol in the inheritance clause wins (then table order). "Declared directly" means a `var`/`let`
binding whose pattern is a plain identifier, or a `func` name, that is an item of the member block
itself or of an `#if`/`#else` clause in it (at any depth of `#if` nesting). Comparison is by exact
scalars.

Not renamed (W04.2's "the same Yiddish word used elsewhere is unaffected"):

- members of a type that does not list the protocol;
- members of a nested type, unless the nested type itself lists the protocol;
- function parameters, labels, locals and globals with the same word;
- member references (`״פשוט().גוף`).

### 4.3 Known limits, recorded in the fallback tasks

- **Only direct conformance is seen.** Conformance through an inherited protocol
  (`פראטאקאל ״מיין־בליק: ״בליק`), a typealias, a protocol composition (`״א & ״ב`), or a plain
  extension that adds the member to a type conforming elsewhere is not detected. The member stays
  Yiddish and the compiler reports the unmet requirement at that line.
- **References are not renamed.** `זיך.גוף` or `x.גוף` inside or outside the type stays Yiddish and
  does not compile. B→C works on syntax only and cannot know the type of `x`; W06's index-based
  resolution is where this can be fixed. SwiftUI code rarely names `body` itself.
- **Functions match by base name** and must take no argument labels that differ between the
  languages; entries with argument labels are not supported until a fallback needs them.

### 4.4 Where the table comes from

- **Built in** (`FallbackTable.builtIn`): compiled into Gikh, generated from ביבליאטעק in W07.
  **Empty in W04.**
- **A project's `gikh-fallbacks.yaml`**, passed to the tool with `--fallbacks`. The plugin finds it
  as the nearest one at or above the `.gikh` file's directory (§9.1), which is the project root in
  every W04 layout. Not the plugin context's project directory: the W04 Xcode fixtures generate
  their `.xcodeproj` inside `.build/` (§9.2), so that directory is not the project root. It exists
  for a project's own ביבליאטעק extensions (the design doc lets a project add them) and, until W07,
  for the W04 fixtures, whose wrapper modules stand in for ביבליאטעק.
- A build merges them: built-in first, then each file in order. A repeated (kind, protocol, member)
  is an error, even with the same English (nothing is deduplicated silently).

The fallback table is not one of the dictionaries 1, 2, 3, 5, so W02.8's lexicon check does not
cover its words. In W07 the built-in entries come from dictionary 2 words, which the check covers.

### 4.5 The fallback file

YAML, like the lexicon files:

```yaml
format: 1
fallbacks:
  - {kind: requirement, protocol: ״בליק, english-protocol: SwiftUI.View, member: גוף, english-member: body, task: "0059"}
```

| Key | Rule (otherwise `FallbackTableError.invalidValue(<entry's - line>, key:)`) |
|---|---|
| `format` | top level, required, the integer `1` (else `.file(.unsupportedFormat)`) |
| `fallbacks` | top level, required, a list (may be empty) |
| `kind` | required string, `requirement` |
| `protocol`, `member` | required strings: non-empty; no whitespace; none of `.` `(` `)` `:` `,`; no scalar for which `Orthography.isForbiddenFormatCharacter` is true |
| `english-protocol` | required string, a valid `Namespace` text (dotted ASCII identifiers) |
| `english-member` | required string, an ASCII identifier (`[A-Za-z_][A-Za-z0-9_]*`) |
| `task` | required string of exactly four ASCII digits |

Errors follow W02's conventions exactly (`lexicon-format.md` §6: locations, "reading scalars",
the order of checks), with `fallbacks` in the place of `entries` and no `tier`:

1. File level, in this order: the text parses (`.file(.yamlSyntax(file:line:message:))`); the
   document is a mapping (`.file(.notAMapping(<file>:1))`); every top-level key is `format` or
   `fallbacks`, in document order (`.file(.unknownKey(<key line>, key:))`); `format` is present
   and is `1` (`.file(.unsupportedFormat(file:found:))`, `found` nil if absent); `fallbacks` is
   present (`.file(.missingKey(<file>:1, key: "fallbacks"))`) and is a list
   (`.file(.wrongType(<key line>, key: "fallbacks", expected: .list))`); every item is a mapping
   (`.file(.notAMapping(<item line>))`).
2. Each entry, in order: unknown keys in document order (`.file(.unknownKey(<entry line>,
   key:))`); missing keys in the table's order (`.file(.missingKey(<entry line>, key:))`); then
   key by key in the table's order, the YAML kind (any scalar is a string, read as written, so
   `task: 0059` is the text `0059`; a list or mapping is
   `.file(.wrongType(<entry line>, key:, expected: .string))`) and the rule
   (`.invalidValue(<entry line>, key:)`).
3. Then duplicates, in entry order (`.duplicate(first:second:)`).

`<entry line>` is the line of the entry's `-`. The implementation reuses W02's YAML reader
(`YAMLFile`).

### 4.6 Task references

`FallbackTable.taskProblems(tasksDirectory:)`: for each entry, the files in the directory named
`<task>-*.md`:

- none → `.noTaskFile`;
- more than one → `.severalTaskFiles` (names sorted);
- one, whose TOML frontmatter (between the first two lines that are exactly `+++`) has no line
  `kind = "fallback"` (spaces around `=` as in `tasks/TEMPLATE.md`, an optional trailing `#`
  comment) → `.notAFallbackTask` with the `kind` value it does give, or nil.

`gikh fallbacks --check` (§8) runs this against `tasks/` for the built-in table and every
`gikh-fallbacks.yaml` in the repository.

### 4.7 The fallback contexts of dictionary 2 (D-0071 item 6; tasks 0093, 0094, 0095)

Besides the `requirement` table above, B→C applies three contexts recorded in the ביבליאטעק
manifest (docs/bibliotek-generator.md §10, §16.1 item 4): `override` and `enum-case-pattern` when
`ModeCDictionaries.bibliotek` is set, `variadic` when `ModeCDictionaries.variadics` is non-empty.
They work on the syntax tree of the parse text and compare Mode B texts by exact scalars. Every
rewritten word token is written in English with one `fallback` source-map entry, so C→B restores
it. Code: `Sources/GikhCore/ModeCFallbackContexts.swift`.

**`override` (task 0093).**
- Applies to a `func`, an `init`, or each plain-identifier binding of a `var`, declared directly in
  the member block of a `class` or an `extension` (also inside `#if` clauses at any depth), that
  carries `override` (an `init`: `override` or `required`).
- Its Yiddish signature: func `base(l1:l2:)` (each parameter's first name, `_` for none), init
  `(l1:)`, var the name. The candidates are the manifest entries of the same kind with the
  `override` context and that Yiddish signature.
- Choice: if the class's first inherited type is a manifest type (exactly one type entry has that
  Yiddish name) and candidates exist in its namespace, the English signature they all share;
  otherwise the English signature every candidate shares (an extension; an inherited chain such
  as `NSText.alignment` overridden below `NSTextView`); otherwise none.
- Skipped when the file declares a member of the same kind and signature without
  `override`/`required` in any member block: that member is the program's own.
- Rewrite: the base name, and each argument label whose English differs. A differing label is
  written only where the parameter has a separate internal name. If one has none (or either side
  is `_`), the whole declaration stays Yiddish and the compiler reports it: writing `label name`
  would add a token Mode B does not have.

**`enum-case-pattern` (task 0094).**
- Where: the pattern of each `switch` case item, of an `if`/`guard`/`while case` condition, and of
  `for case`. Not `catch` clauses, `where` clauses, or the expression after `=`.
- Inside a pattern, a case reference is `.N` or `T.N`, also as the callee of a payload pattern
  `.N(…)`, recursively inside tuples, payload arguments and `let`/`var` binding patterns.
- `T.N` with T a manifest type (unique by Yiddish name): the case entries with the context and
  base name N in T's namespace. `.N`: all case entries with the context and base name N. Either
  way the base name is written in English only when every such entry has the same English base
  name.
- Skipped when the file declares an enum case named N. Payload labels, generic qualifiers
  (`T<…>.N`), optional patterns (`.N?`) and case references outside patterns (`== .N`, `= .N`)
  are left as written.

**`variadic` (task 0095).**
- The manifest records a variadic function as `unwrapped`, with no Yiddish name. The CLI computes
  `ModeCDictionaries.variadics` once with `BibliotekManifest.variadicEntries(converter:)` over the
  compiled lexicon (`CompiledBibliotek.variadics`), the same word lookup A→B uses, so the names
  agree. An item with a word the lexicon lacks gets no entry.
- A call `N(…)` matches entries whose namespace is a module (no `.`); `M.N(…)` with M a manifest
  module's Yiddish name matches that module's entries; any other `x.N(…)` matches entries whose
  namespace is a type. N must equal the entry's Yiddish base name and every argument label of the
  call must be one of the entry's Yiddish labels; the first such entry wins.
- Rewrite: the base name and those labels. Skipped when the file declares a name N anywhere.
  An unqualified call `N(…)` is also skipped when the file imports a module that is neither a
  manifest module nor the umbrella (by its Mode B name): that module may declare N itself, as the
  W04 fixtures' stand-in wrapper `״פרוב־יסוד` declares `דרוקן`. Bare references
  (`לאָז f = דרוקן`) are not rewritten.

---

## 5. The source map

### 5.1 Entries

One `SourceMapEntry` per Mode C token: every lexer token except markers (no Mode C text),
whitespace and line ends (identical in both modes), and the directive line (no Mode B origin).
Fields: `kind` (§3), the token's Mode C start (`swiftLine`, `swiftColumn`: the physical line in the
Mode C file, counting the directive, and the UTF-8 byte column, both 1-based, the compiler's
units), its Mode B start (`gikhLine`, `gikhColumn`: `TextPosition.line` and `.column`, columns in
scalars), and both texts (`swiftText`, `gikhText`). `gikhText` is the Yiddish word for a keyword,
name, fallback or module.

Invariants, for every Mode C file (tested on every corpus fixture):

1. Entries are in Mode C order and do not overlap.
2. Removing every entry's `swiftText` from Mode C (at its position), and the directive line, leaves
   only whitespace and line ends.
3. Each `swiftText` is the Mode C text at (`swiftLine`, `swiftColumn`); each `gikhText` is the
   Mode B text at (`gikhLine`, `gikhColumn`).
4. `gikhLine + 1 == swiftLine` (§1.1).

### 5.2 The source map file

Written next to each Mode C file in the plugin work directory (so under `.build/` or Xcode's
DerivedData), named `SourceMap.fileName(forSwiftFile:)`: `main.swift` → `main.gikhmap`. UTF-8, `\n`
line ends, final `\n`:

```
gikh-source-map 1
gikh<TAB><gikhPath>
<swiftLine><TAB><swiftColumn><TAB><gikhLine><TAB><gikhColumn><TAB><kind><TAB><swiftText><TAB><gikhText>
…one line per entry, in order…
```

Numbers are decimal with no leading zeros; `kind` is the `SourceMapEntryKind` raw value. In
`gikhPath`, `swiftText` and `gikhText`, and nowhere else, four scalars are escaped: `\` as `\\`, tab
as `\t`, line feed as `\n`, carriage return as `\r`. Every other scalar is written as is (Yiddish
and any marker inside string text included). `SourceMap.parse` reads exactly this and rejects
anything else with `SourceMapError.malformed(line:)`: a wrong first line, a missing or wrong `gikh`
line, a line with other than seven fields, a number field that is not a positive decimal, an
unknown kind, an unknown escape or a lone `\`, a missing final line end.

Why a text format: the tests and the scripts compare it line by line, Python reads it with
`split("\t")`, and a person can read it. JSON would escape Yiddish or depend on encoder options.

Example (the §2 example; `⟶` stands for a tab):

```
gikh-source-map 1
gikh⟶/fixtures/sourcemap.gikh
2⟶1⟶1⟶3⟶keyword⟶import⟶אימפארט
2⟶8⟶1⟶11⟶module⟶_פרוב⟶״פרוב
3⟶1⟶2⟶3⟶keyword⟶struct⟶סטרוקטור
…
4⟶9⟶3⟶13⟶fallback⟶body⟶גוף
…
```

(The full expected map is in the test plan.)

---

## 6. Diagnostics

### 6.1 The two paths

- **Through `gikh` (`gikh compile`):** the compiler's output is rewritten (`DiagnosticRewriter`):
  exact `.gikh` columns, and English names in messages replaced by the Yiddish names. Reported as
  `<file>.gikh:N:M: error: <message>`, where `M` is the scalar column of the `.gikh` line (markers
  and points count, as everywhere in Gikh; `TextPosition.column`).
- **Through SwiftPM and Xcode:** the compiler's output is shown as it is. `#sourceLocation` makes
  the file and line the `.gikh` file and line (`<file>.gikh:N`); the column is Mode C's byte column
  and the message shows Mode C's spelling of English fallbacks and module names. This is the
  design doc's "line-level mapping" for Xcode. (A `gikh` wrapper around `swift build` that reads
  the `.gikhmap` files from `.build/` is W08 tooling; the map is already there for it.)

### 6.2 From a compiler position to a `.gikh` position

`SourceMap.gikhPosition(line: N, swiftColumn: K)`, with `P = N + BToC.headerLineCount` the physical
Mode C line. Each entry covers the Mode C text from its start to its end (the end found by walking
`swiftText`: `\n`, `\r\n` and a lone `\r` end a line; columns count UTF-8 bytes). Positions compare
by line, then column.

1. **Inside an entry** (start ≤ (P, K) < end): if `swiftText` and `gikhText` have the same scalars,
   the result is the Mode B position reached by walking `gikhText` from (`gikhLine`, `gikhColumn`)
   over the scalars whose first byte lies in Mode C at or after the entry's start and before
   (P, K) (a `\r\n` is walked as one line end). Otherwise it is
   (`gikhLine`, `gikhColumn`), the start of the Mode B token.
2. **Otherwise, before an entry on line P:** the first entry that starts on line P after (P, K):
   its (`gikhLine`, `gikhColumn`).
3. **Otherwise, after the last entry that ends on line P:** that entry's Mode B end (walking
   `gikhText` from its start).
4. **Otherwise** (no entry touches line P): nil.

Verified: Swift 6.4.2 reports columns in UTF-8 bytes (`let ״ב־ג: Int = "ניט"` gives column 21 for
the string) and `#sourceLocation` lines exactly.

### 6.3 Rewriting a diagnostic line

`DiagnosticRewriter(sourceMaps:keywords:).rewrite(line:)`:

1. The line must start with `<gikhPath>:` for one of the maps (exact string prefix), followed by
   `N:K: S: ` where `N` and `K` are decimal numbers and `S` is `error`, `warning`, `note` or
   `remark`. Otherwise the line is returned unchanged.
2. The column: `gikhPosition(line: N, swiftColumn: K)`; the line written is that result's line and
   column, or `N:K` unchanged if it is nil.
3. The message: in every span between a `'` and the next `'` (pairs taken from the left; an
   unpaired last `'` and everything after it are left as they are), every maximal **run** that is a
   key below is replaced by its value. A run is a maximal sequence of scalars from: `_`, `$`, `0`–`9`,
   `A`–`Z`, `a`–`z`, and every scalar ≥ U+0080 except U+00A0 and the five markers; a `#`
   immediately before such a sequence belongs to it. Keys and values:
   1. the `swiftText` → `gikhText` of that map's `fallback` and `module` entries, leaving out any
      `swiftText` that has two different `gikhText`s in the map;
   2. then every keyword table row's `english` → `yiddish`, for keys that are not a `swiftText` of
      a `fallback` or `module` entry of the map (so an ambiguous name left out by (1) is not
      replaced by a keyword's Yiddish either: it is left as it is), **except** a key that is the
      `swiftText` of a `name` entry of the map and of no `keyword` entry of it: the file uses that
      word as a name and never as a keyword, so it is left as the compiler wrote it (D-0039 item 2:
      `copy` in `[1].copy()`). Known limits: a keyword-spelled name the message mentions but the
      file does not contain (a "did you mean 'copy'?" suggestion) is still replaced, and so is a
      word the file uses both as a keyword and as a name.
4. Output: `<gikhPath>:<line>:<column>: <S>: <message>`.

`rewrite(output:)` applies this to every line and keeps line ends exactly.

`gikh compile` asks for one-line diagnostics (`-diagnostic-style=llvm`), so each diagnostic is one
such line followed by the compiler's echo of the Mode C source line, which is passed through
unchanged.

Example: `/x/main.gikh:4:28: error: module '_פרוב_יסוד' has no member named 'ניט־דא'` becomes
`/x/main.gikh:4:23: error: module '״פרוב־יסוד' has no member named 'ניט־דא'` for the line
`⟨RLM⟩    ⟨RLI⟩לאָז רעזולטאט = ״פרוב־יסוד.ניט־דא()⟨PDI⟩`.

---

## 7. Dictionaries at this stage

The design doc: the compiler workflow "needs only the keyword dictionary, the ביבליאטעק mappings,
and the macro and selector dictionary". In W04:

| # | Dictionary | What B→C does with it in W04 |
|---|---|---|
| 1 | keywords | every keyword use is written in English (`ModeCDictionaries.keywords`; the CLI uses `KeywordTable.compiled`) |
| 2 | ביבליאטעק | **does not exist yet.** Nothing is looked up. Framework names stay as written (§3.1), which is also what they do after W07: ביבליאטעק declares them under their Yiddish names, so Mode C keeps them. What W07 adds to B→C from dictionary 2 is the generated built-in fallback table (§4.4) and, if wanted, the protocol-name check (§4.1). |
| 3 | project identifiers | not used: the design doc limits it to A↔B. Project names are the project's own declarations and stay as written. |
| 4 | common words | never loaded by the transpiler |
| 5 | macros and selectors | **W07.6.** In W04 attribute and macro names pass through as written (§3.5). W07 adds a `macros` property to `ModeCDictionaries` and new `FallbackKind` cases; nothing in W04's API or file formats changes. |

So W07 plugs in by adding data, not by changing B→C's structure: names already stay as written;
the fallback table already has a built-in part, a file format keyed by both languages, and
extensible kinds; `ModeCDictionaries` gets new stored properties with defaults.

---

## 8. The command line

The CLI stays hand-parsed (D-0015 point 2). New and changed commands:

```
gikh transpile-for-build <input.gikh> <output.swift> [--fallbacks <file.yaml>]...
gikh compile <file.gikh> -o <executable> [--fallbacks <file.yaml>]... [--bibliotek <dir>] [-- <swiftc argument>...]
gikh fallbacks --check <tasks-directory> [<file.yaml>...]
```

### 8.1 `gikh transpile-for-build`

What the plugin runs (§9). Reads the input as UTF-8, builds `ModeCDictionaries(keywords:
KeywordTable.compiled, fallbacks: builtIn merged with each --fallbacks file in order)`, runs
`BToC.transpile` with the input's absolute standardized path as `gikhPath`, and writes
`<output.swift>` and, in the same directory, `SourceMap.fileName(forSwiftFile:)` of its name
(`main.gikhmap`). Exit 0.

The map is written first, then the `.swift` file. On failure it writes neither file and exits 1, printing one line to standard error so that SwiftPM
and Xcode show it against the `.gikh` file:

- a B→C error: `<input>:<line>:<column>: error: <description>` (the `TextPosition` of the error);
- a fallback file error: `<file>:<line>: error: <description>` (line 1 when there is none; a
  duplicate between two files is reported at the second entry's line);
- an unreadable or non-UTF-8 input, or an input not ending in `.gikh`: `gikh: <description>`;
- an input whose stem is the reserved `_GikhImplicitImports` in any case (§9.1; checked before the
  input is read): `gikh: <path>: <description>`. The tool sees one file, so files of one target
  with the same stem are refused by the plugin, not here.

Usage errors exit 64 as now. Descriptions are not asserted by tests; positions are.

### 8.2 `gikh compile`

Standalone, for single files (design doc). In W04 it takes one `.gikh` file.

1. B→C as in §8.1, into a new temporary directory (`main.swift`; the source map stays in memory).
2. Runs `xcrun swiftc -swift-version 6 -diagnostic-style=llvm <tmp>/main.swift -o <tmp>/executable`
   followed by every argument after `--`, verbatim, **in the caller's working directory**, so
   relative paths after `--` mean what the caller wrote (D-0039 item 1). On success the executable
   is moved to `-o` (relative to the working directory), creating its directory; on failure
   nothing is written there. `-swift-version 6` is the language mode the
   other two paths use (SwiftPM tools 6.4, the examples' `SWIFT_VERSION`).
3. Reads the compiler's standard output and standard error (one stream, in the order written), rewrites them with
   `DiagnosticRewriter([that map], keywords: KeywordTable.compiled)`, writes the result to standard
   error.
4. Removes the temporary directory on every exit path, and exits with swiftc's status (1 for a B→C
   or fallback-file error, reported as in §8.1).

**ביבליאטעק (D-0071, amending "always links").** `gikh compile` links the built library when it
finds it:

- **Where.** The directory given with `--bibliotek <dir>` (relative to the working directory);
  otherwise the directory of the running `gikh` executable, symlinks resolved
  (`Bundle.main.executableURL`). Nothing else is searched.
- **Found** means the directory holds `<umbrella>.swiftmodule` and `lib<umbrella>.a`, where
  `<umbrella>` is the compiled name of the manifest's `umbrella` (`ביבליאָטעק`). An ordinary
  `swift build` (or `swift build --product ביבליאָטעק`) of the Gikh package puts both next to `gikh`;
  `swift build --product gikh` alone does not.
- **When found,** step 1 also writes `_GikhImplicitImports.swift` into the temporary directory (the
  text `gikh implicit-imports` writes, docs/bibliotek-generator.md §16.1 item 3) and step 2 passes,
  after `-o <tmp>/executable` and before the caller's `--` arguments,
  `<tmp>/_GikhImplicitImports.swift -I <dir> -L <dir> -l<umbrella>`. The implicit import is added
  whenever the library is linked, never by guessing which names the program uses. No Mode C line
  moves, and the file is never named in diagnostics.
- **`--bibliotek <dir>` without the library** exits 1 before B→C and before the compiler, with one
  line: `gikh: --bibliotek <dir>: no built ביבליאָטעק there (no <missing file>); build it with
  'swift build --product ביבליאָטעק' in the Gikh package and pass its bin directory ('swift build
  --show-bin-path')`.
- **Not found and no option:** it compiles as without the library (no implicit file, no `-I`/`-L`).
  If the compiler then fails, one line follows the rewritten diagnostics: `gikh: note: ביבליאָטעק is
  not linked: no built library next to gikh in <dir>; build it with 'swift build --product
  ביבליאָטעק' in the Gikh package, or pass --bibliotek <dir>`. A successful compile prints nothing more.
- An installed `gikh` needs the library's bin-directory files beside it, or `--bibliotek`. The
  modules have no `.swiftinterface`, so they work only with the compiler that built them.

A program can still bring its own wrapper modules through `--`: the caller builds the module (for
example `swiftc -parse-as-library -emit-library -static -emit-module -module-name _פרוב_יסוד …`) and
passes `-- -I <dir> -L <dir> -l_פרוב_יסוד`, as W04.7 does. They link alongside ביבליאטעק.

Nothing is written next to the source or in the working directory; the executable goes only to
`-o`.

### 8.3 `gikh fallbacks --check`

Loads `FallbackTable.builtIn` and each file (each on its own, so an error names its file), and
prints one line per problem, to standard output: load errors as `<file>:<line>: error: …`, task
problems as `<file>:<line>: error: fallback <protocol>.<member> → <english-protocol>.<english-member>:
<problem>` (the built-in table's entries, which have no location, as `built-in`). A tasks directory
that does not exist is an error (exit 1). With no problem its last line is exactly
`<n> fallback entries checked, no problems` (n summed over the built-in table and the files) and it
exits 0; otherwise it exits 1. Usage errors exit 64. W04.2's script runs it on every tracked
`gikh-fallbacks.yaml`.

---

## 9. The build plugin

### 9.1 Contract

`GikhPlugin` (SwiftPM `BuildToolPlugin` and `XcodeBuildToolPlugin`), for each `.gikh` file of the
target, one build command:

- executable: the `gikh` tool; arguments:
  `transpile-for-build <input.gikh> <workdir>/<stem>.swift [--fallbacks <dir>/gikh-fallbacks.yaml]`,
  where `<dir>` is the `.gikh` file's own directory or the nearest ancestor of it that contains a
  file named `gikh-fallbacks.yaml` (searching up to the file system root); no `--fallbacks` when
  there is none;
- `inputFiles`: the `.gikh` file and, when present, the fallback file;
- `outputFiles`: `<workdir>/<stem>.swift` only.

The command also writes `<workdir>/<stem>.gikhmap`, **undeclared**: SwiftPM treats a build-tool
output that is not a source file as a resource, which would give the target a resource bundle.
The map is rewritten by the same command every time the `.swift` file is, so it is never stale.

The same rule serves SwiftPM and Xcode. Verified with Xcode 27.2: an Xcode build-tool plugin can
find a file in an ancestor of the source directory, the command can read it when it is listed in
`inputFiles`, and the undeclared side file is written in the work directory.

Every generated file is named `<stem>.swift` (D-0015 item 3) in one work directory, so the stems
of a target's `.gikh` files must differ (task 0016, D-0067). Before it creates any command, the
plugin (SwiftPM and Xcode alike) runs `GikhBaseNames.problems(inGikhFiles:)` on the target's
`.gikh` paths and, on any problem, throws one error whose lines are the problems' descriptions;
nothing is generated and the build fails. A problem is either two or more files whose stems are
equal after canonical decomposition and case folding (macOS volumes are by default insensitive to
both; `swiftc` refuses one file name used twice too, but compares names exactly; Gikh is stricter because its generated files share one directory), named together in one line, or a file
whose stem is `_GikhImplicitImports` in any case, the name of the file the plugin generates. The
check is one file, byte-identical in `Sources/GikhCore/GikhBaseNames.swift` and
`Plugins/GikhPlugin/GikhBaseNames.swift`, because a plugin cannot import GikhCore (check W04.10).

### 9.2 Generated files

Everything generated goes to the plugin work directory: `.build/plugins/outputs/…` for SwiftPM,
DerivedData for Xcode. The W04 Xcode fixtures pass `-derivedDataPath <fixture>/.build/DerivedData`
**and generate their `.xcodeproj` into `<fixture>/.build/xcode/`** (`xcodegen --project` and
`--project-root` set to that directory, with the spec's paths written relative to it, because
xcodegen 2.49.0 does not rebase a local package's `relativePath`), so
after any build nothing new exists outside a `.build/` directory (W04.6; verified with xcodegen and
Xcode 27.2). `gikh compile` writes only a temporary directory it removes, and the `-o` file.

Xcode creates an empty `.swiftpm/xcode/` directory in each local package it opens. It holds no
file; W04.6 counts files.

### 9.3 Not changed in W04

- Unformatted `.gikh` files are accepted; rejecting them is W05.6.
- Xcode targets set `EXCLUDED_SOURCE_FILE_NAMES: "*.gikh"` (D-0031): the plugin still receives
  the `.gikh` file, and Xcode no longer prints `no rule to process file`; the W04 app fixtures do
  (verified: hello-app's build prints only the `appintentsmetadataprocessor` warning, error-app's
  error is still at `main.gikh:13:18`, no `.gikh` in the `.app`).
- In SwiftPM, `warning: no rule to process file '….gikh'` (task 0018) still appears. Tried while designing:
  excluding the `.gikh` file from the target and finding it from the plugin makes SwiftPM drop the
  target as having no sources. Xcode also prints
  `appintentsmetadataprocessor … warning: Metadata extraction skipped`, which task 0018's
  acceptance ("no `warning:` line") would also have to handle.

### 9.4 Wrapper modules before ביבליאטעק

The W04 build fixtures need Yiddish names for `print`, `String`, `App`, `View`, `Text`,
`WindowGroup`, `AnyView`, `App.main()` and `padding(_:)`. They get them from a fixture package of
two wrapper modules written in Swift (non-`.gikh` files may be English), shaped as ביבליאטעק will
be: `@_exported import` of the framework, `typealias`es and `@_transparent` forwarding members
only. Its targets are named `״פרוב־יסוד` and `״פרוב־בליקן`, so importing them proves D-0022 in all
three paths (task 0017). The SwiftUI hello starts with `״העלא־אפ.הויפט()` in `main.gikh`, a
forwarding member for `App.main()`, instead of the `@main` attribute, which is dictionary 5 (W07).
Verified: this builds and launches through SwiftPM and xcodebuild with Swift 6 language mode.

### 9.5 Effect on the W01 spikes

From W04 the plugin and `gikh compile` run B→C on every `.gikh` file, so the W01 spike fixtures
(which hold Mode C with English keywords) are read as Mode B. English keywords and names pass
through unchanged (§3), and none of their Yiddish names is a keyword word of the real table today.
But two of them use Mode C's interpolation backslash in string text, which the Mode B lexer
rejects (`backslashInterpolation`, ML §5.3): `Spikes/plugin-hello/Sources/hello/main.gikh` line 7
and `Spikes/compile-hello/hello.gikh` line 14. **The W04 implementation must change both `\(` to
`/(`** (Mode B's interpolation, which B→C turns back into `\(`), and update `Spikes/README.md`'s
sentence that the files "contain Mode C", in the same change, so that W01.4 and W01.5 keep passing.
`Spikes/` is not under the lock (task 0032).

---

## 10. Decisions (for DECISIONS.md)

The design report (`evidence/W04/design-report.md`) lists each with alternatives and reasons.
