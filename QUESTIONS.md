# Questions for the user

Every question the build has raised that only you can answer. None blocks the work: each has a
**working default** that is in use now. Answer in any order, in any form; an answer that differs
from the default becomes a task to change what was built on it.

The short list is in [`PROGRESS.md`](PROGRESS.md). This file explains each one: what the question
is, an example, the options and what each costs, and what the default is.

Answered so far: **module names** (D-0022); **jj workspaces** (D-0024); **right-to-left layout** (I4, D-0079); **A1** ligatures (D-0141); **A2** YIVO pointing (D-0142); **A3** the library's name (D-0143); **A5 to A8, B2 to B5, B7 to B13** and part of C1 (D-0144).

## What is left, in order of need

Sorted on 2026-12-09 after your answers. Answered questions are at the bottom of this file.

**Needs your response** (something waits on it, or only you can do it):

| | What | What waits |
|---|---|---|
| I8 | May the English originals' final evidence (logs, four screenshots) go into the public repository? | 10 exit checks of W09 |
| — | The six canonical respellings of D-0141 (װאַרטן, װאַרפֿט, װאַרפֿן, װעקסל, פּריװאַט, אױב): "apply those six", or edit `lexicon/canonical.yaml` yourself | the ligature pass (task 0186) |
| B1 | Regex literals: keep the extended form only, or flip their slashes too (your option 4; analysis given in the session of 2026-12-09) | how Mode B writes a regex |
| E1 | An invisible character inside a name: should `gikh fmt` delete it, or refuse the file? Your A8 answer suggests delete; the default refuses | one line |
| C1 | Your pick for `default` and `init` once more candidates are drafted (task 0190). ("Heter" is answered: `guard` becomes היתר, D-0145) | two keyword words |
| — | May `gikh-design_5.md` be edited to match your rulings (spelling rule 1, the umbrella-module sentence, the sentence on string text)? | the documents |
| — | D-0143: one link product named `bibliotek`, or each app names the modules it uses? | task 0188 |
| I6 | A screenshot showing your `~/Documents` folder names is in the pushed public history; removing it needs a history rewrite and force-push, which only you can order | nothing; it is your privacy |

**Worth a look, the default is in use and changing it later costs more as the apps grow:**

| | What |
|---|---|
| E8 | A keyword typed without its points: left alone and reported (default), or always the keyword? Your A2 ruling (no imprecision) fits the default |
| I11 | How sound must Gikh be on an own initializer on three SwiftData types (the twin, D-0139, with five documented limits) |
| H7 | Framework calls that have no Yiddish form when a title is given as a `String`: the original stays English |
| G1, I2 | Should `.gikh` file names be Yiddish? Default: the English stem is kept |
| G3 | `#if DEBUG` and platform names stay English in Yiddish source |
| H2 | English that remains when the apps run |
| C6 | The wrapper modules' names: what every `import` line says |
| I9, I10 | A generated anchor file in each app's build; `wrappedValue` stays English when written out |

**When you have time** (reviews of drafts and small defaults; nothing waits):

- Words: C1 (66 keyword suggestions), C3 (18 words for compound keywords), C4 (221 common API words), C5 (612 words for the apps), C7 to C13 (later batches), H1 (252 translated strings), H3 to H6.
- Defaults of the designs: D1 to D12 (the wrapper library), E2 to E7 (the official form), F1 to F5 (the tools), G2, G4 to G6 (English and Yiddish), I1, I3, I5, I7 (the apps).
- C2: the risks accepted in the test lock.

---

## B. The Mode B language

### B1. Regex literals and flipped slashes cannot both be written bare (open: you asked for an analysis of a fourth option, flipping the slashes of regex literals too)

**Open: you asked for an analysis of a fourth option, flipping the slashes of regex literals too, 2026-12-09 (D-0144).** The text below is kept as asked.

The design flips slashes in Mode B: `/` is the key-path and interpolation backslash, `\` is
division. It also says regex literals are "kept exactly as they are, delimiters and contents
alike". A bare regex literal is delimited by `/`. So in Mode B one character starts both:

```
f(/.א, /.ב)
```

This is either two key paths (`\.a` and `\.b`) or one regex literal `/.a, /` followed by `.b)`.
The text cannot tell them apart; Swift's own parser accepts the regex reading without an error.

- **Option 1 (default): in Mode B, regex literals are written only in the extended form,
  `#/…/#`**, which is unambiguous. Importing English code that contains a bare regex converts it
  to the extended form and reports it. Costs: the round trip back to English gives `#/…/#`
  where the original had `/…/` (same meaning, different bytes).
- **Option 2: Swift's heuristics decide.** No new rule, but some lines that were meant as key
  paths silently become regexes.
- **Option 3: do not flip the key-path slash**, only division and interpolation.

The design doc already parks "how regexes should work in Gikh". No locked test depends on this
yet. **Cost of changing later:** moderate once A↔B exists (W06).

## C. For your review, when you have time

### C1. Keyword suggestions (partly answered: הפֿקר liked; more options wanted for `default` and `init`)

**Partly answered: הפֿקר liked; more options wanted for `default` and `init`, 2026-12-09 (D-0144).** The text below is kept as asked.

66 Swift keywords are drafted in `lexicon/suggested.yaml`. For each, `lexicon/candidates.yaml`
records the alternatives with origin, register, etymology and the reason for the pick. A table
to skim: `evidence/translations/keywords-report.md`. Nothing is approved until you move it to
`lexicon/canonical.yaml`.

The translator is least sure of:

| English | Suggested | Doubt |
|---|---|---|
| `any` | אַבי | colloquial; "any at all" |
| `super` | סופּער | a loanword that reads as "great" |
| `unowned` | הפֿקר | witty, but "ownerless property" may be too strong |
| `default` | געוויינטלעך | "usual"; a noun might fit `default:` better |
| `init` | שאַפֿן | the API word `create` will want the same word |

It also notes that canonical `guard` → היטער is a noun ("guardian") where the other statement
keywords are verbs.

### C2. Risks accepted in the test lock

The lock that stops tests being rewritten to pass was attacked by an independent reviewer over
six rounds. What remains open is written in [D-0011 and D-0012](DECISIONS.md): nothing can prove
a "Reviewed by" line is true (it is in history for you to audit); history rewritten before a
waypoint tag is pushed cannot be seen from inside the repository; a check could start a
background process timed to change and restore files; local tags can be deleted or faked (the
pushed tags are the anchor).

### C3. Words for the 14 compound keywords

