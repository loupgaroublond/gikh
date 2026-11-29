# String translations of the five example apps (task 0078)

**These are drafts for the user's review.** Every Yiddish string below was written by an agent (claude-opus) and has not been approved. Change any of them freely; the apps only need the text to stay inside the same string literals.

What was done, in the gitignored working copies `.mode-a/{cli,swiftui,charts,swiftdata,viewer}/`:

1. Every user-visible string literal was translated into Yiddish in place (YIVO spelling, the lexicon's pointing, stored decomposed). Interpolations, format specifiers and escape sequences are unchanged and in their original order.
2. Every comment was translated into Yiddish, with no Latin letters left in any comment (there are no `MARK:`/`TODO:` comments in the five apps).
3. The `#if DEBUG` block in `cli/Sources/FileLoader.swift` (3 lines) was removed (tentative answer to G3). Nothing else in the CLI's behaviour changed.
4. `charts/לעקסיקאן.yaml`, `swiftdata/לעקסיקאן.yaml` and `viewer/לעקסיקאן.yaml` were copied byte for byte with `cp` from `evidence/W06/apps/{charts,swiftdata,viewer}.yaml` (`cmp` confirms). cli and swiftui need none: no identifier was renamed.
5. All five apps were rebuilt with zero compiler warnings; the CLI transcript was regenerated, read line by line, and `run-transcript.sh` passes.
6. `cli/CHECKLIST.md` (FileLoader line numbers moved by 3; the `#if DEBUG` entry now says it was removed), `viewer/CHECKLIST.md` (two quoted button titles) and the four `SCREENS.md` files (quoted on-screen text, now Yiddish with the English in parentheses) were updated.

The untranslated sources, the CLI's transcript files and script, and the original CHECKLIST/SCREENS files are backed up in `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/mode-a-english-backup/<app>/`. The scripts are in `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/strings/`: `spec_<app>.py` (every edit, as exact old → new text), `apply.py` (applies a spec; normalizes to NFD and refuses presentation forms), `verify.py` (the checks in "Verification" below), `tables.py` and `build_report.py` (write this report from the specs).

## Counts

| App | Strings translated (table rows) | Comment lines translated | Other |
|---|---|---|---|
| cli | 53 | 11 (11 doc comments) | `#if DEBUG` block removed; 6 command names; `run-transcript.sh` and `expected-transcript.txt` updated |
| swiftui | 57 (17 of them sample recipes) | 0 (the app has no comments) | |
| charts | 42 | 0 (the app has no comments) | `לעקסיקאן.yaml` (3 entries) |
| swiftdata | 88 (25 of them sample books) | 0 (the app has no comments) | `לעקסיקאן.yaml` (3 entries) |
| viewer | 12 | 58 (45 comments, some of several lines) | `לעקסיקאן.yaml` (2 entries) |

A row is one literal at one place; a repeated literal in one file (for example `"שטאָט"` in four chart marks) is one row with several line numbers.

## Glossary (recurring terms, used the same way in all five apps)

Where the lexicon has the word, the UI uses the lexicon's word, so a button reads like the identifier behind it.

| English | Yiddish | Lexicon? | Notes |
|---|---|---|---|
| file / files | טעקע / טעקעס | yes | |
| folder | פּאַפּקע | yes | |
| text | טעקסט | yes | masculine: דער טעקסט |
| word / words | וואָרט / ווערטער | yes | |
| line / lines (of text) | ליניע / ליניעס | yes | same word as `lineCount` |
| character / characters | אות / אותיות | yes | |
| letter (capital/small) | בוכשטאַב | yes | גרויסע און קלײנע בוכשטאַבן |
| count (the command) | צאָל | yes | the verb in prose is צײלן |
| replace / fetch / convert / report / total | פֿאַרבײַטן / ברענגען / פֿאַרוואַנדלען / באַריכט / טאָטאַל | yes | the CLI's command names |
| command | באַפֿעל | yes | subcommand: אונטערבאַפֿעל (not in the lexicon) |
| expression | אויסדרוק | yes | regular expression: רעגולערער אויסדרוק |
| address | אַדרעס | yes | |
| JSON | דזשסאָן | yes (`json`) | |
| save / cancel / delete / edit / add / done | אויפֿהיטן / אָפּזאָגן / אויסמעקן / רעדאַקטירן / צולײגן / פֿאַרטיק | yes | buttons use the infinitive |
| search (verb) | זוכן | yes | |
| favorite / favorites | באַליבט / באַליבטע | yes | |
| title | טיטל | yes | Untitled: אָן טיטל |
| summary | רעזומע | yes | |
| unknown | אומבאַקאַנט | no | |
| recipe / recipes | רעצעפּט / רעצעפּטן | yes | |
| ingredient(s) | אינגרעדיענט(ן) | yes | |
| step / steps | טראָט / טריט | yes | |
| difficulty: easy / medium / hard | שוועריקײט: גרינג / מיטלמעסיק / שווער | yes | |
| color | קאָליר | yes | |
| book / books | בוך / ביכער | yes | |
| library | ביכערײַ | yes (suggested) | feminine: די ביכערײַ |
| author | מחבר | yes | |
| tag / tags | עטיקעט / עטיקעטן | yes | |
| rating | אָפּשאַצונג | yes | Not rated: ניט אָפּגעשאַצט |
| page / pages | זײַט / זײַטן | yes (`page`) | |
| city | שטאָט | yes | |
| place / places | אָרט / ערטער | no | |
| month / day / days / date | חודש / טאָג / טעג / דאַטע | yes | |
| average | דורכשניט | yes | |
| selected | אויסגעקליבן | yes | |
| condition / conditions (weather) | באַדינג / באַדינגען | yes | see "Unsure" 5 |
| chart / charts | דיאַגראַם / דיאַגראַמען | yes | |
| measurement | מעסטונג | no | |
| pane | שויב | yes | |
| sidebar | זײַטפּאַס | yes | |
| open (verb) / close (verb) | עפֿענען / פֿאַרמאַכן | yes | |
| Swift / Gikh | גיך | yes | in comments; a `.gikh` file is a גיך־טעקע |
| Mode B | מאָדוס ב | `mode` yes | in comments |
| keyword | שליסלוואָרט | yes | |
| token / tokens | טאָקען / טאָקענס | yes | |
| range | אינטערוואַל | yes | |

## Strings deliberately left untranslated, and why

| What | Where | Why |
|---|---|---|
| SF Symbol names (`"trash"`, `"star.fill"`, `"chart.bar.xaxis"`, …) | all GUI apps | names of system images; W09x.5 exempts them |
| Keyboard shortcut `"n"` | swiftui ContentView.swift:77 | the key, not text |
| Identifiers in strings: `"create"`, `"edit-\(…)"` (sheet ids), `"ring"` (matched-geometry id), `"\(city.rawValue)-\(…)"` | swiftui Models.swift:75–76, PlateStudioView.swift:97, charts Models.swift:76 | never shown; code compares them |
| `"--in-memory"`, `"LIBRARY_IN_MEMORY"` | swiftdata LibraryStore.swift:29–30 | launch argument and environment variable that SCREENS.md uses |
| `ModelConfiguration("Library", …)` | swiftdata LibraryStore.swift:35 | the store's file name (a storage key); changing it would orphan the existing store |
| `"org.gikh.source"`, `"gikh"`, `"Keywords"`, `"txt"` | viewer SourceDocument.swift:7, FileTree.swift:16, KeywordList.swift:16; cli FileLoader.swift:53 | type identifier, file extensions, resource name |
| Regex patterns, `"&amp;"`, `"&quot;"`, `".!?"`, separators `", "`, scalar literals in the highlighter | cli PageFetcher.swift, StringProcessing.swift; viewer SyntaxHighlighter.swift | code depends on them |
| Date format pattern `"EEEE, d MMMM yyyy"` | cli Commands.swift:147 | a pattern, not text (the locale changed instead; see below) |
| `version: "1.0.0"` | cli TextTool.swift:13 | a version number |
| `commandName: "texttool"` | cli TextTool.swift:6 | kept equal to the executable's name (`PRODUCT_NAME: texttool` in project.yml), which you type to run it; see "Unsure" 2 |
| `"°C"` | charts Models.swift:34 | a symbol; `mm` and `h` became מ״מ and שע׳ |
| The highlighter harness `viewer/Harness/main.swift` | not changed at all | a developer test tool outside `Sources/`, not part of the app and not in the 42 files the W06 prototype converts; its strings are Yiddish test input and its output is a test log |

**Changed although it looks like an identifier:** `Locale(identifier: "en_US_POSIX")` in cli Commands.swift:145 became `Locale(identifier: "yi")`, so the report command prints its date in Yiddish ("שבת, 14 מערץ 2026"). The only other choice was an English date in a Yiddish sentence. The month and weekday names come from the system's Yiddish locale data, which spells some of them unpointed (דאנערשטיק, אקטאבער, נאוועמבער) and "מיי" for May; that is the system's spelling, not ours. The CLI's flag `--json` (`.customLong("json")`) became `--דזשסאָן`, the lexicon's word, so that in the converted tool every flag is Yiddish (see "Unsure" 1).

**Enum raw values shown on screen (no change made):** in charts, `BarLayout` (Stacked/Grouped), `ChartKind` (Line/Area/Points) and `Condition` (Sunny/Cloudy/Rainy/Stormy) are shown through `rawValue.capitalized`. Their raw values are implicit (the case names), not string literals, so in this English original they show English, and after conversion they show the Yiddish case names (גרופּירט, ליניע, זוניק, …) because the implicit raw value is the case name the compiler sees. A separate displayed title would have changed code, which this task does not allow, and the converted app already shows Yiddish. Whether this holds depends on what Mode C spells as the case names. If Mode C keeps English case names, these nine words stay English at run time, and the fix is a `title` property per enum. The same holds for the CLI's `convert` style values (`upper`, `lower`, `title`, `sentence`).

## English that remains at run time

- **ArgumentParser's own text** in the CLI: `OVERVIEW:`, `USAGE:`, `ARGUMENTS:`, `OPTIONS:`, `SUBCOMMANDS:`, `Error:`, `(default: 3)`, `(values: …)`, `Show the version.`, `Show help information.`, `See 'texttool help <subcommand>' for detailed help.`, and the flags `--version`, `-h, --help`. The library writes these and they cannot be changed from the app.
- **CLI names derived from identifiers** (English in this original, Yiddish after conversion): the flags `--top`/`-t`, `--expression`, `--ignore-case`, `--write`, `--excerpt-length`, `--date`; the argument placeholders `<files>`, `<style>`, `<file>`, …; the `convert` style values; and the JSON keys of `count --דזשסאָן` (`name`, `statistics`, `wordCount`, …, from the `Codable` property names). Two things to know for the converted build: the short flag `-t` will become the first letter of the Yiddish property name, and reports written by the English build cannot be read by the Yiddish build's `total` (different JSON keys).
- **The executable name** `texttool`, and the app bundle names (`RecipeBook`, `WeatherCharts`, `Library`, `GikhViewer`) that the menu bar and the Dock show. They come from `PRODUCT_NAME` in each `project.yml`. The viewer's display name `Gikh Viewer` and its document type description `Gikh Source` (project.yml lines 30, 36, 43) also stay English. These are build settings, not source strings, so I left them.
- **System-provided UI**: the app menu, File/Edit/View/Window/Help menus and their items (Undo, Find, Close, …), the search field's built-in parts, `ContentUnavailableView.search` ("No Results for …") in swiftdata, the document open panel in the viewer, the picker internals, `.formatted()` dates and numbers (they follow the user's system locale), and the month labels on the charts' x axes (`.dateTime.month(…)`, also the system locale).
- **Error text from the system**: `error.localizedDescription` in swiftdata and the viewer is shown after a Yiddish prefix and follows the system language.
- **The CLI's sample input** `Samples/fox.txt`, `Samples/swift.txt`, `Samples/page.html` stays English, so the transcript shows English sample words ("the", "sleeps", "A Small Page") inside Yiddish sentences. See "Unsure" 3.
- **A store saved by an earlier run of the swiftdata app** keeps its English books: the app only seeds an empty store. Launching with `--in-memory`, as SCREENS.md says, always shows the Yiddish sample books.

