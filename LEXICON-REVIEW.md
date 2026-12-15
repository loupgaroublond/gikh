# Lexicon review

Everything that asks about a word, a spelling of a particular term or a translated string, kept
apart from [`QUESTIONS.md`](QUESTIONS.md) since 2026-12-14 at the user's request. Nothing here
blocks the work: every word is in use as a suggestion until you approve or change it, and only
you put words into `lexicon/canonical.yaml`.

Already ruled: ligatures (D-0141), YIVO pointing (D-0142), `guard` is היתר (D-0145), the 18
compound-keyword words accepted (C3, D-0148), הפֿקר for `unowned` liked. Owed to you: more
candidates for `default` and `init` (task 0190).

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

### H1. The translations themselves

Button and menu text, titles, messages, the CLI's help and output, and the sample data shown on
screen (recipes, book titles, city names). **Default in use:** the drafts. **Cost of changing
later:** a string can be changed in the English original and the app converted again; nothing
else depends on it.

### H5. `לעקסיקאן.yaml` or `לעקסיקאָן.yaml`

The project dictionary's file name is unpointed in the design doc, while the lexicon would
point the word. **Default in use:** unpointed, as the design doc writes it.

### D3. Words for the module names

The wrapper modules are named after the frameworks (`״גיך־ו״י` for SwiftUI, a name for
CoreGraphics, and so on), so their words (`core`, `graphics`, `observation`, `kit`, `uniform`,
`identifiers`, `parser`, …) must be in the lexicon. **Default in use:** the drafted suggestions.
Also yours: one Yiddish module per Apple framework, or fewer and larger ones? **Default in
use:** one per framework the examples use.
