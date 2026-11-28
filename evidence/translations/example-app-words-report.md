# Words of the five example apps: drafts for the user's review

Files changed: `lexicon/suggested.yaml` and `lexicon/candidates.yaml` only (a new section "Example
app words" appended to each; every earlier section is byte-identical). Nothing is in
`canonical.yaml`, no `keyword: true` entry was added, and the compiled keyword table is unchanged.
Every word below is a suggestion for you to accept, change or reject.

Scripts (in `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/translate3/`): `extract.py` (word list),
`data1.txt`–`data8.txt` (the drafts, one line per word), `gen.py` (writes the two YAML sections;
re-running replaces only its own section), `check.py` (coverage, sharing, near-collisions),
`rt/` (a throwaway package that runs the real `GikhCore.NameConverter` on real names).

## Counts

Sources: `evidence/W09/{cli,swiftui,charts}/WORDS.md` and `SYMBOLS.md` (in the workspace),
`evidence/W09/swiftdata/` (main repository), and `.mode-a/viewer/WORDS.md` and `SYMBOLS.md` (main
repository; `evidence/W09/viewer/` has no word lists yet). Symbol names and argument labels were
split by the casing rules of docs/lexicon-format.md §5.1. Left out: SF Symbol names and other
string literals (they stay as literals), the CLI's quoted program output, and the prose lines
of the viewer's WORDS.md.

| | Words |
|---|---|
| Distinct English words in the five apps | **845** |
| Already had an entry (canonical or suggested) | **234** |
| Newly drafted | **611 words, 612 suggestions** (`reading` has two senses) |
| Of those, from the first four apps / from the viewer | 498 / 113 |

After the draft: **845 of 845** words have an entry. The lexicon has 951 entries and 1007
candidates.

## Orthography defaults (unchanged from the earlier drafts)

Full YIVO pointing (question A2); ײ/ײַ as the ligature and וו as two letters (A1); one English
word is one Yiddish word with no maqaf (A6); final forms only on bare letters (A4); acronyms with
״ before the last letter and the last letter in final form (A5). Every suggestion records its
unpointed and other-ligature spellings as variants, except one: `rom` ראָם does not record ראם,
because ראם is already the unpointed variant of `frame` ראַם.

## Acronyms (each one is your own decision)

| English | Suggested | Lower-case entry | Notes |
|---|---|---|---|
| `CG` | ק״ג | — | C of "Core" read as k |
| `DEBUG` | דיבאַ״ג | — | not an acronym, but all capitals, so it is acronym-class by the casing rules |
| `GMT` | גמ״ט | — | `secondsFromGMT` |
| `HTTPURL` | הטטפור״ל | — | the casing rule makes `HTTPURLResponse` = HTTPURL + Response; built from the design doc's הטטפ״ס and ור״ל |
| `ID` | אי״ד | `id` → אײַדי | strict pattern gives י״ד (reads as the number 14); its lower case would be איד ("Jew"), so `id` is the spoken loan אײַדי instead |
| `ISO` | איס״אָ | `iso` → איסאָ | `ISO8601FormatStyle`, `.iso8601` |
| `JSON` | דזשסאָ״ן | `json` → דזשסאָן | |
| `UI` | ו״י | — | `SwiftUI` = ״גיך־ו״י |
| `UTF` | וט״ף | `utf` → וטף | `UTF8` = וט״ף8 |
| `UUID` | וּוּי״ד | `uuid` → וּוּיד | pointed vav, so that the two vavs do not read as v |
| `ASCII` | אַסקי״י | — | viewer |
| `NS` | נ״ס | — | viewer (AppKit prefix) |
| `UT` | ו״ט | — | viewer: `UTType` splits as UT + Type |

Not present in any of the five apps, so not drafted: `HTTP`, `RTL`, `UTI`.

## Look at these first

1. **Type names (nothing may stay English):** `int` → גאַנץ ("whole", so `Int` = ״גאַנץ),
   `double` → טאָפּל, `bool` → בול, `float` → שוועבצאָל ("floating number"), `void` → תּוהו
   ("the void"), `swift` → גיך (the project's own name, so `SwiftUI` = ״גיך־ו״י). `String` was
   already שטריקל.
2. **Words you asked about:** `leading` → אָנהײבזײַט and `trailing` → ענדזײַט (start side and
   end side, never left/right); `top` → שפּיץ and `bottom` → דנאָ (avoiding אויבן, which is one
   letter from `if` אויב); `of` → פֿונעם ("of the"; פֿון is `from`); `id` → אײַדי (see the
   acronym table).
3. **Single letters** are written as their Yiddish letter names: `x` איקס, `y` איגרעק, `z` צעט,
   `h` האַ (HStack), `t` טע (generic T), `c` צע (ObjCBool), `u` אוּ (UInt32). The exception is `v` → ווע (VStack):
   the German name פֿאַו is one letter from `for` פֿאַר and `case` פֿאַל.
4. **Words with two senses:** `reading` (activity: לײענונג, the book app's `ReadingStatus`;
   measurement: אָפּלײענונג, the weather app's `WeatherReading`). Like `set` and `open`, a name
   with `reading` is reported as ambiguous until the per-signature maps (W07) pick the sense.
   `translation` is tagged `sense: geometry` (פֿאַרשיבונג, displacement in a drag), so a
   language-translation entry can be added later.
5. **Near the keyword words** (unpointed, one letter apart; not identical, so no backticks are
   needed, question B5). Avoided by choosing another word: `flag` (פֿענדל, not פֿאָן), `clear`
   (דורכזיכטיק, not קלאָר ~ קלאַס), `kind` (סאָרט, not מין ~ אין), `link` (פֿאַרבינדער, not
   לינק ~ לינקס), `weight` (געוויכט, not וואָג ~ `week` וואָך), `exit` (יציאה, not אַרויסגאַנג ~
   `outcome` אויסגאַנג). Not avoided, because the natural word has no good substitute:
   `and` און ~ אין (in), אָפֿן (open); `cases` פֿאַלן ~ פֿאַל (case), פֿאַלש (false) — it is the
   plural of the keyword's own word; `should` זאָל ~ פֿאַל; `word` וואָרט and `values` ווערטן ~
   וואַרטן (await), וואַרפֿט (throws); `axis` אַקס ~ אַלס (as); `frequent` אָפֿט ~ אָפֿן;
   `books` ביכער ~ זיכער (safe); `swift` גיך ~ זיך (self); `v` ווע ~ וווּ (where); `spring`
   פֿעדער ~ יעדער (each); `colors` קאָלירן ~ קאָפּירן (copy); `pane` שויב ~ אויב (if). Also
   built on keyword words (fine, but visible): `upper` אויבערשט (starts like אויב),
   `rollback` צוריקקערן and `undo` צוריקדרײען (start with `return` צוריק, like the earlier
   reset צוריקשטעלן), `repeating` איבערחזרנדיק (from `repeat`).
6. **Taken by an earlier suggestion, so a second-best word was used:** `angle` ווינקלמאָס
   (ווינקל is `corner`; if corner became עק, angle could take ווינקל); `interval` משך
   (אינטערוואַל is `range`); `minimum` מינדסטער (מינימום is `min`); `function` פֿונקציאָן
   (פֿונקציע is the canonical `func`); `answer` תּשובֿה (ענטפֿער is `response`); `letter`
   בוכשטאַב (אות is `character`); `form` פֿאָרמולאַר (פֿאָרעם is `shape`); `folder` פּאַפּקע
   (אָרדנער is `directory`); `edge` קאַנט (ראַנד is `border`); `wide` אויסגעשפּרײט (ברײט is
   `width`); `inside` דרינען (אינעווײניק is `inner`); `ignored` איבערגעזען (איגנאָרירט is
   `ignores`); `allowed` צוגעלאָזט (דערלויבט is `allows`); `shown` באַוויזן (געוויזן is
   `displayed`); `hit` אָנריר (טרעף is `match`).
7. **`library` → ביכערײַ.** The natural word ביבליאָטעק is your canonical library-name entry
   (Yiddish-only, question A3). If you give ביבליאָטעק an English name `library`, this entry
   should go.
8. **Coinages and stretched meanings** worth a glance: `cased` געשריבן ("written", so
   `sentenceCased` = זאַץ־געשריבן, `uppercased` גרויסגעשריבן, `lowercased` קלײנגעשריבן);
   `donut` בײגל (a bagel also has a hole); `spring` פֿעדער; `harness` געשפּאַן; `pound` פֿונט;
   `tick` קרעסל; `cap` היטל; `scroll` בלעטערן ("leaf through"); `shortcut` קיצורדרך;
   `newline` שורהבראָך; `whitespace` פּוסטרוים; `teal` ימגרין; `sample` פּראָבשטיק;
   `precondition` פֿאָרבאַדינג; `namespace` נאָמענגעביט; `-bar` adjectives (`codable`
   קאָדירבאַר, `sendable` שיקבאַר, `scrollable` בלעטערבאַר, `plottable` צײכענבאַר);
   `parse` צעגלידערן (native, rather than the loan פּאַרסירן).
9. **Verb forms.** -ing forms used as labels or adjectives are -נדיק participles
   (`replacing` פֿאַרבײַטנדיק, `appending` אָנהענגענדיק), as the keyword draft did for
   borrowing/consuming; -ing forms that are nouns use -ונג (`encoding` קאָדירונג, `formatting`
   פֿאָרמאַטירונג). Plurals are separate entries (the lookup is exact), each with its Yiddish
   plural (`book` בוך / `books` ביכער, `step` טראָט / `steps` טריט).
10. Spellings to check against YIVO: אָנפֿאַנגיק (initial), דורכגײענדיק (transient),
    אָנגעהויפֿט (stacked), געשפּײַכלערט (stored), צעקאַליעט (corrupt), באַרויִקט (settled),
    פֿראַקציע (fraction), לאָקאַל (locale).

## Every new word

Grouped as in the data files. The candidates.yaml entry of each word also records origin,
register and etymology.

### acronyms (each one is the user's own decision; design pattern: Hebrew letters, ״ before the last letter)

| Word | Suggestion | Alternatives | Reasoning |
|---|---|---|---|
| CG | ק״ג | צ״ג | C is read as k here, so ק, not צ. |
| DEBUG | דיבאַ״ג | דעבאַ״ג | DEBUG is an all-capitals word, so by the casing rules it is an acronym-class entry; written like an acronym so that the capitals stay visible. |
| GMT | גמ״ט | — | G → ג, M → מ, T → ט. |
| HTTPURL | הטטפור״ל | — | Built from the design doc's own HTTPS and URL spellings. |
| ID | אי״ד | י״ד | Strict letter-for-letter gives י״ד, which reads as the Hebrew numeral 14. |
| ISO | איס״אָ | יס״ו | I → אי, S → ס, O → אָ. |
| JSON | דזשסאָ״ן | יסאָ״ן | J → דזש, S → ס, O → אָ, N → ן (final form, question A5). |
| UI | ו״י | או״י | Same U → ו convention as the design doc's ור״ל. |
| UTF | וט״ף | וט״פֿ | U → ו, T → ט, F → ף (final form, question A5). |
| UUID | וּוּי״ד | וווי״ד | Pointing used only where needed: unpointed וווי״ד is unreadable. |
| id | אײַדי | קענצײכן,  יד | The pattern form (איד, the acronym without ״) is the word for 'Jew', so it is avoided. |
| iso | איסאָ | — | ISO without the gershayim. |
| json | דזשסאָן | — | JSON without the gershayim. |
| utf | וטף | — | UTF without the gershayim. |
| uuid | וּוּיד | — | UUID without the gershayim. |

### single letters and type names

| Word | Suggestion | Alternatives | Reasoning |
|---|---|---|---|
| c | צע | ק | Single Latin letters are written as their Yiddish letter names. |
| h | האַ | ה | Letter name, as for x, y, z. |
| t | טע | ט | Yiddish name of the Latin letter T. |
| v | ווע | פֿאַו | The German-style name פֿאַו is one letter from the keyword words פֿאַר (for) and פֿאַל (case). |
| x | איקס | — | Yiddish name of the Latin letter X. |
| y | איגרעק | איפּסילאָן | Yiddish name of the Latin letter Y (Polish igrek, as Yiddish mathematics reads it). |
| z | צעט | זעט | Yiddish name of the Latin letter Z (German Zett). |
| int | גאַנץ | אינט | Int abbreviates integer, 'whole number'; צאָל is taken by count. |
| double | טאָפּל | דאַבל | טאָפּל (double, twofold). |
| bool | בול | יאָנײן | After George Boole, as English Bool. |
| float | שוועבצאָל | פֿלאָוט | One word, no maqaf (question A6). |
| floating | שוועבנדיק | — | Present participle of שוועבן (to float, hover). |
| void | תּוהו | פּוסטקײט | לײדיק is taken by empty, גאָרנישט by nil. |
| swift | גיך | סוויפֿט | The design doc says גיך is the direct parallel to Swift. |
| obj | אָבדזש | — | The English abbreviation obj (objective) in Hebrew letters. |
| catmull | קעטמאַל | — | Edwin Catmull, transliterated. |
| rom | ראָם | — | Raphael Rom, transliterated. |
| sin | סינוס | — | Latin sinus, the mathematical sine. |
| pi | פּי | — | The Greek letter pi. |
| quad | קוואַדראַטיש | קוואַד | קוואַדראַטיש (quadratic). |

### function words and positions (flagged)

| Word | Suggestion | Alternatives | Reasoning |
|---|---|---|---|
| of | פֿונעם | וועגן,  שײַך | פֿון is taken by from; the contracted form is natural in `contentsOf` = אינהאַלטן־פֿונעם. |
| and | און | — | One letter from the canonical `in` (אין); no other word means 'and'. |
| not | נישט | ניט | Close to נישטאָ (unavailable) and גאָרנישט (nil), but the plain word. |
| only | בלויז | נאָר | בלויז (only, merely); the design doc's own example (isHTTPSOnly). |
| should | זאָל | — | זאָל (should; modal). |
| uses | ניצט | באַנוצט | 3rd person singular of ניצן (to use). |
| want | וועלן | — | וועלן (to want). |
| into | אַרײַן | — | אַרײַן (into, inward). |
| since | זינט | — | זינט (since). |
| same | זעלביק | זעלבער | זעלביק (same). |
| out | אַרויס | — | אַרויס (out). |
| up | אַרויף | — | אַרויף (up, upward). |
| down | אַראָפּ | — | אַראָפּ (down, downward). |
| top | שפּיץ | אויבן,  וויערך | אויבן is one letter from the keyword word אויב (if). |
| bottom | דנאָ | אונטן,  גרונט | Avoids אויבן/אונטן pairs near אויב. |
| leading | אָנהײבזײַט | אָנפֿאַנגזײַט,  פֿאָרנט | Means start-side, not left; one word (A6). |
| trailing | ענדזײַט | סופֿזײַט,  הינטן | Pairs with אָנהײבזײַט. |
| horizontal | האָריזאָנטאַל | — | International. |
| vertical | ווערטיקאַל | — | International. |
| inner | אינעווײניק | — | אינערלעך is the canonical internal. |
| mid | מיטל | — | מיטל (middle). |
| medium | מיטלמעסיק | מיטעלער | מיטל is used by mid. |

### A-B

| Word | Suggestion | Alternatives | Reasoning |
|---|---|---|---|
| abandoned | פֿאַרלאָזט | איבערגעלאָזט | Participle of פֿאַרלאָזן (to abandon). |
| abbreviated | פֿאַרקירצט | אָפּגעקירצט | Participle of פֿאַרקירצן (to shorten). |
| abstract | תּמצית | — | תּמצית (essence, abstract). |
| accent | אַקצענט | — | International. |
| actions | פּעולות | — | Plural of פּעולה (action). |
| adding | צולײגנדיק | — | Present participle of צולײגן (add). |
| address | אַדרעס | — | אַדרעס (address). |
| amount | כּמות | סומע | כּמות (quantity, amount). |
| analyzer | אַנאַליזירער | אַנאַליזאַטאָר | אַנאַליזירן + -ער (agent). |
| anchor | אַנקער | — | אַנקער (anchor). |
| angle | ווינקלמאָס | ווינקל,  שרעג | ווינקל itself is the suggested corner; if corner becomes עק, angle can take ווינקל. |
| angular | ווינקלדיק | — | ווינקל + -דיק. |
| animatable | אַנימירבאַר | — | אַנימירן + -באַר. |
| animator | אַנימירער | — | אַנימירן + -ער. |
| annotation | אָנמערקונג | — | אָנמערקונג (note, remark). |
| answer | תּשובֿה | — | ענטפֿער is response. |
| appending | אָנהענגענדיק | — | Present participle of אָנהענגען (append). |
| apply | אָנווענדן | — | אָנווענדן (to apply). |
| area | שטח | פֿלאַך | שטח (area, surface). |
| arguments | אַרגומענטן | — | Plural of אַרגומענט. |
| attribute | אַטריבוט | — | International. |
| author | מחבר | — | מחבר (author). |
| authors | מחברים | — | Plural of מחבר. |
| average | דורכשניט | מיטל | דורכשניט (average). |
| averages | דורכשניטן | — | Plural of דורכשניט. |
| axis | אַקס | אַקסע | אַקס (axis, axle). |
| axes | אַקסן | — | Plural of אַקס. |
| bad | שלעכט | — | שלעכט (bad). |
| badge | אָפּצײכן | — | אָפּצייכן (badge, insignia). |
| base | באַזיס | באַזע | יסוד is canonical foundation. |
| bend | בײג | — | בייג (a bend), from בייגן. |
| bindable | בינדבאַר | — | בינדן (bind) + -באַר. |
| binding | בינדונג | — | פֿאַרבינדונג is connection. |
| birth | געבורט | — | געבורט (birth). |
| blank | פּוסט | — | לײדיק is empty. |
| blocks | בלאָקן | — | Plural of בלאָק. |
| bold | פֿעט | — | פֿעט (fat; bold type). |
| book | בוך | — | בוך (book). |
| books | ביכער | — | Plural of בוך. |
| bounce | אָפּשפּרונג | — | אָפּ- + שפּרונג (jump): rebound. |
| bounds | גרענעצן | — | Plural of גרענעץ (border, limit). |
| brightness | העלקײט | — | העל (bright) + -קייט. |
| builder | בויער | — | בויען (build) + -ער. |

### C-D

| Word | Suggestion | Alternatives | Reasoning |
|---|---|---|---|
| cancellation | אָפּזאָג | אָפּזאָגונג | Noun of אָפּזאָגן (cancel). |
| cap | היטל | — | היטל (little cap). |
| capitalize | קאַפּיטאַליזירן | — | International. |
| capitalized | קאַפּיטאַליזירט | — | Participle of קאַפּיטאַליזירן. |
| capsule | קאַפּסל | — | קאַפּסל (capsule). |
| caption | אונטערשריפֿט | — | אונטער (under) + שריפֿט. |
| card | קאַרטל | קאַרטע | קאַרטל (little card). |
| cascade | קאַסקאַד | — | International. |
| cased | געשריבן | אותיִרט | Pairs with גרויסגעשריבן and קלײנגעשריבן. |
| cases | פֿאַלן | — | The plural of a keyword's word; also the verb 'to fall'. |
| centered | צענטרירט | — | Participle of צענטרירן. |
| changed | געענדערט | — | Participle of ענדערן (change). |
| characters | אותיות | — | Plural of אות. |
| charts | דיאַגראַמען | — | Plural of דיאַגראַם. |
| city | שטאָט | — | שטאָט (city). |
| cities | שטעט | — | Plural of שטאָט. |
| clear | דורכזיכטיק | קלאָר | Pairs with opacity אומדורכזיכטיקײט; קלאָר is one letter from קלאַס (class). |
| clip | אָפּשנײַדן | — | אָפּ- + שנײַדן (cut). |
| clipped | אָפּגעשניטן | — | Participle of אָפּשנײַדן. |
| closed | פֿאַרמאַכט | — | Participle of פֿאַרמאַכן (close). |
| cloudy | פֿאַרוואָלקנט | וואָלקנדיק | פֿאַרוואָלקנט (cloudy). |
| codable | קאָדירבאַר | — | קאָדירן + -באַר. |
| code | קאָד | — | קאָד (code). |
| collapsing | צוזאַמענדריקנדיק | — | צונויפֿלײגן is reduce. |
| colors | קאָלירן | — | Plural of קאָליר. |
| combined | קאָמבינירט | — | Participle of קאָמבינירן. |
| command | באַפֿעל | קאָמאַנדע | באַפֿעל (command). |
| comparable | פֿאַרגלײַכבאַר | — | פֿאַרגלײַכן + -באַר. |
| comparison | פֿאַרגלײַך | — | Noun of פֿאַרגלײַכן. |
| component | באַשטאַנדטײל | קאָמפּאָנענט | באַשטאַנד + טייל (constituent part). |
| components | באַשטאַנדטײלן | — | Plural of באַשטאַנדטייל. |
| condition | באַדינג | — | צושטאַנד is state. |
| conditions | באַדינגען | — | Plural of באַדינג. |
| configuration | קאָנפֿיגוראַציע | — | International. |
| configurations | קאָנפֿיגוראַציעס | — | Plural. |
| confirmation | באַשטעטיקונג | — | Noun of באַשטעטיקן (confirm). |
| confirming | באַשטעטיקנדיק | — | Participle of באַשטעטיקן. |
| container | באַהעלטער | קאָנטײנער | באַהעלטער (container). |
| contents | אינהאַלטן | — | Plural of אינהאַלט. |
| control | קאָנטראָל | — | קאָנטראָל (control). |
| controls | קאָנטראָלן | — | Plural of קאָנטראָל. |
| convert | פֿאַרוואַנדלען | קאָנווערטירן | פֿאַרוואַנדלען (transform, convert). |
| counts | צאָלן | — | Plural of צאָל. |
| curve | קורווע | — | קורווע (curve). |
| custom | צוגעפּאַסט | — | Participle of צופּאַסן (fit, tailor). |
| dash | שטריכל | — | שטריכל (dash, little stroke). |
| days | טעג | — | Plural of טאָג. |
| decoded | דעקאָדירט | — | Participle of דעקאָדירן. |
| decoder | דעקאָדירער | — | דעקאָדירן + -ער. |
| decoding | דעקאָדירונג | — | Noun of דעקאָדירן. |
| degrees | גראַדן | — | Plural of גראַד. |
| deleting | אויסמעקנדיק | — | Participle of אויסמעקן. |
| descriptor | באַשרײַבער | — | באַשרײַבן + -ער. |
| descriptors | באַשרײַבערס | — | Plural. |
| desert | מדבר | — | מדבר (desert). |
| destination | ציל | — | ציל (goal, destination). |
| destructive | צעשטערנדיק | — | Participle of צעשטערן (destroy). |
| dialog | דיאַלאָג | — | International. |
| difficulty | שוועריקײט | — | שווער + -יקייט. |
| digit | ציפֿער | — | ציפֿער (digit). |
| dimension | דימענסיע | — | International. |
| directories | אָרדנערס | — | Plural of אָרדנער. |
| disabled | אויסגעשאַלטן | — | Participle of אויסשאַלטן (switch off; toggle is שאַלטער). |
| discussion | דיסקוסיע | — | International. |
| displayed | געוויזן | — | Participle of ווײַזן (show). |
| divider | צעטײלער | — | צעטיילן + -ער. |
| domain | געביט | — | געביט (domain, area). |
| donut | בײגל | פּאָנטשיק | Stretched meaning on purpose. |
| draft | אָנוואַרף | — | אָנוואַרף (draft, sketch). |
| drag | שלעפּן | — | שלעפּן (to drag). |
| dragging | שלעפּנדיק | — | Participle of שלעפּן. |

### E-H

| Word | Suggestion | Alternatives | Reasoning |
|---|---|---|---|
| ease | גרינגקײט | — | גרינג (easy) + -קייט. |
| easy | גרינג | — | גרינג (easy). |
| edge | קאַנט | — | ראַנד is border. |
| editing | רעדאַקטירנדיק | — | Participle of רעדאַקטירן. |
| editor | רעדאַקטאָר | — | International. |
| effect | עפֿעקט | — | International. |
| enabled | אײַנגעשאַלטן | — | Participle of אײַנשאַלטן (switch on). |
| encoder | קאָדירער | — | קאָדירן + -ער. |
| encoding | קאָדירונג | — | Noun of קאָדירן. |
| ended | געענדיקט | — | Participle of ענדיקן (finish). |
| entry | אײַנטראָג | — | אײַנטראָג (entry). |
| entries | אײַנטראָגן | — | Plural of אײַנטראָג. |
| enumerated | נומערירט | — | Participle of נומערירן (number). |
| enumeration | אויסרעכענונג | — | Noun of אויסרעכענען (enumerate). |
| equatable | גלײַכבאַר | — | גלײַך + -באַר. |
| equivalent | עקוויוואַלענט | — | International. |
| escaping | אַנטלויפֿנדיק | — | Participle of אַנטלויפֿן (escape). |
| excerpt | אויסצוג | — | אויסצוג (excerpt). |
| existing | עקזיסטירנדיק | — | Participle of עקזיסטירן. |
| exists | עקזיסטירט | — | 3rd person singular of עקזיסטירן. |
| explorer | פֿאָרשער | — | פֿאָרשער (explorer). |
| expressible | אויסדריקבאַר | — | אויסדריקן + -באַר. |
| expression | אויסדרוק | — | אויסדרוק (expression). |
| extract | אַרויסציִען | — | אַרויס + ציִען (pull). |
| fatal | פֿאַטאַל | — | International. |
| favorite | באַליבט | — | באַליבט (favorite). |
| favorites | באַליבטע | — | באַליבט with the plural ending. |
| fetcher | ברענגער | — | ברענגען + -ער. |
| files | טעקעס | — | Plural of טעקע. |
| fill | אָנפֿילן | — | פֿילן also means 'to feel'. |
| finished | פֿאַרענדיקט | — | Participle of פֿאַרענדיקן. |
| fit | פּאַסן | — | פּאַסן (to fit). |
| flag | פֿענדל | פֿאָן | פֿאָן is one letter from פֿאַר (for), פֿאַל (case) and טאָן (do). |
| flat | פֿלאַך | — | פֿלאַך (flat). |
| folder | פּאַפּקע | מאַפּע | אָרדנער is directory. |
| forest | וואַלד | — | וואַלד (forest). |
| form | פֿאָרמולאַר | — | פֿאָרעם is shape. |
| formatted | פֿאָרמאַטירט | — | Participle of פֿאָרמאַטירן. |
| formatting | פֿאָרמאַטירונג | — | Noun of פֿאָרמאַטירן. |
| found | געפֿונען | — | Participle of געפֿינען. |
| fraction | פֿראַקציע | ברעכל | פֿראַקציע (fraction). |
| frequency | אָפֿטקײט | — | אָפֿט + -קייט. |
| frequencies | אָפֿטקײטן | — | Plural. |
| frequent | אָפֿט | — | אָפֿט (often, frequent). |
| function | פֿונקציאָן | — | פֿונקציע is canonical func. |
| garnish | באַפּוצונג | — | Noun of באַפּוצן (adorn). |
| geometry | געאָמעטריע | — | International. |
| gradient | גראַדיענט | — | International. |
| grouped | גרופּירט | — | Participle of גרופּירן. |
| grouping | גרופּירונג | — | Noun of גרופּירן. |
| groups | גרופּעס | — | Plural of גרופּע. |
| handle | הענטל | — | הענטל (handle). |
| harbor | האַוון | — | האַוון (harbor). |
| hard | שווער | — | שווער (hard). |
| hashable | האַשירבאַר | — | האַשירן + -באַר. |
| header | קאָפּ | — | קאָפּ (head; letterhead). |
| headline | קעפּל | — | קעפּל (headline). |
| heat | היץ | — | היץ (heat). |
| help | הילף | — | הילף (help). |
| highest | העכסטער | — | העכסט with the adjective ending. |
| highlighted | אויסגעהויבן | — | Participle of אויסהייבן (emphasize). |
| hours | שעהען | — | Plural of שעה. |
| hue | שאַטירונג | — | טאָן is canonical do. |
| hues | שאַטירונגען | — | Plural. |

### I-O

| Word | Suggestion | Alternatives | Reasoning |
|---|---|---|---|
| ideal | אידעאַל | — | International. |
| identifiable | אידענטיפֿיצירבאַר | — | אידענטיפֿיצירן + -באַר. |
| identifier | אידענטיפֿיקאַטאָר | — | International. |
| ignore | איגנאָרירן | — | International. |
| ignores | איגנאָרירט | — | 3rd person singular. |
| including | אַרײַנגערעכנט | — | אַרײַנגערעכנט (including). |
| indices | אינדעקסן | — | Plural of אינדעקס. |
| indigo | אינדיגאָ | — | International. |
| infinity | אומענדלעכקײט | — | אומענדלעך + -קייט. |
| info | אינפֿאָ | — | Short for אינפֿאָרמאַציע. |
| ingredient | אינגרעדיענט | — | International. |
| ingredients | אינגרעדיענטן | — | Plural. |
| initial | אָנפֿאַנגיק | ערשטיק | אָנפֿאַנג (beginning) + -יק. |
| insensitive | אומעמפּפֿינדלעך | — | אומ- + עמפּפֿינדלעך. |
| inset | אײַנרוק | — | אײַנרוק (indent). |
| intermediate | צווישנדיק | — | צווישן + -דיק. |
| interpolation | אינטערפּאָלאַציע | — | International. |
| interval | משך | — | אינטערוואַל is range. |
| inverse | אומגעקערט | — | Participle of אומקערן. |
| items | זאַכן | — | Plural of זאַך. |
| iterable | איטערירבאַר | — | איטערירן + -באַר. |
| joined | צונויפֿגעבונדן | — | Participle of צונויפֿבינדן. |
| keyboard | קלאַוויאַטור | — | International. |
| keys | שליסלען | — | Plural of שליסל. |
| kind | סאָרט | מין,  אַרט | מין is one letter from אין (in). |
| labeled | באַצעטלט | — | באַ- + צעטל. |
| labels | צעטלען | — | Plural of צעטל. |
| large | גרויס | — | גרויס (large). |
| layout | אויסלײג | — | אויסלייג (layout). |
| leaf | בלעטל | — | בלעטל (leaf). |
| legend | לעגענדע | — | International. |
| letter | בוכשטאַב | — | אות is character. |
| library | ביכערײַ | ביבליאָטעק | ביבליאָטעק is canonical library-name (question A3). |
| limit | לימיט | — | International. |
| linear | לינעאַר | — | International. |
| lines | ליניעס | — | Plural of ליניע. |
| link | פֿאַרבינדער | לינק | לינק is one letter from לינקס (left). |
| loader | לאָדער | — | לאָדן + -ער. |
| locale | לאָקאַל | — | International. |
| localized | לאָקאַליזירט | — | Participle. |
| locations | ערטער | — | Plural of אָרט. |
| long | לאַנג | — | לאַנג (long). |
| longest | לענגסטער | — | Superlative of לאַנג. |
| lowercased | קלײנגעשריבן | — | קלײן + געשריבן. |
| lowest | נידעריקסטער | — | Superlative of נידעריק. |
| magnification | פֿאַרגרעסערונג | — | Noun of פֿאַרגרעסערן. |
| magnify | פֿאַרגרעסערן | — | פֿאַרגרעסערן (magnify). |
| marks | צײכנס | — | Plural of צייכן. |
| markup | מאַרקירונג | — | Noun of מאַרקירן. |
| match | טרעף | — | טרעף (hit, match). |
| matched | געטראָפֿן | — | Participle of טרעפֿן. |
| matcher | טרעפֿער | — | טרעפֿן + -ער. |
| matches | טרעפֿן | — | Plural of טרעף; also the verb. |
| matching | טרעפֿנדיק | — | Participle of טרעפֿן. |
| material | מאַטעריאַל | — | International. |
| measure | מעסטן | — | מעסטן (measure). |
| measured | געמאָסטן | — | Participle of מעסטן. |
| measuring | מעסטנדיק | — | Participle of מעסטן. |
| metric | מעטריק | — | International. |
| minimum | מינדסטער | — | מינימום is min. |
| minutes | מינוטן | — | Plural of מינוט. |
| mode | מאָדוס | — | International. |
| modifier | מאָדיפֿיקאַטאָר | — | International. |
| monospaced | גלײַכברײט | — | גלײַך + ברייט. |
| monotone | מאָנאָטאָן | — | International. |
| monthly | חודשלעך | — | חודש + -לעך. |
| mountain | באַרג | — | באַרג (mountain). |
| move | רוקן | — | רוקן (shift, move). |
| namespace | נאָמענגעביט | — | נאָמען + געביט. |
| needed | נײטיק | — | נייטיק (needed). |
| newline | שורהבראָך | — | שורה + בראָך (break). |
| newlines | שורהבראָכן | — | Plural. |
| nullify | אַנולירן | — | International. |
| observable | באַאָבאַכטבאַר | — | באַאָבאַכטן + -באַר. |
| observation | באַאָבאַכטונג | — | Noun of באַאָבאַכטן. |
| occurrences | פֿאָרקומענישן | — | Plural of פֿאָרקומעניש. |
| offset | פֿאַררוקונג | — | Noun of פֿאַררוקן. |
| offsets | פֿאַררוקונגען | — | Plural. |
| omitted | אויסגעלאָזט | — | Participle of אויסלאָזן. |
| opacity | אומדורכזיכטיקײט | — | אומ- + דורכזיכטיק + -קייט. |
| option | אָפּציע | — | International. |
| options | אָפּציעס | — | Plural. |
| orange | אָראַנזש | מאַראַנץ | French orange. |
| ordered | געאָרדנט | — | Participle of אָרדענען. |
| origin | אורשפּרונג | — | אורשפּרונג (origin). |
| outcome | אויסגאַנג | — | אויסגאַנג (outcome). |
| overall | אינגאַנצן | — | אינגאַנצן (altogether). |
| overflow | איבערפֿלוס | — | איבערפֿלוס (overflow). |
| overlay | איבערלײג | — | איבער + לייג. |

### P-S

| Word | Suggestion | Alternatives | Reasoning |
|---|---|---|---|
| page | זײַט | בלאַט | זײַט (page; also side). |
| parsable | צעגלידערבאַר | — | צעגלידערן + -באַר. |
| parse | צעגלידערן | פּאַרסירן | צעגלידערן (analyze into parts). |
| pattern | מוסטער | — | מוסטער (pattern). |
| persistent | בלײַביק | — | בלײַביק (lasting). |
| phase | פֿאַזע | — | International. |
| pieces | שטיקער | — | Plural of שטיק. |
| pinch | קניפּ | — | קניפּ (pinch). |
| placement | פּלאַצירונג | — | Noun of פּלאַצירן. |
| plain | פּשוט | — | פּשוט (plain, simple). |
| plate | טעלער | — | טעלער (plate). |
| plot | צײכענונג | — | צייכענונג (drawing). |
| plottable | צײכענבאַר | — | צייכענען + -באַר. |
| points | פּונקטן | — | Plural of פּונקט. |
| position | פּאָזיציע | — | International. |
| precision | פּינקטלעכקײט | — | פּינקטלעך + -קייט. |
| precondition | פֿאָרבאַדינג | — | פֿאָר + באַדינג. |
| predicate | פּרעדיקאַט | — | International. |
| presented | פֿאָרגעשטעלט | — | Participle of פֿאָרשטעלן. |
| press | דריק | — | דריק (press). |
| pretty | שײן | — | שיין (pretty). |
| primary | ערשטראַנגיק | — | ערשט + ראַנג + -יק. |
| printed | געדרוקט | — | Participle of דרוקן. |
| process | פּראָצעס | — | International. |
| prompt | אָנווײַז | — | אָנזאָג is message. |
| properties | אײגנשאַפֿטן | — | Plural of אייגנשאַפֿט. |
| proxy | פֿאַרטרעטער | — | פֿאַרטרעטער (representative). |
| publication | פּובליקאַציע | — | International. |
| purple | לילאַ | — | לילאַ (purple). |
| quantity | קוואַנטיטעט | — | International. |
| radial | ראַדיאַל | — | International. |
| rainfall | רעגנפֿאַל | — | רעגן + פֿאַל. |
| rainy | רעגנדיק | — | רעגן + -דיק. |
| ranges | אינטערוואַלן | — | Plural of אינטערוואַל. |
| ranked | ראַנגירט | — | Participle of ראַנגירן. |
| rated | אָפּגעשאַצט | — | Participle of אָפּשאַצן. |
| rating | אָפּשאַצונג | — | Noun of אָפּשאַצן. |
| ratio | פֿאַרהעלטעניש | — | פֿאַרהעלטעניש (ratio). |
| raw | רוי | — | רוי (raw). |
| reader | לײענער | — | לייענען + -ער. |
| reading (activity) | לײענונג | — | Noun of לייענען. |
| reading (measurement) | אָפּלײענונג | — | Noun of אָפּלייענען. |
| readings | אָפּלײענונגען | — | Plural. |
| recipe | רעצעפּט | — | International. |
| recipes | רעצעפּטן | — | Plural. |
| rect | רעקט | — | Short for rectangle. |
| rectangle | רעכטעק | — | רעכט + עק. |
| regex | רעגעקס | — | International. |
| regular | רעגולער | — | International. |
| relationship | באַציִונג | — | Noun of באַציִען. |
| replace | פֿאַרבײַטן | — | פֿאַרבײַטן (replace). |
| replacement | פֿאַרבײַטונג | — | Noun of פֿאַרבײַטן. |
| replacer | פֿאַרבײַטער | — | פֿאַרבײַטן + -ער. |
| replacing | פֿאַרבײַטנדיק | — | Participle of פֿאַרבײַטן. |
| report | באַריכט | — | באַריכט (report). |
| reports | באַריכטן | — | Plural. |
| representable | פֿאָרשטעלבאַר | — | פֿאָרשטעלן + -באַר. |
| resolution | לײזונג | — | לייזונג (solution). |
| reverse | איבערקערן | — | איבערקערן (turn over). |
| ring | רינג | — | רינג (ring). |
| role | ראָלע | — | International. |
| rollback | צוריקקערן | — | צוריק + קערן. |
| root | וואָרצל | — | וואָרצל (root). |
| rotation | דרײונג | — | Noun of דרייען. |
| round | קײַלעכדיק | — | קײַלעכדיק (round). |
| rounded | אָפּגעקײַלעכט | — | Participle of אָפּקײַלעכן. |
| rounding | אָפּקײַלעכונג | — | Noun of אָפּקײַלעכן. |
| rule | כּלל | — | כּלל (rule). |
| running | לויפֿנדיק | — | Participle of לויפֿן. |
| sample | פּראָבשטיק | — | פּראָבע + שטיק. |
| saturation | זעטיקונג | — | Noun of זעטיקן. |
| saved | אויפֿגעהיט | — | Participle of אויפֿהיטן. |
| scale | מאַסשטאַב | — | מאַסשטאַב (scale). |
| schema | סכעמע | — | International. |
| scheme | שיטה | — | שיטה (method, scheme). |
| screen | עקראַן | — | International. |
| scroll | בלעטערן | — | בלעטערן (leaf through). |
| scrollable | בלעטערבאַר | — | בלעטערן + -באַר. |
| searchable | זוכבאַר | — | זוכן + -באַר. |
| seasonal | סעזאָנעל | — | International. |
| secondary | צווײטראַנגיק | — | צוויי + ראַנג + -יק. |
| seconds | סעקונדעס | — | Plural of סעקונדע. |
| sector | סעקטאָר | — | International. |
| seed | זאָמען | — | זאָמען (seed). |
| segmented | סעגמענטירט | — | Participle. |
| selected | אויסגעקליבן | — | Participle of אויסקלײַבן. |
| semibold | האַלבפֿעט | — | האַלב + פֿעט. |
| sentence | זאַץ | — | זאַץ (sentence). |
| separated | אָפּגעטײלט | — | Participle of אָפּטיילן. |
| separator | אָפּטײלער | — | אָפּטיילן + -ער. |
| settled | באַרויִקט | — | Participle of באַרויִקן. |
| short | קורץ | — | קורץ (short). |
| shortcut | קיצורדרך | — | קיצור + דרך. |
| showing | ווײַזנדיק | — | Participle of ווײַזן. |
| shows | ווײַזט | — | 3rd person singular of ווײַזן. |
| shuffle | מישן | — | מישן (mix, shuffle). |
| sidebar | זײַטפּאַס | — | זײַט + פּאַס. |
| skips | איבערשפּרינגט | — | 3rd person singular of איבערשפּרינגען. |
| snappy | פֿלינק | — | פֿלינק (brisk). |
| sources | מקורות | — | Plural of מקור. |
| space | רוים | — | רוים (space). |
| spacer | צווישנרוים | — | צווישן + רוים. |
| spatial | רוימלעך | — | רוים + -לעך. |
| specification | ספּעציפֿיקאַציע | — | International. |
| spinning | דרײענדיק | — | Participle of דרייען. |
| split | צעשפּאַלטן | — | צעשפּאַלטן (split). |
| spring | פֿעדער | — | פֿעדער (spring; also feather). |
| stacked | אָנגעהויפֿט | — | Participle of אָנהויפֿן. |
| stacking | אָנהויפֿונג | — | Noun of אָנהויפֿן. |
| stage | בינע | — | בינע (stage). |
| standard | סטאַנדאַרט | — | International. |
| starting | אָנהײבנדיק | — | Participle of אָנהייבן. |
| state | צושטאַנד | — | צושטאַנד (state). |
| statistics | סטאַטיסטיק | — | International. |
| step | טראָט | — | טראָט (step). |
| steps | טריט | — | Plural of טראָט. |
| stepper | שריטער | — | שריט + -ער. |
| stored | געשפּײַכלערט | — | Participle of שפּײַכלערן. |
| stormy | שטורעמדיק | — | שטורעם + -דיק. |
| strategy | סטראַטעגיע | — | International. |
| stride | שפּאַן | — | שפּאַן (stride). |
| stroke | שטריך | — | שטריך (stroke). |
| studio | סטודיע | — | International. |
| subcommands | אונטערבאַפֿעלן | — | אונטער + באַפֿעלן. |
| subheadline | אונטערקעפּל | — | אונטער + קעפּל. |
| subpath | אונטערוועג | — | אונטער + וועג. |
| substring | אונטערשטריקל | — | אונטער + שטריקל. |
| summarize | רעזומירן | — | French résumer. |
| summary | רעזומע | קיצור | French résumé. |
| sunny | זוניק | — | זון + -יק. |
| sunshine | זונשײַן | — | זון + שײַן. |
| swatch | מוסטערל | — | מוסטער + -ל. |
| sway | שאָקלען | — | שאָקלען (sway). |
| swing | שוואַנק | — | שוואַנק (fluctuation). |
| symbol | סימבאָל | — | International. |
| system | סיסטעם | — | International. |

### T-Z

| Word | Suggestion | Alternatives | Reasoning |
|---|---|---|---|
| tag | עטיקעט | — | French étiquette. |
| tagged | עטיקעטירט | — | Participle of עטיקעטירן. |
| tags | עטיקעטן | — | Plural. |
| temperature | טעמפּעראַטור | — | International. |
| temporary | צײַטווײַליק | — | צײַטווײַליק (temporary). |
| terminator | ענדצײכן | — | ענד + צייכן. |
| tick | קרעסל | — | קרעסל (tick mark). |
| tint | באַפֿאַרבונג | — | Noun of באַפֿאַרבן. |
| toolbar | געצײַגפּאַס | — | געצײַג + פּאַס. |
| total | טאָטאַל | גאַנץ | International. |
| transient | דורכגײענדיק | — | Participle of דורכגיין. |
| transition | איבערגאַנג | — | איבערגאַנג (transition). |
| translation (geometry) | פֿאַרשיבונג | — | Noun of פֿאַרשיבן. |
| trends | טענדענצן | — | Plural of טענדענץ. |
| trim | אָפּשערן | — | אָפּ + שערן. |
| trimming | אָפּשערנדיק | — | Participle of אָפּשערן. |
| undo | צוריקדרײען | — | צוריק + דרייען. |
| unique | אײנציקאַרטיק | — | איינציקאַרטיק (unique). |
| unit | אײנהײט | — | איינהייט (unit). |
| unreadable | אומלײענבאַר | — | אומ- + לייענבאַר. |
| unstacked | אומאָנגעהויפֿט | — | אומ- + אָנגעהויפֿט. |
| updating | דערהײַנטיקנדיק | — | Participle of דערהײַנטיקן. |
| upper | אויבערשט | גרויס | אויבערשט (upper). |
| uppercased | גרויסגעשריבן | — | גרויס + געשריבן. |
| values | ווערטן | — | Plural of ווערט. |
| visibility | זעבאַרקײט | — | זעבאַר + -קייט. |
| visible | זעבאַר | — | זעבאַר (visible). |
| weather | וועטער | — | וועטער (weather). |
| weight | געוויכט | וואָג | וואָג is one letter from וואָך (week). |
| wetness | נאַסקײט | — | נאַס + -קייט. |
| whitespace | פּוסטרוים | — | פּוסט + רוים. |
| whitespaces | פּוסטרוימען | — | Plural. |
| wide | אויסגעשפּרײט | — | ברײט is width. |
| wobble | וואַקלען | — | וואַקלען (wobble). |
| word | וואָרט | — | וואָרט (word). |
| words | ווערטער | — | Plural of וואָרט. |
| wrapped | אײַנגעוויקלט | — | Participle of אײַנוויקלען. |
| zero | נול | — | נול (zero). |
| zone | זאָנע | — | International. |

### code viewer (fifth app)

| Word | Suggestion | Alternatives | Reasoning |
|---|---|---|---|
| ASCII | אַסקי״י | אַסק״י | A → אַ, S → ס, C → ק, I → י, I → י. |
| NS | נ״ס | — | N → נ, S → ס. |
| UT | ו״ט | — | U → ו, T → ט. |
| u | אוּ | — | Yiddish name of the Latin letter U. |
| objc | אָבדזשסי | — | objc (Objective-C) in Hebrew letters. |
| cocoa | קאַקאַאָ | — | Cocoa, the framework's name. |
| latin | לאַטײַניש | — | לאַטײַן + -יש. |
| yiddish | ייִדיש | — | ייִדיש (Yiddish). |
| unicode | יוניקאָד | — | The English name Unicode. |
| bidi | בידי | צווײריכטיק | The English abbreviation bidi (bidirectional). |
| allowed | צוגעלאָזט | — | דערלויבט is allows. |
| allows | דערלויבט | — | 3rd person singular of דערלויבן. |
| ascending | אַרויפֿגײענדיק | — | Participle of אַרויפֿגיין. |
| attributed | אַטריבוטירט | — | Participle. |
| attributes | אַטריבוטן | — | Plural of אַטריבוט. |
| autohides | אויטאָבאַהאַלט | — | אויטאָ- + באַהאַלט (3rd person singular of באַהאַלטן). |
| automatic | אויטאָמאַטיש | — | International. |
| block | בלאָק | — | בלאָק (block). |
| borderless | ראַנדלאָז | — | ראַנד + -לאָז (-less). |
| bundled | אײַנגעבינטלט | — | Participle from בינטל (bundle). |
| can | קען | — | קען (can). |
| children | קינדער | — | קינדער (children). |
| choosing | קלײַבנדיק | — | Participle of קלײַבן (choose). |
| comment | באַמערקונג | — | באַמערקונג (remark, comment). |
| conforming | שטימענדיק | — | Participle of שטימען (agree, conform). |
| coordinator | קאָאָרדינאַטאָר | — | International. |
| corrupt | צעקאַליעט | — | צע- + קאַליע (spoiled; Slavic). |
| deepest | טיפֿסטער | — | Superlative of טיף. |
| depth | טיפֿקײט | — | טיף + -קייט. |
| detection | דערקענונג | — | Noun of דערקענען. |
| direction | ריכטונג | — | ריכטונג (direction). |
| document | דאָקומענט | — | International. |
| editable | רעדאַקטירבאַר | — | רעדאַקטירן + -באַר. |
| emit | אַרויסגעבן | — | אַרויס + געבן. |
| enumerator | אויסרעכענער | — | אויסרעכענען + -ער. |
| escaped | אַנטלאָפֿן | — | Participle of אַנטלויפֿן. |
| exit | יציאה | אַרויסגאַנג | אַרויסגאַנג is one letter from outcome אויסגאַנג. |
| expected | דערוואַרט | — | Participle of דערוואַרטן. |
| exponent | עקספּאָנענט | — | International. |
| exported | עקספּאָרטירט | — | Participle. |
| focus | פֿאָקוס | — | International. |
| focused | פֿאָקוסירט | — | Participle. |
| folders | פּאַפּקעס | — | Plural of פּאַפּקע. |
| harness | געשפּאַן | — | געשפּאַן (harness, team of horses). |
| has | האָט | — | האָט (has). |
| hash | האַש | — | International. |
| hashes | האַשן | — | Plural. |
| hexadecimal | העקסאַדעצימאַל | — | International. |
| highlight | אויסהײבן | — | אויסהייבן (emphasize). |
| highlighter | אויסהײבער | — | אויסהייבן + -ער. |
| hit | אָנריר | — | טרעף is match. |
| icon | בילדל | איקאָנקע | בילדל (little picture). |
| ignorable | איגנאָרירבאַר | — | איגנאָרירן + -באַר. |
| ignored | איבערגעזען | — | איגנאָרירט is ignores. |
| importer | אימפּאָרטירער | — | אימפּאָרטירן + -ער. |
| inside | דרינען | — | אינעווײניק is inner. |
| invisible | אומזעבאַר | — | אומ- + זעבאַר. |
| keyword | שליסלוואָרט | — | שליסל + וואָרט. |
| keywords | שליסלווערטער | — | Plural. |
| level | מדרגה | — | מדרגה (level, degree). |
| marker | מאַרקער | — | International. |
| middle | מיטן | — | מיטן (middle). |
| most | מערסט | — | מערסט (most). |
| mutable | ענדערבאַר | — | ענדערן + -באַר. |
| node | קנופּ | — | קנופּ (knot, node). |
| nodes | קנופּן | — | Plural. |
| objects | אָביעקטן | — | Plural of אָביעקט. |
| opening | עפֿענענדיק | — | Participle of עפֿענען. |
| pane | שויב | — | שויב (window pane). |
| panes | שויבן | — | Plural. |
| paragraph | פּאַראַגראַף | — | International. |
| pink | ראָזעווע | — | ראָזעווע (pink). |
| positions | פּאָזיציעס | — | Plural. |
| pound | פֿונט | — | פֿונט (pound). |
| primitive | פּרימיטיוו | — | International. |
| punctuation | אינטערפּונקציע | — | אינטערפּונקציע (punctuation). |
| quotes | ציטאַטן | — | Plural of ציטאַט. |
| readable | לײענבאַר | — | לייענען + -באַר. |
| registrar | רעגיסטראַטאָר | — | International. |
| repeating | איבערחזרנדיק | — | Participle of איבערחזרן (the suggested repeat). |
| resource | רעסורס | — | International. |
| satisfy | באַפֿרידיקן | — | באַפֿרידיקן (satisfy). |
| scalar | סקאַלאַר | — | International. |
| scalars | סקאַלאַרן | — | Plural. |
| scan | דורכקוקן | — | דורך + קוקן. |
| scanner | דורכקוקער | — | דורכקוקן + -ער. |
| scroller | בלעטערער | — | בלעטערן + -ער. |
| scrollers | בלעטערערס | — | Plural. |
| selectable | אויסקלײַבבאַר | — | אויסקלײַבן + -באַר. |
| sendable | שיקבאַר | — | שיקן + -באַר. |
| shown | באַוויזן | — | געוויזן is displayed. |
| sign | סימן | — | סימן (sign). |
| skip | איבערשפּרינגען | — | איבערשפּרינגען (skip). |
| slice | שניט | — | שניט (slice, cut). |
| spans | שפּאַנען | — | Plural of שפּאַן. |
| starts | אָנהײבט | — | 3rd person singular of אָנהייבן, unseparated. |
| storage | אויפֿבאַוואַרונג | — | אויפֿבאַוואַרונג (storage, keeping). |
| syntax | סינטאַקס | — | International. |
| teal | ימגרין | — | ים (sea) + גרין. |
| testing | טעסטירנדיק | — | פּרובירן is the keyword try. |
| token | טאָקען | — | International. |
| tokens | טאָקענס | — | Plural. |
| tracked | נאָכגעשפּירט | — | Participle of נאָכשפּירן. |
| tree | בוים | — | בוים (tree). |
| truncation | אָפּהאַקונג | — | Noun of אָפּהאַקן (cut off). |
| tuple | טופּל | — | International. |
| types | טיפּן | — | Plural of טיפּ. |
| viewer | קוקער | — | קוקן + -ער. |
| viewing | קוקנדיק | — | Participle of קוקן. |
| workspace | אַרבעטפּלאַץ | — | אַרבעט + פּלאַץ. |
| wrapper | אײַנוויקל | — | אײַנוויקל (wrapper). |
| writing | שרײַבנדיק | — | Participle of שרײַבן. |
| zip | צונויפֿפּאָרן | — | צונויפֿ + פּאָרן (pair). |

## Real symbol names as they would read

46 real names from the SYMBOLS files, converted by the real `GikhCore.NameConverter` with the
workspace lexicon (`rt/`), each also converted back: all 46 come back to exactly the same English
scalars with no issue.

| English | Yiddish |
|---|---|
| `foregroundStyle` | פֿאָרגרונט־סטיל |
| `navigationDestination` | נאַוויגאַציע־ציל |
| `replacingOccurrences` | פֿאַרבײַטנדיק־פֿאָרקומענישן |
| `chartXAxis` | דיאַגראַם־איקס־אַקס |
| `isEmpty` | איז־לײדיק |
| `HTTPURLResponse` | הטטפור״ל־ענטפֿער |
| `JSONDecoder` | דזשסאָ״ן־דעקאָדירער |
| `URLSession` | ור״ל־זיצונג |
| `appendingPathComponent` | אָנהענגענדיק־וועג־באַשטאַנדטײל |
| `deletingLastPathComponent` | אויסמעקנדיק־לעצטער־וועג־באַשטאַנדטײל |
| `trimmingCharacters` | אָפּשערנדיק־אותיות |
| `CaseIterable` | ״פֿאַל־איטערירבאַר |
| `allCases` | אַלע־פֿאַלן |
| `ObjCBool` | ״אָבדזש־צע־בול |
| `CGFloat` | ק״ג־שוועבצאָל |
| `HStack` | ״האַ־קופּע |
| `VStack` | ״ווע־קופּע |
| `ZStack` | ״צעט־קופּע |
| `LinearGradient` | ״לינעאַר־גראַדיענט |
| `RoundedRectangle` | ״אָפּגעקײַלעכט־רעכטעק |
| `chartYScale` | דיאַגראַם־איגרעק־מאַסשטאַב |
| `AxisMarks` | ״אַקס־צײכנס |
| `AnnotationOverflowResolution` | ״אָנמערקונג־איבערפֿלוס־לײזונג |
| `FloatingPointRoundingRule` | ״שוועבנדיק־פּונקט־אָפּקײַלעכונג־כּלל |
| `secondsFromGMT` | סעקונדעס־פֿון־גמ״ט |
| `ISO8601FormatStyle` | איס״אָ8601־פֿאָרמאַט־סטיל |
| `uuidString` | וּוּיד־שטריקל |
| `persistentModelID` | בלײַביק־מאָדעל־אי״ד |
| `PersistentIdentifier` | ״בלײַביק־אידענטיפֿיקאַטאָר |
| `ModelContainer` | ״מאָדעל־באַהעלטער |
| `FetchDescriptor` | ״ברענגען־באַשרײַבער |
| `SortDescriptor` | ״סאָרטירן־באַשרײַבער |
| `LongPressGesture` | ״לאַנג־דריק־זשעסט |
| `matchedGeometryEffect` | געטראָפֿן־געאָמעטריע־עפֿעקט |
| `keyboardShortcut` | קלאַוויאַטור־קיצורדרך |
| `NavigationSplitView` | ״נאַוויגאַציע־צעשפּאַלטן־בליק |
| `fileExists` | טעקע־עקזיסטירט |
| `contentsOfDirectory` | אינהאַלטן־פֿונעם־אָרדנער |
| `isWhitespace` | איז־פּוסטרוים |
| `localizedCaseInsensitiveContains` | לאָקאַליזירט־פֿאַל־אומעמפּפֿינדלעך־אַנטהאַלט |
| `SwiftUI` | ״גיך־ו״י |
| `UTType` | ו״ט־טיפּ |
| `NSViewRepresentable` | נ״ס־בליק־פֿאָרשטעלבאַר |
| `allowsHitTesting` | דערלויבט־אָנריר־טעסטירנדיק |
| `UInt32` | ״אוּ־גאַנץ32 |
| `isASCII` | איז־אַסקי״י |

## Verification

All run in the foreground with `NO_COLOR=1` in the workspace.

```
$ swift build -Xswiftc -warnings-as-errors
Build complete!
$ $(swift build --show-bin-path)/gikh lexicon --check lexicon
lexicon: 951 entries, 1007 candidates, no conflicts                        (exit 0)
$ bash scripts/checks/W02.9.sh     lexicon/ loads cleanly                    (exit 0)
$ bash scripts/checks/W02.10.sh    the keyword entries build a table with no collision and no missing word (exit 0)
$ bash scripts/checks/W03.7.sh     keyword table: 114 rows (32 canonical, 82 suggested), 0 issues;
                                   compiled keyword table is current (121 lines)   (exit 0)
$ swift build --build-tests -Xswiftc -warnings-as-errors && swift test
Test run with 238 tests in 21 suites passed                                (exit 0)
```

`git diff` touches only `lexicon/suggested.yaml` and `lexicon/candidates.yaml` (+7255 lines, no
line removed); both files still begin with their earlier content byte for byte. No change under
`Sources/`, `Tests/`, `scripts/` or `lexicon/canonical.yaml`.

Script checks (`check.py`, `gen.py`, `rt/`):

- **Coverage:** all 845 words of the step-1 list have an entry; 0 missing.
- **Sharing:** no Yiddish word is used by two different English words across canonical +
  suggested (the only repeated English words are the sense pairs `set`, `open`, `reading`).
- **Characters:** every suggestion and alternative is in stored form (NFD), uses only the
  sixteen allowed pointed letters, has correct final forms, has no maqaf, and no lower-case
  word contains ״.
- **Round trip with the real converter:** every new word as written, capitalized, and inside a
  name (`makeX`): 1804 of 1807 round-trip with no issue; the 3 others are `reading`, `Reading`,
  `makeReading`, reported as ambiguous by design (two senses). All 834 framework symbol names of
  the five apps: 829 round-trip with no issue; the 5 others contain `set` (`Set`, `set`,
  `CharacterSet`, `IndexSet`, `setAttributedString`), whose two senses existed before this
  draft. All 422 own-identifier words: 419 clean; the 3 others are `open`, `reading`, `set`
  (sense pairs).

VERDICT: ALL WORDS COVERED — 612 new suggestions
