# A↔B: importing English Swift and rendering Yiddish for English readers (W06)

This document specifies A→B (Mode A, English Swift, to Mode B, a `.gikh` file in fmt form), B→A
(back), the project dictionary `לעקסיקאן.yaml` (dictionary 3) as A↔B uses and writes it, how B→A
uses the compiler's index, the warnings, and the commands `gikh to-yiddish`, `gikh to-english` and
`gikh to-hybrid`. It builds on [`lexicon-format.md`](lexicon-format.md) (LF §N),
[`mode-b-lexer.md`](mode-b-lexer.md) (ML §N), [`b-to-c.md`](b-to-c.md) (BC §N),
[`fmt-and-verify.md`](fmt-and-verify.md) (FV §N) and [`bibliotek-generator.md`](bibliotek-generator.md)
(BG §N). The API is the skeleton in `Sources/GikhCore/{ABDictionaries,AToB,CompilerIndex,ProjectDictionaryWriter,CompiledLexicon}.swift`
and `Sources/gikh/TranspileCommands.swift`; the tests are planned in
[`w06-test-plan.md`](w06-test-plan.md). The experiments and numbers behind every rule are in
`evidence/W06/design-report.md` (cited as **R§N**).

**Yiddish words in this document are placeholders** that show the rules. Invisible characters are
written as in ML: `⟨RLM⟩` U+200F, `⟨RLI⟩` U+2067, `⟨LRI⟩` U+2066, `⟨FSI⟩` U+2068, `⟨PDI⟩` U+2069.

---

## 1. The idea in one paragraph

A→B is C→B (FV §5.3) with one more replacement: C→B turns English **keywords** of Mode C into
Yiddish and keeps the names, because Mode C names are already Yiddish; A→B does the same with
keywords and also turns every English **name** into Yiddish. B→A is B→C (BC §3) with one more
replacement: B→C writes Yiddish names as they are, B→A writes them in English. Everything else
(whitespace, line ends, comments, string text, regex literals, numbers, operators, punctuation) is
copied exactly; slashes are flipped by the existing `SlashFlip` functions; markers are placed by
`fmt` and dropped by B→A. So the round trip A→B→A is exact whenever every name comes back to the
same English (§9), and that is a question of the dictionaries alone.

Measured on the five example apps (R§3): 42 files, 6,587 name occurrences; with the real lexicon
and three dictionary entries per app at most, A→B translates 6,544 of them, and A→B→A reproduces
all 42 files byte for byte **from the tables alone**. The real lexicon has no Yiddish word shared
by two English words, so B→A needs the compiler's index for nothing in the apps today; the index
exists for the general case the design doc describes (W06.3).

```
Mode A ─parse (swift-syntax)─► keyword and name tokens ─┐
       ─SlashFlip.toModeB────► flipped text ────────────┴─► replace tokens ─► fmt ─► Mode B (fmt form)
                                                                         (A→B, §4)

Mode B ─fmt─► ModeBParser (W03) ─► tokens, roles ─► each token's parse-text output,
                                                     names in English ───────────► Mode A
                                                                         (B→A, §6)
```

---

## 2. What each direction changes, token by token

| Token | A→B writes | B→A writes |
|---|---|---|
| whitespace, line ends | as is | as is |
| comment, string text, regex literal | as is (but see §4.1 for two rewrites) | as is |
| number, operator, punctuation | as is, except slashes flipped (ML §5) | as is, slashes flipped back |
| keyword token | dictionary 1's Yiddish (§4.4) | its English spelling (ML §6) |
| name | its Yiddish (§4.2) | its English (§6.2) |
| bidi marker | placed by `fmt` (FV §2) | nothing |