Drafted on 2026-11-28 (`evidence/translations/compound-keywords-report.md`): 18 words, so that
all 114 keyword spellings now have a Yiddish form. Examples: `#available` → `#פֿאַראַן`,
`#elseif` → `#אַנדערשאויב`, `#keyPath` → `#שליסל־וועג`, `willSet` → `פֿאַרן־שטעלן`, `didSet` →
`נאָכן־שטעלן`, `higherThan` → `העכער־ווי`.

**Look at this one first:** `will` → פֿאַרן is the canonical `for` (פֿאַר) plus ־ן. The pair
פֿאַרן / נאָכן ("before setting" / "after setting") is the natural Yiddish, but it sits close to
a keyword. The alternatives are וועט for `will`, or the pair באַלד / שוין.

**Default in use:** the drafted suggestions. **Cost of changing later:** low until the example
apps are converted (W09); after that, each changed word means regenerating the examples.

### C4. 221 common API words

Drafted on 2026-11-28 as suggestions with candidates (same report, job 2): the words that
standard-library, Foundation and SwiftUI names are built from (`string` שטריקל, `array` רײע,
`view` בליק, `button` קנעפּל, …). The report's "Look at these first" list names the ones most
worth your eye: two English words that now have two senses (`set`, `open`), words close to
keyword words (`on` אויף next to `if` אויב), `data` דאַטן being the plural of `date` דאַטע, a
dozen coinages, and words left undrafted because their form is your call (`of`, `id`, numeric
type names, `leading`/`trailing`, `top`/`bottom`).

**Default in use:** the drafted suggestions. **Cost of changing later:** the same as C3.

### C5. 612 words for the example apps

Drafted on 2026-11-28 (`evidence/translations/example-app-words-report.md`): every English word
in the five example apps' own names and in the framework symbols they use now has a suggested
Yiddish word, so nothing has to stay English after conversion. The report has the full table, a
table of real symbol names as they would read in Yiddish, and a "Look at these first" list. The
points most worth your eye:

- **Type names:** `Int` → ״גאַנץ, `Double` → ״טאָפּל, `Bool` → ״בול, `Void` → ״תּוהו; `swift` → גיך,
  so `SwiftUI` → ״גיך־ו״י.
- **Acronyms** (each is your separate decision): `JSON`, `ID`, `HTTP`, `UTF8`, `UI`, `RTL` and
  the others listed in the report's acronym table.
- **Direction words:** `leading` → אָנהײבזײַט, `trailing` → ענדזײַט (start side and end side,
  never left and right); `top` → שפּיץ, `bottom` → דנאָ.
