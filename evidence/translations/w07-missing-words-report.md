# Words missing from ביבליאָטעק (W07): drafts for the user's review

Scratch lexicon: `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/translate-w07/lexicon/` (a copy of the
main checkout's `lexicon/`). Only `suggested.yaml` and `candidates.yaml` changed there: a new
section "Words missing from the generated library" is appended to each, the same way the earlier
sections were added. Both files still begin with their earlier content, byte for byte.
`canonical.yaml` is identical to the main checkout's. No keyword entry was added. Nothing in the
main checkout was edited, and nothing under `bibliotek/`, `Sources/`, `Tests/` or `scripts/` was touched. These words are
suggestions; none of them is approved. Generator: `gen.py`, with one line per word in `data.txt`.

## Where the words come from

1. `gikh bridge --missing-words`, run once on the main checkout (2 min 28 s, exit 0). It printed **46
   lines**, saved as `missing-words.txt`. None of the lines has a `senses:` column, so no word is
   used in two senses by different symbols.
2. The apps' compile errors (`evidence/W07/0108-implementation-report.md` §5, class "missing
   wrapper", 74 errors) need no word beyond those 46. I matched each error to its symbol:
   - `split` → `split(maxSplits:omittingEmptySubsequences:whereSeparator:)`: **splits, omitting,
     subsequences**;
   - `replacing` → `replacing(_:with:maxReplacements:)`: **replacements**;
   - `replaceItemAt` → `replaceItemAt(_:withItemAt:backupItemName:options:)`: **backup**;
   - `stroke`, `strokeBorder` and `clipped` → their `antialiased:` forms: **antialiased**;
   - `Font.system(size:weight:design:)`: **design**;
   - `contentShape(_:eoFill:)`: **eo**;
   - `LongPressGesture(minimumDuration:maximumDistance:)`: **maximum**;
   - `.tag(_:includeOptional:)` (all the "no member עטיקעט" errors): **include**;
   - `.task(name:priority:…)`: **priority**;
   - `CommandConfiguration(…)` (TextTool:5 and the command types): **usage, display, subcommand,
     names, aliases**;
   - `Argument(parsing:help:completion:)` and `Option(name:parsing:help:completion:)` (the
     "extra argument הילף" errors): **parsing**;
   - `.customLong(_:withSingleDash:)`: **single**;
   - `AxisMarks(preset:…)` and `.stride(by:count:roundLowerBound:…)`: **preset, bound**;
   - `AxisValueLabel(…)`: **multi, collision, orientation**;
   - `.position(by:axis:span:)` (the "member שפּאַן" errors): **span**;
   - `SectorMark(angle:innerRadius:outerRadius:angularInset:)`: **outer**;
   - `ModelContainer(for:migrationPlan:configurations:)`: **migration, plan**;
   - `Query(filter:sort:transaction:)`: **transaction**;
   - `SortDescriptor(_:comparator:)`: **comparator**.

   Some errors involve symbols that are selected and whose words all have entries, for example
   `Date(_:strategy:)` and `PlottableValue.value(_:_:unit:calendar:)`. Missing words do not
   cause them, so they are not part of this job.

## Coverage

| | Words |
|---|---|
| Reported missing | 46 |
| Now covered by `suggested` | **46** (each also has a `candidates` entry with origin, register, etymology and alternatives) |
| Only in `candidates` | 0 |
| Left open | 0 |
| Confidence | 26 high, 16 medium, 4 low (preset, wrapping, miter, eo) |

I ran `gikh bridge --missing-words` again with the scratch lexicon. I used a scratch root whose
`lexicon` links to the scratch lexicon and whose `bibliotek` links read-only to the main one. It printed
**0 lines**.

## Every word

| English | Part of speech and sense in the API | Yiddish | Tier | Justification | Confidence | Symbols that need it |
|---|---|---|---|---|---|---|
| parsing | Noun: the parsing strategy of an argument (`Argument(parsing:)`, `Option(parsing:)`). | צעגלידערונג | suggested (+ candidates) | Same root as the suggested parse צעגלידערן; -ונג noun as for formatting, encoding. Alternatives in candidates: פּאַרסירונג. | high | ArgumentParser.Argument init(parsing:help:completion:); ArgumentParser.Option init(name:parsing:help:completion:) |
| usage | Noun: the usage line of a command's help (`CommandConfiguration(usage:)`). | באַניץ | suggested (+ candidates) | The plain noun for 'use'; the verb ניצן is already in `uses` ניצט. Alternatives in candidates: ניצונג,  אָנווענדונג. | medium | ArgumentParser.CommandConfiguration init(commandName:abstract:usage:discussion:version:shouldDisplay:subcommands:groupedSubcommands:defaultSubcommand:helpNames:aliases:) |
| display | Verb: whether a command is displayed in help (`shouldDisplay`). | פֿאָרווײַזן | suggested (+ candidates) | ווײַזן is show and געוויזן is displayed; פֿאָרווײַזן is the verb 'to display, exhibit'. Alternatives in candidates: אַרויסווײַזן,  אויסשטעלן. | medium | ArgumentParser.CommandConfiguration init(commandName:abstract:usage:discussion:version:shouldDisplay:subcommands:groupedSubcommands:defaultSubcommand:helpNames:aliases:) |
| subcommand | Noun: a subcommand (`defaultSubcommand`, `groupedSubcommands`). | אונטערבאַפֿעל | suggested (+ candidates) | Singular of the existing subcommands entry. | high | ArgumentParser.CommandConfiguration init(commandName:abstract:usage:discussion:version:shouldDisplay:subcommands:groupedSubcommands:defaultSubcommand:helpNames:aliases:) |
| names | Noun plural: names (`helpNames`). | נעמען | suggested (+ candidates) | The standard plural of the suggested name נאָמען. | high | ArgumentParser.CommandConfiguration init(commandName:abstract:usage:discussion:version:shouldDisplay:subcommands:groupedSubcommands:defaultSubcommand:helpNames:aliases:) |
| aliases | Noun plural: other names of a command (`aliases:`). | צונעמען | suggested (+ candidates) | Parallel to names נעמען; צונאָמען is the everyday 'by-name, alias'. Alternatives in candidates: פּסעוודאָנימען,  אַליאַסן. | medium | ArgumentParser.CommandConfiguration init(commandName:abstract:usage:discussion:version:shouldDisplay:subcommands:groupedSubcommands:defaultSubcommand:helpNames:aliases:) |
| single | Adjective: single (`withSingleDash`). | אײנציק | suggested (+ candidates) | The standard word; unique is the different אײנציקאַרטיק. Alternatives in candidates: אײנצלנע. | high | ArgumentParser.NameSpecification customLong(_:withSingleDash:) |
| bound | Noun: a range bound (`roundLowerBound`, `roundUpperBound`). | גרענעץ | suggested (+ candidates) | Singular of the existing bounds entry, so lowerBound = נידעריקער־גרענעץ. | high | Charts.AxisMarkValues stride(by:count:roundLowerBound:roundUpperBound:calendar:) |
| preset | Noun: a ready-made configuration (`AxisMarks(preset:)`). | פֿאָרויסשטעלונג | suggested (+ candidates) | No established Yiddish term; built like the suggested preview פֿאָרויסבליק. Alternatives in candidates: פֿאַרבאַשטימונג,  פּרעסעט. | low | Charts.AxisMarks init(preset:position:values:content:); Charts.AxisMarks init(preset:position:values:stroke:) |
| multi | Prefix word: multi (`multiLabelAlignment`). | פֿיל | suggested (+ candidates) | Yiddish forms multi- compounds with פֿיל-; standalone it reads 'many'. Alternatives in candidates: מער,  מולטי. | medium | Charts.AxisValueLabel init(centered:anchor:multiLabelAlignment:collisionResolution:offsetsMarks:orientation:horizontalSpacing:verticalSpacing:); Charts.AxisValueLabel init(centered:anchor:multiLabelAlignment:collisionResolution:offsetsMarks:orientation:horizontalSpacing:verticalSpacing:content:) (+1 more) |
| collision | Noun: label collision (`collisionResolution`). | צונויפֿשטויס | suggested (+ candidates) | The standard word for a collision. Alternatives in candidates: קאָליזיע. | high | Charts.AxisValueLabel init(centered:anchor:multiLabelAlignment:collisionResolution:offsetsMarks:orientation:horizontalSpacing:verticalSpacing:); Charts.AxisValueLabel init(centered:anchor:multiLabelAlignment:collisionResolution:offsetsMarks:orientation:horizontalSpacing:verticalSpacing:content:) (+1 more) |
| orientation | Noun: label orientation (`orientation:`). | אָריענטאַציע | suggested (+ candidates) | The internationalism, as the lexicon does for technical nouns (אָריענטאַציע like ספּעציפֿיקאַציע). | high | Charts.AxisValueLabel init(centered:anchor:multiLabelAlignment:collisionResolution:offsetsMarks:orientation:horizontalSpacing:verticalSpacing:); Charts.AxisValueLabel init(centered:anchor:multiLabelAlignment:collisionResolution:offsetsMarks:orientation:horizontalSpacing:verticalSpacing:content:) (+1 more) |
| span | Noun: how far a mark spans (`position(by:axis:span:)`). | פֿאַרנעם | suggested (+ candidates) | שפּאַן is already the suggested stride, so span takes פֿאַרנעם (offered earlier as an alternative for range). Alternatives in candidates: אויסשפּרייט. | medium | Charts.ChartContent position(by:axis:span:) |
| outer | Adjective: outer (`outerRadius`). | אויסנווײניק | suggested (+ candidates) | The exact counterpart of inner. Alternatives in candidates: דרויסנדיק. | high | Charts.SectorMark init(angle:innerRadius:outerRadius:angularInset:) |
| wrapping | Participle: wrapping round a calendar unit without carrying (`wrappingComponents`). | אַרומדרײענדיק | suggested (+ candidates) | Here wrap means cycle round, not package; wrapped (`wrappedValue`) is the different אײַנגעוויקלט. Alternatives in candidates: אַרומגײענדיק. | low | Foundation.Calendar date(byAdding:value:to:wrappingComponents:) |
| user | Noun: user (`userInfo`). | באַניצער | suggested (+ candidates) | Standard; also the word the design and format docs illustrate with. Alternatives in candidates: ניצער. | high | Foundation.CocoaError init(_:userInfo:) |
| era | Noun: calendar era (`era:`). | תּקופֿה | suggested (+ candidates) | The standard Yiddish word for an era. Alternatives in candidates: עפּאָכע. | high | Foundation.DateComponents init(calendar:timeZone:era:year:month:day:hour:minute:second:nanosecond:weekday:weekdayOrdinal:quarter:weekOfMonth:weekOfYear:yearForWeekOfYear:) |
| nanosecond | Noun: nanosecond (`nanosecond:`). | נאַנאָסעקונדע | suggested (+ candidates) | Built on the existing second. | high | Foundation.DateComponents init(calendar:timeZone:era:year:month:day:hour:minute:second:nanosecond:weekday:weekdayOrdinal:quarter:weekOfMonth:weekOfYear:yearForWeekOfYear:) |
| weekday | Noun: day of the week as a number (`weekday:`, `weekdayOrdinal`). | וואָכנטאָג | suggested (+ candidates) | Built from the existing week and day. In Yiddish usage וואָכנטאָג also means 'working day' as against Shabbos; the API means any day of the week. Alternatives in candidates: וואָכטאָג. | medium | Foundation.DateComponents init(calendar:timeZone:era:year:month:day:hour:minute:second:nanosecond:weekday:weekdayOrdinal:quarter:weekOfMonth:weekOfYear:yearForWeekOfYear:) |
| ordinal | Noun/adjective: ordinal (`weekdayOrdinal`). | אָרדינאַל | suggested (+ candidates) | The grammar term; סדרצאָל is a native alternative. Alternatives in candidates: סדרצאָל. | medium | Foundation.DateComponents init(calendar:timeZone:era:year:month:day:hour:minute:second:nanosecond:weekday:weekdayOrdinal:quarter:weekOfMonth:weekOfYear:yearForWeekOfYear:) |
| quarter | Noun: quarter of a year (`quarter:`). | פֿערטל | suggested (+ candidates) | Standard; קוואַרטאַל is the business-quarter loan. Alternatives in candidates: קוואַרטאַל. | high | Foundation.DateComponents init(calendar:timeZone:era:year:month:day:hour:minute:second:nanosecond:weekday:weekdayOrdinal:quarter:weekOfMonth:weekOfYear:yearForWeekOfYear:) |
| backup | Noun: backup copy (`backupItemName`). | זאַפּאַס | suggested (+ candidates) | 'a spare' fits a backup item; there is no established Yiddish computing term. Alternatives in candidates: רעזערוו,  רעזערווקאָפּיע. | medium | Foundation.FileManager replaceItemAt(_:withItemAt:backupItemName:options:) |
| comparator | Noun: comparison function (`SortDescriptor(_:comparator:)`). | פֿאַרגלײַכער | suggested (+ candidates) | Agent noun of the suggested compare, the same pattern as the lexicon's formatter and decoder. | high | Foundation.SortDescriptor init(_:comparator:) |
| coding | Participle used as an adjective: coding (`CodingKey`). | קאָדירנדיק | suggested (+ candidates) | קאָדירן (encode) and קאָדירונג (encoding) are taken; -ing used before a noun is -נדיק, as in the earlier draft. Alternatives in candidates: קאָדיר. | medium | Swift CodingKey |
| splits | Noun plural: number of splits (`maxSplits`). | צעשפּאַלטונגען | suggested (+ candidates) | Noun plural of the suggested split. Alternatives in candidates: שפּאַלטן. | medium | Swift.Collection split(maxSplits:omittingEmptySubsequences:whereSeparator:) |
| omitting | Participle: omitting (`omittingEmptySubsequences`). | אויסלאָזנדיק | suggested (+ candidates) | Same verb as the existing omitted. | high | Swift.Collection split(maxSplits:omittingEmptySubsequences:whereSeparator:) |
| subsequences | Noun plural: subsequences. | אונטערסדרות | suggested (+ candidates) | Built like substring אונטערשטריקל. | high | Swift.Collection split(maxSplits:omittingEmptySubsequences:whereSeparator:) |
| replacements | Noun plural: replacements (`maxReplacements`). | פֿאַרבײַטונגען | suggested (+ candidates) | Plural of an existing entry. | high | Swift.RangeReplaceableCollection replacing(_:with:maxReplacements:) |
| cloud | Noun: cloud (`cloudKitDatabase`). | וואָלקן | suggested (+ candidates) | Standard word; the computing sense is a calque as in English. | high | SwiftData.ModelConfiguration init(_:schema:isStoredInMemoryOnly:allowsSave:groupContainer:cloudKitDatabase:) |
| database | Noun: database (`cloudKitDatabase`). | דאַטנבאַזע | suggested (+ candidates) | Built on the suggested data דאַטן. Alternatives in candidates: דאַטנבאַנק. | high | SwiftData.ModelConfiguration init(_:schema:isStoredInMemoryOnly:allowsSave:groupContainer:cloudKitDatabase:) |
| migration | Noun: schema migration (`migrationPlan`). | מיגראַציע | suggested (+ candidates) | The internationalism. | high | SwiftData.ModelContainer init(for:migrationPlan:configurations:) |
| plan | Noun: plan (`migrationPlan`). | פּלאַן | suggested (+ candidates) | The everyday noun; a verb 'to plan' (פּלאַנירן) would be its own entry. | high | SwiftData.ModelContainer init(for:migrationPlan:configurations:) |
| transaction | Noun: transaction (`Query(filter:sort:transaction:)`). | טראַנזאַקציע | suggested (+ candidates) | The internationalism. | high | SwiftData.Query init(filter:sort:transaction:) |
| blend | Noun: blending of one animation into the next (`blendDuration`). | פֿאַרמישונג | suggested (+ candidates) | The suggested shuffle is מישן; the noun of פֿאַרמישן is 'mixture, blend'. Alternatives in candidates: צונויפֿפֿליסונג. | medium | SwiftUI.Animation spring(duration:bounce:blendDuration:) |
| coordinate | Noun: coordinate (`coordinateSpace`). | קאָאָרדינאַט | suggested (+ candidates) | The mathematical noun; a verb sense (קאָאָרדינירן) would be a second entry. | high | SwiftUI.DragGesture init(minimumDistance:coordinateSpace:); SwiftUI.SpatialTapGesture init(count:coordinateSpace:) |
| design | Noun: the design of a typeface: default, serif, rounded, monospaced (`Font.system(size:weight:design:)`). | פֿאַסאָן | suggested (+ candidates) | Not 'design' as planning: the API means the cut of the letters, which פֿאַסאָן names well. A design (plan) sense would need its own entry. Alternatives in candidates: דיזײַן,  צוגעשניט. | medium | SwiftUI.Font system(size:weight:design:) |
| antialiased | Participle: drawn with antialiasing (`stroke(_:lineWidth:antialiased:)`, `strokeBorder`, `clipped(antialiased:)`). | אַנטיאַליאַסירט | suggested (+ candidates) | Technical internationalism, as the lexicon keeps for technical terms; the native option is a coinage. Alternatives in candidates: אָפּגעגלעט. | medium | SwiftUI.InsettableShape strokeBorder(_:lineWidth:antialiased:); SwiftUI.Shape stroke(_:lineWidth:antialiased:) (+2 more) |
| maximum | Adjective: maximum (`maximumDistance`). | מאַקסימאַל | suggested (+ candidates) | מאַקסימום is the suggested max; the adjective form fits `maximumDistance`. Note: the suggested minimum is מינדסטער, not מינימאַל (question below). Alternatives in candidates: מערסטער. | medium | SwiftUI.LongPressGesture init(minimumDuration:maximumDistance:) |
| delta | Noun: a change in value (`minimumScaleDelta`). | דעלטאַ | suggested (+ candidates) | The mathematical term. Alternatives in candidates: ענדערונג. | high | SwiftUI.MagnifyGesture init(minimumScaleDelta:) |
| join | Noun: how two line segments meet (`lineJoin`). | געלענק | suggested (+ candidates) | lineJoin is the joint between segments; פֿאַרבינדונג is already connection. A verb sense 'to join' would be its own entry. Alternatives in candidates: שטויס. | medium | SwiftUI.StrokeStyle init(lineWidth:lineCap:lineJoin:miterLimit:dash:dashPhase:) |
| miter | Noun: a mitred corner (`miterLimit`). | מיטרע | suggested (+ candidates) | No Yiddish carpentry term is known to me; the loan is kept as for other technical terms. Spelled מיטרע, not מיטער, which is one letter from the canonical guard היטער. Alternatives in candidates: מיטער,  שרעגשניט. | low | SwiftUI.StrokeStyle init(lineWidth:lineCap:lineJoin:miterLimit:dash:dashPhase:) |
| edges | Noun plural: edges (`ignoresSafeAreaEdges`). | קאַנטן | suggested (+ candidates) | Plural of an existing entry. | high | SwiftUI.View background(_:ignoresSafeAreaEdges:) |
| eo | Abbreviation: even-odd (`contentShape(_:eoFill:)`). | גראָדאומגראָד | suggested (+ candidates) | eo abbreviates even-odd; the Yiddish spells it out in one word. Alternatives in candidates: עאָ. | low | SwiftUI.View contentShape(_:eoFill:) |
| modifiers | Noun plural: modifier keys (`keyboardShortcut(_:modifiers:)`). | מאָדיפֿיקאַטאָרן | suggested (+ candidates) | Plural of an existing entry. | high | SwiftUI.View keyboardShortcut(_:modifiers:) |
| include | Verb: include (`tag(_:includeOptional:)`). | אַרײַנרעכענען | suggested (+ candidates) | Same verb as the existing including. | high | SwiftUI.View tag(_:includeOptional:) |
| priority | Noun: task priority (`task(name:priority:...)`). | פֿאָרצוג | suggested (+ candidates) | פּריאָריטעט, the loan, is already the keyword `precedence` word, and a wrapper may not use a keyword's word (D-0056 item 10). Alternatives in candidates: בכורה,  וויכטיקייט. | medium | SwiftUI.View task(name:priority:file:line:_:) |

## Checks on the new words

- **Keyword words (D-0056 item 10, D-0045):** I checked each new word and its recorded variants against all 165
  spellings of keyword entries (their `yiddish` and `variants`, canonical and suggested). None matches. The obvious
  loan for `priority`, פּריאָריטעט, *is* the keyword word of `precedence`, so priority takes פֿאָרצוג.
- **Near-collisions** (unpointed, one letter from a keyword word; legal, but visible):
  `multi` פֿיל ~ `case` פֿאַל, `lazy` פֿויל. I respelled `miter` מיטרע to avoid מיטער ~ `guard`
  היטער.
- **No shared words:** no Yiddish word is used by two different English words across canonical +
  suggested, and none of the 46 English words already had an entry. No variant clashes, and no
  variant had to be dropped.
- **Characters:** every word is in stored form (NFD) and uses only the sixteen allowed pointed
  letters. Final forms are correct, there is no maqaf, and no lower-case word contains ״.

## Questions for the user

1. **`span` vs `stride`.** The earlier suggestion gave `stride` שפּאַן, and `spans` (the viewer)
   שפּאַנען, its plural. `span` now takes פֿאַרנעם, so `span`/`spans` no longer match. Should
   `spans` become פֿאַרנעמען, or should `span` take שפּאַן and `stride` something else
   (טראָט is `step`)?
2. **`maximum` מאַקסימאַל vs `minimum` מינדסטער.** These two do not match (`min`/`max` are מינימום/מאַקסימום).
   Should both be adjectives, מינימאַל/מאַקסימאַל, or both superlatives, מינדסטער/מערסטער?
3. **`priority` פֿאָרצוג.** Or should `precedence` give up פּריאָריטעט, so that priority can have it?
4. **`design` פֿאַסאָן.** This translates the typeface sense only. A later "design" meaning plan or layout would need a
   second sense.
5. **`weekday` וואָכנטאָג.** In usage this also means 'working day, not Shabbos'. Is that acceptable, or is the neutral
   וואָכטאָג better?
6. **The low-confidence words:** `preset` פֿאָרויסשטעלונג (a coinage), `wrapping` אַרומדרײענדיק
   ('going round'), `miter` מיטרע (a loan), and `eo` גראָדאומגראָד ('even-odd' spelled out).

## Validation

```
$ cd /Users/yankee/Documents/Projects/gikh && NO_COLOR=1 .build/debug/gikh lexicon --check /Users/yankee/.claude/jobs/7b2fa5e1/tmp/translate-w07/lexicon
/Users/yankee/.claude/jobs/7b2fa5e1/tmp/translate-w07/lexicon: 1008 entries, 1064 candidates, no conflicts
exit 0
$ cd translate-w07/root && gikh lexicon --keyword-table lexicon
keyword table: 115 rows (32 canonical, 83 suggested) of 115 keywords, 0 issues
  (byte-identical to Sources/GikhCore/Generated/CompiledKeywordTable.swift)
$ cd translate-w07/root && gikh bridge --lexicon-check
573 distinct Yiddish words checked in 808 entries of dictionaries 2 and 5; 0 missing
$ cd translate-w07/root && gikh bridge --missing-words        (scratch lexicon)
(no output; exit 0)       before: 46 lines (missing-words.txt)
```

The main checkout's `lexicon/`, `bibliotek/`, `Sources/`, `Tests/` and `scripts/` are unchanged
(`git status --short` shows nothing for them).

## SHA-256 of the delivered files

```
7065d36f1cc1d7360344adeea9473fa501a33ac7600da51fb3aa2abb94f2b2d3  lexicon/suggested.yaml
302100f1f72e292e80f5e5124aa0c7bce6e9f736046e1aa3381ff09a0da42037  lexicon/candidates.yaml
```

VERDICT: DONE
