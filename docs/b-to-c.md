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

**A label inside a compound name is a name too** (task 0197; ML §8.3): `ב.רוקן(פֿון:אין:פֿאַר:)`
keeps `אין` and `פֿאַר`, with a `name` map entry and no fallback, exactly as the same label of a
call (`ב.רוקן(פֿון: 1, אין: 2, פֿאַר: 3)`) and of the declaration. swift-syntax keeps a reserved word
in that position as a keyword token; it is counted as a name by where it stands in the tree
(`DeclNameArgumentSyntax.name`), for every keyword-table word and every form of compound name
(`f(אין:)`, `x.f(א:אין:)`, `T.init(פֿאַר:)`, an enum case, a library member). A compound name of a
library member therefore names the wrapper, as the call does; this also holds for a library
requirement an own type implements (`bar.path(in:)` in English is, in Mode C, the wrapper's
Yiddish name with its Yiddish label, which calls the requirement).

Two rules write a label of a compound name in English, each as it writes the same label of the
call: §4.9 item 3 (`T.init(X:…)` of a memberwise type with a renamed property) and §4.18 (a
member whose name stands in English in Mode B because the library has no wrapper for it:
`xs.drop(בשעת:)` is written `xs.drop(while:)`). §4.15 concerns a subscript call and has no
compound name.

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
   **2a (D-0080 item 3, task 0120 F2).** With a manifest (`ModeCDictionaries.bibliotek`), the
   Yiddish name of the module whose English group is `Swift` (`״גיך`) counts as imported in every
   file: the implicit-imports file brings that module in wherever the library is linked, so
   `״גיך.דרוקן(…)` becomes `_גיך.print(…)` with no `import`. Other modules' qualifiers still need
   their `import`.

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

- a detail that is not a keyword row's word (`פּריװאַט(אנדערע)`) stays as written, kind `name`;
- the same word used as an ordinary name anywhere else (a variable, a member, an argument) is a
  name as before;
- `get`/`set` in accessor position are keyword tokens already.

C→B restores the detail by its role (fmt-and-verify §5.3 step 3.3), not from the map. A detail
typed in Latin in Mode B (`פּריװאַט(set)`) therefore comes back in Yiddish, and `verify` reports it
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

With a manifest, dictionary 2 decides for its own protocols by whole signature (§4.8), and this
base-name rule applies only to the table entries §4.8 leaves to it.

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
  `override`/`required` in any member block: that member is the program's own. With the prepass
  (§4.9a) the same holds for a member any file of the target declares (`TargetFacts.ownMembers`;
  D-0080, task 0120 F3).
- Rewrite: the base name, and each argument label whose English differs. Where the parameter has
  a separate internal name the label is replaced. Where it has none, the English label is
  **inserted** before it with one space, and the Yiddish word stays as the internal name:
  `איבערשרייב אנהייב(ראם: Int)` → `override init(frame ראם: Int)` (D-0082 item 1, D-0085; the
  inserted token is §5.1a). If either side of a differing label is `_`, the whole declaration
  stays Yiddish and the compiler reports it.

**`enum-case-pattern` (task 0094).**
- Where: the pattern of each `switch` case item, of an `if`/`guard`/`while case` condition, and of
  `for case`. Not `catch` clauses, `where` clauses, or the expression after `=`.
- Inside a pattern, a case reference is `.N` or `T.N`, also as the callee of a payload pattern
  `.N(…)`, recursively inside tuples, payload arguments and `let`/`var` binding patterns.
- `T.N` with T a manifest type (unique by Yiddish name): the case entries with the context and
  base name N in T's namespace. `.N`: all case entries with the context and base name N. Either
  way the base name is written in English only when every such entry has the same English base
  name.
- Skipped when the file declares an enum case named N, or a `static`/`class` variable or function
  named N in a member block (`.N` may be that member; an instance member does not count), or, with
  the prepass, when any file of the target does (`TargetFacts.ownCases`; D-0080, task 0120 F3).
  The skip is by name, whatever type the pattern is over. Payload labels, generic qualifiers
  (`T<…>.N`), optional patterns (`.N?`) and case references outside patterns (`== .N`, `= .N`)
  are left as written.

**`variadic` (task 0095; task 0140, D-0111 item 3).**
- The manifest records a variadic function as `unwrapped`, with no Yiddish name. The CLI computes
  `ModeCDictionaries.variadics` once with `BibliotekManifest.variadicEntries(converter:)` over the
  compiled lexicon (`CompiledBibliotek.variadics`), the same word lookup A→B uses, so the names
  agree. An item with a word the lexicon lacks gets no entry.
- The table has three parts, in this order: (1) the `unwrapped` items with reason `variadic`;
  (2) one entry per distinct (namespace, English signature) of the manifest's
  `unwrappedOverloads` items with `gap: variadic`: a variadic overload that has no wrapper beside
  wrapped overloads of the same signature; (3) one per `incompleteFamilies` item with `gap:
  variadic` not yet listed (a variadic overload of a signature that has no wrapped overload but
  shares a call shape with one). For (2) and (3) the Yiddish signature is that of the wrapped
  manifest entry of the same namespace and English signature when there is one (the labels A→B
  wrote, sense choices included), else the names go through the converter as for (1). An
  initializer's Yiddish base name is empty, as in the manifest.
- **Initializers** (an entry whose English base name is `init`): a call `״ט(l1: …)` whose callee is
  the plain Yiddish name of exactly one manifest type, namely the entry's namespace, that writes
  at least one argument label and all of whose labels are Yiddish labels of the entry, has those
  labels written in English; the type name stays Yiddish. The first entry in order wins; a call
  with a label no single entry has is left alone entirely (a half-English call would reach no
  declaration). Skipped when the program declares the callee's name (as below). Why every call
  with those labels and not only the variadic ones: B→C has no types. With English labels the call
  reaches every original overload, variadic or not, so it resolves exactly as its English twin
  (`ModelContainer(for: schema, configurations: configuration)` reaches the variadic initializer;
  check W07.11). The cost: such calls show English labels in Mode C and in the fallback report,
  also where a wrapper would have served.
- **The other ways to name the type's initializer** (task 0163) follow the same rule, on the same
  condition: `״מ.״ט(l1: …)` (`״מ` a manifest module of the type, or the umbrella), `״ט.init(l1: …)`,
  the reference `״ט.init(l1:l2:)` (its argument names are the labels; `_` is skipped), and, standing
  directly in an extension of the type (not in a type nested in it), `Self(l1: …)`,
  `Self.init(l1: …)` and `self.init(l1: …)`. Not covered: a specialized `״ט<A>(…)`, a metatype value
  (`type(of: x).init(…)`), a call through an own typealias of the type (task 0167).
- **Two more call forms** (task 0183, D-0139 point 2): `״ט.self.init(l1: …)` and `(״ט)(l1: …)`,
  on the same condition. Both are recursive: `((״ט))(…)`, `(״מ.״ט).self.init(…)`, `(״ט).init(…)`
  and the reference `״ט.self.init(l1:l2:)` are recognised too. A tuple of several elements or with
  a labelled element, a member other than `self` after the type, and a metatype value do not name
  the type and are left alone.