## Comments

| App | Comments | Comment lines | Latin letters left in comments |
|---|---|---|---|
| cli | 11 | 11 | 0 |
| swiftui | 0 | 0 | — |
| charts | 0 | 0 | — |
| swiftdata | 0 | 0 | — |
| viewer | 45 | 58 | 0 |

W09x.5 does not exempt comments, so the translated comments have no Latin letters at all. Code names in comments were either written with the lexicon's word in backticks (`` `טעקסט` ``, `` `פּאַפּקע` ``, `` `ורל` ``, `` `שטריקל` ``), or rephrased: "`NSTextView` rather than SwiftUI `Text`" became "the system's text view rather than SwiftUI's text", `Keywords.txt` and `make-keywords.py` became "the keyword file packed in the app" and "a script in the project", `docs/mode-b-lexer.md` became "the description of the Mode B lexer", `W10.3` became "וועגפּונקט 10.3", and `#`ⁿ became "with the same number of `#`" (ⁿ is a Latin letter). The punctuation in backticks (`` `)` ``, `` `/*` ``, `` `#אויב` ``, `` `_` ``, `` `\` ``) was kept. This loses some precision (exact file names), which you may want back as an allowed exception.

## Verification

Run: `python3 /Users/yankee/.claude/jobs/7b2fa5e1/tmp/strings/verify.py` (all five apps; it also covers `viewer/Harness/main.swift`).

