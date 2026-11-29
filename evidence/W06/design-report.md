# W06 design report: A↔B

Designer: design-w06 (claude-opus). Workspace: `.worktrees/w06-design`. Date: 2026-11-28/29.

Deliverables:

| File | What |
|---|---|
| `docs/a-to-b.md` | the design (cited as AB §N) |
| `docs/w06-test-plan.md` | tests for W06.1–W06.5 and the proposed W06.6 (cited as TP §N) |
| `Sources/GikhCore/ABDictionaries.swift` | `ABDictionaries`, `ABWarning`, `ABError`, `SourceMode` |
| `Sources/GikhCore/AToB.swift` | `AToB.transpile`, `AToBResult`, `BToA.transpile`, `BToAResult` |
| `Sources/GikhCore/CompilerIndex.swift` | `CompilerIndex`, `IndexOccurrence`, `CompilerIndexError` |
| `Sources/GikhCore/ProjectDictionaryWriter.swift` | `ProjectDictionary.appending`, `additionNote`, `ProjectDictionaryWriteError` |
| `Sources/GikhCore/CompiledLexicon.swift` | `CompiledLexicon.swiftSource`, `.lexicon` |
| `Sources/gikh/TranspileCommands.swift` | `toYiddishFromModeA`, `toEnglishCommand`, `toHybridCommand` |
| `evidence/W06/prototype/` | the reference implementation's own sources (copied from the scratch package; `Package.swift.txt` is its manifest, renamed so no tool takes it for a package) |
| `evidence/W06/prototype-fixtures/` | every fixture of the test plan, byte for byte as the prototype produced and checked them |
| `evidence/W06/apps/` | the prototype's runs over the five apps, and the dictionary-3 files it used |

All new files; no existing file was edited. (One slip to report: at the end I ran `jj status` in
the workspace to list the new files; jj snapshots the working copy when it runs, so that recorded a
working-copy snapshot. No commit, bookmark or file was changed by it.) Every body is `fatalError("unimplemented: W06")`.
`swift build --build-tests -Xswiftc -warnings-as-errors` is clean (18.5 s, `NO_COLOR=1`), and
`swift test --skip '\.W04_[1235]_'` passes 238 tests in 21 suites (both run in the workspace after
the skeleton was added).

---

## 1. The reference implementation

Scratch package `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/w06/ref` (outside the repository): a copy of
this workspace's `Sources/GikhCore` (the W02/W03 code is real; W04/W05/W07 are skeletons), plus
W05's reference `fmt` and B→C/C→B (`RefFormat.swift`, `RefBToC.swift`, copied from
`tmp/w05/ref`), plus:

- `RefAToB.swift`: A→B (swift-syntax parse, the two rewrites, slash flip, keyword and name
  replacement with dictionary lookup by name then words, keyword-collision rule, modifier-detail
  keywords, `fmt`), the dictionary-3 additions, and a first B→A;
- `RefBToA.swift`: B→A with signature groups, dictionary 3 by namespace, by-name candidates, the
  index, the map-exactness check;
- `RefIndex.swift` + `Sources/CIndexStore/include/CIndexStore.h`: libIndexStore through `dlopen`;
- `Sources/ref/main.swift`: commands `corpus` (the five apps), `fixture` (the test corpus), `w063`
  (W06.3/W06.4 end to end with `swiftc` and the index), `latin`, `bparse`, `loaddict`, `kwcheck`,
  `shared`, `conv`, `b2aonly`.

Copies of those sources are in `evidence/W06/prototype/`. Everything the test plan expects was
produced by it and re-checked (TP, header).

---

## 2. Experiments (commands and results)

All under `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/w06/`, Swift 6.4.2, Xcode 27.2, command line
only (no GUI app launched).

### 2.1 Is an index reader available to a SwiftPM tool?

- `ls $(xcode-select -p)/Toolchains/XcodeDefault.xctoolchain/usr/lib` →
  `libIndexStore.dylib`, `sourcekitd.framework`, `sourcekitdInProc.framework`; `usr/bin/sourcekit-lsp`.
  No `indexstore.h` is shipped; `c-index-test` is not installed (`xcrun -f c-index-test` fails).