- **The program's own initializer: the English-labelled twin** (task 0183, D-0139; replaces the
  label rewriting of D-0126/D-0131 and the refusals of D-0133/D-0137). For every initializer with
  a body declared directly in an extension (of anything; inside `#if` too; not in a type nested in
  the extension, not in a type's own body, not a protocol requirement) any of whose first names is
  a Yiddish label of any variadic initializer entry (one table Yiddish → English over all entries;
  the first entry wins) and differs from its English, Mode C keeps the declaration as written and
  writes after its closing brace, on the same line, `; ` and a twin:
  - the declaration's own Mode C tokens from its first token (attributes and modifiers) to the body,
    each line end and comment replaced by one space, every entry label in English (a single name
    `פֿאַר: T` becomes `for פֿאַר: T`, the word staying the internal name; other labels unchanged);
  - the body `{ [try] [await] self.init(<the Yiddish labels>: <the names>) }`: `try` when the
    declaration `throws` or `rethrows`, `await` when it is `async`; an `inout` parameter is passed as
    `&x`, an `@autoclosure` one as `x()` (with `try`/`await` as its type has them), a pack as
    `repeat each x`; `_ x` is passed without a label; a parameter without an internal name (`_`,
    `l _`) is named `gikh_p<index>` in the twin.
  No line is added, so `#sourceLocation` and the map's lines stay right. The twin is one inserted
  map entry (kind `fallback`, empty `gikhText`) and one fallback report row (class `variadic`, task
  0095, at the position after the `}`, `english` the whole twin, `yiddish` empty). C→B removes the
  twin with its `; `. A call rule B writes with English labels reaches the twin and through it the
  program's initializer, ranked against the framework's exactly as in the English; a call rule B
  does not recognise keeps its Yiddish labels and reaches the declaration as written. The rule
  reads no target facts; nothing is refused.
- **An own initializer with a variadic parameter** cannot be forwarded by Swift: in the twin's place
  Mode C writes `#error("gikh: this initializer has a variadic parameter and an argument label of a
  variadic initializer of the library; …")`, which names the remedy (another label, or a static
  factory). The compiler stops at the declaration's line.
- **An implicit `.init(l1: …)`** (no type written; also the reference `.init(l1:)`) cannot be
  attributed to a type from syntax. It is left alone and reaches the wrappers and the program's own
  initializers as written. No `gikh_` label is written for it.
- **Documented limits of the twin** (D-0139; the corner ends here): (1) a call form rule B does not
  recognise (an implicit `.init`, a metatype value such as `type(of: x).init(…)`) where the English
  picks the framework's variadic initializer over a lower-ranked own initializer with the same
  labels: Mode C reaches the program's initializer (probes h01, x16, x18, x21); (2) an initializer
  with those labels declared by an English module the target imports (m5): rule B's English call
  reaches the framework's where the English reaches the module's. Each is pinned by a `limit_` test
  of `T0183_4_Limits`.
- **The limits of task 0167 under the twin**: an extension written on an own typealias of the
  library type is twinned like any extension, so its calls through the type's name are right; an
  implicit `.init(l1: …)` in another file, with or without target facts, reaches the program's
  initializer as written. What remains is limit (2) above (another module's declaration).
- A call `N(…)` matches entries whose namespace is a module (no `.`); `M.N(…)` with M a manifest
  module's Yiddish name matches that module's entries; any other `x.N(…)` matches entries whose
  namespace is a type. N must equal the entry's Yiddish base name and every argument label of the
  call must be one of the entry's Yiddish labels; the first such entry wins.
- Rewrite: the base name and those labels. Skipped when the file declares a name N anywhere, or,
  with the prepass, when any file of the target declares N at file scope or in a member block
  (`TargetFacts.declaredNames`; D-0080 item 1, task 0120 F1). A module-qualified call `M.N(…)` is
  never skipped for that reason: it always means the library's (D-0080 item 3).
  An unqualified call `N(…)` is also skipped when the file imports a module that is neither a
  manifest module nor the umbrella (by its Mode B name): that module may declare N itself, as the
  W04 fixtures' stand-in wrapper `״פרוב־יסוד` declares `דרוקן`. Bare references
  (`לאָז f = דרוקן`) are not rewritten.

### 4.8 Requirements decided by dictionary 2: whole signatures, labels, refinement (W09 P7 a to c; task 0092; D-0082 items 1 and 3)

With a manifest, a member that witnesses a protocol requirement is found by its **whole Yiddish
signature**, not by its base name. Code: `Sources/GikhCore/ModeCRequirements.swift`.

- **Which protocols.** For a struct, class, enum, actor or extension, the names its inheritance
  clause lists (an identifier type; a member type by its last component; each part of a
  composition `A & B`; attributes such as `@unchecked` ignored). Each name that is the Yiddish name
  of a manifest type gives that type's namespace (`SwiftUI.Shape`). From there the manifest's
  **`parents:`** (BG §9.2a) are followed, transitively, each namespace once (so a cycle ends):
  `״אַסינכראָן־צעגלידערלעך־באַפֿעל` reaches the requirements of `ParsableCommand`. A conformer of a
  parent does not get a child's requirements. A name the file declares itself (any type
  declaration), or that any file of the target declares (`declaredNames` of the target facts,
  §4.9a; task 0134), is the program's own protocol and reaches nothing: a conformer rewritten
  against a protocol left Yiddish would silently get the protocol's default implementation.
- **Which members.** Those declared directly in the member block (also inside `#if`), as §4.7
  forms them: func `base(l1:l2:)`, init `(l1:)`, each identifier binding of a `var` or `let`
  (`static` or not). A member matches when a reached namespace has an entry with the `requirement`
  context, the same kind and exactly that Yiddish signature, and all such entries have one English
  signature. A function whose base name is a requirement's but whose labels are not is an
  overload and stays Yiddish.
- **What is written.** The base name in English, and each label that differs: replaced where the
  parameter has a separate internal name (`װעג(אין גרענעצן:)` → `path(in גרענעצן:)`), otherwise
  the English label is inserted before it with one space (`גוף(אינהאַלט:)` →
  `body(content אינהאַלט:)`; §5.1a), so the body's uses of the Yiddish name stay valid. When a
  differing label is `_` on either side nothing of the declaration is written in English.
- **The fallback table next to it.** The table derived from the manifest
  (`requirementFallbacks`, §4.4) holds base names only. For a listed protocol that is a manifest
  type, a table entry is not applied when the file or another file of the target declares that
  protocol itself, or when dictionary 2 records a requirement with that Yiddish base name in the protocol's namespace:
  the signature decides. Every other table entry (a project's `gikh-fallbacks.yaml` for a protocol
  or member the manifest does not record; any table without a manifest) keeps §4.2.
- **Not handled:** subscript requirements; an associated type witnessed by a `typealias` in the
  conforming type (the declaration stays Yiddish); a requirement function declared in an extension
  that does not itself list the protocol (D-0082 item 4).

### 4.9 The per-target prepass: uses of a renamed property (W09 P7 d; plan Q10; D-0082 items 4 and 5)

B→C converts one file at a time, but a memberwise initializer and its callers, or a conformance
and the property it concerns, can sit in different files. `TargetFacts.scan(files, dictionaries:)`
reads every `.gikh` file of a target once and records what the per-file conversion needs
(`ModeCDictionaries.targetFacts`; `.empty` means "this file alone", and B→C then behaves as
without the prepass). Code: `Sources/GikhCore/ModeCTargetFacts.swift`.

What the scan records:

- **`properties`**: each `let`/`var` binding with an identifier pattern declared directly in the
  body of a project struct, class, enum or actor T, or of an extension of T (T as written; a nested
  type as its path joined with `.`), whose name is a requirement member of a protocol reached
  (§4.8, with parents) from the conformances T lists in its declaration or in any of its
  extensions, in any file. Requirement members are dictionary 2's `var` requirements and the table
  entries §4.8 leaves to the table. A protocol any file of the target declares is the program's.
  In declaration order.
- **`memberwiseTypes`**: the structs among those types with no `init` in the struct's own body.

What the per-file conversion writes in English with them (class `requirement`):

1. the declaration of a recorded property, also when the conformance is in another file;
2. inside the members of T and of T's extensions (nested and local types apart): `self.X`, and a
   bare reference `X` unless something nearer declares X: a parameter of an enclosing function,
   initializer, subscript, closure or accessor; a closure capture; a binding of an enclosing `if`,
   `while`, `for`, `case` or `catch`; a `let`, `var` or `guard` binding or a local function
   anywhere in an enclosing block (not the statement the reference itself is in, so
   `let X = X` reads the property); or the implicit name of an enclosing `catch`, `set`, `willSet`
   or `didSet` (§4.13). The scopes of those bindings are in §4.9b;
3. the argument label X of a call whose callee names a memberwise type T: `T(…)`, `T<…>(…)`,
   `T.init(…)`, `Self(…)` inside T, and `self.init(…)` inside an extension of T (its
   initializers delegate that way); and the label X of a compound name of the initializer,
   `T.init(X:נאָמען:)`, `T<…>.init(…)`, `Self.init(…)` (task 0204): the name has the labels of
   the call. Not when the argument labels, in order and with `_` for an argument without one,
   are the signature of a recorded `init` in an extension of T (`extensionInitializers`, §4.9a):
   that call or name is the extension's initializer, whose declaration stays Yiddish, and it
   keeps all its labels (task 0135; D-0100).

Reads through other values (`x.X`) stay Yiddish: they compile through the wrapper. So do calls of
a type that declares its own `init`.

### 4.9a The prepass: what the target declares (task 0120; D-0080 item 1; D-0088; task 0134, D-0100)

The same scan records eight sorted, duplicate-free lists (by Unicode scalar values) that the
contexts of §4.7 and the rules of §4.8 and §4.14 to §4.18 consult, so that a name the program
declares in another file is not taken for the library's or the compiler's:

- **`declaredNames`** (the `variadic` rule; own protocols, §4.8; `attribute`, §4.14;
  `tuple-label`, §4.16): every name declared at file scope or directly in a
  member block of any type, extension or nested type (also inside `#if` there): functions, each
  identifier binding of a `var`/`let`, enum cases, types, typealiases, associated types. Not
  parameters, locals, closure parameters or generic parameters.
- **`ownMembers`** (the `override` rule; the `func` members also §4.18): each member without `override` (an `init`: without
  `override`/`required`), as kind (`func`, `init`, `var`) and the Yiddish signature of §4.7;
  sorted by kind, then signature.
- **`ownCases`** (the `enum-case-pattern` rule; §4.18): the names of enum cases and of `static`/`class`
  variables and functions in member blocks.
- **`ownSubscriptLabels`** (the `builtin-label` rule, §4.15): the label of the first parameter of
  every `subscript` declared anywhere in the target, when it has one. A subscript parameter has
  a label only when it is written with two names: `subscript(_ i: Int)` and `subscript(i: Int)`
  record nothing. Later parameters do not count.
- **`extensionInitializers`** (§4.9 item 3): each `init` declared in an extension of a memberwise
  type, as the type and the Yiddish signature of §4.7 (`(איידי:)`, `(_:איידי:)`); sorted by type,
  then signature. **Left out** is an `init` whose labels could also be a call of the memberwise
  initializer: every label is a stored property of the struct, in declaration order, and every
  property passed over can be omitted. The stored properties are the `let`/`var` bindings in the
  struct's own body that are not `static`/`class`, not computed (observers alone leave a property
  stored) and not a `let` with a value; one can be omitted when it is a `var` with a default
  value or an optional type (`T?`, `T!`, `Optional<T>`), and, because the scan cannot tell, when
  it carries an attribute or `lazy`. A call with such labels keeps §4.9 item 3 (the English
  label): it is then the memberwise call or does not compile, and is never silently the other
  initializer.