- **Token streams.** A small Swift lexer reads each file and its backup. It drops comments, replaces the text of every string literal (plain, raw `#"…"#` and multi-line) by a placeholder, keeps the code inside `\( … )` interpolations as tokens, and keeps regex literals whole. Result: **all 43 files have code token streams identical to the backup**, except `cli/Sources/FileLoader.swift`, whose only difference is exactly the 24 tokens of the removed `#if DEBUG … #endif` block (the script checks that list token by token). 40 files changed, 3 did not (swiftui Styling.swift, charts WeatherStore.swift, viewer Harness/main.swift). A negative test showed that the comparison catches a renamed enum case and code added inside a string slot.
- **Scalars**, for every source file and for `run-transcript.sh`, `expected-transcript.txt`, the CHECKLIST and SCREENS files: valid UTF-8; NFD; no presentation forms U+FB1D–U+FB4F; no U+05F0 (וו is two letters); every Hebrew point directly after a Hebrew letter; and only YIVO letter+point pairs (אַ אָ ײַ פּ פֿ כּ תּ בֿ וּ יִ שׂ). The script also flags two yods in a row that are not yod + hiriq-yod. It found three such typos during the work (ציילט, אינטערפֿייס, געציילטער), all fixed to the ligature ײ. Result: **0 problems**.
- **Line numbers.** Every file keeps its line count except FileLoader.swift (59 → 56), so the CHECKLIST references outside FileLoader still hold.
- **No Latin letters in comments** (all five apps): 0.

Verify output (last line): `SUMMARY files=43 changed=40 failures=0`.

## Builds

Each GUI app was built with `xcodegen generate && xcodebuild -scheme <name> -configuration Debug -derivedDataPath .build/dd clean build`. The CLI was built by `run-transcript.sh`, with `-skipPackagePluginValidation`. `SWIFT_TREAT_WARNINGS_AS_ERRORS: YES` is set in every project.

| App | Result | Compiler diagnostics (`<file>.swift:<line>:<col>: warning/error`) | Log |
|---|---|---|---|
| cli | `** BUILD SUCCEEDED **` | 0 | `.mode-a/cli/.build/build.log` |
| swiftui | `** BUILD SUCCEEDED **` | 0 | `.mode-a/swiftui/.build/strings-build.log` |
| charts | `** BUILD SUCCEEDED **` | 0 | `.mode-a/charts/.build/strings-build.log` |
| swiftdata | `** BUILD SUCCEEDED **` | 0 | `.mode-a/swiftdata/.build/strings-build.log` |
| viewer | `** BUILD SUCCEEDED **` | 0 | `.mode-a/viewer/.build/strings-build.log` |

The GUI logs each have one line containing `warning:`, the tooling message `appintentsmetadataprocessor … warning: Metadata extraction skipped, no AppIntents.framework dependency found`. They also have two `error:` lines from the machine's CoreDevice/CoreSimulator plug-ins. The original reports describe the same lines; none is a compiler diagnostic. The CLI log has no line containing `warning:`. The viewer's command-line highlighter harness still passes: `ALL PASS (14 cases, 4 sample files)`. No app was launched; no screenshot was taken.

**CLI transcript:** `run-transcript.sh` → `Transcript matches.` The new `expected-transcript.txt` comes from a run I read line by line. The invocations use the Yiddish command names (`צאָל`, `פֿאַרבײַטן`, `ברענגען`, `פֿאַרוואַנדלען`, `באַריכט`, `טאָטאַל`) and `--דזשסאָן`. Two free-text arguments were made Yiddish so that the error lines read as Yiddish sentences: `fetch "not an address"` → `ברענגען ערגעץ` ("Error: דער אַדרעס ערגעץ איז ניט גילטיק."), and `--date yesterday` → `--date נעכטן`. The `Debug: reading …` lines are gone with the `#if DEBUG` block. Excerpt:

```
$ texttool צאָל <project>/Samples/fox.txt <project>/Samples/swift.txt --top 2
fox.txt: 2 ליניעס, 16 ווערטער, 80 אותיות
לענגסטע וואָרט: sleeps
  the קומט פֿאָר 4 מאָל
$ texttool טאָטאַל reports.json
טאָטאַל: 4 ליניעס, 26 ווערטער, 128 אותיות
די גרעסטע טעקע האָט 16 ווערטער.
$ texttool באַריכט folder --date 2026-03-14T09:30:00Z
באַריכט פֿאַר 2 טעקעס
געשריבן אום שבת, 14 מערץ 2026 (2026-03-14)
$ texttool צאָל missing.txt
Error: די טעקע missing.txt עקזיסטירט ניט.
```

## Unsure: for the user