"As is" means byte for byte. Neither direction ever changes a scalar inside string text or a
comment (design doc, Orthography: "The text inside string literals and comments is never
touched"). **W06 does nothing to the text of string literals.** User-visible text in the example
apps must therefore be Yiddish already in their Mode A sources (R§7.3).

---

## 3. The dictionaries and where they come from

### 3.1 Order and roles

| # | Dictionary | A→B uses it for | B→A uses it for |
|---|---|---|---|
| 1 | keywords (`KeywordTable`) | keyword tokens (§4.4) | keyword uses (ML §6) |
| — | the lexicon (words) | every name, word by word (`NameConverter.toYiddish`) | every name (`NameConverter.toEnglish`) |
| 2 | ביבליאטעק (`BibliotekManifest.dictionaryEntries`) | names of framework symbols, by name (§4.2); module names (`#module`) | the same, by Yiddish name; framework definitions found in the index (§6.3) |
| 3 | project (`לעקסיקאן.yaml`) | names of the project's declarations, by name; sense choices | declarations (by namespace and signature); references by name or through the index |
| 5 | macros and selectors | attribute and macro names (`#macro`); members inside `#selector(…)` | the same, by Yiddish name |

A name is looked up in the dictionaries first and converted word by word only when no dictionary
entry applies (§4.2). Because dictionary 2 is generated with the same `NameConverter` over the same
lexicon (BG §15), its Yiddish equals the word-by-word conversion for every symbol whose words have
one sense; the dictionaries matter exactly where the words alone cannot decide: a word with
several senses (`set`, `open`, `reading` in the real lexicon), a label the compiler requires in
English (`wrappedValue`, BG §7.1), a dictionary-5 name chosen by hand, and B→A of a Yiddish word
shared by several English words (`פון` for `from` and `of`, the design doc's example).

### 3.2 Where the tool finds them

`ABDictionaries` holds all of them; tests build it from fixture files and values. The commands
(§8) fill it like this:

- **keywords:** `KeywordTable.compiled` (the build uses the same table, so A→B output builds);
- **words:** `CompiledLexicon.lexicon`, a new generated file like the keyword and spelling tables,
  written by `gikh lexicon --compiled-lexicon lexicon` into
  `Sources/GikhCore/Generated/CompiledLexiconText.swift` (two raw-string constants holding
  `canonical.yaml` and `suggested.yaml`). `--lexicon <dir>` replaces it (fixtures, and a
  translator trying words before they are compiled in). Without the compiled copy, `gikh
  to-yiddish` could not run in an example project, which has no `lexicon/` directory;
- **spellings:** `SpellingTable.compiled` (W05);
- **dictionary 2 and 5:** from the compiled manifest and dictionary-5 text (BG §8.4) once W07 is
  implemented; empty before;
- **dictionary 3:** `ProjectDictionary.load` of `<project>/לעקסיקאן.yaml` (`--project`), if the file
  exists; its words are checked with `LexiconCheck.missingWords` against the words in use, and a
  missing word is an error (design doc: every word in dictionaries 1, 2, 3, 5 is in canonical or
  suggested).

Proposed check **W06.6**: regenerate `CompiledLexiconText.swift` into a temporary file and fail if
it differs from the checked-in one (the W03.7 / W05.8 pattern).

---

## 4. A→B

### 4.1 Preconditions and the two rewrites

1. **Parse** Mode A with swift-syntax (`Parser.parse`). A syntax error (the first diagnostic) throws
   `ABError.modeASyntax` with its position: an English file that does not parse cannot be
   imported reliably, and the result would not be trusted.
2. **A bare regex literal `/…/`** (a regex token with no `#` before its first `/`) cannot be written
   in Mode B: a bare `/` there starts a key path (QUESTIONS B1; task 0042). A→B rewrites it as
   `#/…/#` (a `#` before and after the literal, text unchanged) and warns. Same regex; the round
   trip then gives back `#/…/#`, so the file is outside the byte-exact corpus (§9). The example
   apps use only `#/…/#` (R§7).
3. **A literal `/(` in string text** would be read as Mode B's interpolation (QUESTIONS B2). Since
   D-0144 item 6 (task 0189) it is no rewrite: the slash flip of step 4 writes it `\(` (`\#(` in
   a raw string), Mode B's spelling of that text, with no warning, and A→B→A gives the bytes back.
   (Before: rewritten as `\u{2F}(` with the warning `slashParenRewritten`, which is no longer
   given.)
4. **Flip slashes**: `SlashFlip.toModeB` on the text after the rewrites. It maps scalars one to
   one, so token offsets stay valid. Its errors (`slashFormsComment`, an unterminated literal)
   throw `ABError.slashes`.

### 4.2 Names

A **name** is every swift-syntax token of kind `identifier` or `dollarIdentifier`, with the role
W03 defines (ML §8.5; the same rules applied to the Mode A tree), except the tokens §4.4 treats
as keywords. Its English text is the token text without backticks and without a leading `$`;
`$0`, `$1` … and `_` are not names and are copied. Backticks and `$` are written around the
Yiddish exactly as they were around the English.

For each name, in this order:

1. **Kept names.** A name whose role is `compilationCondition` (`DEBUG`, `os`, `macOS` inside
   `#if`) is kept as written, with a warning: B→C has no rule for them, and a Yiddish `DEBUG` would
   test a flag nobody defines (question Q3 in the report).
2. **Dictionary entries, by name.** The candidates are, by role:
   - `attribute`, `macro`: entries of namespace `#macro` whose English base name is the name;
   - `module`: entries of namespace `#module` whose English base name is the name;
   - `argumentLabel` (call labels, declaration first names, `f(a:)` references, trailing-closure
     labels): for every dictionary-2/3 entry and every argument label of its English signature
     equal to the name, the Yiddish label at that position;
   - every other role: dictionary-2/3 entries whose English base name is the name (types,
     properties, cases, functions, `init` excluded: `init` is a keyword token).
   Inside `#selector(…)` the member's candidates are the `#selector.*` entries first.
   If the candidates hold **exactly one** distinct Yiddish text, it is written. If they hold
   **several**, the word conversion of step 3 is written when it has no issue and is one of them,
   otherwise the name stays as written; either way with a `dictionaryDisagreement` warning.
3. **Word by word**: `NameConverter.toYiddish` (LF §5.1). A word with no entry stays English inside
   the name and gets an `untranslatedWord` warning (W06.5); a word with several senses stays
   English and gets an `ambiguousWord` warning listing the senses' Yiddish.
4. **Keyword collision** (D-0051 item 1). The whole Yiddish name is compared with the keyword
   table **as `fmt` will write it**: every recorded variant in official spelling. If that is the
   Yiddish of a dictionary-1 row whose English is not the name itself, the Mode B lexer would read
   it as that keyword (ML §1), or `fmt` would have to leave a variant of the keyword's word in the
   file: the name stays English, with a `keywordCollision` warning whose `<y>` is the keyword's own
   word (QUESTIONS B5). This covers a name whose Yiddish is the keyword's word and one whose Yiddish
   is a recorded variant of it (`שאפן` for `שאַפֿן`, init), from the lexicon or from a dictionary
   entry. (A contextual keyword used as a name, `var get`, is not a collision: its Yiddish is its
   own keyword's word, the lexer converts it back to `get`, and swift-syntax reads a name, exactly
   as in English.) A name A→B leaves exactly as written (a non-ASCII Mode A name) is not tested:
   it gets its `untranslatedWord` warning, and if it is a keyword's variant, the formatting step
   reports it (§4.6).
4a. **A compound entry** (D-0158 item 3, task 0206). A name converted word by word (step 3; no
   dictionary entry gave it) whose Yiddish, as `fmt` will write it, holds the Yiddish of a compound
   lexicon entry (LF §5.2) would be read back by B→A as that entry's name: `overTake` as
   `takeover`, when `takeover` is איבער־נעמען. Written so, two English names would be one Yiddish
   name, and a program that holds both would mean something else. The test is
   `ABWords.compoundReading`: the name read back with the longest entry first differs from the
   name read back word by word, and is not the name itself. Such a name **stays English**,
   at every place it stands, with one line per place on standard error
   (`AToBResult.compoundCollisions`, `CompoundNameCollision`; it is no `ABWarning` kind):
   `<file>:<line>:<column>: warning: "<n>" would be written "<y>", which holds a compound lexicon entry and reads back as "<e>"; the name stays English`.
   The rule looks at the name alone, not at its scope or at whether the entry's name is used in
   the program, so the result is the same on the first run and on every later one, with and
   without `--project`, and no dictionary-3 entry is added for the name (§5.2: a base left as
   written gets none). The entry's own name (`takeover`) is written as the compound and nothing is
   said. The exit status does not change. `to-hybrid` of a Mode A file, which runs A→B on its
   way, prints the same lines (D-0160 item 2).
5. **Written form.** A translated name is written in official spelling (every recorded variant
   rewritten, also inside a compound name such as `איז־אָפֿן`, where it cannot be read as a
   keyword), so the output holds no variant that `gikh verify` would report.

Step 2 is "resolution by name": it does not know which declaration an occurrence refers to, only
its spelling. That is enough for the example apps (R§3) and for every case W06's criteria name.
Resolving each English occurrence to its declaration through the compiler's index (as B→A does,
§6.3) would make step 2 exact; it is not needed now and is left for later (decision 7 in the
report).

### 4.3 What a name's namespace is

Dictionary-3 entries A→B writes (§5.2), and B→A's lookups of declarations, use the namespace of a
**declaration**: the English module name given to the tool (`module`), then the English names of
the enclosing type declarations and extended types, outermost first (`Store.Box`; a function in
`extension Box` inside `Store` is in `Store.Box`; a member of `extension String` is in
`Store.String`). A→B and B→A compute it the same way (B→A turns the enclosing Yiddish names into
English first), so the key is consistent even where it is not the namespace dictionary 2 would
use for a framework type.

### 4.4 Keyword tokens

Written as dictionary 1's Yiddish for their text (`keywords.yiddish(forEnglish:)`):

- every swift-syntax token of kind `keyword(_)`, and every `#` keyword token (`#if`, `#else`,
  `#elseif`, `#endif`, `#available`, `#unavailable`, `#sourceLocation`);
- an identifier `Type` or `Protocol` that is the name of a member access (the reverse of BC §3.4);
- **an identifier that is the detail of a declaration modifier**: `set` in `private(set)`,
  `fileprivate(set)`, `public(set)`; `safe`/`unsafe` in `unowned(safe)`, `nonisolated(unsafe)`.
  swift-syntax makes these identifiers, but they are keywords to the compiler
  (`private(שטעל)` is "expected 'set' as subject of 'private' modifier", R§2.6). The real lexicon
  gives `set` two senses, so without this rule every `private(set)` in the apps (7 of them) would
  stay English.

A keyword token whose spelling has no row in the table is an error in the CLI (the real table has
all 114 spellings, W03.1) and is copied with an `untranslatedWord` warning in the API (fixtures
with small tables).

### 4.5 What A→B never translates

String text (§2), comments (including `MARK:` and `TODO:`, design doc exceptions), regex
literals, `#if` condition names (§4.2), numbers, `$0`, `_`, operators, and **platform names in
availability arguments** (D-0070 item 3): the platform of each `PlatformVersionSyntax` (`macOS` in
`macOS 27`) and each availability argument that is a bare token (`macOS` in
`@available(macOS, introduced: 27)`, `iOSApplicationExtension` in
`@available(iOSApplicationExtension, unavailable)`, `*`), inside `@available(…)`, `#available(…)`,
`#unavailable(…)`, `@backDeployed(before: …)` and any other attribute whose arguments are
platform versions (`@_originallyDefinedIn`). They are Swift's closed set, not the program's names:
A→B writes them as they are, with no warning, even when the lexicon has every word of them, so
B→A and B→C copy them unchanged and Mode C compiles. The same identifiers elsewhere
(`let macOS = 1`) are ordinary names. The attribute and `#` keyword words themselves
(`available`) follow the ordinary rules (§4.4, §4.2).

### 4.6 Formatting

The result of §4.2–§4.4 is formatted with the keyword-aware
`ModeBFormatter.format(_, spellings:, keywords:)` (D-0045, D-0051 item 2): code words are
normalized and recorded variants rewritten, except a variant of a keyword's word, which stays as
written, and the markers of the rule are placed. So A→B's output is in fmt form by construction
(W06.1), and `gikh fmt` leaves it unchanged. After §4.2 steps 4–5 the only variant of a keyword's
word that can be left is in a name A→B kept as written; it is returned in
`AToBResult.keywordVariants` with its position in the output (what `gikh verify` of the output
reports), and `gikh to-yiddish` prints it as `gikh fmt` does (§8.2).

---

## 5. Dictionary 3: the project dictionary

### 5.1 Format

Unchanged from LF §8: `format: 1` and `names:`, each entry `namespace`, `english`, `yiddish`,
optional `note`. The file is named `לעקסיקאן.yaml` and lives at the project root; it is committed
with the project's `.gikh` files (handover, W09 step 3).

### 5.2 What goes in it

Two kinds of entries, and nothing else:

1. **Sense choices, written by people** (the developer, or in W09 the agent that converts an
   app). For a name with a word of several senses (`WeatherReading`, `reading`, `setCity(_:enabled:)`),
   an entry with the Yiddish of the chosen sense. Because A→B uses entries by name (§4.2 step 2), a
   plain entry such as `{namespace: WeatherCharts, english: reading, yiddish: אָפּלײענונג}` serves
   every local, parameter and member named `reading` in the project. `gikh to-yiddish` never
   chooses a sense itself: it warns, and the warning names the senses.
2. **Reversibility entries, written by A→B.** For every **declaration** of the project (a `func`,
   `init`, `subscript`, `struct`/`class`/`enum`/`actor`/`protocol`/`typealias`, a property, an enum
   case) whose Yiddish signature does not give back its English signature word by word
   (`NameConverter.toEnglish` of the base name or a label is ambiguous or differs), A→B returns an
   entry in `AToBResult.projectAdditions`, which `gikh to-yiddish` appends to the file (§5.3). The
   only cause today is a Yiddish word shared by several English words. **No entry** is asked for
   an operator (`==`, `+`, `prefix -`) or for a declaration whose base A→B left exactly as written
   (a non-ASCII Mode A name, a name kept English): neither can be written as an entry, and B→A
   gives either back as written (D-0051 item 6). The test is done as B→A reads the name: its
   Yiddish in keyword-aware `fmt` spelling, converted with the readings of §11 item 2. The design doc's example:
   `load(from:)` in `Box` and `load(of:)` in `Crate` both become `לאדן(פון:)`; B→A needs the two
   entries to give each declaration back its English, and with the index, every reference too.
   An entry already in the file (same namespace and English signature) is not added again.

The design doc lets the translation of names change over time; dictionary 3 records only what the
tables cannot derive, so a lexicon change regenerates everything else.

### 5.3 Life cycle

- `gikh to-yiddish --project <dir>` loads `<dir>/לעקסיקאן.yaml` if it exists (strict map, LF §8;
  words checked, §3.2), converts, and then writes `ProjectDictionary.appending(additions, to:
  existing)`: the existing text unchanged, then four lines per new entry (namespace, quoted
  English and Yiddish signatures, `note: "Added by gikh to-yiddish: its Yiddish has more than one
  English reading."`). It creates the file when there are additions and no file. It never edits or
  removes an existing line. `names` must be the file's last top-level key and must not be written
  `names: []`; otherwise nothing is written and the command fails.
- **An empty `names:`** (nothing, or only a comment, after the colon; or the plain null `~`/`null`)
  is an empty dictionary: it loads with no entries (D-0070 item 2). The writer's own skeleton,
  `format: 1\nnames:\n`, is such a file, and `to-yiddish --project` appends to it. A quoted
  `names: ""` and any other scalar stay errors (`names` must be a list). Lexicon tier files still
  refuse an empty `entries:`.
- Without `--project`, additions cannot be recorded: each is printed as a warning and the command
  exits 1, because B→A of that output would not be exact.
- `gikh to-english --project <dir>` reads it the same way. It never writes it.
- The checks that validate it: `ProjectDictionary.load` (W02 rules: format, namespaces,
  signatures, no Latin in Yiddish, strict map), and `LexiconCheck.missingWords` over its entries
  (W02.8): every Yiddish word must be in canonical or suggested. Both run on every `to-yiddish` and
  `to-english`; a failure is an error with the file and line (`<file>:<line>: error: …`). A later
  repository-wide check (W09) runs them on every committed `לעקסיקאן.yaml`.

---

## 6. B→A

### 6.1 The pipeline

1. The keyword-aware `ModeBFormatter.format(text, spellings:, keywords:)` (normalization and
   recorded variants; markers placed; D-0051 item 3). A lexer error throws `ABError.modeB`. This
   makes B→A accept a `.gikh` file that is not in fmt form, with variant spellings or presentation
   forms, as `fmt` would read it. A variant of a keyword's word stays as written, so the lexer
   reads it as the name the build compiles, never as the keyword; it is returned in
   `BToAResult.keywordVariants` (positions in the input), and `gikh to-english` prints it as
   `gikh verify` reports it. The name is then read as any other (§6.2): a lexicon word or a
   dictionary entry with that exact spelling gives its English; otherwise it is written as it
   stands, with `untranslatedYiddish`.
   Lexicon words and dictionary entries are compared in the spellings a formatted file can hold
   (D-0051 item 4): their keyword-aware `fmt` spelling (a keyword's variant is never folded onto
   the keyword's word) and, where different, their official spelling (how A→B writes a word inside a
   compound name, §4.2 step 5).
2. `ModeBParser.parse(_, keywords:)` (W03): tokens, the parse text, roles, keyword uses. Syntax
   errors do not stop B→A (it converts a project that does not build, W06.4).
3. Output, token by token: a marker writes nothing; a name writes its English (§6.2); every other
   token writes its parse-text output (keywords in English, slashes flipped back, ML §3.1).

### 6.2 Names

For each name, in this order:

1. **Dictionary entries, by Yiddish name**, with the roles of §4.2 step 2 read the other way: the
   distinct English texts of the candidate entries. Exactly one: written.
2. **Word by word**: `NameConverter.toEnglish` (LF §5.2). No issue: written. A word with no entry
   stays as written (Latin is copied; a Yiddish word gets an `untranslatedYiddish` warning).
3. **A Yiddish word with several English readings** (`פון`) is settled by the name's **signature
   group**:
   - a **declaration group** is a `func`/`init`/`subscript` declaration's name and the first names
     of its parameters, or a type, property or case declaration's name. Its English is the
     dictionary-3 entry with the declaration's namespace (§4.3) and Yiddish signature;
   - a **call group** is a call's callee name (the member name of `x.f(…)`, the name of `f(…)`, the
     type name for an initializer call `T(…)`) with its argument labels and trailing-closure labels;
     a function reference `f(a:b:)` likewise; a plain reference is a group of one name. Its English
     comes from the entry it refers to: the candidates are the dictionary-2/3 entries whose
     Yiddish base equals the callee's and whose Yiddish labels contain the call's labels in order
     (a call may leave out defaulted arguments). One English signature among them: that one.
     Several: **the index decides** (§6.3). No index, or the index does not cover the spot: the
     first candidate is written, with an `ambiguousYiddish` warning that lists every candidate as
     `<namespace>.<English signature>` (W06.4).
   - The English of a label in the group is the entry's English label at the position the
     alignment (call labels as a subsequence of the entry's labels, first match) gives it.
   A word in no group (a local variable whose Yiddish word is shared) is written as its first
   English reading in lexicon order, with an `ambiguousYiddish` warning listing the readings.

### 6.3 The compiler's index

**What the compiler gives** (R§2): every build of a Gikh project compiles the Mode C files B→C
wrote. SwiftPM 6.4 and Xcode 27.2 both write an index store while building (SwiftPM to
`.build/out`, `xcodebuild` to `<DerivedData>/Index.noindex/DataStore`; `swiftc -index-file
-index-file-path <file> … -index-store-path <dir>` for one file). In it, each Mode C file is a unit
whose records list every symbol occurrence with its **physical** Mode C line and **UTF-8 byte
column** (the index ignores `#sourceLocation`), roles (definition, reference, call, implicit), the
symbol's USR and its name with argument labels as declared (`לאדן(פון:)`). Those are exactly the
source map's `swiftLine` and `swiftColumn` (BC §5.1), so each occurrence maps to a `.gikh` token
through the `.gikhmap` that B→C wrote next to the Mode C file. Two occurrences of the same Yiddish
signature in different types have different USRs: the index tells `״קעסטל.לאדן(פון:)` from
`״קאסטן.לאדן(פון:)`, including on `$0.לאדן(פון: 5)` inside a closure, where only type inference
knows the type (verified, R§2.4).

**How B→A uses it**, for a call group that the dictionaries left ambiguous:

1. Among the store's units, find those whose main file is a Mode C file with a `.gikhmap` next to
   it whose `gikh` line is this file's `gikhPath` (`CompilerIndex.modeCFiles(forGikhPath:)`). The
   map must match the file exactly: the `name`, `keyword`, `module` and `fallback` entries and the
   current file's name and keyword tokens (after B→A's `fmt`, §6.1) must be at the same
   (`gikhLine`, `gikhColumn`) positions, one to one, with equal text (exact scalars). If there is
   no such unit, or the map does not match (the file changed since the build, even by an added
   line), one `indexNotUsable` warning at 1:1 and B→A goes on without the index for this file.
   (With several matching units, the first in store order is used.)