- **`tupleLabels`** (`tuple-label`, §4.16; `key-path` R2, §4.17; task 0194): the label of every
  element of a tuple type and of a tuple literal, anywhere in any file (a typealias, a function's
  result, a property's type, a generic argument, a closure's parameter type, a local, also inside
  `#if`). Not `_`, not the parameter names of a function type, not the labels of calls, of
  parameters or of enum-case payloads. They are a list of their own and not part of
  `declaredNames`, so the rules that read `declaredNames` (`variadic`, `attribute`, own
  protocols) do not stand back for a tuple label.
- **`extensionProperties`** (`key-path` R1, §4.17; task 0193): each identifier binding of a
  `var`/`let` declared directly in the body of an extension, in any file, also inside `#if`
  blocks there at any depth and in every clause (B→C does not evaluate conditions). Not the
  members of a type nested in the extension, not locals.
- **`unknownImports`** (§4.18; task 0211, D-0161 item 1): each module that a file imports and
  that the library does not know, as written in Mode B (backticks apart). The module of an
  `import` is the first component of its path, also for `@testable import M`, `import struct
  M.X` and `import M.Sub`, and an `import` counts in every clause of `#if` (B→C does not evaluate
  conditions: the safe side). A module the library knows is a wrapper module of dictionary 2 (a
  group of `bibliotek/config.yaml`), by its Yiddish name, its compiled name (§3.3) or its English
  name, or the umbrella module; a Mode B name whose compiled form is one of those counts too.
  Everything else is unknown: another module of the project, a third party's, and an Apple
  module that is not a group of its own (`Darwin`, `CoreFoundation`, `Combine`, `XCTest`).
  Scanned without dictionary 2, the list is empty.
  **The plain Swift files of the target count too** (task 0213, D-0163 item 5): a `.swift`
  file beside the `.gikh` files (English, compiled as it is, or a Mode C file) gives the modules
  it imports, by the same rule (first path component, every `import` shape, every `#if` clause),
  as written there (English, backticks apart). Such a file gives **only** its imports, nothing
  else of this section: it is compiled as it is, so what it declares keeps its English names and
  labels, and a label §4.18 restores names it exactly as the English program does (an own
  `drop(while:)` in a `.swift` file is called by the restored `xs.drop(while:)`; making the rule
  stand back for it would leave a Yiddish label that names nothing). `to-hybrid` is different for
  a Mode A input, which it converts: §8.5.

**The facts file.** `TargetFacts.text`: UTF-8, `\n` line ends; the line `gikh-target-facts 1`;
then, in this order, one line each: `property⟶type⟶yiddish⟶english`, `memberwise⟶type`,
`declared⟶name`, `own-member⟶kind⟶signature`, `own-case⟶name`, `own-subscript⟶label`,
`extension-init⟶type⟶signature`, `tuple-label⟶name`, `extension-property⟶name`,
`unknown-import⟶module` (`⟶` is a tab;
fields escaped as in the source map, §5.2). The header is unchanged by the last five kinds: a
target with none of them writes the bytes it wrote before they existed (D-0100 item 1). `TargetFacts.parse` reads it back and refuses anything else with
`.malformed(line:)`: an unknown line, a wrong number of fields, an empty field, a kind out of
order, an `own-member` kind other than `func`, `init`, `var`, a last line without its line feed
(an empty text is line 1).

### 4.9b The scope of a binding (task 0134; D-0096 choice 5, D-0098)

§4.9 item 2 and §4.13 ask the same question: does a bare name refer to something declared nearer
than the property or the implicit name? It is answered by scope, walking outward from the
reference (`ModeCScope.isShadowed`), never by position in the text:

- **A condition list** (`if`, `guard`, `while`): a binding (`let X = …`, `case let X? = …`)
  shadows X in every **later** condition of the list. An earlier condition and the binding's own
  initializer read the outer X: in `guard X > 0, let X = f(X), X > 1` only the last X is the
  binding.
- **`if` and `while`**: the bindings also shadow in the body, not in an `else` branch (an
  `else if` is part of the `else`).
- **`guard`**: the bindings shadow in the enclosing block, not in the guard's own `else` block.
- **`case` item, `catch` item, `for`**: the pattern shadows its own `where` clause and the
  statements or body. A `where` clause of an item that does not bind X reads the outer X; so
  does the sequence of a `for`.
- A parameter shadows in the body of its function, initializer, subscript, closure or accessor.

A binding nested inside an expression of a condition (a closure parameter there, a pattern of a
`switch` expression) is not a binding of the list. Not handled: the shorthand `if let X` of a
renamed property (it stays Yiddish and does not compile).

### 4.10 Associated types in `where` clauses (W09 P7 e; plan Q11)