1. **`--json` → `--דזשסאָן`.** I chose the lexicon's word so that the converted tool has only Yiddish flags. The other choice is to keep `json` as the name of the format. Either way, a user must type pointed letters exactly as stored (decomposed): ArgumentParser compares strings exactly, so `--דזשסאן` without the kamats is not accepted, and neither are the command names typed without points. This affects every Yiddish command and flag name.
2. **`texttool`** stays as the root command name, to match the executable you type. If the executable gets a Yiddish name (`PRODUCT_NAME` in project.yml, which is not a source file), `commandName` should change with it.
3. **The CLI's sample texts** stay English. The `convert` command changes letter case (upper, lower, title, sentence), which Yiddish letters do not have, so Yiddish samples would make that part of the transcript show nothing. If you want the transcript Yiddish throughout, the samples (and the `replace` arguments `fox cat`, `T(he) Our`, `the a`) need Yiddish text, and `convert` would only show that nothing changes.
4. **Yiddish dates in the CLI** use the system's `yi` locale, whose spelling is not consistently YIVO (see above). The alternative was keeping `en_US_POSIX` and an English date.
5. **Weather "condition" = באַדינג/באַדינגען**, following the lexicon (`condition` → באַדינג), although for weather צושטאַנד or simply וועטער reads more naturally. If the lexicon word changes, the screen title and the chart label should change with it.
6. **Sample data choices:** book titles are the usual Yiddish renderings (שטאָלץ און פֿאָרורטל, צוואַנציק טויזנט מײַל אונטערן ים, דער הונט פֿון די באַסקערווילס); the genres (ליבע־ראָמאַן, וויסנשאַפֿטלעכע פֿאַנטאַזיע, דעטעקטיוו for "Mystery", אַוואַנטורע) and the authors' spellings (דזשײן אָסטין, מערי שעלי, זשול ווערן, אַרטור קאָנאַן דויל) are mine. The invented city names are האַוונשטאָט, מדבר־לאַגער, באַרגפּאַס, וואַלדדאָרף. The recipes are פּאָמידאָרן־זופּ and האָניק־לעקעך, with units לעפֿל and טעפּלעך.
7. **Units in the weather app:** מ״מ for mm and שע׳ for hours (h). Both are common abbreviations; you may prefer them written out.
8. **Status "Reading"** in the book app is shown as בײַם לײענען ("in the middle of reading"), not the lexicon's noun לײענונג (which is used for the editor's section header). The status needs a state, not a noun.
9. **Grammar around numbers** follows the English (no singular forms): "1 מאָל" is fine in Yiddish, and "\(n) ווערטער" / "\(n) זײַטן" read as plurals for 1 too, as the English does.
10. **The three `לעקסיקאן.yaml` names** are spelled exactly as the task wrote them (unpointed: לעקסיקאן). The lexicon would point it as לעקסיקאָן. The design doc should settle which spelling the tool looks for.
11. **ArgumentParser's help columns** are misaligned in a terminal for Yiddish names (it pads by character count, and bidi reordering moves the text). This is cosmetic and comes from the library.
12. **Stale mentions:** `cli/SYMBOLS.md` still lists `#if DEBUG` among the symbols used, and `evidence/W09/mode-a-cli-report.md` describes the old `Debug:` lines. I did not change them, because the task named only CHECKLIST and SCREENS.

## Every translated string

Line numbers are in the prepared sources. For a multi-line entry in swiftdata `SampleData.swift`, the line number is the entry's first line.

### cli

**Commands.swift**