2. The callee token's source-map entry gives its Mode C position; the non-implicit occurrence at
   that position (`CompilerIndex.occurrence`) gives the referenced USR; the occurrence of that USR
   with the definition role (`CompilerIndex.definition`) says where it is declared:
   - **in a Mode C file of this project** (one with a `.gikhmap`): map it to its `.gikh` file and
     position, find the declaration there and take its English by the declaration rule (§6.2,
     dictionary 3 by namespace and signature, else words);
   - **in a ביבליאטעק wrapper source file** (the unit's module is a wrapper module of the manifest):
     `BibliotekDictionary.derive` of that file gives the entry whose location is the definition's
     line; its English signature is the answer (BG §9.4: the sources are the dictionary);
   - **anywhere else** (an SDK module): the source map's entry for the callee is a `fallback` entry
     whose `swiftText` is already English; that is the answer.
3. Labels are then aligned as in §6.2.

**How the library is reached.** libIndexStore is a C library in the toolchain
(`…/XcodeDefault.xctoolchain/usr/lib/libIndexStore.dylib`, 81 exported functions, no header
shipped). Gikh loads it with `dlopen` at the path from `xcrun --find swift` (`../lib/`) through the
**C target `CIndexStore`** (`Sources/CIndexStore/include/CIndexStore.h` declares the `gis_*`
functions with Gikh's own types; `CIndexStore.c` does the `dlopen`/`dlsym` and calls through the
pointers — the W08 design's form, task 0079). The one Swift reader on top of it is internal
(`IndexStoreLibrary.occurrences(storePath:includeSystemUnits:deduplicateRecords:)` in
`Sources/GikhCore/IndexStoreLibrary.swift`); `CompilerIndex.load` uses it with system units included
and each record read once, and W08's `IndexStoreReader` is to use it without system units.
Linking the library instead would need `unsafeFlags`, which SwiftPM forbids in a package used as a
dependency, and every example app depends on Gikh for the build plugin. Verified: the reader builds
with no flags and reads SwiftPM, `swiftc` and Xcode stores (R§2.3).

A `.gikhmap`'s `gikh` path matches `gikhPath` when the scalars are equal, or when both name the
same existing file once symbolic links are resolved (a build may record `/private/var/…` for a
`/var/…` path).

### 6.4 When the project does not build

B→A never needs the project to build: steps 6.1–6.2 use the text and the dictionaries only, and the
index is used where it has a matching occurrence. A project that does not build either has no
index (nothing was passed), or an index of an older text (the map does not match: §6.3 step 1), or
a partial one (a failed build can still write records, R§2.5; occurrences that exist are real and
are used). Every spot the dictionaries leave ambiguous and the index does not settle gets the first
candidate and a warning with its position and every candidate's English (W06.4).

`--index-store` that cannot be used (no store at the path, an unreadable store, or no
`libIndexStore.dylib` in the active toolchain) is the same as no index (D-0070 item 1):
`gikh to-english` prints one line `gikh: to-english: warning: cannot read the index store <path>
(<reason>); going on without the index` or `gikh: to-english: warning: cannot load libIndexStore
(<reason>); going on without the index` before any file is converted, once per run, then converts
every file without the index and exits as it would without the option.

---

## 7. Warnings

Printed by the commands as `<file>:<line>:<column>: warning: <message>` on standard error, where
`<file>` is the input path as given and the position is the start of the name in the input file
(1-based; columns in Unicode scalars; in Mode B, markers count, as everywhere in Gikh, B8). For
B→A, every field of `ABWarning.position` (`line`, `column`, `offset`, `utf8Offset`) refers to the
input, also when the input is not in fmt form (D-0070 item 4): B→A works on its own fmt of the
input and maps each position back by pairing the tokens of both texts other than markers and
whitespace (fmt changes only word spellings and markers in code, never the token structure).
`ABWarning.message` is exactly:

### 7.1 A→B

| Kind | Message |
|---|---|
| `untranslatedWord(w, n)` | `no lexicon word for "<w>"; it stays English in "<n>"` |
| `ambiguousWord(w, n, s)` | `"<w>" has several senses (<s₁>, <s₂>, …) and no dictionary entry chooses one; it stays English in "<n>"` |
| `keywordCollision(n, y, k)` | `"<n>" would be written "<y>", the word of the keyword "<k>"; the name stays English` |
| `compilationCondition(n)` | `"<n>" is a compilation condition; it stays English` |
| `dictionaryDisagreement(n, c, w)` | `dictionary entries give "<n>" several Yiddish names (<c₁>, <c₂>, …); wrote "<w>"` |
| `bareRegexRewritten` | `bare regex literal written as #/…/# (Mode B has no bare regex literal)` |
| `slashParenRewritten` (no longer given since task 0189, step 3 of §3; the case remains) | `"/(" in string text written with \u{2F} (Mode B reads "/(" as interpolation)` |

`<w>` is the word as it appears in the name (`Widget`, `http`, `HTTP`); lists are separated by
`, `; senses are listed in lexicon order. `AToBResult.untranslatedWords` lists each missing word
once, as its **lookup key** (LF §5.1 step 3: `widget` for `Widget`, an acronym as itself), in order
of first use: the list a translator works from (W06.5).

### 7.2 B→A

| Kind | Message |
|---|---|
| `ambiguousYiddish(w, n, c, x)` | `"<w>" in "<n>" could be <c₁>, <c₂>, …; wrote "<x>"` |
| `untranslatedYiddish(w, n)` | `no English for "<w>"; it stays as written in "<n>"` |
| `indexNotUsable` | `the index has no up-to-date Mode C for this file; names are resolved by the dictionaries only` |

For a group, `<n>` is the group's Yiddish signature (`לאדן(פון:)`) and each candidate is
`<namespace>.<English signature>` (`Store.Box.load(from:)`); for a word in no group, `<n>` is the
name and the candidates are English words.

### 7.3 Keyword variants

A variant of a keyword's word left in a name (A→B: in a name kept as written, in the output; B→A:
in the input) is not an `ABWarning`; it is a `KeywordVariant` (D-0045) in
`AToBResult.keywordVariants` / `BToAResult.keywordVariants`, and the commands print it as `gikh fmt`
does: `<file>:<line>:<column>: warning: "<variant>" is a spelling variant of the keyword "<word>"
(<keyword>); write it as "<word>" if the keyword is meant, or in backticks if it is a name`.
The two-letter spelling of a keyword's ligatures is not such a variant: it is rewritten
(fmt-and-verify §3.2, D-0152 item 3).

### 7.4 Summary lines

After all files, `gikh to-yiddish` prints `to-yiddish: <f> files, <k> names stay English;
untranslated words: <w₁>, <w₂>, …` (or `none`), and `gikh to-english` prints `to-english: <f>
files, <a> ambiguous places`. Not asserted by tests beyond their presence.

---

## 8. The commands

Hand-parsed (D-0015), in `Sources/gikh/TranspileCommands.swift`.

### 8.1 Inputs and modes

Each path is a file or a directory; a directory is searched recursively for `*.swift` and
`*.gikh` files, skipping `.build` and directories whose name starts with `.`, in Unicode scalar
order of the path (the `gikh verify` rule, FV §6.5). Each file's mode is `SourceMode.detect`: `.gikh`
→ Mode B; a `.swift` file whose first line starts with `#sourceLocation(file: "` and whose
`.gikhmap` exists → Mode C; any other `.swift` → Mode A.

Outputs: one file per input. With a single file and no `-o`, the result goes to standard output
(`to-hybrid` always needs `-o`: it writes a `.swift` and a `.gikhmap` per input).
Otherwise `-o <dir>` is required (exit 64 without it) and each result is written to
`<dir>/<path relative to the directory given>/<stem>.<ext>` (for a file given directly,
`<dir>/<stem>.<ext>`), creating directories. File **stems are kept** (`ContentView.swift` ↔
`ContentView.gikh`; question Q1 in the report).

Common options: `--project <dir>` (dictionary 3, §5.3), `--module <English name>` (required with
`--project`; default `Main`), `--lexicon <dir>` (words, §3.2).

**A `--lexicon` gives words, not spelling facts** (known limit, tasks 0189 and 0206). The
commands format with the compiled spelling table whatever lexicon is given, because `gikh fmt`,
`gikh verify` and the build tools take no lexicon and must accept what A→B writes. So an entry
marked `non-final: true` only in the directory given is written with a final letter in Mode B
(`grep` גרעפ comes out as גרעף); B→A reads it back, so the round trip is exact, and only the
mark is not honoured. Honouring it would need the same option on `fmt`, `verify`,
`transpile-for-build` and `compile` (and a way for the build plugin to pass it), or else
`to-yiddish --lexicon` would write files `fmt` rewrites (FV §7.1).

**A `--lexicon` that respelling would merge is refused** (D-0054, task 0102). Right after the
`--lexicon` is loaded, before any input is read, `LexiconCheck.respellingMerges(in:spellings:)` runs
with the compiled spelling table. Two entries whose words differ as written but are the same word
once respelled (normalized, every recorded variant in official spelling: the spelling A→B writes,
§4.2 step 5) would become one name in Mode B, and B→A could not give each back its English. Each
such pair is printed as `<file>:<line>: error: two entries are both written '<official>' after
respelling: <later entry>; earlier: <earlier entry>` (each entry `<file>:<line> [<tier>] <yiddish> =
<english>`, with ` (sense: <sense>)` when it has one, as `gikh lexicon` writes entries), and the
command (`to-yiddish`, `to-english`, `to-hybrid`) exits 1 without writing anything. Each later entry
is reported once, with the first earlier entry it merges with. Entries with the same word as
written (two senses, two English words) are not a merge; candidates are not checked. The compiled
lexicon is not checked by the commands: it has no merge (checked when task 0102 was implemented).

### 8.2 `gikh to-yiddish`

Mode A → A→B (W06); Mode C → C→B (W05, unchanged); Mode B → keyword-aware `fmt` of it, exactly
what `gikh fmt` writes. Writes `<stem>.gikh`. Keyword variants (§7.3) are printed with the file
they are in: for Mode B input the input path; for Mode A input the output path
(`<dir>/<relative path>/<stem>.gikh`, or `<stdout>` when the result goes to standard output).
Then appends the additions to `לעקסיקאן.yaml` (§5.3). Exit 0 when every file converted (warnings
do not fail it: W06.5 asks that missing words be reported, not refused); 1 on any error (each as
`<file>:<line>:<column>: error: <message>`; files that converted are still written); 64 for usage.

### 8.3 `gikh to-english`

Mode B → B→A; Mode C → C→B then B→A; Mode A → copied. Writes `<stem>.swift`. Keyword variants
(§7.3) are printed with the input path, before the file's `ABWarning` lines.
`--index-store <dir>`: the store (§6.3), read once with `CompilerIndex.load`; a store that cannot
be used gives one warning and the run goes on without it (§6.4). `gikhPath` for each
`.gikh` file is its absolute standardized path, the path the plugin passes to B→C (BC §8.1). Exit
codes as `to-yiddish`.

### 8.4 `gikh to-hybrid`

Mode B → B→C (W04) with the fallback table B→C would use (`--fallbacks`, BC §8.1), writing
`<stem>.swift` and `<stem>.gikhmap`; Mode A → A→B, then B→C of the result (with `gikhPath` the
output path of the `.gikh` file to-yiddish would write); Mode C → copied with its map. For people
who want to read what the compiler reads; the build never uses it. Since D-0116 the `.gikh` files
given are converted with their target facts unless `--no-target-facts` or `--target-facts <file>`
is given (docs/b-to-c.md §8.5); since task 0213 (D-0163 item 5) the facts also cover the Mode A
inputs, after A→B, and the imports of the Mode C inputs.

### 8.5 Changes to existing files (made by the implementer)

- `Sources/gikh/main.swift`: cases `to-english` → `toEnglishCommand`, `to-hybrid` →
  `toHybridCommand`; usage lines.
- `Sources/gikh/FormatCommands.swift` (W05): `toYiddishCommand` calls `toYiddishFromModeA` for every
  input that is not Mode C, instead of exiting with "Mode A input arrives with W06".
- `Sources/gikh/LexiconCommand.swift`: `--compiled-lexicon <dir>` prints
  `CompiledLexicon.swiftSource(canonical:suggested:)` of the two files.
- `Package.swift`: a target `CIndexStore` (C: `CIndexStore.c` with the `dlopen` loading, public
  header in `include/`), and `GikhCore` depends on it.
- `Sources/GikhCore/Generated/CompiledLexiconText.swift`: generated, committed.

---

## 9. Why A→B→A is byte-exact

Let `a` be a Mode A text that A→B accepts with no `bareRegexRewritten` or `slashParenRewritten`
warning, `b = AToB(a)`, and B→A run with the same dictionaries, plus the project additions A→B
returned.

1. **Only tokens change.** A→B's text before `fmt` is `a` with slashes flipped (scalar for scalar,
   in code only: ML §5.4) and some whole tokens replaced. `fmt` then adds markers between tokens and
   normalizes code words (a no-op on lexicon spellings and on Latin). Whitespace, line ends,
   comments, string text, regex literals and numbers are never touched by either step.