Swift refuses a protocol-extension typealias in a `where` clause (`'״אינדעקס' was defined in
extension of protocol 'Collection' and cannot be referenced from a 'where' clause`). In a generic
`where` clause, a member-type component is written in English (class `requirement`) when

- its Mode B name is the Yiddish of dictionary-2 type entries with the `requirement` context
  (associated types) that all have one English name,
- the file does not declare that name, and
- its base is `Self`, a generic parameter of an enclosing declaration, or itself such an
  associated type (a bare one, or a component that qualifies in turn).

`װוּ ״אַלע־פֿאַלן.״אינדעקס == ״גאַנץ` → `where ״אַלע־פֿאַלן.Index == ״גאַנץ`;
`״זיך.״אַלע־פֿאַלן.״אינדעקס` → `Self.AllCases.Index`; `ז.״אינדעקס` → `ז.Index` for a generic parameter
`ז`. A bare first component stays Yiddish (the compiler accepts it), as do components outside
`where` clauses and components over a project type. Not handled: a constrained extension of a
generic framework type, whose generic parameters are not visible in the file.

### 4.11 The fallback report (W09 P12; D-0082 item 7)

`ModeCFile.fallbacks` holds one `FallbackUse` per `fallback` source-map entry, in the same order:
the Mode B line and column (scalars), the class, the task, `english` (the Mode C text) and
`yiddish` (the Mode B text; for an inserted label, the parameter name it stands before).

| Class | Written by | Task |
|---|---|---|
| `requirement` | §4.2 | the table entry's `task` |
| `requirement` | §4.8, §4.9, §4.10 | the manifest's `fallbackTasks` for `requirement` (for a §4.9 property without a manifest: the table entry's) |
| `override`, `enum-case-pattern`, `variadic` | §4.7 | the manifest's `fallbackTasks` for the class |
| `macro`, `selector` | dictionary 5 (BG §12.3) | the entry's `task` |
| `macro-argument` | members inside an `arguments: english` macro | the macro's `task` (for a `library-macros:` entry, its `arguments-task`) |
| `attribute`, `builtin-label`, `tuple-label` | §4.14 to §4.16 | the entry's `task` |
| `key-path` | §4.17 | the manifest's `fallbackTasks` for `key-path`; empty when it names none |
| `untranslated` | §4.18 | the manifest's `fallbackTasks` for `untranslated`; empty when it names none |

The spelled-out bindings of §4.13 are not fallbacks and have no row. `module` entries are not
fallbacks either.

`FallbackReport.render(files)` gives the TSV: one line per use,
`file⟶line⟶column⟶class⟶task⟶english⟶yiddish`, no header, sorted by the path's UTF-8 bytes, then
line, then column; fields escaped as in the source map; the empty text when there is no use.
`gikh to-hybrid … --fallback-report <file.tsv>` writes it (§8.5).

**What stays English and what does not (task 0227).** ביבליאָטעק declares five macros under
their Yiddish names (BG §7.5) and dictionary 5 lists them under `library-macros:` (BG §12.1c), so
B→C writes `@״צושטאַנד`, `@״באַאָבאַכטבאַר`, `@״מאָדעל`, `@״אָנפֿרעג` and `#״פּרעדיקאַט` as they
are: no `fallback` entry, no `macro` row. `@״אָנפֿרעג(סאָרטירן: …)` stays Yiddish too where
dictionary 2 has a `SwiftData.Query` initializer whose Yiddish labels hold `סאָרטירן` (BG §12.3);
otherwise it falls back as before (`@Query(sort: …)`, two `macro` rows, task 0098). Still English,
with their rows: `@main` (a built-in attribute), `@Attribute`, `@Relationship`, `@Transient` and
their labels and arguments (`macro`, `macro-argument`, task 0098: SwiftData reads them by name),
and the members inside `#״פּרעדיקאַט { … }` (`macro-argument`, task 0100: the macro accepts only
the functions it knows by name). A Mode B file that writes the English spelling (`@State`) is
written as it is, as before. The B→C→B round trip and `gikh verify` are unchanged: the Yiddish
names were never rewritten.

### 4.12 Order of the rules

A word token is written by the first rule that claims it: dictionary 5's macros and selectors;
then the fallback table (§4.2) and module names (§3.3); then the contexts of §4.7; then §4.8 to
§4.10; then §4.13 to §4.16; then §4.17; then §4.18; then §4.19 (a token an earlier rule wrote keeps its text). In practice they do not meet (an attribute that is a macro
entry is a macro, not a built-in attribute), with one exception: a key-path component inside an
`arguments: english` macro is a `macro-argument`, and a tuple label in a key path is a
`tuple-label`, not a `key-path` fallback.

### 4.13 Implicit names (W09 P8; plan Q6)

Swift binds `error` in a `catch` clause without a pattern, `newValue` in `set` and `willSet`,
`oldValue` in `didSet`. A→B translates those names like any other, so Mode B says `טעות`, which
Swift does not know. Mode C **spells the binding out** with the Yiddish name; it means the same
and needs no English. The names come from dictionary 5's `implicit-names:` (BG §12.1a).

- A `catch` with no catch item gets ` let <error>` directly after the keyword:
  `} כאַפּן {` → `} catch let טעות {`.
- A `set` or `willSet` without a parameter gets `(<newValue>)`, a `didSet` without one
  `(<oldValue>)`, directly after the keyword: `שטעלן {` → `set(נײַ־װערט) {`. A `get` gets nothing.
- Only when the body refers to the name: a bare reference (not after a dot, not a label; inside
  closures and string interpolations too) that nothing between it and the body declares, by the
  scope rule of §4.9 item 2. So a body that declares the name itself, or uses it only inside a
  nested clause that binds its own, gets nothing; an unused binding would be a warning, and the
  builds use warnings as errors.
- The inserted tokens are §5.1a entries of kind `keyword` (`let`), `name` and `text` (the
  parentheses), at the Mode B position just after the keyword. None is a `fallback`.
- A binding written out in Mode B is ordinary text and stays as written.

Code for §4.13 to §4.16: `Sources/GikhCore/ModeCBuiltins.swift`.

### 4.14 Built-in attributes (W09 P10; plan Q5; class `attribute`)

An attribute (on a declaration or in a type) whose name is a plain identifier equal to the Yiddish
of an `attributes:` entry of dictionary 5 is written in English: `@אַנטלױפֿנדיק` → `@escaping`.
Not in a file that declares a type of that name (a project property wrapper), not when any file
of the target declares that name (`declaredNames`, §4.9a: a type, and also a function or a
property, D-0100 item 3), and not the same word anywhere else.

### 4.15 The compiler's `subscript(keyPath:)` (W09 P9; plan Q7; class `builtin-label`)

A subscript call with exactly one argument (and no trailing closure) whose label is the Yiddish
of a `builtin-labels:` entry gets the English label: `ר[שליסל־װעג: ק]` → `ר[keyPath: ק]`. Not in a
file that declares a subscript whose first parameter has that label, and not when any file of the
target does (`ownSubscriptLabels`, §4.9a): the call could be the program's own subscript, and
the compiler's would silently be called instead. Other subscripts, function
call labels, members and key-path components with that word are unchanged.

### 4.16 Tuple labels declared by frameworks (W09 P11; plan Q8; class `tuple-label`)

A typealias cannot rename a tuple label (`offset` and `element` of `enumerated()`). The Yiddish of
a `tuple-labels:` entry is written in English as a key-path property component (`/.פֿאַררוקונג` →
`\.offset`) and as the name of a member access that has a base and is not called
(`ז[0].עלעמענט` → `ז[0].element`). Calls (`פ.פֿאַררוקונג(x: 1)`, the wrapped modifier) and implicit
members (`.עלעמענט`) stay. Nothing is written