- `nm -gU libIndexStore.dylib | grep -c indexstore_` → **81** exported functions, including
  `indexstore_store_create`, `…_units_apply_f`, `…_unit_reader_dependencies_apply_f`,
  `…_record_reader_occurrences_apply_f`, `…_occurrence_get_line_col`, `…_symbol_get_usr`,
  `…_occurrence_relations_apply_f`.
- A reader (`idx/reader`) with a header-only C target declaring the opaque types,
  `indexstore_string_ref_t` and function-pointer typedefs, loading the library with `dlopen` and
  `dlsym`: builds with **no linker flags** (`otool -L` shows no libIndexStore), reads the stores
  below. (A first version linked with `unsafeFlags(["-L", …, "-lIndexStore"])`; it works too, but a
  package with unsafe flags cannot be a dependency, and the example apps depend on Gikh.)

### 2.2 Where builds put the index

- **SwiftPM 6.4** (`swift build`): the swiftbuild backend passes `-index-store-path <pkg>/.build/out`
  to every compile (seen in a failing build's command line) and the store is `.build/out/v5`.
  `swift build -Xswiftc -index-store-path -Xswiftc <dir>` left **no** store at `<dir>`: the backend's
  own path wins. So the CLI takes `--index-store` and the scripts find the `v5` directory.
- **Xcode** (`xcodebuild -derivedDataPath .build/dd`): `.build/dd/Index.noindex/DataStore` exists
  for all five Mode A apps (built earlier by the app agents). The dlopen reader reads the SwiftUI
  app's store: 514 occurrences in `ContentView.swift`, 0.07 s for the whole run.
- **swiftc**: `-index-store-path <dir>` with `-typecheck` writes a store. **With several files and
  `-typecheck` only one unit survives** (`o63/store`: a unit for `prelude.swift` only): with no
  output file all files share one unit name. `swiftc -index-file -index-file-path <f> <all files>
  -index-store-path <dir>` writes the unit for `<f>` correctly.
- **The Gikh build plugin** (W01 spike `plugin-hello`, built with the W01 plugin): the unit's main
  file is the plugin output `.build/plugins/outputs/plugin-hello/hello/destination/GikhPlugin/main.swift`.

### 2.3 What the index records, construct by construct (Mode A subject `idx/subject`)

`swift build` of a SwiftUI file, then the reader on `.build/out` (implicit occurrences filtered):

| Construct (source) | Occurrence(s) |
|---|---|
| `Text("a").padding()` (member call, inferred receiver) | `13:23 ref,call,dyn padding(_:_:)` USR `s:7SwiftUI4ViewPAAE7padding…` (the right overload, `View` extension) |
| `VStack(alignment: .leading)` (implicit member) | `15:32 ref,read leading` USR `s:7SwiftUI19HorizontalAlignmentV7leadingACvpZ` |
| `"b".replacingOccurrences(of: "b", with: "c")` (labels) | one occurrence, at the base name: `replacingOccurrences(of:with:options:range:)` (defaulted labels included; the call's labels are a subsequence) |
| `Item(name: "q")` (initializer) | two at the type name: `Item` (type) and `init(name:)` (call) |
| memberwise `SidebarView(selection: $selection, …)` (Xcode store) | the labels are references to the properties (`10:25 ref selection`) |
| `.map(\.name)` (key path) | `22:37 ref,read name` USR of `Item.name` |
| `NavigationSplitView { … } detail: { … }` (trailing-closure label) | no occurrence for `detail`; `init(sidebar:detail:)` at the type name |
| `@State private var count` (property wrapper attribute) | `9:6 ref State()` kind 4 (a **macro** in SDK 27.2, as W07 found) |
| `@Observable final class Model` (macro) | `5:2 ref Observable()` plus ~120 implicit occurrences at 5:1 (macro expansion; filtered by the implicit role) |
| `#Predicate<Item> { … }` | `23:10 ref Predicate(_:)` macro |
| closure parameter `{ item in … }`, `{ mode in … }` | **not indexed** (locals); function parameters are (kind 25) |

**swift-syntax alone** can give none of the USR columns: the receiver type of `.padding()`, of
`$0.load(from:)`, of `.leading` are only known after type checking. It gives every name's role and
position, which is all A→B needs (§3) and what B→A needs except where a Yiddish word has two English
readings. **SourceKit** (`sourcekitd` `cursorinfo`/`indexsource`) was not measured: it would need
each file's full compiler arguments, which Gikh does not have for Xcode projects, while every build
already writes the index for free. Not needed; left as the alternative.

### 2.4 Mode C with `#sourceLocation`, and the case W06.3 is about (`idx/modec`, `o63`)

Mode C `main.swift` starting `#sourceLocation(file: "/fixtures/מאַגאַזין.gikh", line: 1)`, two
structs with a member `לאָדן(פון:)` each:

- occurrences carry the **physical** file and line (`main.swift`, line 2 for the first struct; the
  directive is ignored) and **UTF-8 byte columns** (`let א = ״קעסטל().לאָדן(פון: 1)`: `לאָדן` at
  byte column 25), exactly the source map's `swiftLine`/`swiftColumn` (BC §5.1);
- the symbol name keeps the Yiddish labels: `לאָדן(פון:)`;
- the two members have different USRs, and each call refers to the right one, including
  `$0.לאדן(פון: 5)` inside a closure (`o63`, `-index-file`): definitions at Mode C lines 5 and 13;
  calls at (20,27) and (22,57) → the first, (21,31) and (22,93) → the second.

End to end (`w063 … index`): A→B of the store, B→C (reference), `swiftc -index-file`, B→A with the
index: **EXACT**, 6 resolved places (2 declarations by dictionary 3, 4 references by the index), no
warning. Without the index: the 4 references get warnings and `from` is written at lines 20 and 21.

### 2.5 A build that fails still writes records

`swiftc -typecheck` of the Mode C file plus `let ג: Int = "ניט"` (type error): exit 1, the store has a
unit with 24 occurrences (one more than the good file). And `w063` on the broken store resolved all
four references. So the index of a failed build is partly usable; AB §6.4 uses whatever matches and
warns where nothing settles a spot.

### 2.6 A modifier detail must stay English in Mode C

`struct S { private(שטעלן) var x = 1 }` → `error: expected 'set' as subject of 'private' modifier`.
swift-syntax makes `set` in `private(set)` an **identifier** (role `other` in W03's rules), so B→C
(BC §3.1: names stay as written) would write the Yiddish and fail; the apps have 7 `private(set)`.

### 2.7 Wrapper modules (`idx/wrap`)

A `Kit` module (`Box.load(from:)`, `Crate.load(of:)`), a wrapper module `״קיט` (compiled `_קיט`)
with `typealias ״קעסטל = Kit::Box` and `extension Kit::Box { @_transparent public func לאָדן(פֿון
x: Int) -> Int { self.load(from: x) } }`, a client calling both: each call's USR is its wrapper
member; the wrapper member's definition has a child-of relation (role bit 512) to an extension
symbol named `Box` (kind 9). So a reference into ביבליאטעק leads to the wrapper source file and
line, from which `BibliotekDictionary.derive` gives the English (AB §6.3).

### 2.8 The real lexicon

`ref shared lexicon`: 951 entries (canonical + surviving suggested), 0 tier conflicts.
**No Yiddish word has two English words.** Three English words have two senses: `open` (אָפֿן
access keyword / עפֿענען verb), `reading` (לײענונג activity / אָפּלײענונג measurement), `set`
(שטעלן assign, keyword / מענגע collection). `kwcheck`: none of the W06 fixture's name words is a
real keyword word (`איז` is: `is`).

---

## 3. The five apps: numbers

`ref corpus <lexicon> … .mode-a/{cli,swiftui,charts,swiftdata,viewer}/Sources/*.swift`: A→B of every
file, B→A of the result, byte comparison. Logs in `evidence/W06/apps/`.

**Name occurrences** are identifier and `$`-identifier tokens (keywords and the 7 `private(set)`
details not counted).

| App | Files | Names | Translated | of which only via a dictionary entry | `$0`… | Stay English | A→B→A exact |
|---|---|---|---|---|---|---|---|
| cli | 7 | 1,011 | 1,002 | 0 | 5 | 4 (3× `ArgumentParser` partly, `DEBUG`) | 7/7 |
| swiftui | 8 | 1,306 | 1,300 | 0 | 6 | 0 | 8/8 |
| charts | 8 | 1,486 | 1,471 | 35 | 15 | 0 | 8/8 |
| swiftdata | 10 | 1,224 | 1,224 | 12 | 0 | 0 | 10/10 |
| viewer | 9 | 1,560 | 1,547 | 10 | 10 | 3 (`UniformTypeIdentifiers` ×2, `AppKit`, partly) | 9/9 |
| **total** | **42** | **6,587** | **6,544** | **57** | **36** | **7** | **42/42** |

- **Without any dictionary entry** (lexicon only): 6,487 translated, 36 names left English as
  ambiguous (24 charts, 5 swiftdata, 7 viewer) and 27 partly English; A→B→A is still 42/42 exact
  (an English word left in place comes back as itself). The 57 occurrences settled by dictionary
  entries are the senses of `reading`, `set` and `open`; the entries used are in
  `evidence/W06/apps/{charts,swiftdata,viewer}.yaml` (dictionary 3, 3 + 3 + 2 entries) and
  `bibliotek-sim.yaml` (three dictionary-2 entries W07 cannot produce yet, §6 item 3).
- **Missing words** (untranslated, each in a module name): `Parser` ×3 (`ArgumentParser`),
  `Uniform` ×2 and `Identifiers` ×2 (`UniformTypeIdentifiers`), `Kit` ×1 (`AppKit`). Lookup keys:
  **`parser`, `uniform`, `identifiers`, `kit`** — for the translator.
- **Kept**: `DEBUG` (`cli/Sources/FileLoader.swift:16`, `#if DEBUG`).
- **B→A**: 0 ambiguous spots (no shared Yiddish word in the lexicon). **The index is not needed
  for any of the 42 files.**
- **The generated Mode B** parses with 0 swift-syntax diagnostics in all 42 files (`bparse`). The
  Latin left in it (`latin` scan): `DEBUG`, `״אַרגומענט־Parser` ×3, `Uniform־טיפּ־Identifiers` ×2,
  `״אַפּ־Kit`, and one regex literal `#/(?s)<(script|style).*?</\1>/#` (cli `PageFetcher.swift:54`).
  After the four words are added and the questions in §5 are answered, the five apps are 100%
  Yiddish in names and keywords.

---

## 4. Decisions not settled by the design doc

Each: the choice, the alternatives, the reason.

1. **A→B is C→B plus names; B→A is B→C plus names** (AB §1). Alternatives: a new printer from the
   syntax tree; a pretty-printer. Reason: token replacement over the original text is the only way
   whitespace, comments and strings stay byte-identical, and it reuses `SlashFlip`, `ModeBParser` and
   `fmt` unchanged.
2. **String text is never changed by A↔B** (AB §2). Alternative: translate user-visible strings in
   A→B. Reason: the design doc forbids touching string text; W09x.3 needs `to-english` to give the
   Mode A original back. Consequence: the apps' Mode A sources must already hold Yiddish UI text
   (question Q5).
3. **Names: dictionaries by name first, then words** (AB §4.2, §6.2). Alternative: words only (the
   dictionaries would be ignored where they matter: senses, `wrappedValue`, dictionary 5 chosen by
   hand); per-declaration resolution only (needs an index for A→B). Reason: dictionary 2 equals the
   word conversion wherever words have one sense (BG §15), so the lookup only changes the result
   where a dictionary made a choice.
4. **The candidate set depends on the role**: `#macro` for attributes and macros, `#module` for
   modules, labels for labels, base names otherwise. Reason: one Yiddish word may be a macro and a
   type (BG §12.1), so the role must pick the namespace family.
5. **Several entries that disagree**: the word conversion if it is one of them, else the name stays
   English; always a warning. Reason: never guess silently; the word conversion is what dictionary 2
   would have produced.
6. **A→B uses no index** (AB §4.2). Alternative: build the Mode A project and resolve every English
   occurrence (the design doc says "where available"). Reason: by-name lookup settles all 6,587
   occurrences in the apps; the only per-signature differences from words are sense choices, which a
   by-name dictionary-3 entry expresses. The index path of B→A can be reused later.
7. **Identifiers in a declaration-modifier detail (`private(set)`) are keywords** (AB §4.4; R§2.6).
8. **`#if` condition names stay English, with a warning** (AB §4.2). Alternative: translate them
   (B→C has no rule to put them back: `DEBUG` is a build setting, `os(macOS)` a compiler built-in).
   Question Q3.
9. **A name whose Yiddish is another keyword's word stays English, with a warning** (QUESTIONS B5's
   default allows sharing; a name would then need backticks in Mode B, which A→B cannot know to add
   without changing B→A). Alternative: write it in backticks and strip them in B→A (backticks in
   Mode A would be lost or invented).
10. **An English word with several senses is never chosen by the tool**: the name stays English and
    the warning lists the senses; a person adds a dictionary-3 entry. Alternative: pick the first
    sense (silent wrong translations; the translator's notes show the senses mean different things).
11. **A bare regex `/…/` is rewritten `#/…/#`, and `/(` in string text `\u{2F}(`, each with a
    warning** — QUESTIONS B1 and B2's defaults, which name exactly these rewrites. Closes task 0042's
    concern for A→B: `SlashFlip.toModeB` is never given a bare regex. The round trip is then not
    byte-exact for that file (outside the covered corpus).
12. **A Mode A file with a syntax error is refused** (AB §4.1). Alternative: convert anyway (swift-
    syntax recovers). Reason: roles after a recovery are guesses; importing broken code is rare.
13. **Dictionary 3's format is unchanged**; it gets two kinds of entries: sense choices by people and
    reversibility entries by A→B (AB §5.2). Alternatives: a new `senses:` section (shorter for
    users, but a format change to a W02-locked loader); A→B writing every project declaration
    (dictionary 3 would duplicate what words derive and go stale with every lexicon change).
14. **A→B only appends to `לעקסיקאן.yaml`**, four lines per entry with a fixed note; never edits or
    removes a line; refuses when `names` is not the last key (AB §5.3).
15. **The namespace of a project declaration is the module plus the enclosing English type names**,
    computed the same way in both directions (AB §4.3). Alternative: dictionary 2's convention (the
    declaring module of an extended framework type), which A→B cannot know without an index.
16. **The module name is a CLI option** (`--module`, required with `--project`). The design doc does
    not say how A↔B learns the project's module; Xcode target names live in `project.yml`.
17. **B→A begins with `fmt`** (AB §6.1), so it accepts files with variant spellings, presentation
    forms or no markers.
18. **B→A's best effort writes the first candidate** (in dictionary order) and warns (AB §6.2).
    Alternative: leave the Yiddish word in the English output (it compiles as a name but reads as
    neither). Question Q4.
19. **Signature groups and label alignment** (AB §6.2): the call's labels must be a subsequence of
    the entry's (defaulted arguments may be left out — the index shows calls refer to the full
    declaration, R§2.3).
20. **The index is read with libIndexStore through `dlopen`** and a header-only C target
    `CIndexStore` (AB §6.3; R§2.1). Alternatives: IndexStoreDB (a SwiftPM package; network fetch and
    a large dependency for what is ~80 lines of calls), SourceKit (needs compiler arguments),
    `swiftc -dump-ast` (unstable text).
21. **An index is used for a file only if its source map covers the current text exactly** (AB §6.3
    step 1); otherwise one `indexNotUsable` warning and table-only. Detects edits since the build,
    including appended lines (TP §5.1 step 3).
22. **Definitions are resolved three ways**: a project Mode C file → back to the `.gikh` declaration;
    a ביבליאטעק wrapper → `BibliotekDictionary.derive` of that source file at that line; an SDK
    symbol → the `fallback` map entry's English (AB §6.3). Alternative: demangle the USR (needs
    punycode handling and a namespace reconstruction the wrapper sources already give).