| Where | English | Yiddish |
|---|---|---|
| Commands.swift:6 | count | צאָל |
| Commands.swift:7 | Count the words, lines and characters in files. | צײלט די ווערטער, ליניעס און אותיות אין טעקעס. |
| Commands.swift:10 | The files to read. | די טעקעס צו לײענען. |
| Commands.swift:13 | How many frequent words to show. | וויפֿל אָפֿטע ווערטער צו ווײַזן. |
| Commands.swift:16 | json | דזשסאָן |
| Commands.swift:16 | Print the result as JSON. | דרוקט אויס דעם רעזולטאַט ווי דזשסאָן. |
| Commands.swift:37 | lines, \(statistics.wordCount) words, \ | ליניעס, \(statistics.wordCount) ווערטער, \ |
| Commands.swift:38 | \(statistics.characterCount) characters⏎             Longest word: | \(statistics.characterCount) אותיות⏎             לענגסטע וואָרט: |
| Commands.swift:42 |   \(frequency.word) appears \(frequency.count) times |   \(frequency.word) קומט פֿאָר \(frequency.count) מאָל |
| Commands.swift:50 | replace | פֿאַרבײַטן |
| Commands.swift:51 | Find text in a file and replace it. | געפֿינט טעקסט אין אַ טעקע און פֿאַרבײַט אים. |
| Commands.swift:54 | The text to look for. | דער טעקסט צו זוכן. |
| Commands.swift:57 | The text to put in its place. | דער טעקסט וואָס קומט אויף זײַן אָרט. |
| Commands.swift:60 | The file to change. | די טעקע צו ענדערן. |
| Commands.swift:63 | Treat the text to look for as a regular expression, for example "\d+" for every number. | באַהאַנדלט דעם טעקסט צו זוכן ווי אַ רעגולערן אויסדרוק, למשל "\d+" פֿאַר יעדן נומער. |
| Commands.swift:66 | Ignore the difference between capital and small letters. | איגנאָרירט דעם חילוק צווישן גרויסע און קלײנע בוכשטאַבן. |
| Commands.swift:69 | Write the result back to the file. | שרײַבט דעם רעזולטאַט צוריק אין דער טעקע. |
| Commands.swift:83 | Replaced \(outcome.replacementCount) occurrences in \(file). | פֿאַרביטן \(outcome.replacementCount) מאָל אין \(file). |
| Commands.swift:86 | Found \(outcome.replacementCount) occurrences. | געפֿונען \(outcome.replacementCount) מאָל. |
| Commands.swift:93 | fetch | ברענגען |
| Commands.swift:94 | Fetch a page from the network and summarize its text. | ברענגט אַ זײַט פֿונעם נעץ און מאַכט אַ רעזומע פֿון איר טעקסט. |
| Commands.swift:97 | The address of the page. | דער אַדרעס פֿון דער זײַט. |
| Commands.swift:100 | How many characters of the text to show. | וויפֿל אותיות פֿונעם טעקסט צו ווײַזן. |
| Commands.swift:106 | Title: \(summary.title) | טיטל: \(summary.title) |
| Commands.swift:107 | Words: \(summary.statistics.wordCount) | ווערטער: \(summary.statistics.wordCount) |
| Commands.swift:108 | Excerpt: \(summary.excerpt) | אויסצוג: \(summary.excerpt) |
| Commands.swift:114 | convert | פֿאַרוואַנדלען |
| Commands.swift:115 | Change the case of the text in a file. | ענדערט די גרויסע און קלײנע בוכשטאַבן פֿונעם טעקסט אין אַ טעקע. |
| Commands.swift:118 | "The style to convert to: \( | "דער סטיל צו פֿאַרוואַנדלען אין: \( |
| Commands.swift:121 | The file to read. | די טעקע צו לײענען. |
| Commands.swift:132 | report | באַריכט |
| Commands.swift:133 | Write a dated report about every text file in a folder. | שרײַבט אַ באַריכט מיט אַ דאַטע וועגן יעדער טעקסט־טעקע אין אַ פּאַפּקע. |
| Commands.swift:136 | The folder to look in. | די פּאַפּקע וווּ צו זוכן. |
| Commands.swift:139 | The date of the report, for example 2026-03-14T09:30:00Z. The default is now. | די דאַטע פֿונעם באַריכט, למשל 2026-03-14T09:30:00Z. אָן איר נעמט מען איצט. |
| Commands.swift:145 | en_US_POSIX | yi |
| Commands.swift:153 | Report for \(locations.count) files⏎         Written on | באַריכט פֿאַר \(locations.count) טעקעס⏎         געשריבן אום |
| Commands.swift:158 | - \(location.lastPathComponent): \(statistics.wordCount) words | - \(location.lastPathComponent): \(statistics.wordCount) ווערטער |
| Commands.swift:176 | total | טאָטאַל |
| Commands.swift:177 | Add up reports that the count command wrote as JSON. | רעכנט צונויף באַריכטן וואָס דער באַפֿעל צאָל האָט געשריבן ווי דזשסאָן. |
| Commands.swift:180 | The JSON files to read. | די דזשסאָן־טעקעס צו לײענען. |
| Commands.swift:196 | Total: \(total.lineCount) lines, \(total.wordCount) words, \(total.characterCount) characters | טאָטאַל: \(total.lineCount) ליניעס, \(total.wordCount) ווערטער, \(total.characterCount) אותיות |
| Commands.swift:197 | The biggest file has \(total.highestWordCount) words. | די גרעסטע טעקע האָט \(total.highestWordCount) ווערטער. |

**TextTool.swift**

| Where | English | Yiddish |
|---|---|---|
| TextTool.swift:7 | Count, change and fetch text. | צײלט, ענדערט און ברענגט טעקסט. |
| TextTool.swift:9 | Every subcommand reads plain text files.⏎         Use the count command first to get to know a file,⏎         then the replace and convert commands to change it. | יעדער אונטערבאַפֿעל לײענט פּשוטע טעקסט־טעקעס.⏎         נוצט קודם דעם באַפֿעל צאָל כּדי צו באַקענען זיך מיט אַ טעקע,⏎         דערנאָך די באַפֿעלן פֿאַרבײַטן און פֿאַרוואַנדלען כּדי זי צו ענדערן. |

**Errors.swift**

| Where | English | Yiddish |
|---|---|---|
| Errors.swift:18 | The file \(path) does not exist. | די טעקע \(path) עקזיסטירט ניט. |
| Errors.swift:20 | The file \(path) does not contain readable text. | די טעקע \(path) אַנטהאַלט ניט קײן לײענבאַרן טעקסט. |
| Errors.swift:22 | The expression \(expression) is not valid. | דער אויסדרוק \(expression) איז ניט גילטיק. |
| Errors.swift:24 | The address \(address) is not valid. | דער אַדרעס \(address) איז ניט גילטיק. |
| Errors.swift:26 | The server answered with status \(status). | דער סערווער האָט געענטפֿערט מיט סטאַטוס \(status). |
| Errors.swift:28 | The file \(path) is not a report written by this tool. | די טעקע \(path) איז ניט קײן באַריכט וואָס דאָס דאָזיקע געצײַג האָט געשריבן. |
| Errors.swift:30 | The date \(text) is not valid. | די דאַטע \(text) איז ניט גילטיק. |

**PageFetcher.swift**

| Where | English | Yiddish |
|---|---|---|
| PageFetcher.swift:37 | Untitled | אָן טיטל |

**TextStatistics.swift**

| Where | English | Yiddish |
|---|---|---|
| TextStatistics.swift:89 | A running total can only grow. | אַ לויפֿנדיקער טאָטאַל קען נאָר וואַקסן. |

### swiftui

**ContentView.swift**

| Where | English | Yiddish |
|---|---|---|
| ContentView.swift:30 | Recipe Removed | רעצעפּט אויסגעמעקט |
| ContentView.swift:35 | Choose a Recipe | קלײַבט אויס אַ רעצעפּט |
| ContentView.swift:49 | Recipes | רעצעפּטן |
| ContentView.swift:54 | Delete | אויסמעקן |
| ContentView.swift:60 | Tools | געצײַג |
| ContentView.swift:61 | Plate Studio | טעלער־סטודיע |
| ContentView.swift:66 | Search recipes | זוכן רעצעפּטן |
| ContentView.swift:67 | Recipes | רעצעפּטן |
| ContentView.swift:69 | Favorites only | נאָר באַליבטע |
| ContentView.swift:74 | Add Recipe | צולײגן אַ רעצעפּט |

**Models.swift**

| Where | English | Yiddish |
|---|---|---|
| Models.swift:12 | Easy | גרינג |
| Models.swift:13 | Medium | מיטלמעסיק |
| Models.swift:14 | Hard | שווער |
| Models.swift:34 | \(number) pieces | \(number) שטיקער |
| Models.swift:36 | a pinch | אַ קניפּ |

**PlateStudioView.swift**

| Where | English | Yiddish |
|---|---|---|
| PlateStudioView.swift:22 | Plate Studio | טעלער־סטודיע |
| PlateStudioView.swift:76 | Color | קאָליר |
| PlateStudioView.swift:83 | Leaf bend | בײג פֿונעם בלעטל |
| PlateStudioView.swift:85 | Show leaf | ווײַזן דאָס בלעטל |

**RecipeBookApp.swift**

| Where | English | Yiddish |
|---|---|---|
| RecipeBookApp.swift:8 | Recipe Book | רעצעפּטן־בוך |

**RecipeDetailView.swift**

| Where | English | Yiddish |
|---|---|---|
| RecipeDetailView.swift:13 | Ingredients | אינגרעדיענטן |
| RecipeDetailView.swift:27 | Steps | טריט |
| RecipeDetailView.swift:39 | Edit | רעדאַקטירן |

**RecipeEditorView.swift**

| Where | English | Yiddish |
|---|---|---|
| RecipeEditorView.swift:18 | Basics | עיקרים |
| RecipeEditorView.swift:19 | Name | נאָמען |
| RecipeEditorView.swift:20 | Summary | רעזומע |
| RecipeEditorView.swift:21 | Difficulty | שוועריקײט |
| RecipeEditorView.swift:27 | Favorite | באַליבט |
| RecipeEditorView.swift:29 | Time and Color | צײַט און קאָליר |
| RecipeEditorView.swift:30 | Minutes | מינוטן |
| RecipeEditorView.swift:37 | Color | קאָליר |
| RecipeEditorView.swift:40 | Ingredients | אינגרעדיענטן |
| RecipeEditorView.swift:44 | Add Ingredient | צולײגן אַן אינגרעדיענט |
| RecipeEditorView.swift:48 | Steps | טריט |
| RecipeEditorView.swift:50 | Step \(position + 1) | טראָט \(position + 1) |
| RecipeEditorView.swift:55 | Recipe | רעצעפּט |
| RecipeEditorView.swift:58 | Cancel | אָפּזאָגן |
| RecipeEditorView.swift:61 | Save | אויפֿהיטן |
| RecipeEditorView.swift:79 | Ingredient | אינגרעדיענט |
| RecipeEditorView.swift:80 | Amount | כּמות |

**RecipeStore.swift**

| Where | English | Yiddish |
|---|---|---|
| RecipeStore.swift:46 | Tomato Soup | פּאָמידאָרן־זופּ |
| RecipeStore.swift:47 | A warm bowl for a cold evening, finished with fresh basil. | אַ וואַרעמע שיסל פֿאַר אַ קאַלטן אָוונט, מיט פֿרישן באַזיליק אויף צום סוף. |
| RecipeStore.swift:50 | Tomatoes | פּאָמידאָרן |
| RecipeStore.swift:51 | Olive oil | מאַסלינע־בוימל |
| RecipeStore.swift:51 | spoons | לעפֿל |
| RecipeStore.swift:52 | Salt | זאַלץ |
| RecipeStore.swift:54 | Roast the tomatoes. | בראָט די פּאָמידאָרן. |
| RecipeStore.swift:54 | Blend with oil and salt. | צעמיש זײ מיט בוימל און זאַלץ. |
| RecipeStore.swift:54 | Simmer and serve. | לאָז פּאַמעלעך קאָכן און דערלאַנג. |
| RecipeStore.swift:57 | Honey Cake | האָניק־לעקעך |
| RecipeStore.swift:58 | A dark, sweet cake that keeps for days. | אַ טונקעלער, זיסער לעקעך וואָס האַלט זיך טעג לאַנג. |
| RecipeStore.swift:61 | Honey | האָניק |
| RecipeStore.swift:61 | cups | טעפּלעך |
| RecipeStore.swift:62 | Eggs | אײער |
| RecipeStore.swift:64 | Warm the honey. | וואַרעם אָן דעם האָניק. |
| RecipeStore.swift:64 | Fold in the eggs. | מיש לײַכט אַרײַן די אײער. |
| RecipeStore.swift:64 | Bake slowly. | באַק פּאַמעלעך. |

### charts

**ComparisonScreen.swift**

| Where | English | Yiddish |
|---|---|---|
| ComparisonScreen.swift:10 | Bar layout | פּאַסן־אויסלײג |
| ComparisonScreen.swift:19,29 | Month | חודש |
| ComparisonScreen.swift:20,21,30 | City | שטאָט |

**ConditionsScreen.swift**

| Where | English | Yiddish |
|---|---|---|
| ConditionsScreen.swift:17 | Place | אָרט |
| ConditionsScreen.swift:22 | Donut | בײגל |
| ConditionsScreen.swift:33 | Days | טעג |
| ConditionsScreen.swift:38 | Condition | באַדינג |
| ConditionsScreen.swift:48 | days | טעג |

**ExplorerScreen.swift**

| Where | English | Yiddish |
|---|---|---|
| ExplorerScreen.swift:12 | Place | אָרט |
| ExplorerScreen.swift:19 | Scroll sideways, then click a day. Showing from \(scrollPosition.shortDescription). | בלעטערט זײַטווערטס, דערנאָך קליקט אויף אַ טאָג. געוויזן פֿון \(scrollPosition.shortDescription) אָן. |
| ExplorerScreen.swift:24 | Selected: \($0.shortDescription) | אויסגעקליבן: \($0.shortDescription) |
| ExplorerScreen.swift:24 | No day selected | קײן טאָג ניט אויסגעקליבן |
| ExplorerScreen.swift:34 | Date | דאַטע |
| ExplorerScreen.swift:37 | Condition | באַדינג |
| ExplorerScreen.swift:40 | Selected | אויסגעקליבן |

**HeatMapScreen.swift**

| Where | English | Yiddish |
|---|---|---|
| HeatMapScreen.swift:11 | Month | חודש |
| HeatMapScreen.swift:12 | City | שטאָט |

**Models.swift**

| Where | English | Yiddish |
|---|---|---|
| Models.swift:14 | Harbor Town | האַוונשטאָט |
| Models.swift:14 | Desert Camp | מדבר־לאַגער |
| Models.swift:14 | Mountain Pass | באַרגפּאַס |
| Models.swift:14 | Forest Village | וואַלדדאָרף |
| Models.swift:33 | Temperature | טעמפּעראַטור |
| Models.swift:33 | Rainfall | רעגנפֿאַל |
| Models.swift:33 | Sunshine | זונשײַן |
| Models.swift:34 | mm | מ״מ |
| Models.swift:34 | h | שע׳ |
| Models.swift:54 | Trends | טענדענצן |
| Models.swift:54 | Comparison | פֿאַרגלײַך |
| Models.swift:54 | Conditions | באַדינגען |
| Models.swift:54 | Heat Map | היץ־מאַפּע |
| Models.swift:54 | Explorer | פֿאָרשער |

**TrendsScreen.swift**

| Where | English | Yiddish |
|---|---|---|
| TrendsScreen.swift:11 | Chart kind | סאָרט דיאַגראַם |
| TrendsScreen.swift:19 | Average \(metric title): \(value) | \(metric title) אין דורכשניט: \(value) — e.g. "טעמפּעראַטור אין דורכשניט: 12.3 °C" (the interpolations keep their order; the title moved to the front so that it reads grammatically) |
| TrendsScreen.swift:30 | Average | דורכשניט |
| TrendsScreen.swift:34 | Average | דורכשניט |
| TrendsScreen.swift:37 | Selected | אויסגעקליבן |
| TrendsScreen.swift:72,76,81 | Date | דאַטע |
| TrendsScreen.swift:73,77,82,83 | City | שטאָט |

**WeatherChartsApp.swift**

| Where | English | Yiddish |
|---|---|---|
| WeatherChartsApp.swift:8 | Weather Charts | וועטער־דיאַגראַמען |
| WeatherChartsApp.swift:36 | Measurement | מעסטונג |
| WeatherChartsApp.swift:42 | Shuffle Data | מישן די דאַטן |
| WeatherChartsApp.swift:54 | Places | ערטער |

### swiftdata

**BookDetailView.swift**

| Where | English | Yiddish |
|---|---|---|
| BookDetailView.swift:15 | Book Not Found | בוך ניט געפֿונען |
| BookDetailView.swift:30 | Untitled | אָן טיטל |
| BookDetailView.swift:32 | No summary yet. | נאָך קײן רעזומע ניטאָ. |
| BookDetailView.swift:35 | The book could not be deleted: \(errorMessage) | מע האָט ניט געקענט אויסמעקן דאָס בוך: \(errorMessage) |
| BookDetailView.swift:37 | Facts | פֿאַקטן |
| BookDetailView.swift:38 | Author | מחבר |
| BookDetailView.swift:38 | Unknown | אומבאַקאַנט |
| BookDetailView.swift:39 | Published | אַרויסגעגעבן |
| BookDetailView.swift:40 | Pages | זײַטן |
| BookDetailView.swift:41 | Rating | אָפּשאַצונג |
| BookDetailView.swift:42 | Tags | עטיקעטן |
| BookDetailView.swift:48 | Remove Favorite | אַראָפּנעמען פֿון די באַליבטע |
| BookDetailView.swift:48 | Make Favorite | צולײגן צו די באַליבטע |
| BookDetailView.swift:52 | Edit | רעדאַקטירן |
| BookDetailView.swift:53,60 | Delete | אויסמעקן |
| BookDetailView.swift:59 | Delete this book? | אויסמעקן דאָס דאָזיקע בוך? |
| BookDetailView.swift:61 | Cancel | אָפּזאָגן |

**BookEditorView.swift**

| Where | English | Yiddish |
|---|---|---|
| BookEditorView.swift:14 | Details | פּרטים |
| BookEditorView.swift:15 | Title | טיטל |
| BookEditorView.swift:16 | Summary | רעזומע |
| BookEditorView.swift:17 | Author | מחבר |
| BookEditorView.swift:18 | Unknown | אומבאַקאַנט |
| BookEditorView.swift:23 | Published | אַרויסגעגעבן |
| BookEditorView.swift:25 | Reading | לײענונג |
| BookEditorView.swift:26 | Status | סטאַטוס |
| BookEditorView.swift:31 | Pages: \(book.pageCount) | זײַטן: \(book.pageCount) |
| BookEditorView.swift:32 | Rating: \(book.ratingDescription) | אָפּשאַצונג: \(book.ratingDescription) |
| BookEditorView.swift:33 | Favorite | באַליבט |
| BookEditorView.swift:35 | Tags | עטיקעטן |
| BookEditorView.swift:41 | The book could not be saved: \(errorMessage) | מע האָט ניט געקענט אויפֿהיטן דאָס בוך: \(errorMessage) |
| BookEditorView.swift:48 | Cancel | אָפּזאָגן |
| BookEditorView.swift:51 | Save | אויפֿהיטן |

**BookListView.swift**

| Where | English | Yiddish |
|---|---|---|
| BookListView.swift:31 | \(books.count) books, \(books.totalPageCount) pages | \(books.count) ביכער, \(books.totalPageCount) זײַטן |
| BookListView.swift:46 | Untitled | אָן טיטל |

**ContentView.swift**

| Where | English | Yiddish |
|---|---|---|
| ContentView.swift:17 | Library | ביכערײַ |
| ContentView.swift:22 | Tags | עטיקעטן |
| ContentView.swift:42 | No Book Selected | קײן בוך ניט אויסגעקליבן |
| ContentView.swift:43 | Choose a book from the list. | קלײַבט אויס אַ בוך פֿון דער רשימה. |
| ContentView.swift:46 | Search titles and authors | זוכן טיטלען און מחברים |
| ContentView.swift:49 | Sort By | סאָרטירן לויט |
| ContentView.swift:54 | Summary | רעזומע |
| ContentView.swift:55 | New Book | נײַ בוך |

**LibraryApp.swift**

| Where | English | Yiddish |
|---|---|---|
| LibraryApp.swift:12 | Library | ביכערײַ |

**LibraryFilter.swift**

| Where | English | Yiddish |
|---|---|---|
| LibraryFilter.swift:9 | All Books | אַלע ביכער |
| LibraryFilter.swift:10 | Favorites | באַליבטע |
| LibraryFilter.swift:11 | Long Books | לאַנגע ביכער |
| LibraryFilter.swift:55 | Title | טיטל |
| LibraryFilter.swift:56 | Page Count | צאָל זײַטן |

**LibraryStore.swift**

| Where | English | Yiddish |
|---|---|---|
| LibraryStore.swift:39 | Could not create the library store: \(error) | מע האָט ניט געקענט שאַפֿן דעם שפּײַכלער פֿון דער ביכערײַ: \(error) |
| LibraryStore.swift:49 | Could not seed the library: \(error.localizedDescription) | מע האָט ניט געקענט אָנפֿילן די ביכערײַ מיט בײַשפּילן: \(error.localizedDescription) |

**Models.swift**

| Where | English | Yiddish |
|---|---|---|
| Models.swift:9 | Want to Read | וויל לײענען |
| Models.swift:10 | Reading | בײַם לײענען |
| Models.swift:11 | Finished | פֿאַרענדיקט |
| Models.swift:12 | Abandoned | פֿאַרלאָזט |
| Models.swift:72 | Not rated | ניט אָפּגעשאַצט |
| Models.swift:72 | \(rating) of 5 stars | \(rating) פֿון 5 שטערן |
| Models.swift:76 | ), \(year), \(pageCount) pages | ), \(year), \(pageCount) זײַטן |