- in a file that declares the name (any declaration, or a label of a tuple type or tuple literal);
- when another file of the target declares the name at file scope or in a member block
  (`declaredNames`, §4.9a) or as a label of a tuple type or tuple literal (`tupleLabels`, §4.9a;
  task 0194), each name for itself: a project property `עלעמענט` keeps its name everywhere,
  `פֿאַררוקונג` is still rewritten. Parameters and locals of other files do not count. So a
  `typealias ״טריט = (פֿאַררוקונג: ״גאַנץ, עלעמענט: ״שטריקל)` in any file keeps `/.פֿאַררוקונג` and
  `ז[0].עלעמענט` Yiddish in every file of the target, as in its own file. The price is the same
  as there: in such a target the label of `enumerated()` stays Yiddish too and the compiler
  refuses it (loudly; one word cannot be both);
- for a word that is also the Yiddish base name of a dictionary-2 `var`, `case` or type entry:
  the access could be that member.

### 4.17 Key-path components of library members (task 0156; D-0127; class `key-path`)

A key path cannot be inlined. `\.אױסגאַנג` compiles in Mode C, but it is the key path of the
wrapper's computed property: it reads the same value, and it is unequal to the original's, hashes
differently, has no `MemoryLayout` offset and no KVC string (so nothing for KVO or
`NSSortDescriptor(keyPath:)`). So inside a key-path literal a property component is written with
the original's English name wherever the text alone tells which original it is. B→C has no types;
it knows dictionary 2 (which type has which member), dictionary 5, the file, and what the target
declares (`declaredNames`, `tupleLabels`, `extensionProperties`, §4.9a).

For each property component of a key-path literal (a name without argument labels and without
generic arguments), W its Yiddish name:

- **R1, the first component only, with a known root.** The root is known when
  - (a) it is written, as a plain type name (generic arguments allowed) that is the Yiddish name
    of exactly one dictionary-2 type, and no file of the target declares that name
    (`/ק״ג־פּונקט.איגרעק`); or
  - (b) the literal has no root and is the first argument, unlabelled, of an attribute or of a
    method call listed in dictionary 5's `key-path-roots:` (BG §12.1b): `@״סביבה(/.אַװעקשיקן)`,
    `.סביבה(/.אױסלײג־ריכטונג, …)`. The attribute is a plain name without generic arguments that
    no file of the target declares (an own property wrapper of that name gives no root). The
    method is called through a member access, without a trailing closure, with exactly the
    entry's labels, and no file of the target declares its base name.

  If dictionary 2 has a `var` W in exactly that type's namespace, its English name is written,
  **also when the target declares W elsewhere** (`@״סביבה(\.dismiss) private var אַװעקשיקן`). Not
  when a file of the target declares a property W in an extension: an own extension member of a
  library type wins over the wrapper of the same name, and the English name would silently mean
  the library's member. "Declares in an extension" (D-0135 choice 4, amended by task 0193) is
  each identifier binding of a `var`/`let` that is a member of an extension: directly in its
  body or inside `#if` blocks there, at any depth and in every clause (`#if`, `#elseif`,
  `#else`), in this file or, through `extensionProperties`, in any other. B→C does not evaluate
  conditions, so a member in a clause that is not compiled makes R1 stand back as well; the
  wrapper's key path is then written, which reads the same value. The extended type is not
  compared with the root (it can be written through a typealias): a property W in any extension
  counts. A nested type's property and a local inside the extension are not its members.
- **R2, any component.** If no file of the target declares W (the file's own declarations, the
  labels of its tuple types and tuple literals, `declaredNames`, and the tuple labels of the
  other files, `tupleLabels`), W is not a `tuple-labels:`
  word of dictionary 5 (§4.16 owns those, also where it stands back), and every dictionary-2
  `var` named W has the same English base name: that name is written.
- **Otherwise the component stays Yiddish.** That is the side that always compiles and reads the
  same value. It is not the faithful side: where the component is a dictionary-2 `var`, the key
  path may still be the wrapper's. Such a component is reported (§4.17a; task 0169).

Everything else in a key path is untouched: the root type keeps its Yiddish name
(`\ק״ג־פּונקט.y`), and so do subscripts, optional-chaining marks, `self`, method components and
components with generic arguments. A member access outside a key-path literal is not this rule's.

| Mode B | Mode C | Rule |
|---|---|---|
| `מאַפּירן(/.רױ־װערט)` | `מאַפּירן(\.rawValue)` | R2 |
| `/ק״ג־פּונקט.איגרעק` | `\ק״ג־פּונקט.y` | R1 (a) |
| `/.טיטל.צאָל` (own `טיטל`) | `\.טיטל.count` | R2 on the second component |
| `/.עטיקעטן.ערשטער?.נאָמען.צאָל` | `\.עטיקעטן.first?.נאָמען.count` | R2 |
| `@״סביבה(/.אַװעקשיקן) … באַשטימען אַװעקשיקן` | `@״סביבה(\.dismiss) … var אַװעקשיקן` | R1 (b) |
| `[שליסל־װעג: /.אױסלײג־ריכטונג]`, the target declares the word | unchanged | root unknown, R2 stands back |

Each rewrite is a `fallback` source-map entry, so C→B restores the Yiddish byte for byte with
nothing new, and a `FallbackUse` of class `key-path` whose task is the manifest's `fallbackTasks`
entry for `key-path` (empty when the manifest names none; BG §9.1). Without a manifest nothing
is written. The rule comes last (§4.12): a component an earlier rule claimed (a member inside an
`arguments: english` macro, a tuple label) keeps that rule's class.

**Under `--no-target-facts`** (§8.5) only the file's own declarations stand back (its extension
members under `#if` among them: that part reads the file, not the facts). A member or a tuple
label the program declares in another file is then written in English when the word is also a
library member with one original, and the program does not compile, or, with an own extension of
a library type, means another member. This is the same nature as the other rules under the opt-out
(D-0116).

**Limits** (D-0127 item 8; task 0169):

1. (Closed by task 0193: an own extension of a library root in another file of the target is
   in the facts, `extensionProperties`. It stays open under `--no-target-facts`, and for an
   extension in another **module** of the project, as limit 2.)
2. A name, a tuple label or an extension member declared by another module of the project is
   not in the target's facts: R2 writes English and the compiler refuses it, or, where the type
   also has the library's member of that name, the library's member is meant (not constructed;
   review 0177 F4).
3. An own property that is a renamed requirement (`id` of an own `Identifiable`) is declared by
   the target, so it stands back in a key path: `/.איידי` stays as written, also with the own
   type as the root.
4. A word that is both a `tuple-labels:` word and a dictionary-2 `var` stays Yiddish in a key
   path without a known root (§4.16 leaves it alone, and so does R2).
5. A word with several originals and no known root stays Yiddish; it is reported (§4.17a, `several-originals`).
6. A root that is not a plain name (`/מאָדול.טיפּ.x`, `/טיפּ?.x`, a nested type) is not known to R1;
   R2 still applies. A member the root's type only inherits (a protocol's member, a typealias's
   target) is not "in exactly that type" for R1; R2 still applies.
7. Where R1 or R2 stands back for a word the program declares elsewhere (an extension member in
   a clause that is not compiled, an extension of another type, a tuple label of another file),
   a key path that does name the library's member is the wrapper's: same value, another
   identity; reported since task 0169 (§4.17a). This is the "stays Yiddish" side above, not a new one.

Code: `Sources/GikhCore/ModeCKeyPaths.swift`.

### 4.17a The components that stay Yiddish are reported (task 0169)

A property component of a key-path literal (as in §4.17) that no rule writes in English while
dictionary 2 has a `var` of its Yiddish name W is a `KeyPathWrapperUse` of `ModeCFile.keyPathWrappers`:
B→C has no types, so the component may be the program's own member or the wrapper's computed
property, whose key path reads the same value and is another key path (unequal to the original's,
no stored-property offset, no KVC string). Each use has the Mode B position, W, the English names of
dictionary 2's `var`s named W (unique, sorted), and why none was written, the first that holds:

| Reason | When |
|---|---|
| `several-originals` | dictionary 2's `var`s named W have more than one English name and R1 knows no root |
| `tuple-label` | W is a tuple label of the target or a `tuple-labels:` word of dictionary 5 (§4.16 left it alone) |
| `own-name` | the file or, through the facts, the target declares W (R2 stands back; R1 knows no root, or stands back for an extension member) |

A component another rule writes (a `macro-argument`, a `tuple-label` fallback) is not reported; nor
are member accesses outside key paths (they compile through the wrapper, which is inlined), or
subscripts, methods and components with generic arguments. Without a manifest nothing is reported.

`KeyPathWrapperReport.render(files)` gives the TSV
`file⟶line⟶column⟶reason⟶english⟶yiddish` (`english` joined with `,`), sorted and escaped as the
fallback report (§4.11); `gikh to-hybrid … --key-path-report <file.tsv>` writes it (§8.5). It is
not part of the fallback report, which lists the English tokens of Mode C and nothing else
(W09x.10 checks that).

It is an upper bound: a reported component may well name the program's own member (charts'
`/.טיטל` on its own enum `״באַדינג`, swiftdata's `/״בוך.טיטל` on its own model). In the five apps
at task 0169: cli 1 (`TextStatistics:44` `/.צאָל`, own-name), swiftui 0, charts 2 (`Models:112`
`/.טיטל`, own; `WeatherStore:74` `/.צאָל`, own-name: the wrapper `Array.צאָל`), swiftdata 3
(`/״בוך.טיטל`, tuple-label, all three the own model's), viewer 0.

**Why B→C does not close more of them** (task 0169). Charts and cli each declare a property
`צאָל` of their own, so R2 stands back at `/.צאָל`. Writing `count` anyway would be right where the
root has the wrapper and would not compile where the root is the program's own type (a plausible
`זאַכן.מאַפּירן(/.צאָל)` over the own type), and it would mean another member where the own type
also gets a `count` from the library (a conformance whose member the manifest does not list). The
root that would decide it (charts: the `Value` of `״װערטערבוך(גרופּירונג:דורך:)`, an array) is a
type the compiler infers; B→C does not. The compiler does know it: the index store of a Mode C build
says whether `\.צאָל` resolved to the wrapper or to the own member.

### 4.18 The labels of a member whose name stands in English (task 0204; D-0159; task 0211, D-0161; class `untranslated`)

A member the lexicon has no word for keeps its English name in Mode B (`xs.drop`, `urls`,
`subdata`): the library has no wrapper for it, and the name means the original. English→Yiddish
still translates its argument labels, so Mode B says `xs.drop(בשעת: …)`, which names nothing.
Mode B stays that way (the label is Yiddish there); **B→C writes the labels back in English**
and reports each one: a label B→C restores is a symbol the library is missing.

**Where.** A member written after a dot whose base name, in Mode B, has only ASCII characters
(backticks apart) and at least one letter:

- a call `x.f(a: …, b: …)`, `.f(a: …)`, also with trailing closures (the labels of the further
  trailing closures count as labels);
- a compound name `x.f(a:b:)`, `.f(a:)`.

Not a bare call `f(a: …)` or `T(a: …)`, not `T.init(a: …)`, not a subscript, not an attribute or
macro argument list, not a method component of a key path: those are left as written (see the
limits).

**What is written.** Each label that has a certain English reading: for a keyword-table word
its English keyword (`בשעת` → `while`); otherwise the reading B→A would give with the compiled
dictionaries 2 and 5, the compiled lexicon and no project dictionary: the one English label the
dictionary entries have for the word, else the word-by-word reading when every Yiddish word has
exactly one (a word English→Yiddish left in English inside the label stays:
`uniquing־שליסלען־מיט` → `uniquingKeysWith`). A label without a certain reading, and a label
that is already Latin, stays as written.
Each rewrite is a `fallback` source-map entry (C→B restores the Yiddish with nothing new) and a
`FallbackUse` of class `untranslated`, task: the manifest's `fallbackTasks` entry for
`untranslated`, empty when it names none.

**When the rule stands back** (the labels stay Yiddish, as before the rule existed):

- dictionary 2 has an entry with that Yiddish base name (the member has a wrapper). This
  condition has no effect today: the rule only looks at ASCII base names, and the one ASCII
  Yiddish base name of dictionary 2 is `subscript`, which never stands after a dot (review of
  task 0204, F4). It is kept for a dictionary that gains such a name;
- the file declares a type of that name (`x.T(a: …)` is its initializer);
- the file declares, at any depth, a function or an enum case with a payload of that name, or
  the target declares a member function of that name (`ownMembers`, kind `func`, §4.9a), **with
  those labels**: for a compound name the same labels; for a call, labels the call could be a
  call of (the same labels in order, where the declaration may have further parameters between
  and after them, a trailing closure stands for any parameter, and further unlabelled arguments
  may follow the argument of any parameter, labelled or not, which may be variadic:
  `bag.zzq(זאַכן: 1, 2, 3)` with an own `zzq(זאַכן:)`; task 0211, D-0161 item 3). So an own `drop(ערשטער:)` beside the library's
  `drop(while:)` keeps its label and the library's is restored;
- the target declares an enum case or a `static`/`class` member of that name (`ownCases`), and
  neither the file nor `ownMembers` has a function of that name that explains the entry: the
  facts carry no labels for those.

| Mode B | Mode C |
|---|---|
| `xs.drop(בשעת: { … })` | `xs.drop(while: { … })` |
| `xs.drop(בשעת:)` | `xs.drop(while:)` |
| `״טעקע־פֿאַרװאַלטער.געװײנטלעך.urls(פֿאַר:אין:)` | `….urls(for:in:)` |
| `xs.suffix(פֿון: 1)` | `xs.suffix(from: 1)` |
| `bag.drop(ערשטער: 1)`, the file declares `drop(ערשטער:)` | unchanged |
| `xs.ערשטער(װוּ: …)` (a wrapped member) | unchanged |

**Where the rule does not apply at all** (task 0211; D-0161). The labels stay Yiddish, as
before the rule existed, in every file:

- **of a target in which any file imports a module the library does not know**
  (`unknownImports`, §4.9a; also when the converted file itself imports one and the facts were
  built otherwise). "Any file" is every Swift source of the target that Gikh is shown: the
  `.gikh` files and the plain `.swift` files alike (task 0213, D-0163 item 5; the build plugin
  hands both to `gikh target-facts`, §9.1a, and `to-hybrid` counts its Mode A and Mode C inputs,
  §8.5). A `.swift` file that another build plugin generates is not among the target's source
  files when this plugin runs and is not seen: a recorded limit (D-0163 item 5); an import there
  of a module that extends a library type with a member the rule would restore is the silent
  case below. An extension member of an imported module is visible in every file of the
  target, not only in the importing one, and B→C cannot see that module's declarations: another
  module of the project that extends `Array` with its own `drop(while:)` would otherwise have
  its call compiled as the library's member, silently;
- **without the target's facts**: under `--no-target-facts`, and for `gikh transpile-for-build`
  without `--target-facts` (`ModeCDictionaries.hasTargetFacts` false). Without the facts the own
  members of the other files are unknown, and the same silent case arises between two files of
  one target;
- without the label readings (`ModeCDictionaries` built without the compiled data, as `gikh verify`
  does).

Both of the first two give up repairs to rule out a silent wrong meaning: a program that names
an unwrapped member with a label in such a target is refused by the compiler, as before the rule
(D-0161 item 4; facts of dependency targets are task 0207).

**Limits** (all loud: the compiler refuses the line; none changes a meaning except as said in 4):

1. **An own member and a library member with the same name and the same labels in one target**
   (an own `Bag.drop(בשעת:)` beside `xs.drop(while:)`): the own one wins, as elsewhere when the
   rules stand back; the library's call keeps its Yiddish label and is refused. B→C has no
   types and cannot tell the receivers apart. The same when the library's call could be a call
   of the own declaration with parameters left out.
