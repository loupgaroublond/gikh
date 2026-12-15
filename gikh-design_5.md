# גיך (Gikh) — Design, version 5

<div dir="rtl"><strong>ס׳איז Swift פֿאַר ייִדן</strong></div>

This document describes **what** Gikh is and how it behaves. **How** it gets built (orchestration, waypoints, task tracking, stop rules) lives in [`gikh-handover.md`](gikh-handover.md).

v5 replaces v4.1 (commit `b9622a0`, on branches `attempt-002` and `phase1-skeleton`). It is based on v4.1 plus a long design review held on 2026-11-27, whose decisions are recorded here. Where v5 and earlier material disagree, v5 wins.

**About the examples in this document.** The Yiddish words used here are placeholders that illustrate the rules. None of them is a canonical translation unless it is listed as one in the lexicon (see [The lexicon](#the-lexicon)). Mode B examples are shown without their invisible bidi markers, which cannot be seen in Markdown. [Bidi marking](#bidi-marking) shows where the markers go.

---

## Overview

Gikh is a bidirectional transpiler for writing, reading and distributing Swift code in Yiddish. The name גיך means "quick", a direct parallel to Swift.

The same source code has three representations, called modes. One transpiler mechanism converts between any two of them; what differs is *when* and *why* each conversion runs.

| | Mode A | Mode B | Mode C |
|---|---|---|---|
| What it is | Standard English Swift | Full Yiddish | What the compiler sees |
| File extension | `.swift` | `.gikh` | `.swift`, generated into `.build/` only |
| Base direction | LTR | RTL | LTR |
| Keywords | English | Yiddish | English |
| Identifiers | English | Yiddish | Yiddish, with English fallbacks where the compiler requires them (see [B→C in stages](#bc-in-stages)) |
| Bidi markers | none | yes | none |
| Slashes | normal | flipped in code | normal |
| Stored in version control | no | **yes, the source of truth** | no |
| Audience | English readers; code being imported | Yiddish readers and writers | the Swift compiler |

- **Mode B is the source of truth.** A Gikh project's source is `.gikh` files. "Mode B" means `.gikh` files and nothing else. `Package.swift`, `project.yml`, `Info.plist`, asset catalogs and other non-`.gikh` files are English, because Apple's tools read them.
- **Mode B is optimized for human readers.** Converting to and from Mode B may use complex, syntax-aware logic.
- **Mode C is optimized for the compiler.** It shares every keyword, operator and syntactic character with standard Swift. Yiddish identifiers survive into it, so compiler diagnostics use the names the developer wrote.
- **Mode A** is either existing Swift being imported into Gikh, or a rendering of Gikh code for English readers.

### Two workflows

- **Compiler workflow (B→C).** Runs at build time, through the SwiftPM build plugin, the Xcode integration and `gikh compile`. It needs only the keyword dictionary, the ביבליאטעק mappings, and the macro and selector dictionary.
- **Developer workflow (A↔B).** Runs when a developer imports existing Swift (A→B) or renders Yiddish for an English reader (B→A). It uses every dictionary.

```
Mode A (English .swift)
      │  gikh to-yiddish / gikh to-english   (developer workflow, all dictionaries)
      ▼
Mode B (.gikh)            ◄── source of truth, in version control
      │  build plugin / gikh compile          (compiler workflow)
      ▼
Mode C (.swift in .build/) ── swiftc ──► binary or .app (ביבליאטעק linked in)
```

---

## Orthography

Gikh defines its own spelling standard. The goal for this first pass is minimal friction for someone typing on the macOS **Yiddish – QWERTY** layout. Everything in this section applies to identifiers and keywords in `.gikh` files. The text inside string literals and comments is never touched, with one exception in strings (see [Slashes](#slashes)).

### Characters

- **Letters:** the Hebrew-script letters, including final forms (ך ם ן ף ץ) and the Yiddish ligatures װ ױ ײ, which are single keys on the Yiddish layout.
- **Pointed letters:** only the pointed letters that are a single key on the Yiddish – QWERTY layout:

  | Layer | Pointed letters |
  |---|---|
  | plain | אַ אָ פּ פֿ ײַ |
  | shift | כּ שׂ תּ וּ יִ בּ בֿ דּ גּ |
  | option | תֿ כֿ |

- **Word joiner: maqaf ־** (U+05BE, the plain − key on the Yiddish layout). It replaces camelCase word boundaries. The ASCII hyphen cannot be used, because in Swift it is the minus operator.
- **Underscore `_`** is kept for English names that contain a literal underscore (`_storage`, `snake_case`). Maqaf means "camelCase boundary"; underscore means "underscore".
- **Capital marker: a leading gershayim ״** (U+05F4, ⇧' on the Yiddish layout). It goes in front of every name whose English form starts with a capital letter. A gershayim in front of a word has no other meaning in Yiddish or Hebrew. (Inside a word it marks an acronym, and that use is unaffected.)
- **No other punctuation inside names.** Swift accepts many more characters in identifiers (geresh, paseq, the tie characters, the middle dot), but Gikh uses only maqaf, underscore and the leading gershayim.

### Spelling rules

1. **Full YIVO pointing, and the digraphs as ligatures.** Each word has exactly one official spelling, recorded in the canonical lexicon. It is pointed as the YIVO standard points the word, using only what the Yiddish – QWERTY layout types, and it writes the digraphs as the single characters װ ױ ײ (ײַ is ײ followed by a pasekh). A consonant yud before a vowel yud stays two letters (ייִדיש). The unpointed spelling and the two-letter spelling (וו, וי, יי) are variants.
2. **Alternative spellings are rewritten.** When a word has a well-known alternative spelling (pointed vs unpointed, ligature vs two letters, or another common variant), `gikh fmt` rewrites it to the official spelling. Variants are recorded in the lexicon entry.
3. **Final forms:** the last letter of each word takes its final form, including before a maqaf (`נעץ־זיצונג`, not `נעצ־זיצונג`). The transpiler produces final forms when it converts English camelCase into Yiddish words, and `gikh fmt` gives a word typed without one its final form. A lexicon entry can be marked as non-final on purpose (`non-final: true`), where convention wants it, as for some words from Hebrew and for acronyms; that word is then written non-final everywhere, and `gikh fmt` restores it. A name of a single letter is the letter itself and keeps its form.
4. **Stored form:** exactly what the keyboard types. A pointed letter is stored as the base letter followed by its point (for example U+05D0 U+05B7 for אַ), never as the single-code-point "presentation form" (U+FB2E). When a letter carries more than one mark, the marks are stored in Unicode's canonical order. The transpiler and `gikh fmt` normalize every input to this form.

### Why the stored form matters

Swift compares identifiers byte for byte. Each of these pairs looks identical and is two different names to the compiler (verified with Swift 6.4.2):

- a pointed letter as one character vs letter + point
- the same points in a different order
- the ligature ײ vs two separate yuds
- a name with an invisible bidi control character inside it vs the same name without

So every tool that reads `.gikh` normalizes first, and these rules apply:

- **Invisible format characters are forbidden inside names.** Swift accepts zero-width joiners, bidi embeddings and isolates inside identifiers (U+200B–U+200D, U+202A–U+202E, U+2060–U+206F). `gikh fmt` deletes one that stands inside a name and says what it removed and where; `gikh verify` reports it, and the build, which accepts only the official form, refuses the file. Bidi markers are only ever placed *between* tokens.
- **`gikh fmt` never silently swaps characters that mean different things.** In particular, it never swaps the gershayim ״ and the ASCII `"`. A Yiddish typist knows the difference.

### Casing round trip

Yiddish has no capital letters. Gikh maps English casing like this:

| English | Yiddish |
|---|---|
| first letter is a capital | leading ״ |
| each camelCase hump | a maqaf ־ between words |
| how each word is capitalized (`Session` capitalized, `id` lower case, an acronym all caps) | recorded in that word's lexicon entry |
| `_` | `_` |

Example (placeholder words):

| English | Yiddish |
|---|---|
| `Data` | ״דאטן |
| `data` | דאטן |
| `NavigationStack` | ״נאוויגאציע־שטאפל |
| `isEmpty` | איז־ליידיק |

**Acronyms are decided one by one by the user.** Each acronym's translation is an independent decision for that acronym only. Two constraints apply: a Latin-letter acronym in a `.gikh` file conflicts with the 100%-Yiddish rule, and bidi markers can't be placed inside a name to protect its display.

Until an acronym is decided, agents suggest translations using this pattern:

- write the acronym in Hebrew letters, with a gershayim before the last letter, as Hebrew-script acronyms are written
- add **no leading ״**: the internal gershayim already says "this is capitalized in English", so it does the job the capital marker would do

| English | Suggested Yiddish | Status |
|---|---|---|
| `URL` | ור״ל | suggested, not canonical |
| `URLSession` | ור״ל־זיצונג | placeholder second word |
| `url` | ורל | suggested, not canonical |

**Lower case drops the gershayim.** An acronym written in lower case, as in `let url = URL(string:)`, has become an ordinary word, so it is written like one, without the gershayim: `url` → ורל, `URL` → ור״ל. This also settles the `Data`/`data` problem for acronyms.

The ״ marker is what lets `let data = Data()` work. Without the marker, the Yiddish local variable would hide the type for the rest of its scope (verified):

```swift
let data = Data()        // Mode A
לאז דאטן = ״דאטן()        // Mode B: ״דאטן is the type, דאטן is the variable
```

### Typing traps on the Yiddish – QWERTY layout

These are documented for users. Tools must not "fix" them silently.

| You want | Press | The obvious key gives instead |
|---|---|---|
| `"` (string delimiter) | ⇧⌥ ' | ⇧ ' gives ״ (the capital marker) |
| `'` | ⌥ ' | ' gives ׳ (geresh) |
| `-` (minus, `->`) | ⇧ − | − gives ־ (maqaf) |
| `_` | ⌥ − | |

---

## Bidi marking

The invisible markers never change what the code means. They only control how it is displayed. The transpiler adds them deterministically when it writes Mode B and strips them when it writes Mode A or C, so they never affect the A↔B mapping.

**Why one marker per file is not enough.** The Unicode bidi algorithm treats every line as its own paragraph. Editors that choose direction per line take it from the first strong letter, so a line such as `}` or one starting with an English name falls back to left-to-right. Viewers locked to left-to-right (GitHub, diffs, most terminals) ignore a line-start RLM entirely; only an isolate around the line changes how they draw it.

**The rule (strategy 5 on the explainer page; it may be revisited):**

1. Every line starts with RLM (U+200F).
2. Indentation follows the RLM.
3. The rest of the line is wrapped in RLI (U+2067) … PDI (U+2069).
4. Inside the line, every left-to-right run (an English name, Latin text in code) is wrapped in LRI (U+2066) … PDI.
5. String literals are wrapped in FSI (U+2068) … PDI.
6. Markers are only placed between tokens, never inside a name, a string's text or a comment.

Stored characters, in order, for one line (⟨⟩ marks an invisible character):

```
⟨RLM⟩    ⟨RLI⟩לאז ארט = ⟨LRI⟩Locale⟨PDI⟩(״קענונג: קאד)⟨PDI⟩
```

Here `Locale` stands for a name that has not been translated yet (the scanner flags it). Left-to-right runs only appear in Mode B while something is still untranslated.

The live explainer page (https://claude.ai/artifact/1CKbTKeHvHVVGbwM9Nox3i) shows all five strategies in three kinds of viewer, rendered by the browser.

### `gikh fmt`

`gikh fmt` produces the one official form of a `.gikh` file:

- normalizes characters (see [Orthography](#orthography))
- rewrites alternative spellings to the official spelling
- places bidi markers according to the rule above
- flips slashes (see below)

Its output is what B→C→B must reproduce **byte for byte**, with markers included and nothing stripped before comparing. `gikh verify` fails on any `.gikh` file that is not already in `fmt` form. The build plugin rejects unformatted files with a "run gikh fmt" message rather than accepting them silently. Editors do not insert markers as you type, so `fmt` is expected to run on save or as a commit hook.

### Slashes

In Mode B, `/` and `\` are swapped in code, so they lean the right way when read right to left. This covers:

- division (`א \ ב` in Mode B is `א / ב` in Mode C)
- key paths (`/״מענטש.נאמען` in Mode B is `\״מענטש.נאמען` in Mode C)
- the backslash of string interpolation (`/(נאמען)` in Mode B is `\(נאמען)` in Mode C)

The text inside string literals and comments is never changed, except for one escape: because `/(` opens an interpolation in a Mode B string, the literal text `/(` is written `\(` there, the mirror image of Swift (and `\#(` for `/#(` in a raw string, with the literal's own `#`s). Every round trip of such a string is byte-exact. **Regex literals are kept exactly as they are**, delimiters and contents alike: regex syntax assumes left-to-right Latin text, and how regexes should work in Gikh is parked for later.

---

## The lexicon

Translation is 1:1 **at the human, lexical level**: the English `View` has exactly one Yiddish word, and that Yiddish word means `View` wherever it appears. Different things that share an English name in different namespaces share the Yiddish word too. They are told apart by namespace, exactly as in English. There are no disambiguating suffixes.

### Three tiers of words

| Tier | Who writes it | Rule |
|---|---|---|
| **canonical** | only the user approves entries | If a word is canonical, it **must** be used. Every translation starts from the canonical list. |
| **suggested** | agents | A placeholder used when no canonical word exists yet. Once added, it is used consistently everywhere until replaced. |
| **candidates** | agents | Open options for words not yet settled. Each candidate records its origin (Germanic, Hebrew, Aramaic, Slavic, loanword), register, etymology and alternatives. |

- When the user approves a translation, it moves into canonical, and anything that conflicts with it is removed from suggested. Every place that used the old suggestion is then updated.
- Agents never write to canonical.
- Translation work never blocks implementation. A missing canonical word is filled with a suggested word, and the user reviews suggestions and candidates at their own pace.
- **Register:** common usage.
- **Loanwords vs native words:** decided case by case.
- Other naming conventions (verb forms, boolean prefixes) are decided when they come up.

### Entries are senses, not just words

A lexicon entry records a **sense**: the Yiddish word, the English word, and a note saying which meaning is meant. So:

- **Several English words can share one Yiddish word.** For example, the label `פון` serves for both `from` and `of`.
- **One English word can have more than one Yiddish word** when it has different meanings.
- **One English word can be a compound in Yiddish.** An entry may hold a maqaf and still stand for one English word: `fallthrough` is `דורך־פֿאַלן`. Converting to English matches the longest entry first, so the name reads back as `fallthrough`, and a name of the project that would be written exactly like such an entry is reported.
- **A reserved keyword's Yiddish word stands for no other English word.** The lexicon check refuses an entry that uses it for one.

The code never relies on the word alone. The compiled mapping is per **declaration signature**:

| English signature | Yiddish signature |
|---|---|
| `data(from:)` | `דאטן(פון:)` |
| `init(of:)` | `(פון:)` |

When translating Yiddish back to English, Gikh knows which declaration a call refers to, and therefore which English label it uses. **A genuine collision is two English declarations in the same namespace ending up with the same Yiddish signature.** That is a design issue that goes to the user.

### Keywords

All Swift keywords are translated, with no exceptions. That includes contextual keywords (`get`, `set`, `willSet`, `some`, `any`, `mutating`, …), literals (`true`, `false`, `nil`), `self` and `Self`.

- Because translation is lexical, a keyword and a member with the same English name share the Yiddish word. Plain `default` and `.default` get the same translation, and the parser tells them apart.
- Whether a keyword's Yiddish word may also be used as a name follows Swift's own rules for that keyword.
- The keyword table is compiled into the transpiler binary, generated from the canonical lexicon.

The v4.1 keyword list below is treated as **canonical, pending a review of its spelling under the v5 orthography** (maqaf, full pointing, ligatures). The rest of the keywords start as suggestions.

```text
פֿונקציע: func         לאָז: let              באַשטימען: var
צוריק: return          אױב: if               אַנדערש: else
פֿאַר: for              אין: in                בשעת: while
סטרוקטור: struct       קלאַס: class           פּראָטאָקאָל: protocol
היתר: guard            װעקסל: switch         פֿאַל: case
ברעכן: break           ממשיכן: continue       טאָן: do
כאַפּן: catch           װאַרפֿן: throw          װאַרפֿט: throws
אַסינכראָן: async       װאַרטן: await          סטאַטיש: static
פּריװאַט: private       עפֿנטלעך: public        אינערלעך: internal
פֿאַרלענגערונג: extension                      אימפּאָרט: import
```

v4.1 also listed `פּראָפּערטי: property`, but `property` is not a Swift keyword, so it is dropped.

The only translations the user has explicitly approved so far are the library name **ביבליאָטעק** (over ביבליאָטעקן) and **יסוד** for the Foundation wrapper module. Both also need the spelling review.

---

## Dictionaries

The lexicon holds words. The dictionaries below are where those words get used. Every Yiddish word that appears in dictionaries 1, 2, 3 or 5 must exist in the canonical or the suggested lexicon; a check enforces this.

| # | Dictionary | Source | Used by |
|---|---|---|---|
| 1 | Keywords | generated from the lexicon, compiled into the binary | all workflows |
| 2 | ביבליאטעק mappings | derived from the ביבליאטעק Swift source files | all workflows |
| 3 | Project identifiers | `לעקסיקאן.yaml` in each project root | A↔B only |
| 4 | Common words | bundled reference list | `gikh lexicon --suggest` only; never loaded by the transpiler |
| 5 | Macros and selectors | bundled with Gikh | all workflows |

- **Merging and conflicts.** Dictionaries 1, 2, 3 and 5 are merged per namespace and per declaration signature. Any duplicate within one namespace is an error that fails loudly. Nothing is ever deduplicated silently.
- **Unknown names pass through.** There are no passthrough lists: a name found in no dictionary is passed through unchanged and flagged by the scanner as untranslated.
- **Collisions.** `gikh lexicon --add` rejects an entry that collides. `gikh verify` catches collisions introduced by a Gikh upgrade.

---

## The transpiler

### Parsing

Gikh parses with **swift-syntax**. Parsing Mode B works in three steps:

1. A Mode B lexer converts Yiddish keywords to English, strips bidi markers and unflips slashes. This is a closed, mechanical step.
2. The result is parsed with swift-syntax.
3. Every transformation then knows each name's syntactic role: type, value, argument label, member, attribute, and so on.

### B→C in stages

1. **Mode C keeps Yiddish names wherever the compiler accepts them.** Typealiases, forwarding members and Yiddish-named modules from ביבליאטעק make those names real Swift symbols.
2. **Where the compiler cannot accept Yiddish, B→C writes the English name.** This covers protocol requirements (`body`, `run`, `id`, …), overrides (`loadView`, …), macros (`@Model`, `@Query`, `#Predicate`, `@main`) and Objective-C selectors of Apple APIs. For example, a member `גוף` of a type that conforms to `״בליק` becomes `body` in Mode C, in that context only. **Each such fallback is recorded as a bug.**
3. **Follow-up passes remove the fallbacks** in a neat and orderly way, one class at a time. The goal is that compiler output and debugger output are Yiddish wherever it is technically possible.

Findings that shape step 2 (verified with Swift 6.4.2):

- **Shadow protocols.** A Yiddish protocol that inherits `View` and supplies `body` from `גוף` compiles for conformance. But the same Yiddish word then cannot also stand for `View` in `some View` positions, because `Text` and other views do not conform to the shadow protocol. So `body` and similar requirements are handled by renaming in conformance context, not by shadow protocols. Macros cannot help here, because they only see syntax and cannot read a protocol's requirements.
- **Your own selectors can be fully Yiddish.** An `@objc` method with a Yiddish name works with `#selector` and `perform` at runtime. Selectors that name Apple's Objective-C methods go through dictionary 5, English first, and are fixed in follow-up passes.

### Diagnostics and the source map

- Mode C contains `#sourceLocation(file:line:)` directives, so compiler errors and the debugger point at the right `.gikh` file and line. This works everywhere, including in Xcode.
- The transpiler also writes a **source map** into `.build/`. For every Mode C token it records the matching `.gikh` position and Yiddish word.
- When a build runs through `gikh`, compiler output is rewritten using the source map: exact `.gikh` columns, and English names in messages replaced by their Yiddish names.
- Inside Xcode, diagnostics come straight from the compiler. They get line-level mapping, and they show English wherever Mode C still uses an English fallback. Each fallback removed makes Xcode's output more Yiddish.

### A↔B

- **A→B (English to Yiddish).** Parse the English with swift-syntax, split each name into its camelCase words, and look each word up, canonical first and then suggested. Join the words with maqaf, add ״ if the name is capitalized, and use final forms. Where available, the compiler's index is used to resolve each name to its declaration, so that per-signature mappings apply. Words not found stay English and are flagged.
- **B→A (Yiddish to English).** Most names translate by table lookup. Where one Yiddish word or signature maps to more than one English declaration, Gikh resolves it with the compiler's index, which records which declaration each occurrence refers to. That requires the project to build. If it does not build, B→A is **best effort, with a warning at every ambiguous spot**.
- **Round trips.**
  - B→C→B is byte-exact.
  - A→B→A is byte-exact for code whose every name is covered by dictionaries 1–5.
  - A ביבליאטעק that contains only renames keeps A↔B one-to-one.

### Generated files

Mode C files are generated into `.build/` (the SwiftPM plugin work directory). They are never committed and never written into the source tree. There is no `.gikh/generated/` directory. Mode A and Mode C copies for people to read are produced on demand by `gikh to-english` and `gikh to-hybrid`.

---

## ביבליאטעק: the framework wrapper library

**Renames only.** ביבליאטעק contains:

- `typealias`es
- members that forward to the original API under a Yiddish name with the same signature, marked `@_transparent` (falling back to `@_alwaysEmitIntoClient` only where `@_transparent` is rejected)

It contains no new types that hold an Apple type inside them. v4.1's `struct נעץ_זיצונג { let _session: URLSession }` is the anti-pattern. That struct is a different type from `URLSession`: it cannot be passed where a `URLSession` is expected, it only has the methods someone wrote for it, and it breaks A↔B. The correct form is a `typealias` that gives `URLSession` its Yiddish name, plus Yiddish forwarding members in an extension.

**Every symbol is fully translated:** type names, method names, every parameter label, every property, every enum case, every protocol requirement that can be (see [B→C in stages](#bc-in-stages)).

**Modules.** There is one Swift module per Apple framework, with a Yiddish name, containing `@_exported import <Framework>` plus its wrappers. For example, the module for Foundation is named `יסוד`, so `אימפּאָרט ״יסוד` in Mode B compiles as `import ״יסוד` in Mode C with no translation. An umbrella module `ביבליאטעק` re-exports all of them.

**Source files are the dictionary.** Dictionary 2 is derived from the ביבליאטעק source files, not from YAML. A project can add its own `ביבליאטעק/` folder of extensions. Dictionary 2 is the union of core and project extensions, derived the same way.

**Generated from Apple's interfaces.** Wrappers are produced by a generator that reads Apple's `.swiftinterface` files, which are plain Swift. The generator also detects new symbols when Apple ships a new SDK version.

**Scope for this round.** ביבליאטעק covers exactly what the five example apps need, so that they are 100% Yiddish. Comprehensive coverage comes later.

**Linking.** ביבליאטעק is built as part of building Gikh and linked into every Gikh program. The ביבליאטעק wrappers themselves need no unit tests, since they are mechanical; every check and tool around them does.

---

## Tooling

All of this is in scope for this round.

```
# Transpilation
gikh to-english   src/                 # any mode → Mode A
gikh to-yiddish   src/                 # any mode → Mode B
gikh to-hybrid    src/                 # any mode → Mode C
gikh compile      main.gikh            # B → C → swiftc, links ביבליאטעק; single files and small folders
gikh fmt          src/                 # rewrite .gikh files into the official form
gikh verify       src/                 # fmt-form check + byte-exact B→C→B

# Lexicon and dictionaries
gikh lexicon      --add <english> <yiddish>
gikh lexicon      --scan src/          # untranslated names
gikh lexicon      --suggest [--from-scan <path>]   # proposals using the common-words list

# Scanning and auditing
gikh scan         <project> [--built <.build>] [--interface <file>] [--format table|yaml|diff]
gikh audit        --compiled .build/   # ביבליאטעק coverage of symbols actually used

# ביבליאטעק
gikh bridge       --generate           # regenerate wrappers from .swiftinterface files
```

- **The scan pipeline** analyzes any Swift codebase without modifying it. It reports covered and untranslated symbols, grouped by module, and feeds `lexicon --suggest`.
- **The SDK diff** compares `.swiftinterface` files between SDK versions to find new symbols that need translating.
- **Integration.**
  - **Packages:** `swift build` with the Gikh build plugin.
  - **Apps:** Xcode projects generated by xcodegen, also using the plugin.
  - **Single files:** `gikh compile`. Apple's own `swift` and `swiftc` cannot accept `.gikh` files without the plugin.

---

## Example applications

Five apps, all **SwiftUI, macOS only**. Each is an xcodegen Xcode project. The GUI apps build to `.app` bundles and the CLI tool to an executable.

1. **CLI tool:** Foundation, ArgumentParser, file I/O, networking, string processing.
2. **SwiftUI app:** views, state, navigation, modifiers, shapes, colors, gestures, animations.
3. **Charts app:** Swift Charts.
4. **SwiftData app:** `@Model`, `ModelContainer`, `FetchDescriptor`, queries.
5. **Gikh code viewer:** a document-based app (`DocumentGroup`) that opens `.gikh` files, with syntax highlighting, correct RTL rendering, a file-tree sidebar, and multiple files tiled in one window. It may use a native text view where RTL highlighting requires one.

Requirements for every example:

- **Source is `.gikh` only and 100% Yiddish:** every name, every parameter label, every keyword, every string that is visible UI. The examples are the proof that the system works end to end.
- **Generated by the transpiler.** `.gikh` files are produced from Mode A by the transpiler and then put through `fmt`; they are not hand-written in Mode B. Mode A originals are not kept in version control.
- **Builds clean:** with `-warnings-as-errors`, and launches.
- **Exceptions:**
  - English is allowed in non-`.gikh` files.
  - SF Symbol names may stay English inside strings for now. Later, the SF Symbols wrapper will know a list of Yiddish names it can swap, only in the right context.
  - `MARK:` and `TODO:` in comments stay English for now; options will be tested later.

---

## Code quality

- **Code coverage is not a target for now.** Tests exist to prove the behaviour in each waypoint's acceptance criteria.
- **Zero warnings:** builds and tests run with `-warnings-as-errors`.
- **Tests are written before the code they test, and locked.** A locked test changes only to fix a genuine bug in the test, and every such change is recorded with its reasoning. The mechanism is the orchestrator's responsibility (see the handover).
- **Round-trip tests:** B→C→B byte-exact on `fmt` output; A→B→A on covered code.
- `gikh verify` passes on every `.gikh` file in the repository, in CI.

---

## Toolchain

The most recently published versions:

| | Version |
|---|---|
| Swift | 6.4.2 |
| Xcode | 27.2 |
| macOS | 27, which is also the deployment target |

Dependencies:

- swift-syntax
- swift-argument-parser
- a YAML library (Yams)
- xcodegen

---

## Parked for later

- **Regex literals:** how they should look and work in RTL Yiddish code.
- **English in debugger output:** removed fallback by fallback in later passes.
- **SF Symbol name swapping:** the context-aware list of Yiddish names.
- **`MARK:` and `TODO:`** in Yiddish.
- **Comprehensive framework coverage** beyond the examples.
- **iOS and other platforms.**

---

## Decision record (2026-11-27 review)

| Topic | Decision |
|---|---|
| B→C | Staged: Yiddish wherever the compiler accepts it, English fallbacks where it does not, each fallback a bug, removed in follow-up passes |
| 1:1 | At the human lexical level; overlapping uses are namespaced as in English; no suffixes |
| Protocol requirements (`body`) | Renamed in conformance context; shadow protocols rejected (verified) |
| Macros and selectors | Their own dictionary; own selectors may be Yiddish (verified) |
| Modules | One Yiddish-named module per framework with `@_exported import` |
| ביבליאטעק | Renames only |
| Parsing | swift-syntax |
| Generated files | `.build/` only; `#sourceLocation` + source map |
| `gikh compile` | Standalone; packages and Xcode use the plugin |
| B→A when the project doesn't build | Best effort with warnings |
| Bidi | Per-line strategy 5; `gikh fmt` defines the official form; B→C→B byte-exact |
| Regex | Kept exactly as is; parked |
| Joiner | maqaf ־ |
| Capitals | Leading gershayim ״ |
| Acronyms | Decided one by one by the user. Suggestion pattern until then: Hebrew letters with a gershayim before the last letter, no leading ״ (`URL` → ור״ל); lower case drops the gershayim (`url` → ורל) |
| Points | Single-key pointed letters on the Yiddish layout; every official spelling fully pointed as the YIVO standard points it |
| Digraphs | The ligatures װ ױ ײ; the two-letter spelling is a variant |
| Spelling variants and ligatures | `fmt` rewrites to the official spelling |
| Final forms | Always, including before a maqaf |
| `״` vs `"` | Never swapped silently |
| Approval | canonical / suggested / candidates; non-blocking |
| Register | Common usage; loanwords case by case |
| Keywords | All translated; the v4.1 list treated as canonical pending spelling review |
| Mode B scope | `.gikh` files only |
| Examples | All five, SwiftUI, macOS |
| Tooling | Nothing deferred |
| Toolchain | Latest published |
| Dropped | Rafe as a capital marker; a custom keyboard layout; the middle dot |