**SampleData.swift**

| Where | English | Yiddish |
|---|---|---|
| SampleData.swift:9 | Pride and Prejudice | שטאָלץ און פֿאָרורטל |
| SampleData.swift:9 | Jane Austen | דזשײן אָסטין |
| SampleData.swift:9 | Classic | קלאַסיק |
| SampleData.swift:9 | Romance | ליבע־ראָמאַן |
| SampleData.swift:9 | Elizabeth Bennet learns that first impressions can mislead. | עליזאַבעט בענעט לערנט זיך, אַז דער ערשטער אײַנדרוק קען פֿאַרפֿירן. |
| SampleData.swift:11 | Emma | עמאַ |
| SampleData.swift:11 | Jane Austen | דזשײן אָסטין |
| SampleData.swift:11 | Classic | קלאַסיק |
| SampleData.swift:11 | Romance | ליבע־ראָמאַן |
| SampleData.swift:11 | A matchmaker discovers her own heart. | אַ שדכנטע אַנטדעקט איר אײגן האַרץ. |
| SampleData.swift:13 | Frankenstein | פֿראַנקענשטײַן |
| SampleData.swift:13 | Mary Shelley | מערי שעלי |
| SampleData.swift:13 | Classic | קלאַסיק |
| SampleData.swift:13 | Science Fiction | וויסנשאַפֿטלעכע פֿאַנטאַזיע |
| SampleData.swift:13 | A young scientist creates life and then flees from it. | אַ יונגער וויסנשאַפֿטלער באַשאַפֿט לעבן און אַנטלויפֿט דערנאָך דערפֿון. |
| SampleData.swift:15 | Twenty Thousand Leagues Under the Sea | צוואַנציק טויזנט מײַל אונטערן ים |
| SampleData.swift:15 | Jules Verne | זשול ווערן |
| SampleData.swift:15 | Adventure | אַוואַנטורע |
| SampleData.swift:15 | Science Fiction | וויסנשאַפֿטלעכע פֿאַנטאַזיע |
| SampleData.swift:15 | Captain Nemo takes a professor on a voyage beneath the waves. | קאַפּיטאַן נעמאָ נעמט מיט אַ פּראָפֿעסאָר אויף אַ נסיעה אונטער די כוואַליעס. |
| SampleData.swift:17 | The Hound of the Baskervilles | דער הונט פֿון די באַסקערווילס |
| SampleData.swift:17 | Arthur Conan Doyle | אַרטור קאָנאַן דויל |
| SampleData.swift:17 | Mystery | דעטעקטיוו |
| SampleData.swift:17 | Classic | קלאַסיק |
| SampleData.swift:17 | Holmes and Watson investigate a legend on the moor. | האָלמס און וואַטסאָן פֿאָרשן אויס אַ לעגענדע אויף די זומפּן. |