2. **B→A undoes `fmt`.** Its own `fmt` is a no-op on `b` (FV §3.7, idempotence); markers write
   nothing.
3. **B→A undoes the flip.** Every non-name token is written as its parse-text output, which flips
   slashes back; `SlashFlip.toModeC(SlashFlip.toModeB(x)) == x` for every `x` without a bare regex
   and without `\` before `/` or `*` in code (the regex is excluded by the precondition; the second
   is refused by A→B).
4. **Keywords come back.** A keyword token was written as its row's Yiddish; the Mode B lexer
   matches that word by exact scalars (ML §6) and swift-syntax reads the parse text, which is `a`'s
   keyword text in the same place, the same way; B→A writes the row's English, `a`'s text.
   A Yiddish name never equals another keyword's word (§4.2 step 4), so no name turns into a
   keyword. The modifier-detail rule (§4.4) is symmetric: `שטעל` is converted to `set` by the
   lexer and B→A writes `set` from the lexicon (`set`'s keyword entry).
5. **Names come back.** The parse text is `a` with names replaced by their Yiddish; swift-syntax
   gives the same tree shape (an identifier is an identifier), so every name has the same role
   and group in both. For each name:
   - written by a dictionary entry: B→A finds the same entry by its Yiddish (one candidate, or the
     group or index picks it), and writes its English, the name;
   - written word by word: `toEnglish(toYiddish(e)) == e` when every Yiddish word has one English
     entry (LF §5.3, W02.4); a word shared by several English words is settled by the declaration's
     dictionary-3 entry (A→B wrote it, §5.2) or, for references, by the candidates or the index;
   - left English (untranslated, ambiguous, kept, collision): Latin runs are copied (LF §5.2) and
     maqafs next to Latin are dropped, so the English comes back unchanged.

So `BToA(AToB(a)) == a` byte for byte, provided every place §6.2 settles is settled (one
candidate, a dictionary-3 entry, or a usable index). This is the design doc's "A→B→A is
byte-exact for code whose every name is covered by dictionaries 1–5": a name that is not covered
stays English and still comes back. **The covered corpus** of W06.2 is every text without a
rewritten regex or `/(`.

What can make it fail, and how each shows: a lexicon change between A→B and B→A (the old Yiddish is
then an unknown word: `untranslatedYiddish`); a Yiddish word shared by several English words in a
reference with no index (an `ambiguousYiddish` warning at that spot); a hand edit of the `.gikh`
(that is what W09x.3 exists to catch).

---

## 10. Interaction with other waypoints

- **W03.** A→B reuses W03's role rules on the Mode A tree; B→A uses `ModeBParser` unchanged.
- **W04.** B→C must also write a modifier detail (`private(שטעל)`) in English: it is a name in
  W03's roles (`other`, with `keywordSpelling` `set`) and B→C keeps names as written, which does not
  compile (R§2.6). A required change to `docs/b-to-c.md` §3 (a rule like §3.4, kind `keyword`), and
  its reverse in C→B (FV §5.3 step 3). The example apps have seven `private(set)`.
- **W05.** A→B ends with `ModeBFormatter.format`, B→A starts with it; `gikh to-yiddish` keeps W05's
  Mode C path. C→B (W05) and A→B share the token-replacement shape; an implementer may factor it.
- **W07.** Dictionary 2 needs **sense choices** too: the generator converts names with
  `NameConverter` and leaves a symbol unwrapped when a word is ambiguous (BG §7.1, `ambiguous-words`),
  so `Swift.Set` (`set`: assign or collection), `SwiftUI.Binding.init(get:set:)` and
  `setAttributedString(_:)` would stay English in Mode B. W07 needs a way to choose (proposed: an
  optional `senses: {set: collection}` per item of `selection.yaml`, applied by the generator's
  conversion). A→B then finds the entry by name. Required change, R§6.
  Fallbacks (`body`, `id`, `run()`, `print`, enum cases in patterns, macros) need nothing from
  A↔B: Mode B is Yiddish in all of them and B→C writes the English (BG §10); A→B and B→A just
  translate the names. Dictionary 5 is used by name for attributes and macros (§4.2).
- **W08.** `gikh scan` can reuse A→B's name pass and its warnings; `gikh lexicon --add` writes
  dictionary-3 entries with `ProjectDictionary.appending`.
- **W09.** Each app: `gikh to-yiddish .mode-a/<app>/Sources -o <app>/Sources --project <app>
  --module <Target>`, then `gikh fmt` (a no-op, §4.6); W09x.3 is `gikh to-english <app>/Sources -o
  <tmp> --project <app> --module <Target>` (optionally `--index-store <DerivedData>/Index.noindex/DataStore`)
  and a byte comparison with the originals.

---

## 11. What the implementation settled (W06)

Points this document left open or stated slightly differently, as the code does them:

1. **Spelling in B→A.** A→B ends with `fmt` using the compiled spelling table (also with
   `--lexicon`), so its output is what `gikh verify` and the build accept. B→A reads a formatted
   file, so it looks words up in that spelling: every lexicon word and the Yiddish of every
   dictionary entry is put through `fmt`'s word spelling (normalization and recorded variants,
   `ModeBFormatter.spellWord`) before it is compared. This is also how task 0052 is settled for
   A↔B: every lookup compares exact scalars of normalized text on both sides.
2. **Keyword readings of a word.** In B→A's word conversion (and in A→B's check for dictionary-3
   entries, which uses the same readings), a reading from a `keyword: true` entry is used only when
   the word has no other reading: a Swift keyword spelling is never a plain Mode A name, and with
   the table built from the same lexicon the lexer has already turned that keyword's word into the
   keyword. (Only a lexicon whose keyword words differ from the table's can meet this.)
3. **Which declarations get a dictionary-3 entry** (§5.2): functions and initializers (labels are
   the parameters' first names, `_` for none; an initializer's Yiddish base is empty), types
   (struct, class, enum, actor, protocol, typealias), properties (variables that are not inside a
   function, accessor or closure body) and enum cases (with their associated values' labels). The
   test "gives back its English" is B→A's: the Yiddish in `fmt` spelling, converted with the
   readings of item 2. A namespace that is not valid namespace text (an extended type that is not a
   plain or dotted name) gets no entry. Entries with the same namespace and English signature are
   added once.
4. **`ProjectDictionary.appending([], to: nil)`** returns `format: 1\nnames:\n` without loading
   it; with entries the result is always loaded and checked. Since D-0070 item 2 the loader
   accepts that skeleton as an empty dictionary (§5.3).
5. **Keyword tokens outside the table's spellings** (`@available` arguments such as `deprecated`,
   `message`, …) are copied as English with no warning; a token whose spelling is one of
   `SwiftKeywords.all` but has no row is copied with an `untranslatedWord` warning.
6. **A name outside the converter's grammar** (non-ASCII in Mode A) stays as written with an
   `untranslatedWord(word: name, name: name)` warning and is not listed in `untranslatedWords`;
   in B→A it gets `untranslatedYiddish(word: name, name: name)`.
7. **Groups in B→A.** An unlabeled trailing closure matches any label of an entry; a call
   `T(…)` also has as candidates the initializer entries (Yiddish base empty) whose namespace ends
   in the English of `T`; the index's answer is the candidate whose namespace is this module, or
   the definition's unit module, followed by the English of the definition's enclosing types
   (child-of relations), so a dictionary-2 symbol of an SDK module is found the same way as a
   project declaration.
8. **The summary of `to-yiddish`** counts names that keep an English word (one per name token with
   an `untranslatedWord`, `ambiguousWord`, `keywordCollision` or `compilationCondition` warning,
   or kept English by §4.2 step 4a).
   Additions with no `--project` are printed one per line (`gikh: to-yiddish: warning: needs a
   project dictionary entry …`) and the command exits 1.
9. **`gikh to-yiddish` with one Mode C file and no option** keeps W05's behaviour byte for byte;
   every other call goes through the W06 command, which routes each file by `SourceMode.detect`.
10. **D-0051 (tasks 0089, 0090).** A↔B never makes or reads a keyword through a spelling change:
    the collision test on the name as `fmt` writes it (§4.2 step 4), translated names written in
    official spelling (step 5), keyword-aware `fmt` in A→B (§4.6), B→A (§6.1) and `to-yiddish` of
    Mode B (§8.2), keyword variants reported (§7.3), lexicon words and entries compared in
    keyword-aware and official spelling (§6.1). No dictionary-3 entry for an operator or a name
    left as written (§5.2). Item 1 changes item 1 above: lookups use keyword-aware spelling, plus
    official spelling for words inside compound names.
11. **D-0054 (task 0102).** A `--lexicon` whose words the compiled spelling table respells onto
    another entry's word is refused before any input is read (§8.1). The check is a separate
    function (`LexiconCheck.respellingMerges`), called only by the commands with `--lexicon`: the
    conversion functions themselves accept any lexicon (fixtures may merge on purpose), and the
    compiled lexicon has no merge.