- **Single letters** as letter names (`x` איקס, `y` איגרעק; `VStack`'s `v` → ווע).
- **`library` → ביכערײַ**, because ביבליאָטעק is your canonical name for the wrapper library
  (question A3).
- About twenty words that sit one letter away from a keyword's word, and a list of coinages.

**Default in use:** the drafted suggestions. **Cost of changing later:** low until the example
apps are converted (W09); after that, each changed word means regenerating the examples.

### C6. The names of the wrapper modules

Drafted on 2026-11-29 (`evidence/translations/module-name-words-report.md`): 11 words, so every
framework name converts. These names are what every `import` line in a Yiddish program says:

| Framework | Yiddish module name |
|---|---|
| `Foundation` | ״יסוד (yours) |
| `SwiftUI` | ״גיך־ו״י |
| `Charts` | ״דיאַגראַמען |
| `SwiftData` | ״גיך־דאַטן |
| `Observation` | ״באַאָבאַכטונג |
| `AppKit` | ״אַפּ־כּלים |
| `CoreGraphics` | ״קערן־גראַפֿיק |
| `UniformTypeIdentifiers` | ״אײנהײטלעך־טיפּ־אידענטיפֿיקאַטאָרן |
| `ArgumentParser` | ״אַרגומענט־צעגלידערער |

`Swift` itself becomes ״גיך, the project's own name. **Default in use:** the drafted suggestions.
**Cost of changing later:** each changed word renames a module, so the wrapper library is
regenerated and every `import` line in the examples changes with it.

### C7. 46 words the wrapper library was missing

Drafted on 2026-11-30 for the framework symbols ביבליאָטעק could not name (39 symbols; most of
the remaining compile errors of the example apps come from them). A table with the sense, the
reason and the translator's confidence for each: `evidence/translations/w07-missing-words-report.md`.
They are suggestions and candidates only. (Not yet merged into `lexicon/` when this was written:
the merge waits for the W08 implementation, because it changes the generated library.)

The translator asks:

| Word | Drafted | Question |
|---|---|---|
| `span` / `stride` | פֿאַרנעם / שפּאַן | `spans` was שפּאַנען, the plural of what is now `stride`'s word. Should `spans` follow `span`, or `span` take שפּאַן and `stride` another word? |
| `maximum` / `minimum` | מאַקסימאַל / מינדסטער | They do not match each other (`max`/`min` are מאַקסימום/מינימום). Both adjectives, or both superlatives? |
| `priority` | פֿאָרצוג | Or should `precedence` give up פּריאָריטעט? |
| `design` | פֿאַסאָן | Only the typeface sense. A later "design" as plan or layout needs a second sense. |
| `weekday` | וואָכנטאָג | Also means "a working day, not Shabbos". Is the neutral וואָכטאָג better? |
| `preset`, `wrapping`, `miter`, `eo` | פֿאָרויסשטעלונג, אַרומדרײענדיק, מיטרע, גראָדאומגראָד | Low confidence: a coinage, a paraphrase, a loan, and "even-odd" spelled out. |

### C8. Seven words for the four newly selected types

Drafted on 2026-11-30 (`evidence/translations/w08-words-report.md`): radians ראַדיאַנען, desired
געוווּנטשן, fixed פֿיקסירט, pad פּאָלסטערן, boundary תּחום, integer גאַנצצאָל, hasher האַשירער. All
are suggestions; none is approved. Tentative answer for each question: the suggested word stands
until you choose.

1. **`boundary` תּחום.** The API means an area (the chart or the plot), not a line. Is תּחום
   acceptable in a technical sense, or do you prefer a word on the root of `bound` גרענעץ, such as
   באַגרענעצונג?
2. **`desired` געוווּנטשן.** Is the strong participle right, or do you prefer געווינטשט?
3. **`pad` פּאָלסטערן** beside `padding` פּאָלסטער: is a verb made from the noun acceptable, or
   should `padScale` use a plain verb such as אויספֿילן?

## D. The framework wrapper library (ביבליאטעק), from the W07 design

Each is explained, with its experiment, in `evidence/W07/design-report.md` (sections 3 to 6).

### D1. Wrap everything, or only what the examples use?

Apple's interfaces hold about 60,000 declarations made of about 6,200 English words.
**Default in use:** a selection list: the symbols the five example apps use. **Cost of changing
later:** low; the generator is the same and only the list grows, but every new word needs a
translation and every collision is your call.

### D2. Things a rename cannot translate

Found by experiment: a type must declare `body`, `id` and `run()` under those English names to
conform; `override` needs the English name; enum cases cannot be renamed inside an exhaustive
`switch` or a pattern with a payload; `print` and other variadic functions cannot be forwarded;
macros (`@Model`, `@State`, `@Query`, `#Predicate`) and `#selector` need English. In all these
places **Mode B stays Yiddish** and B→C writes the English name; each class is a `fallback` task
for W11. **Default in use:** exactly that. Nothing to decide now, but this is the real size of
"English that remains in Mode C".

### D3. Words for the module names

The wrapper modules are named after the frameworks (`״גיך־ו״י` for SwiftUI, a name for
CoreGraphics, and so on), so their words (`core`, `graphics`, `observation`, `kit`, `uniform`,
`identifiers`, `parser`, …) must be in the lexicon. **Default in use:** the drafted suggestions.
Also yours: one Yiddish module per Apple framework, or fewer and larger ones? **Default in
use:** one per framework the examples use.

### D4. An implicit import in every Mode C file

**Default in use:** B→C adds an import of the standard-library wrapper to every Mode C file, so
`״שטריקל` works without an `import` line, as `String` does in Swift.

### D5. English parameter names inside ביבליאטעק

Internal parameter names and generic parameter names in the generated wrappers stay English.
They never appear in `.gikh` files, but Xcode shows them in completion placeholders.
**Default in use:** English.

### D6. Yiddish macro declarations

They work for `@Observable` and `#Predicate`, but silently lose `@Model`'s property attributes.
**Default in use:** none; macros are written in English in Mode C through dictionary 5, and W11
evaluates them one by one.

### D7. Deprecated APIs

**Default in use:** not wrapped. With warnings as errors the examples cannot use them anyway.

### D8. Two symbols that collide on one Yiddish signature

**Default in use:** generation fails and nothing is written; each such case comes to you.

### D9. A word's sense, chosen per wrapped symbol

`set`, `open` and `reading` have two Yiddish words each. For the wrapper library the choice is
made per symbol in `bibliotek/selection.yaml` (`Set` is the collection, `Binding.init(get:set:)`
is the assignment); for a project's own names it is made in the project's `לעקסיקאן.yaml` (G2).
**Default in use:** both, as described (D-0044).

### D10. `ObjectiveC` and `Symbols` as Yiddish modules of their own

**Default in use:** yes (״אָביעקטיוו־צע, ״סימבאָלן), because the examples use symbols from both.

### D11. `CGPoint` under Foundation

The SDK declares `CGPoint`, `CGSize` and `CGRect` in CoreFoundation, not CoreGraphics.
**Default in use:** the wrapper follows the SDK, so they belong to the Foundation module.

### D12. Every Gikh module re-exports the Yiddish standard-library names

So that `״שטריקל` works without an `import` line, each target gets one generated file that
re-exports the standard-library wrapper; modules that import a Gikh module then see those names
through it too. **Default in use:** accepted.

## E. The official form of a `.gikh` file, from the W05 design

Each is explained in `evidence/W05/design-report.md` (sections 2 to 4) and `docs/fmt-and-verify.md`.

### E1. A stray marker inside a name: reject or repair?

**Default in use:** `fmt` rejects it and names its position, as the design doc says ("rejects
any name containing a format character"). Repairing would delete an invisible character and
give exactly what the reader sees. **Cost of changing later:** one line.

### E2. What the build checks

**Default in use:** builds check markers and stored form only, not spelling variants; `verify`
checks spellings. Otherwise every new variant added to the lexicon could break builds.

### E3. Numbers

**Default in use:** numbers are not wrapped in LRI. `1+2` written without spaces then reads left
to right. The alternative wraps every number.

### E4. Lines that end in a `//` comment

The design's rule 3 wraps "the rest of the line" in RLI…PDI, and rule 6 forbids a marker inside
a comment; both cannot hold. **Default in use:** no closing PDI on such lines (the isolate ends
with the line). Rendering shows this is the only form that keeps right-to-left order in viewers
locked to left-to-right when the comment has English in it (`TODO:`, `MARK:`).

### E5. One isolate per English word, or per English expression?

**Default in use:** each English word is its own isolate, so code reads right to left
throughout. One isolate around `Foo.bar(baz)` would read left to right inside.

### E6. Regex literals

**Default in use:** wrapped in LRI…PDI, or `#/[a-z]+/#` renders scrambled. Part of the parked
regex question (B1).

### E7. Blank lines

**Default in use:** a blank line holds RLM alone ("every line starts with RLM"). Lines inside a
multi-line string or comment get no marker, because it would become part of the text.

### E8. A keyword typed without its points

`שאפן` is `שאַפֿן` (`init`) without points; `פאלש` is `false`; `גארנישט` is `nil`. As first
built, `fmt` fixed such a word to the keyword's spelling, like any spelling variant. The W05
reviewer showed that this can change a program: a function someone named `שאפן` becomes `init`.
**Default in use (D-0045):** `fmt` leaves such a word alone and says so; `verify` reports it; the
programmer writes the keyword's exact spelling, or puts the name in backticks. **The other
natural choice:** an unpointed keyword always *is* the keyword, everywhere (in builds too), and
a name spelled like one must be written in backticks. That keeps typing without points
convenient, at the price that those spellings are reserved. **Cost of changing later:** low; one
rule in `fmt` and `verify` (and, for the second choice, in B→C).

The same default now holds in three more places, each with its own decision: the keywords
written with `#` (D-0049, not yet built); English ↔ Yiddish conversion, which never makes or
reads a keyword through a spelling change (D-0051); and one refinement: inside a compound name
(`איז־אפן`) an unpointed word cannot be a keyword, so the converter writes it pointed, while
`fmt` still leaves and reports it in a file a person wrote (D-0053). Should `fmt` simply fix it
there?

### C9. Eighteen words for the viewer's harness and ArgumentParser

Drafted on 2026-11-30 (`evidence/translations/w09-words-report.md`): the 13 words of the viewer's
highlighter harness (describe, expect, actual, failures, samples, covered, gaps, are, and the bidi
names rlm, lri, rli, fsi, pdi) and five for ArgumentParser (transform, inversion, exclusivity,
allowing, elements). All are suggestions; none is approved. Tentative answer to each question:
the suggested word stands until you choose.

1. **The bidi abbreviations** are written letter for letter (רלם, לרי, רלי, פֿסי, פּדי), as `url`
   ורל and `utf` וטף are. Or keep the acronym's ״ even in lower case (רל״ם), or use descriptive
   Yiddish words?
2. **`are`:** זענען or זײַנען?
3. **`gaps`:** לוקעס, or a Germanic word such as שפּאַלטן?
4. **`transform`:** the loan טראַנספֿאָרמירן stands because פֿאַרוואַנדלען is `convert`'s word. Keep
   the loan, or move `convert`?
5. **`exclusivity`:** אויסשליסלעכקײט or the loan עקסקלוסיוויטעט? **`inversion`:** אומקערונג or
   אינווערסיע?

## F. The command-line tools, from the W08 design

Each is explained in `evidence/W08/design-report.md` (sections 4 to 6) and `docs/tooling.md`.

### F1. What `gikh lexicon --add <english> <yiddish>` adds

**Default in use:** a *name* in the project's own dictionary (`לעקסיקאן.yaml`), written as
`<namespace>.<signature>`, which is where the design's collision rule applies. Adding a *word*
would be a second command later.

### F2. "Grouped by module" in `gikh scan`

**Default in use:** the module a developer imports (`SwiftUI`), not the module that happens to
declare the symbol (`SwiftUICore`).

### F3. May `gikh lexicon --suggest` pick a suggestion without a person choosing?

**Default in use:** yes: the first proposal becomes the suggested word and all proposals go to
candidates for your review. It never writes to canonical.

### F4. `Array.filter` and other members declared on underscored protocols

The compiler resolves `filter` on an array to a protocol named `_ArrayProtocol`, which neither
the symbol tables nor the wrapper generator read. **Default in use:** `scan` reports it as
unresolved, and W07 decides whether to wrap it directly on `Array`.

### F5. `gikh to-hybrid` on a directory

**Default in use:** one file at a time, to standard output.

## G. English to Yiddish and back, from the W06 design

Each is explained in `evidence/W06/design-report.md` (sections 4 to 6) and `docs/a-to-b.md`.

### G1. File names

Should `.gikh` files have Yiddish names (`״אינהאַלט־בליק.gikh`)? The design doc does not say.
**Default in use:** the English stem is kept (`ContentView.gikh`). **Cost of changing later:** a
name conversion of the stem in both directions.

### G2. Choosing a word's sense

`reading`, `set` and `open` each have two Yiddish words. The tool never picks one. **Default in
use:** one entry in the project's `לעקסיקאן.yaml` chooses the sense for that English name
everywhere in the project (`reading` means the measurement throughout the charts app). The
alternative is a choice per declaration, which needs a build of the English project.

### G3. `#if DEBUG` and platform names

Names in `#if` conditions and `@available` are build settings and compiler built-ins; no
dictionary covers them, so they stay English in Mode B, which the "no Latin names" check counts.
**Default in use:** they stay English with a warning, and the one `#if DEBUG` block in the CLI
example is removed before conversion. Options: allow them as an exception; or let dictionary 5
translate compilation conditions.

### G4. When Yiddish to English cannot tell which English word was meant

Only possible where one Yiddish word has two English words and the project does not build.
**Default in use:** the first candidate is written, with a warning at that spot. The real lexicon
has no such word today.

### G5. Visible text in the example apps

The design wants every visible string Yiddish, says string text is never touched by the
transpiler, and requires that converting the Yiddish app back gives the English original byte
for byte. All three hold only if **the English original already contains the Yiddish text** of
its buttons, titles and messages. **Default in use:** exactly that: the apps' strings are
translated in their English originals before conversion. Those translations are drafts by an
agent for your review, like the lexicon suggestions.

### G6. Regex literals and the "no Latin names" check

The design keeps regex literals exactly as written, but the check's list of allowed exceptions
does not mention them. The CLI example has one. **Default in use:** a regex literal is an allowed
exception; it is not a name.

## H. The example apps' visible text, from their preparation for conversion

`evidence/W09/string-translations-report.md` lists every translated string with the English
beside it (252 strings, 69 comment lines), a glossary, and twelve open points. **All of it is an
agent's draft for your review**, like the lexicon suggestions.

### H1. The translations themselves

Button and menu text, titles, messages, the CLI's help and output, and the sample data shown on
screen (recipes, book titles, city names). **Default in use:** the drafts. **Cost of changing
later:** a string can be changed in the English original and the app converted again; nothing
else depends on it.

### H2. English that remains when the apps run

None of it is in the `.gikh` sources: the apps' bundle and executable names (`RecipeBook`,
`texttool`, … from `project.yml`); the system's own menus and panels; ArgumentParser's built-in
words (`USAGE:`, `OPTIONS:`, `Error:`, `--help`); dates and numbers formatted by the system
locale. **Default in use:** left as they are, except that at W09 the apps' product names become
Yiddish, as the W01 spike showed is possible. Say if you want the rest pursued (a Yiddish layer
over ArgumentParser's help, for example).

### H3. Typing Yiddish command and flag names

After conversion the CLI's commands and flags are Yiddish (`--דזשסאָן`). ArgumentParser compares
exactly, so a user must type them with their points in stored form; `--דזשסאן` without the
kamats is not accepted. **Default in use:** exactly that. An alternative is to accept unpointed
spellings as aliases, which would need code in the app.

### H4. The CLI's sample texts stay English

The `convert` command changes letter case, which Yiddish letters do not have, so its sample
input stays English and the transcript shows English sample words inside Yiddish sentences.
**Default in use:** English samples. The alternative is Yiddish samples and a `convert` that
visibly does nothing.

### H5. `לעקסיקאן.yaml` or `לעקסיקאָן.yaml`

The project dictionary's file name is unpointed in the design doc, while the lexicon would
point the word. **Default in use:** unpointed, as the design doc writes it.

### H6. Smaller choices

The weather app's "condition" follows the lexicon word (באַדינג) though צושטאַנד reads more
naturally for weather; units are abbreviated (מ״מ, שע׳); Yiddish dates in the CLI come from the
system's `yi` locale, whose spelling is not always YIVO; comments were translated too, which
cost some precision where they named files. Details are points 4 to 9 of the report.

### H7. Framework calls that have no Yiddish form: titles given as a `String`

SwiftUI has two overloads of `Label(_:systemImage:)`, `Button(_:systemImage:)`, `Toggle(_:isOn:)`,
`navigationTitle(_:)` and the like: one for a string literal (a localized key) and one for a
`String` value, and it marks the second as "use only if nothing else fits". A wrapper of such an
overload cannot be told apart from it by the compiler, so calls became ambiguous.
**Default in use (D-0057, D-0060):** these 84 overloads are not wrapped; a call that needs one
(`Label(title, systemImage: "book")` with `title` a variable) cannot be written in Yiddish yet and
is listed as a fallback (task 0107). **The other choices:** give them their own Yiddish names;
or let the transpiler write such a call in English after asking the compiler what type the
argument has. **Cost of changing later:** moderate; the generator and, for the second choice,
B→C.

### C10. Five words for the overload families (task 0123)

Suggested tier, drafted by the translator (`evidence/translations/families-words-report.md`);
they take effect when merged after task 0106, and nothing waits on your answer.
`criteria` קריטעריעס, `indicators` אינדיקאַטאָרן, `neutral` נײטראַל, `ticks` קרעסלעך,
`kinds` סאָרטן.

1. `indicators`: the loan אינדיקאַטאָרן, or the native אָנווײַזערס (echoing ווײַזט in
   `showsIndicators`)?
2. `criteria`: is קריטעריעס the plural you want, or קריטעריומען, or a native word such as
   קענצײכנס?
3. `neutral`: the ligature spelling נײטראַל with נייטראַל as a variant, as for the lexicon's
   other ײ words?
4. `minimum` מינדסטער (native) and `maximum` מאַקסימאַל (loan) are not parallel; a Slider reads
   מינדסטער־ווערט־צעטל next to מאַקסימאַל־ווערט־צעטל. Change one, to מינימאַל/מאַקסימאַל or to
   מינדסטער/מערסטער? Neither was changed.

### C11. `Defaults`, for the apps' right-to-left line (task 0125)

Suggested tier, low confidence: `defaults` געוויינטלעכקייטן, derived from the existing `default`
געוויינטלעך, so `UserDefaults` reads ״באַניצער־געוויינטלעכקייטן. Nothing waits on your answer.

1. Which word for `Defaults`? The more idiomatic אײַנשטעלונגען ("settings") was not used
   because SwiftUI's `Settings` will need it.
2. The געוויינטלעך family: two yuds or the ligature?
3. As C10.4: align `min`/`max`/`minimum`/`maximum`?

### C12. Three words for the built-in attributes (task 0127)

Suggested tier, prepared by the translator, merged with the other prepared words after task 0106:
`autoclosure` אויטאָפֿאַרשליסונג (low confidence), `discardable` אַוועקוואַרפֿבאַר (medium),
`unknown` אומבאַקאַנט (high). So `@discardableResult` reads @אַוועקוואַרפֿבאַר־רעזולטאַט and
`@unknown default` reads @אומבאַקאַנט געוויינטלעך. Nothing waits on your answer.

1. Which word for `autoclosure`? It has to be one entry, because the English is one lower-case
   word.
2. Should פֿאַרשליסונג be the word for `closure` itself? It is not in the lexicon yet.
3. `discardable`: אַוועקוואַרפֿבאַר or איגנאָרירבאַר?

### C13. `damping`, for the spring animation's sibling overload (task 0110)

Suggested tier, prepared by the translator on 2026-12-01: `damping` דעמפֿונג (medium confidence;
like German Dämpfung). It is needed because the overload-family rule (D-0084) adds
`spring(response:dampingFraction:blendDuration:)` next to the `spring(duration:…)` the swiftui
app uses, and a family with a missing word is withheld whole. Nothing waits on your answer.

1. דעמפֿונג, or the more everyday אָפּשוואַכונג ("weakening")?

## I. The example apps (W09)

From the W09 plan (`docs/w09-test-plan.md` §3; D-0073). Each has a tentative answer; none blocks.

### I1. Screenshots of interactive states need Accessibility permission, and one cannot be scripted

The plan takes screenshots of states that need a click, a drag or a typed key with a small helper
that sends events to the app. macOS requires you to grant Accessibility permission, once, to the
process that runs the GUI checks. The pinch gesture on the swiftui app's zoom screen has no public
way to be synthesized: that one screenshot would be taken by you by hand, and the app's tag waits
for it. **Tentative answer:** as planned; until the permission is granted, the interactive
screenshots are queued and only the launch screenshots are taken. The alternative (launch
arguments that put the app into each state) was rejected because it is app code written only for
the check.

### I2. Should `.gikh` file names be Yiddish?

`ContentView.gikh` keeps its English stem today (the tool writes the stem it was given). The apps
make this visible. **Tentative answer:** keep English stems; changing later is a renaming in both
directions.

### I3. Yiddish product names

**Tentative answer:** the built apps and the command-line tool get Yiddish names (target and
product); bundle identifiers stay ASCII. The cli's `commandName` string in the original changes to
match before its final conversion.

### I5. Charts: should time run right to left?

With the apps laid out right to left (D-0089), the charts app's x-axis follows the system: January
is at the right and time runs leftwards (`evidence/W09/charts/mode-a/launch.png`). That is what
macOS does for every right-to-left app. Keeping it costs nothing; forcing left-to-right time costs
one line per chart and one more framework symbol. **Tentative: keep the system's behaviour.**

### I6. A screenshot with your `~/Documents` folder names is in the pushed history

The orchestrator's mistake. Commit `5cdf7ff` (pushed 2026-11-30 to the public repository, branch
`attempt-003`) contains `evidence/W09/viewer/mode-a/launch.png`, a screenshot of the system open
panel that lists about fourteen folder names from your `~/Documents`. At the head the file is
replaced. Removing it from history means rewriting `attempt-003` from that commit on and
force-pushing, which the project rules forbid without your say. **Your call:** rewrite and
force-push, or leave it.

### I7. May an agent open the viewer's Open panel to read how a file panel looks to the screenshot helper?

The W09 screen checks must never capture a system file panel (see I6). To tell a file panel from
an app's own sheet, the checks' author wanted to open the viewer's Open panel once, read only
the roles, subroles and identifiers of its elements (no titles, no capture) and cancel it. The
permission system refused that step ("Sensitive Information Leakage") on 2026-12-01; the agent
did not work around it and neither did I. Two tests are open because of it: the file-panel
test of D-0095 and the viewer's no-document case.

**Tentative answer, nothing waits:** the helper does not need the panel's signature. It allows a
sheet only on a row marked as a sheet row, and only when every element of the sheet belongs to
the app's own process and has a role the apps' real sheets use; anything else is refused. A
system file panel is drawn by another process, so it should be refused, but that is not shown
on a screen. **Your call:** approve the one read-only look at the panel, run it yourself, or
leave the two tests open.

### I8. May the English originals' final evidence (logs and four screenshots) go into the public repository?

The set is ready outside the tree (`$CLAUDE_JOB_DIR/tmp/l0-final/<app>/`): five full build logs,
four launch logs, source hash lists, the cli transcript, and one screenshot of each GUI app. The
checks' author and I each looked at the four screenshots: each shows only the app's own window
(Yiddish text, right to left), no file panel, no desktop, no other app. The logs contain
absolute scratch paths, which include the account name, as logs already in the repository do.
My command to copy the set in, commit and push it was refused by the permission system
("Sensitive Information Leakage") on 2026-12-01; I did not work around it.

Check W09x.2 reads these files as committed evidence, so it cannot pass until they are in.
Nothing else waits. **Your call:** approve the commit as it is; have the home-directory prefix
in the logs replaced first; or commit it yourself.

Two notes from that run for the cli lane: `run-transcript.sh` fails in a fresh copy (it writes
`.build/build.log` before `.build` exists), and it builds the tool itself while W09x.2's rebuild
path calls it with the executable as its argument.

### I9. Two SwiftUI calls need a generated "anchor" file in each app's build: acceptable?

`tag(_:)` and `task { }` cannot be reached through any inlined wrapper without a link error (a
property of the compiler, `evidence/W09/0146-diagnosis-report.md`). **Tentative answer, nothing
waits (D-0120):** the Gikh build adds a small generated file to the app module that names the
two originals once; this links in Debug and Release and leaves ביבליאָטעק as the design
describes it. The alternative makes those two wrappers real calls (`@inline(never)`): simpler,
but a Release build of an app that uses them does not link. **Your call:** keep the anchors,
take the alternative and accept Debug-only for now, or something else.

### I10. `wrappedValue` stays English in Mode B when written out: acceptable?

Found by the review of tasks 0138 to 0141 (`evidence/W08/0138-0141-review.md`, note N5).
`wrappedValue` is a label the compiler itself names, so D-0116 let it stay English in four
Yiddish signatures of the dictionary. The attribute form (`@Option(...) var x = 5`) never shows
it. But a program that writes the call out, `Option(wrappedValue: 5, name: .shortAndLong, help:
"…")`, gets `wrappedValue:` in its Mode B, `gikh to-yiddish` gives no warning, and `gikh verify`
accepts it. That is English in Mode B, which the rules say means something is missing.

No example app writes it out. **Tentative:** leave it, and count it as a known English
fallback in the fallback report rather than a silent one (to be done with task 0148). The
alternative is a Yiddish word for the label, which only you can add, and a B→C rule that
writes `wrappedValue` back.

### I11. An own initializer on `ModelContainer`, `Schema` or `ModelConfiguration`: how sound must Gikh be here?

**What it is.** These three types have initializers with a variable number of arguments, which
a Yiddish wrapper cannot pass on, so such calls keep their English labels in the compiler-facing
Swift. If a program adds its own initializer with one of those labels to such a type, the
English program and the Yiddish one can end up calling different initializers without any
error. No example app does this.

**What happened.** Three successive rules (D-0126, D-0131, D-0133 with D-0137) were each
broken by an independent review, because a transpiler that reads text cannot tell every way
Swift lets a program give a type an initializer (aliases, protocols, compositions, nesting).

**Tentative answer (D-0138).** One more evaluation of a rule that needs no such recognition
(an English-labelled twin beside the program's initializer); then it is implemented once, and
whatever stays wrong is written into the documentation as a known limit. No further rounds.

**Your call.** Is a documented limit acceptable for this corner, or should Gikh refuse more
programs to be safe (for instance every own initializer with those labels anywhere in a target
that uses SwiftData)?

## Answered

In the order they were asked. Each heading says how it was answered; the decision named there holds.

### A1. Double vav and double yud: ligature or two letters? (answered: ligatures, D-0141)

**Answered on 2026-12-06: option 2, ligatures everywhere (D-0141; the work is task 0186).** The text below is kept as asked.

The keyword list in the design doc spells every double vav as two separate letters:
וועקסל (`switch`), וואַרטן (`await`), וואַרפֿן (`throw`), פּריוואַט (`private`). The design doc
also says the ligatures װ ױ ײ are allowed letters and single keys on the Yiddish – QWERTY layout.
To Swift, װ (one character) and וו (two) are different names, so each word needs exactly one
official spelling, and `gikh fmt` rewrites the other into it.

The keyword suggestions drafted since then made this visible: the translator kept double vav as
two letters, to match your list, but wrote double yud as the ligature ײ. So the lexicon now
mixes the two conventions.

- **Option 1: two letters everywhere** (וו, יי, וי). Matches your keyword list as written.
  Typing either form works, because `fmt` rewrites the ligature to two letters.
- **Option 2: ligatures everywhere** (װ, ײ, ױ). Closer to YIVO practice. Your 29 canonical
  keywords would be respelled (5 of them contain וו).
- **Option 3: decide per word.** Most freedom, hardest to remember.

**Default in use:** each word is spelled as its entry was written (your list: two vavs; the
drafted keywords: ײ for double yud, וו for double vav), with the other spelling recorded as a
variant. **Cost of changing later:** small. It is a respelling of lexicon entries, and every
`.gikh` file is regenerated or passed through `fmt`.

### A2. How much pointing do the canonical keywords keep? (answered: full YIVO pointing, as the keyboard types it, D-0142)

**Answered on 2026-12-06: full YIVO pointing, limited to and stored as what the Yiddish – QWERTY keyboard types (D-0142; the work is task 0187).** This reverses the design's spelling rule 1. The text below is kept as asked.

The design says: "Pointing is required only where Yiddish needs it for precision… Where a point is
not needed, the official spelling omits it." Your keyword list is fully pointed in the YIVO
manner: פֿונקציע, פֿאַר, אַנדערש, לאָז, טאָן, כאַפּן, אַסינכראָן, פּראָטאָקאָל. The design doc
itself calls the list "canonical, pending a review of its spelling under the v5 orthography".

The question is where "needed for precision" stops. For example:

| Word | As listed | Minimal reading |
|---|---|---|
| `let` | לאָז | לאז |
| `func` | פֿונקציע | פונקציע |
| `for` | פֿאַר | פאר |
| `private` | פּריוואַט | פריוואט |

- **Option 1: keep full YIVO pointing** as listed. Familiar to readers of standard Yiddish;
  more keystrokes (though each pointed letter is one key).
- **Option 2: point only to tell words apart** (for example פּ versus פֿ where both readings
  exist). Fewer marks; needs a per-word ruling.
- **Option 3: no pointing in keywords.**

**Default in use:** exactly as your list spells them, and the drafted suggestions follow the
same full-pointing style so the lexicon is consistent. **Cost of changing later:** small, as A1.

### A3. ביבליאָטעק or ביבליאטעק? And does the library have an English name? (answered: the Yiddish name goes; English `bibliotek` where one is needed, D-0143)

**Answered on 2026-12-09: the name is removed wherever it can be, and where a name is needed it is the English `bibliotek` (D-0143; task 0188; noted only, not carried out).** The text below is kept as asked.

You approved the library name pointed, **ביבליאָטעק** (over ביבליאָטעקן). Everywhere else the
design doc writes it unpointed, ביבליאטעק, including as the umbrella module's name. One of them
has to be the official spelling.

Separately: in Mode A (English), what is this library called? It has no Apple original to map
back to. If English code says `import ביבליאטעק`, it is the one Yiddish word in an English file;
if it has an English name (say `Bibliotek` or `GikhLibrary`), the lexicon needs that entry.

**Default in use:** pointed, as approved, with no English name (the entry is Yiddish-only).
**Cost of changing later:** small now; it grows once ביבליאטעק's modules exist (W07).

### A4. Words that end in a p-sound or an f-sound (settled by D-0142 unless you object: option 1, the only form the keyboard types)

**Settled by D-0142 unless you object: option 1, the only form the keyboard types, 2026-12-09 (D-0144).** The text below is kept as asked.

Spelling rule 3 says the last letter of each word takes its final form, including before a maqaf.
That is clear for ך ם ן ץ. For פ it collides with standard spelling:

- A final **f** is written ף (שיף). Is it written with rafe, ףֿ? The design's allowed pointed
  letters include פֿ but no pointed final form.
- A final **p** is written with the *non-final* letter and a dagesh: קאָפּ, not קאָף. ףּ is not
  in the allowed set either.

So the rule "always a final form" cannot be applied to a word ending in פּ without either
breaking standard spelling or leaving the allowed letters.

- **Option 1 (default):** final forms apply only to bare letters. A pointed last letter is left
  as it is: קאָפּ stays קאָפּ; a final f is plain ף.
- **Option 2:** final f keeps its rafe, ףֿ (add it to the allowed letters).
- **Option 3:** something else you prefer.

**Cost of changing later:** small; it is one function and a handful of tests (changed through
the reviewed lock-change process).

### A5. Acronyms: does the last letter take a final form? (answered: final by default; an entry may be canonically non-final; normalizing switches both ways)

**Answered: final by default; an entry may be canonically non-final; normalizing switches both ways, 2026-12-09 (D-0144).** The text below is kept as asked.

The suggested pattern writes an acronym in Hebrew letters with a gershayim before the last letter:
`URL` → ור״ל. When the last letter has a final form, Hebrew-script practice goes both ways:
רמב״ם (final mem) but ק״מ for kilometre (non-final).

**Default in use:** the mechanical rule: the last letter takes its final form (as רמב״ם).
Each acronym is still your own decision, so this only sets what agents suggest.

### A6. One English word that is a compound in Yiddish (answered: a compound with a maqaf may stand for one English word; `fallthrough` is דורך־פֿאַלן)

**Answered: a compound with a maqaf may stand for one English word; `fallthrough` is דורך־פֿאַלן, 2026-12-09 (D-0144).** The text below is kept as asked.

Some English words are most naturally two words in Yiddish. The maqaf already means "camelCase
boundary", so if `fallthrough` were דורך־פֿאַלן, it would read back as `fallThrough` and the
round trip to English would break.

**Default in use:** one English word is always one Yiddish word with no maqaf (דורכפֿאַלן).
The alternative is a second joiner character for "compound inside one English word", which the
design doc has not got.

### A7. יסוד as the Yiddish for the English word "Foundation" (answered: yes, יסוד is `foundation` in every use)

**Answered: yes, יסוד is `foundation` in every use, 2026-12-09 (D-0144).** The text below is kept as asked.

You approved **יסוד** for the Foundation wrapper module. For `import Foundation` to become
`אימפּאָרט ״יסוד` and back, the lexicon needs an ordinary word entry: English `foundation` ↔
Yiddish יסוד (capitalized `Foundation` then gets the ״ automatically). An agent added
`english: foundation` to that canonical entry; you approved the word for the module, not
necessarily as the translation of the English word in general (so `foundationDate` would become
יסוד־דאַטע).

**Default in use:** yes, as described. Confirm or correct (task 0031).

### A8. Other invisible characters inside names (answered: forbidden in names; delete or refuse is question E1)

**Answered: forbidden in names; delete or refuse is question E1, 2026-12-09 (D-0144).** The text below is kept as asked.

The design forbids invisible format characters in names and lists three ranges. Three more
characters outside those ranges have the same effect: U+061C (Arabic letter mark, a bidi
control), U+00AD (soft hyphen) and U+FEFF. A name containing one looks identical to the name
without it, and Swift treats them as two different names.

**Default in use:** the lexer already rejects all of them in code; the plan (task 0026) is to
reject them in every name everywhere. Say if you want only the ranges the design lists.

### B2. A literal `/(` inside a string (answered: option 2)

**Answered: option 2, 2026-12-09 (D-0144).** The text below is kept as asked.

Interpolation is flipped: Mode B writes `"/(נאמען)"` for Swift's `"\(name)"`. The design also
says "the text inside string literals … is never changed". Then a string whose text really
contains the two characters `/(` — a URL fragment, a date format, a file path — cannot be written
in Mode B: it would be read as an interpolation.

- **Option 1 (default): string text is never changed; a literal `/(` must be written with an
  escape** (`\u{2F}(`). Importing English code with such a string rewrites it that way, so the
  round trip back gives the escaped form, not the original bytes.
- **Option 2: in Mode B, `\(` means a literal `/(`** (the mirror image of Swift). Every round
  trip is exact, but string text then differs between modes, which contradicts the sentence
  quoted above.

Rare in practice. No locked test depends on it yet.

### B3. Which words count as "all Swift keywords"? (answered: not keywords; treated as what they are)

**Answered: not keywords; treated as what they are, 2026-12-09 (D-0144).** The text below is kept as asked.

The design says all Swift keywords are translated, with no exceptions. The working list has 114
spellings: every declaration, statement, expression and pattern keyword, the contextual ones,
`true`/`false`/`nil`, `self`/`Self`/`Any`, and the `#if` family.

Left out of the *keyword* table and sent to the macros-and-selectors dictionary instead:

- `_` (not a word),
- `#file`, `#line`, `#function` and their relatives (in Swift 6 these are macros),
- **attribute names**: `@escaping`, `@MainActor`, `@available`, `@objc`… The design doc lists
  `@main` with the macros and never says where attributes are translated.

**Default in use:** as above; attributes get Yiddish names through dictionary 5 when it is built
(W07). Say if you want attributes treated as keywords instead.

### B4. Compound keywords: built from words, or their own words? (answered by A6: no separate question)

**Answered by A6: no separate question, 2026-12-09 (D-0144).** The text below is kept as asked.

`willSet`, `didSet`, `fileprivate`, `associatedtype`, `Self`, `Any` are compounds or capitalized
forms. The lexicon holds single lower-case words.

- **Option 1 (default): build them with the ordinary casing rules**: `willSet` is the word for
  `will`, a maqaf, the word for `set`; `Self` is ״ plus the word for `self`. Nothing new in the
  lexicon, and it stays consistent with how names are formed.
- **Option 2: give some of them their own single word** (the translator proposes פֿאַרן־שטעלן
  and נאָכן־שטעלן for `willSet` and `didSet`, "before setting" and "after setting", which read
  better than a literal will-set).

Option 2 needs a small lexicon extension (an entry whose English is a compound). Tell me which
keywords, if any, deserve it.

### B5. A name that shares its Yiddish word with a reserved keyword (answered: option 2, a reserved keyword's word is used for nothing else)

**Answered: option 2, a reserved keyword's word is used for nothing else, 2026-12-09 (D-0144).** The text below is kept as asked.

One Yiddish word may serve several English words. If an API word shares its Yiddish word with a
*reserved* keyword — say `repeat` (keyword) and `again` both became נאָכאַמאָל — then a variable
named `again` would be the keyword's word in Mode B, and would have to be written in backticks,
exactly as English Swift requires for a variable named `repeat`.

- **Option 1 (default): allow the sharing; the lexicon check reports it; such names need
  backticks.**
- **Option 2: forbid it**: a reserved keyword's Yiddish word may not be used for any other
  English word. Stricter lexicon, no backtick surprises.

### B6. May suggested words appear in the compiled keyword table? (default stands; you were not sure what is asked: may unapproved words be used in builds until you approve words)

**Default stands; you were not sure what is asked: may unapproved words be used in builds until you approve words, 2026-12-09 (D-0144).** The text below is kept as asked.

The design says the keyword table is "generated from the canonical lexicon". Only 29 of the 114
keywords are canonical. If the table used canonical words only, the other 85 keywords would stay
English in Mode B, which breaks the 100%-Yiddish rule; the handover says never to block on
translations.

**Default in use:** canonical first, suggested where there is no canonical word; every row
records which tier it came from, so a report can list what is still only suggested.

### B7. Code that refers to a fallback member by its Yiddish name (answered: fine as it is)

**Answered: fine as it is, 2026-12-09 (D-0144).** The text below is kept as asked.

B→C writes `body` only where a type that conforms to `View` *declares* it (`var גוף` → `var body`).
Code elsewhere that says `x.גוף` stays Yiddish and does not compile, because B→C cannot know
`x`'s type. **Default in use:** accepted for now; to be fixed with the compiler index (W06) or
in W11 (tasks 0059, 0060). **Cost of changing later:** none; it only gets better.

### B8. What the column in `<file>.gikh:N:M` counts (answered: fine as it is)

**Answered: fine as it is, 2026-12-09 (D-0144).** The text below is kept as asked.

**Default in use:** Unicode scalars, counting the invisible markers at the start of each line,
so the first visible character of a line is column 3. Every Gikh position already counts this
way. **Options:** visible characters only; UTF-16 units (what some editors count).
**Cost of changing later:** low (one function and its tests).

### B9. A project file `gikh-fallbacks.yaml` (answered: fine as it is)

**Answered: fine as it is, 2026-12-09 (D-0144).** The text below is kept as asked.

The design doc does not mention it. A project can list its own fallbacks there (for its own
ביבליאטעק extensions); the test fixtures need it before W07 exists. It has an English name, like
`Package.swift`. **Default in use:** keep it. **Cost of changing later:** low.

### B10. Bidi markers typed inside string text (answered: fine as it is)

**Answered: fine as it is, 2026-12-09 (D-0144).** The text below is kept as asked.

The design says Mode C has no markers and also that string text is never touched. **Default in
use:** a marker inside a string, comment or regex is part of the text and stays in Mode C.
**Cost of changing later:** low.

### B11. `gikh compile` and library modules before W07 (answered: fine as it is)

**Answered: fine as it is, 2026-12-09 (D-0144).** The text below is kept as asked.

**Default in use:** the caller passes module flags after `--`; from W07 ביבליאטעק is linked
automatically. **Cost of changing later:** none.

### B12. `@main` and other attributes (answered: fine as it is)

**Answered: fine as it is, 2026-12-09 (D-0144).** The text below is kept as asked.

The design lists `@main` both as a fallback and under dictionary 5. **Default in use:** W04 does
not translate attributes; W07's dictionary 5 owns them. The W04 SwiftUI fixture starts through a
forwarder for `App.main()`. **Cost of changing later:** low.

### B13. A placeholder Swift file in SwiftPM packages, to silence one build warning (answered: fine as it is)

**Answered: fine as it is, 2026-12-09 (D-0144).** The text below is kept as asked.

`swift build` prints `warning: no rule to process file '…/main.gikh'` for every `.gikh` package.
With this toolchain the only way to remove it is to commit a comment-only `.swift` file beside
the `.gikh` file (`evidence/W04/0018-warning-investigation.md`). Xcode projects do not have the
problem: one target setting removes the warning, and all five example apps are Xcode projects.
**Default in use:** no placeholder; SwiftPM packages keep this one warning, and the check allows
exactly it (D-0031). **Cost of changing later:** low (one file per package, and the W01 spike
contract that says a package holds no `.swift` file).

### I4. Should the example apps lay out right to left? (answered: yes, D-0079)

**Answered by the user on 2026-11-30: yes.** The original entry follows.

The English originals, launched on 2026-11-30, show Yiddish text in a left-to-right window: the
sidebar on the left, titles at the left edge (`evidence/W09/*/mode-a/launch.png`). macOS chooses
the layout direction from the user's language, and the machine runs in English. **Tentative
answer:** leave the apps as they are (they follow the system, as any app does, and would lay out
right to left for a user whose system language is Yiddish or Hebrew); the screenshots are taken in
the machine's setting. The alternative is to force a right-to-left layout in each app
(`.environment(\.layoutDirection, .rightToLeft)`), which is one line per app in the originals.