23. **The word lexicon is compiled into the binary** (`CompiledLexiconText.swift`, written by
    `gikh lexicon --compiled-lexicon`, checked by a proposed W06.6), like the keyword and spelling
    tables; `--lexicon <dir>` overrides it (AB §3.2). Alternative: find `lexicon/` by walking up
    from the input (works only inside the Gikh repository).
24. **Keywords always come from `KeywordTable.compiled`** in the CLI, even with `--lexicon`, so that
    what `to-yiddish` writes is what the build reads.
25. **File stems are kept** (`ContentView.swift` ↔ `ContentView.gikh`). Question Q1.
26. **One file: standard output; directories or several files: `-o <dir>` required** (AB §8.1).
27. **Warnings do not fail `to-yiddish`** (exit 0; W06.5 says "reported"); errors exit 1;
    dictionary-3 additions with no `--project` exit 1.
28. **`AToBResult.untranslatedWords` lists lookup keys** (`widget` for `Widget`), the form BG §15.1
    already uses for the translator.
29. **`to-hybrid` is a composition** (A→B then B→C; B→C; copy), writing `.swift` and `.gikhmap`.
30. **Task 0052 (String equality in name maps)**: A↔B normalizes before every lookup (Mode A names
    are ASCII; B→A's first step is `fmt`, which normalizes code words), so `NameMap`'s `String ==` is
    never reached with unnormalized text from A↔B. Proposed: close 0052 for A↔B with that argument
    and a test that B→A of a presentation-form name gives the same English (it does by construction).
31. **The W06.3 Swift test compiles Mode C with `swiftc -index-file`** and a prelude that gives the
    two framework names it uses (`״גאנץ`, `מאפע`) Yiddish declarations, standing in for ביבליאטעק
    (TP §4.1; R§2.2 for why not `-typecheck`).

---

## 5. Questions for the user (each with the answer the design uses)

- **Q1. File names.** Should `.gikh` files have Yiddish names (`״אינהאַלט־בליק.gikh`)? **In use:**
  the English stem is kept; `to-english` gives the same stems back. Cost of changing: a name
  conversion of the stem in both directions, and the W01 plugin's stem-collision task (0016) gets
  more likely. The design doc does not say.
- **Q2. Senses by name.** A dictionary-3 entry chooses a sense for every occurrence of that English
  name in the project (`reading` = measurement everywhere in the charts app), not per declaration.
  **In use:** by name. Alternative: per declaration through the index (A→B would need a build of the
  Mode A project).
- **Q3. `#if` names, `@available` platform names.** `#if DEBUG` (cli app) stays English in Mode B,
  which W09x.5 counts as a Latin name. **In use:** they stay English, with a warning. Options: (a)
  allow them as a W09x.5 exception; (b) dictionary 5 gains compilation conditions so B→C writes them
  in English; (c) the cli app drops `#if DEBUG`. Tentative for W09: (c), since it is one block.
- **Q4. B→A best effort.** **In use:** the first candidate is written. Alternative: keep the Yiddish
  word.
- **Q5. Visible UI strings.** The design doc wants them Yiddish in the examples and also says string
  text is never touched; with W09x.3 (to-english reproduces Mode A), the Mode A sources must contain
  the Yiddish strings. **In use:** exactly that; the five apps' Mode A sources need their strings
  translated before conversion.
- **Q6. Regex literals in W09x.5.** The design doc keeps regex literals as they are; W09x.5's
  exceptions do not list them. The cli app has `#/(?s)<(script|style).*?</\1>/#`. **In use:**
  treated as an allowed exception (they are not names).

---

## 6. Contradictions and gaps in the design doc

1. **"Where available, the compiler's index is used … so that per-signature mappings apply"
   (A→B)** — dictionary 2 is generated from the same words, so its per-signature mappings differ from
   word conversion only by sense choices, and the generator cannot make sense choices (BG §7.1 leaves
   such symbols unwrapped). Without a sense mechanism in W07, `Set`, `Binding.init(get:set:)` and
   `setAttributedString(_:)` stay English in Mode B (§7 item 3).
2. **String text never touched vs every visible UI string Yiddish** (Q5).
3. **`#if` conditions and availability platforms** are covered by neither the keyword table nor any
   dictionary (Q3).
4. **Regex literals** are kept by design but not excepted by W09x.5 (Q6).
5. **"A→B→A is byte-exact for code whose every name is covered"** holds only if every Yiddish word
   shared by several English words is settled; for **locals** (not in the index, R§2.3) nothing can
   settle it. The real lexicon has no shared words (§2.8), so this is theoretical today; the
   translator should keep it that way, or B→A of such locals stays best effort.
6. **Tooling** gives `gikh to-english src/` with no output location (AB §8.1: `-o`).
7. **The project's module name** is needed for dictionary 3 and not mentioned (decision 16).
8. **B5 (a name sharing a reserved keyword's word)** makes a name unwritable in Mode B without
   backticks (decision 9).

---

## 7. Required changes to existing files, APIs and the example apps

1. **Package.swift**: a target `CIndexStore` (`Sources/CIndexStore/include/CIndexStore.h` with the
   declarations of `evidence/W06/prototype/Sources/CIndexStore/include/CIndexStore.h`, an empty
   `shim.c`); `GikhCore` depends on it.
2. **Sources/gikh/main.swift**: cases `to-english`, `to-hybrid`; usage lines.
   **Sources/gikh/FormatCommands.swift**: `toYiddishCommand` calls `toYiddishFromModeA` for every
   input that is not Mode C. **Sources/gikh/LexiconCommand.swift**: `--compiled-lexicon <dir>`.
   New generated file `Sources/GikhCore/Generated/CompiledLexiconText.swift`.
3. **W07 (`docs/bibliotek-generator.md`, the generator)**: a sense choice per selected symbol
   (proposed: optional `senses: {set: collection}` on a `selection.yaml` item, applied as the lookup
   filter of the generator's `NameConverter` pass; the prototype's `RefAToB.convert(_:lexicon:senses:)`
   shows the mechanism). Needed for `Swift.Set` (collection), `SwiftUI.Binding.init(get:set:)`
   (assign), `NSMutableAttributedString.setAttributedString(_:)` (assign), and any framework symbol
   with `open` or `reading`.
4. **W04 (`docs/b-to-c.md` §3, and the implementation in progress)**: a name whose role is `other`,
   which is the detail of a declaration modifier, and which has a `keywordSpelling`, is written in
   English (kind `keyword`), like §3.4's `Type`/`Protocol`; and **C→B** (FV §5.3 step 3) writes such
   an identifier back as the table's Yiddish. Without it, every `private(set)` fails to compile
   (R§2.6). A W04 golden is unaffected unless one has `private(set)`.
5. **Task 0042**: settled for A→B by decision 11 (B1's default). `SlashFlip.toModeB` itself is
   unchanged. **Task 0052**: decision 30.
6. **Example apps (Mode A, before W09 conversion)**:
   - translate every user-visible string in the Mode A sources (Q5); SF Symbol names stay;
   - `cli/Sources/FileLoader.swift:16` `#if DEBUG`: drop it or have Q3 answered (tentative: drop);
   - commit a `לעקסיקאן.yaml` per app with the sense choices: charts 3 entries, swiftdata 3, viewer
     2 (`evidence/W06/apps/*.yaml` are the ones the prototype used; their words are in the
     suggested lexicon);
   - nothing else: all 42 files round-trip byte for byte as written.
7. **Lexicon (translator)**: add `parser`, `uniform`, `identifiers`, `kit`.
8. **QUESTIONS.md / DECISIONS.md** (orchestrator): Q1–Q6 and the decisions above.

---

## 8. English words still missing from the lexicon

From the five apps' Mode A sources, after the 612 words of task 0057: **`parser`, `uniform`,
`identifiers`, `kit`** (all inside module names: `ArgumentParser`, `UniformTypeIdentifiers`,
`AppKit`). Everything else in the 6,587 name occurrences has a word.

---

## 9. What the test writer must know

- The fixtures in `evidence/W06/prototype-fixtures/` are byte-identical to the test plan's listings
  (Mode B in the notation): copy them. `store/main.gikh.txt` is `store/main.gikh.expected`;
  `broken/main.gikh.txt` is `broken/main.gikh`; `broken/main.best-effort.swift` is
  `broken/main.swift.expected`; `mode-b/<n>.gikh.txt` is `corpus/<n>.gikh.expected`.
- The fixture lexicon's words are unpointed on purpose (no mark escapes needed). `list` deliberately
  shares `רשימה` with the fixture keyword `enum`; `from`/`of` share `פון`; `open` has two senses.
- W06.3/W06.4 Swift tests need W04's `BToC.transpile` and `SourceMap.serialized`, and run
  `xcrun swiftc -index-file …` (not `-typecheck` with several files, R§2.2).
- Expected positions: A→B warnings are Mode A positions (no markers); B→A warnings are Mode B
  positions with markers counted.
- The CLI scripts use the compiled keyword table, so their Mode B differs from the Swift tests' in
  keyword words; the scripts compare Mode A outputs and warning patterns, never that Mode B.
- Never write `\u` + four hex digits without braces; the `rewrites` fixture's `\u{2F}` is safe.

VERDICT: DESIGN COMPLETE