**SummaryView.swift**

| Where | English | Yiddish |
|---|---|---|
| SummaryView.swift:11 | Library Summary | רעזומע פֿון דער ביכערײַ |
| SummaryView.swift:13 | Books | ביכער |
| SummaryView.swift:14 | Long books | לאַנגע ביכער |
| SummaryView.swift:16 | Top rated | בעסט אָפּגעשאַצט |
| SummaryView.swift:25 | Done | פֿאַרטיק |
| SummaryView.swift:35 | The summary could not be loaded: \(error.localizedDescription) | מע האָט ניט געקענט לאָדן די רעזומע: \(error.localizedDescription) |

### viewer

**DocumentWindow.swift**

| Where | English | Yiddish |
|---|---|---|
| DocumentWindow.swift:22 | Open Folder | עפֿענען אַ פּאַפּקע |
| DocumentWindow.swift:25 | Show a project folder in the sidebar | ווײַזן אַ פּראָיעקט־פּאַפּקע אינעם זײַטפּאַס |
| DocumentWindow.swift:26 | Add Pane | צולײגן אַ שויב |
| DocumentWindow.swift:30 | Show another file side by side | ווײַזן נאָך אַ טעקע זײַט בײַ זײַט |
| DocumentWindow.swift:50 | No Folder | קײן פּאַפּקע |
| DocumentWindow.swift:52 | Open a folder to see its Gikh files. | עפֿנט אַ פּאַפּקע כּדי צו זען אירע גיך־טעקעס. |

**PaneViews.swift**

| Where | English | Yiddish |
|---|---|---|
| PaneViews.swift:54 | Close Pane | פֿאַרמאַכן די שויב |
| PaneViews.swift:58 | Close Pane | פֿאַרמאַכן די שויב |
| PaneViews.swift:74 | Cannot Open File | מע קען ניט עפֿענען די טעקע |
| PaneViews.swift:76 | No File | קײן טעקע |
| PaneViews.swift:76 | Choose a file in the sidebar. | קלײַבט אויס אַ טעקע אינעם זײַטפּאַס. |

**Workspace.swift**

| Where | English | Yiddish |
|---|---|---|
| Workspace.swift:45 | Untitled | אָן טיטל |

VERDICT: FIVE APPS PREPARED