2. Bare names are not covered: a free function or an initializer of a type the library does not
   wrap (`f(פֿאַר: …)`, `T(פֿאַר: …)`, `T.init(פֿאַר:)`) keeps its Yiddish labels and is refused, as
   before. A bare name is far more often the program's own, and a type of another file is not
   known under `--no-target-facts`.
3. A member whose base name has a lexicon word (`xs.prefix(while:)`, where only `prefix(_:)` has
   a wrapper) is Yiddish in Mode B, base name and all: this rule does not see it.
4. A declaration of the program that the rule cannot see inside one target with the facts: an
   `override` in another file (not in `ownMembers`); a free function of another file called with
   the module's name before it; a nested type of another file called through its outer type
   (`Outer.Zzn(for: 2)`); an enum case with a payload in another file while a function of the
   target has the same base name (the fourth stand-back condition). Its call gets English labels
   and is refused, where before the rule it compiled. A member of **another module** and the
   members of another file under `--no-target-facts` are no longer in this list: there the rule
   does not apply at all (above). The review of task 0204 built the silent case for both
   (`evidence/W09/0204-review.md`, F1): another module's own `drop(while:)` on `Array` was
   replaced by the library's, and under the opt-out another file's. The review of task 0211
   (`evidence/W09/0211-review.md`, R1) found the same silent case through an `import` that stood
   only in a plain `.swift` file of the target, which the facts did not read; since task 0213
   they do. Inside one target with the facts, no silent case of this rule is known **for the
   sources the facts are computed from**; one remains by design: an `import` in a `.swift` file
   generated by another build plugin, which the facts cannot see (above). Outside this rule, an
   English `.swift` file of a target that calls a member of a module converted from Gikh by its
   English labels (`xs.drop(while:)` where the module declares `drop(בשעת:)` in Mode C) may get
   the library's member in Mode C; nothing converts that file, and the facts do not change it
   (task 0213 report, probe G3). A property whose type has `callAsFunction` with labels
   (`Outer().zzc(for: 1)`) is refused with or without the rule (`cannot call value of non-function
   type`): it is not a regression of this rule.
5. A label the project dictionary reads otherwise than the compiled dictionaries, and a label
   with an ambiguous word, is not restored or is restored as the compiled dictionaries read it.

Code: `Sources/GikhCore/ModeCUnwrappedLabels.swift`.

### 4.19 SwiftData models (task 0214; D-0179 item 6, D-0183; class `model-name`)

Core Data stops a SwiftData app whose entity or attribute names are not ASCII (`NSUnknownKeyException`).
Mode B is unchanged. In Mode C a class that carries the library's model macro (`@״מאָדעל`, or `@Model`)
is declared with an ASCII name (only SwiftData's macro: an entry of module `SwiftData`, or `@Model` in
English; D-0183 point 11), and each persisted stored property with an ASCII name; the Yiddish names
stay usable through text inserted on the same lines, so the line count is unchanged:

```swift
@Model
final class Book {
    var title: String; var טיטל: String { get { title } set { title = newValue } }
}; typealias ״בוך = Book
```

- **Persisted** is a direct `var` member with one identifier binding and a type annotation that is not
  `static`, `class`, `lazy` or `@Transient` and has no accessor other than `willSet`/`didSet`. Computed
  properties, methods, statics, `let`s and several-binding declarations are left as they are.
- **The ASCII name** comes from the project's names table, else the lexicon's English reading (what B→A
  writes), else the fixed spelling of D-0183 point 2 (`Y_`/`y_` and one code per scalar). Names that clash
  ignoring case all take the fixed spelling.
- **Where ASCII is written:** a type naming a model; the key paths SwiftData reads (sort and fetch
  descriptors, `@Query`, `@Relationship(inverse:)`, `#Index`, `#Unique`), root and components; the member
  accesses inside `#Predicate`; `self.<p>` and an unshadowed bare `<p>` in the model's own initializers.
  Everything else keeps the Yiddish names and reaches the stored property through the forwarder.
- **Facts:** `TargetFacts` carries `model` and `model-property` lines, so every file of the target writes
  the same names (§9).
- **Report:** every Latin token the rule writes, those inside the inserted alias and forwarder included,
  has a row of class `model-name`, task 0214.
- **C→B:** the alias and each forwarder are one source-map entry with an empty Mode B text, dropped whole.
- **A name that is already its ASCII name** (a model or stored property written in Latin in Mode B) is neither
  renamed, aliased nor forwarded (D-0188 point 3): the alias or forwarder would redeclare it.

Code: `Sources/GikhCore/ModeCModels.swift`.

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

### 5.1a Inserted tokens (W09; D-0082 item 2)

B→C inserts tokens in three places: the English label of §4.7 and §4.8, and the bindings of
§4.13. Each inserted token is one ordinary entry with an **empty `gikhText`**, at a Mode B
position: an inserted label at the start of the parameter name it precedes, a binding just after
its keyword. There is no new kind and the file format is unchanged (an empty last field). B→C
writes one space after an inserted label, one space before an inserted `let` and before the name
after it, and none beside `(` and `)`; those spaces belong to no entry.

Invariant 3 holds trivially for an empty `gikhText`. `SourceMap.gikhPosition` maps a compiler
position on an inserted token to its entry's Mode B position (rule 1, since the texts differ).
C→B removes each inserted token with the one space B→C wrote beside it (after a `fallback`
entry's token, before a `keyword` or `name` entry's token), so B→C→B stays byte-exact. The
diagnostic rewriter and B→A's map check ignore entries with an empty `gikhText`.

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
gikh transpile-for-build <input.gikh> <output.swift> [--fallbacks <file.yaml>]... [--target-facts <file>]
gikh target-facts <file.gikh|file.swift|dir>... -o <file> [--stamp <file.swift>] [--fallbacks <file.yaml>]...
gikh compile <file.gikh|dir>... -o <executable> [--fallbacks <file.yaml>]... [--bibliotek <dir>] [-- <swiftc argument>...]
gikh to-hybrid <path>... -o <dir> … [--target-facts <file> | --no-target-facts] [--fallback-report <file.tsv>]
               [--key-path-report <file.tsv>]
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

`--target-facts <file>` (W09): the facts file of §4.9a, read into `ModeCDictionaries.targetFacts`.
Without the option the facts are empty and the file is converted on its own. A file that
`TargetFacts.parse` refuses is `<file>:<line>: error: …`, exit 1.

### 8.2 `gikh compile`

Standalone, for single files and small folders (design doc; W09 plan P14). It takes one or more
`.gikh` files or directories (searched recursively for `.gikh` files, skipping directories whose
name starts with `.`; all inputs in scalar order of their paths, each once). All of them are one
program: `GikhBaseNames.problems` is run over them (§9.1), the prepass of §4.9 runs over them
(also for one file, so a one-file program gets its memberwise labels), and each is converted with
those facts. One file becomes `main.swift` whatever its name; several become `<stem>.swift` each,
so top-level code belongs in `main.gikh`.

1. B→C as in §8.1, into a new temporary directory (the source maps stay in memory).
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
- **Found** (D-0080 item 4, task 0120 F4) means the directory holds `<umbrella>.swiftmodule`, a
  non-empty `lib<umbrella>.a`, and `<compiled>.swiftmodule` for every module the manifest lists
  (the wrappers the umbrella re-exports), where
  `<umbrella>` is the compiled name of the manifest's `umbrella` (`ביבליאָטעק`). The first of these
  that is missing, in that order, is the `<missing file>` of the message below. Next to the tool
  an incomplete library counts as not found. An ordinary
  `swift build` (or `swift build --product ביבליאָטעק`) of the Gikh package puts both next to `gikh`;
  `swift build --product gikh` alone does not.
- **When found,** step 1 also writes `_GikhImplicitImports.swift` into the temporary directory (the
  text `gikh implicit-imports` writes, docs/bibliotek-generator.md §16.1 item 3) and step 2 passes,
  after `-o <tmp>/executable` and before the caller's `--` arguments,
  `<tmp>/_GikhImplicitImports.swift -I <dir> -L <dir> -l<umbrella>`. The implicit import is added
  whenever the library is linked, never by guessing which names the program uses. No Mode C line
  moves, and the file is never named in diagnostics. The text is the one
  `gikh implicit-imports <file> <the inputs>` writes: after the import, the anchors of the wrapper
  modules the inputs import (docs/bibliotek-generator.md §16.1a; D-0122 item 6), without which a
  program that calls the wrapper of `tag(_:includeOptional:)` or `task(…)` does not link.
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

### 8.4 `gikh target-facts` (W09; D-0082 item 5)

`gikh target-facts <file.gikh|file.swift|dir>... -o <file> [--stamp <file.swift>] [--fallbacks <file.yaml>]...`
runs the prepass (§4.9, §4.9a) over the inputs with the compiled dictionaries and the fallback
table of the `--fallbacks` files, and writes `TargetFacts.text` to `-o`. The inputs are the
`.gikh` and the `.swift` files named, and those found in each directory named (recursively,
skipping directories whose name starts with `.`), each once (task 0213, D-0163 item 5); any
other file is a usage error (`gikh: not a .gikh or .swift file: <path>`, exit 1). The `.gikh`
files are scanned in Unicode scalar order of their paths; a `.swift` file gives only its imports
(`unknownImports`, §4.9a) and is not lexed as Mode B. With `--stamp` it also writes a Swift file that holds the same lines as comments. Both files
are written only when their content changes, so a build system sees a change exactly when the
facts change. A lexer error in an input is `<input>:<line>:<column>: error: …`, exit 1 (the input
need not be in build form here; the per-file command checks that). Usage errors exit 64.

### 8.5 `gikh to-hybrid`: the target facts and `--fallback-report`

**The facts (D-0116, task 0145; this replaces "`to-hybrid` never runs the prepass", D-0096
choice 2).** Three cases:

- Neither option: `to-hybrid` runs the prepass itself over the `.gikh` files it was given (every
  file argument and every `.gikh` file of every directory argument, together one target), in
  Unicode scalar order of their absolute paths and with the fallback table of its `--fallbacks`
  files, and converts with those facts. What it writes (Mode C, source maps, the fallback report)
  is byte for byte what `gikh target-facts <the same paths> -o F [--fallbacks …]` followed by
  `gikh to-hybrid <the same paths> --target-facts F …` writes, when no input is in Mode A. A
  single file is converted with its own facts, also in the form that prints to standard output
  (docs/tooling.md §6). **`.swift` inputs** (task 0213, D-0163 item 5): a Mode C input, copied
  through, gives its imports, as a `.swift` file of `gikh target-facts` does. A Mode A input is
  converted (A→B, then B→C), so its declarations are Yiddish in Mode C like those of a `.gikh`
  file: it gives the whole facts of the Mode B text A→B writes for it, as if it were that `.gikh`
  file (its own `drop(while:)` becomes `drop(בשעת:)` in Mode C, and a call `xs.drop(בשעת:)` of
  another file must then keep its label; before task 0213 it was restored and called the
  library's member, silently). `to-hybrid` therefore runs A→B on every Mode A input before the
  prepass, and here differs from `gikh target-facts` over the same paths, which reads a `.swift`
  file for its imports only (that file is compiled as it is in a build). The facts are computed
  over the `.gikh` and Mode A inputs together, in Unicode scalar order of their absolute paths.
- `--target-facts <file>`: as in §8.1; the file is used as it is and nothing is computed. This
  is unchanged.
- `--no-target-facts` (no value): empty facts, each file converted on its own, for a caller
  whose paths are not one target. This is what `to-hybrid` did before D-0116 when no facts file
  was given. Every rule that stands back for a name another file declares then sees only the
  file's own (§4.14 to §4.17; for key paths see §4.17, "Under `--no-target-facts`"). The label
  rule of §4.18 does not apply at all (D-0161 item 2): an own member of another file may have the
  name and labels of a library member, and the rule would replace it silently.

`--target-facts` together with `--no-target-facts` is a usage error (exit 64, nothing written).
When the prepass fails, nothing is written and the exit status is 1, with one line per `.gikh`
file that cannot be scanned: `<path as given>:<line>:<column>: error: …` (a file that is not
UTF-8: `<path>:1:1: error: not valid UTF-8`). Facts of only some of the files would give a
wrong conversion without saying so.

The build does not go through this: the plugin runs `gikh target-facts` and
`gikh transpile-for-build … --target-facts` (§9.1a), never `to-hybrid`.

`--fallback-report <file.tsv>` writes
`FallbackReport.render` (§4.11) of every Mode B input it converted (and every Mode A input, after
A→B), with `file` = the `gikhPath` of that file's source map. A Mode C input copied through has no
rows. No fallback at all gives an empty file.

`--key-path-report <file.tsv>` (task 0169) writes `KeyPathWrapperReport.render` (§4.17a) of the
same inputs, `file` as above: the key-path components left in Yiddish that may name a wrapper. None
gives an empty file.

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

**9.1a The prepass (W09; plan R13; D-0082 item 5).** Before those, one command per target:

- arguments: `target-facts <every .gikh file of the target> <every .swift file of the target>
  -o <workdir>/.GikhTargetFacts.txt --stamp <workdir>/.GikhTargetFacts.swift [--fallbacks
  <file>]...` (each fallback file some per-file command uses, once). The `.swift` files are the
  target's own source files (SwiftPM: `sourceFiles(withSuffix: "swift")`; Xcode: the target's
  input files with extension `swift`); the prepass reads their imports (§4.9a, task 0213, D-0163
  item 5). Files another build plugin generates are not among them and are not seen (a recorded
  limit, §4.18);
- `inputFiles`: every `.gikh` file, every `.swift` file and those fallback files;
- `outputFiles`: `<workdir>/.GikhTargetFacts.swift` only.

Every per-file command gets `--target-facts <workdir>/.GikhTargetFacts.txt` and lists
`.GikhTargetFacts.swift` among its `inputFiles`. So the build system runs the prepass first, and
runs the per-file commands again exactly when the facts change (§8.4 writes the files only on a
change). The facts file itself is undeclared for the same reason as the source map; the declared
stamp is a Swift file of comments, compiled into the target like `_GikhImplicitImports.swift`.
Both names start with a dot: the work directory otherwise holds exactly `<stem>.swift` and
`<stem>.gikhmap` per `.gikh` file (D-0015 item 3; the locked check W04.10 lists it, ignoring dot
files), and no `.gikh` stem needs to be reserved for them.

**9.1b The implicit imports and the anchors (D-0122 item 5; tasks 0146, 0155).** One more command
per target, `gikh implicit-imports` (docs/bibliotek-generator.md §16.1 item 3 and §16.1a):

- SwiftPM, only when the target depends (directly or through targets) on the `ביבליאָטעק` product:
  arguments `implicit-imports <workdir>/_GikhImplicitImports.swift <every .gikh file of the
  target>`;
- Xcode, for every target with `.gikh` files: arguments `implicit-imports --if-importable
  <workdir>/.GikhImplicitImports.swift <every .gikh file of the target>`;
- `inputFiles`: every `.gikh` file; `outputFiles`: the Swift file, which is compiled into the
  target.

Xcode 27.2 gives a build-tool plugin no package-product dependencies of an Xcode target
(`XcodeTarget.dependencies` is empty for them), so the plugin cannot see whether the target links
the library. Hence the file is always generated there and its import is conditional
(`#if canImport(_גיך)`): a target that does not link the library compiles the file to nothing.
The Xcode name starts with a dot for the reason given in 9.1a (check W04.10 allows nothing else
without a dot in an Xcode work directory); the SwiftPM name is the one check W07.2 pins. The
command rewrites its file only when the text changes, so a change in a `.gikh` file that adds no
import recompiles nothing else.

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
