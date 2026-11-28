# Words for the compound keywords (task 0039) and common API vocabulary: drafts for the user's review

Files changed: `lexicon/suggested.yaml`, `lexicon/candidates.yaml` (appended sections only; the
earlier sections are untouched) and the regenerated `Sources/GikhCore/Generated/CompiledKeywordTable.swift`.
Nothing is in `canonical.yaml`; every word here is a suggestion for the user to accept, change or
reject. Generator: `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/translate2/gen_words.py` (re-running
it rewrites only its own two sections; `--job2` adds the second one).

## Job 1: the 18 words of the 14 compound keywords

### How the 14 rows are built (checked against the code)

`KeywordTable.generate(from:)` (`Sources/GikhCore/KeywordTable.swift`, docs/mode-b-lexer.md §7.2,
D-0021 item 5) strips a leading `#` and runs the English through the casing round trip of
docs/lexicon-format.md §5.1, preferring `keyword: true` entries for a word. So:

- `elseif` and `endif` are one lower-case run each: they need entries with `english: elseif` and
  `english: endif`, one Yiddish word with no maqaf (question A6).
- `colorLiteral`, `fileLiteral`, `imageLiteral`, `keyPath`, `sourceLocation`, `willSet`,
  `didSet`, `higherThan`, `lowerThan` are two words joined by a maqaf.
- `set` already exists (suggested שטעלן, `keyword: true`, sense `assign`), so `willSet` and
  `didSet` needed only `will` and `did`. No other word was already covered.
- The new entries are ordinary words (no `keyword: true`): none of their English spellings is a
  lower-case keyword in `SwiftKeywords.all`. This follows question B4's default (compounds are
  built from words).

### Table

| Word | Suggestion | Alternatives (candidates.yaml) | Reasoning |
|---|---|---|---|
| available | פֿאַראַן | בנימצא, צוטריטלעך | Everyday 'there is, available'; `#available(iOS 17, *)` reads "there is iOS 17". Pairs with נישטאָ. |
| unavailable | נישטאָ | ניטאָ, אומצוטריטלעך | The natural opposite of פֿאַראַן ('there isn't'). ניטאָ is the literary form of the same word. |
| color | קאָליר | פֿאַרב | The standard word. פֿאַרב leans to 'paint/dye' and looks like פֿאַר (`for`). |
| literal | ליטעראַל | ווערטלעכס, פֿעסטווערט | The term a programmer uses; the native ones are coinages. |
| elseif | אַנדערשאויב | אַניטאויב, אָדעראויב | The user's own אַנדערש + אויב, so #אויב / #אַנדערשאויב / #אַנדערש read as one family. |
| endif | ענדאויב | סופאויב, אויסאויב | ענד- as in ענדגילטיק. סוף is more idiomatic, but inside one word the rule turns ף into פ (סופאויב), which reads badly. |
| file | טעקע | פֿײַל | The usual Yiddish word for a computer file; already used in the suggested `fileprivate` (טעקעפּריוואַט). |
| image | בילד | אָפּבילד | The plain word. |
| key | שליסל | קלאַוויש | Works for dictionary keys and key paths; קלאַוויש is only a keyboard key. |
| path | וועג | שטעג, דרך | Natural in שליסל־וועג, טעקע־וועג, נאַוויגאַציע־וועג. |
| selector | סעלעקטאָר | אויסקלײַבער | Objective-C term, kept as a loan; אויסקלײַבער is left for SwiftUI `Picker`. |
| source | מקור | קוואַל | The standard abstract 'source'. |
| location | אָרט | לאָקאַציע, פּלאַץ | The everyday 'place'. |
| will | פֿאַרן | וועט, באַלד | 'before the …': `willSet` = פֿאַרן־שטעלן ("before setting"), `viewWillAppear` "view, before appearing". See the note below. |
| did | נאָכן | שוין, געטאָן | 'after the …': `didSet` = נאָכן־שטעלן ("after setting"). |
| higher | העכער | גרעסער | Plain comparative. גרעסער is for `greater`. |
| than | ווי | אײדער | The standard 'than' (and the reason `as` is אַלס). |
| lower | נידעריקער | קלענער | Plain comparative; also fine in `lowerBound`. קלענער is for `smaller`/`less`. |

Every alternative is its own candidates.yaml entry with origin, register, etymology and the
reason it was not placed. Each suggestion records its unpointed spelling and, where it has one,
the other ligature/two-letter spelling as variants (the same mechanical rule as the keyword draft).

**Please look at `will` → פֿאַרן first.** It is פֿאַר (the canonical `for`) plus the contracted
article ־ן, so it is close to a keyword word. I kept it because the pair פֿאַרן / נאָכן is by far
the most natural Yiddish for will/did ("before setting" / "after setting") and it was already
shown to you in question B4. If it is too close, the next best is וועט ('will', literal future)
for `will`, but then `did` has no literal partner (the Yiddish past needs a participle); באַלד /
שוין ('about to' / 'already') is the consistent pair after that.

### The resulting rows

```
#available     #פֿאַראַן              #unavailable    #נישטאָ
#colorLiteral  #קאָליר־ליטעראַל        #fileLiteral    #טעקע־ליטעראַל
#imageLiteral  #בילד־ליטעראַל          #keyPath        #שליסל־וועג
#selector      #סעלעקטאָר             #sourceLocation #מקור־אָרט
#elseif        #אַנדערשאויב            #endif          #ענדאויב
willSet        פֿאַרן־שטעלן             didSet          נאָכן־שטעלן
higherThan     העכער־ווי               lowerThan       נידעריקער־ווי
```

### Results

```
$ swift build -Xswiftc -warnings-as-errors
Build complete!
$ $(swift build --show-bin-path)/gikh lexicon --check lexicon
lexicon: 118 entries, 174 candidates, no conflicts                      (exit 0)
$ $(swift build --show-bin-path)/gikh lexicon --keyword-table lexicon > Sources/GikhCore/Generated/CompiledKeywordTable.swift
keyword table: 114 rows (32 canonical, 82 suggested) of 114 keywords, 0 issues
$ swift build --build-tests -Xswiftc -warnings-as-errors && swift test
Test run with 193 tests in 16 suites passed
$ bash scripts/checks/W02.9.sh   ->  lexicon/ loads cleanly
$ bash scripts/checks/W03.7.sh   ->  compiled keyword table is current (121 lines)
```

**114 of 114 rows**, no `noRow` and no `sharedYiddish` issue. No locked test reads the real
lexicon or pins the real table (W03Support.swift: "the tests never … read `lexicon/` and never
use `KeywordTable.compiled`"), so nothing had to be reported there. Extra checks by the generator
(python3 -I): every Yiddish word and alternative is in stored form (NFD), uses only the sixteen
allowed pointed letters, and has correct final forms.

## Job 2: common API vocabulary

Appended as a second section of `suggested.yaml` ("Common API words") with one candidates.yaml
entry per word (origin, register, etymology, the reason, and `alternatives` where there were
real ones). Same orthography defaults as the keyword draft (full YIVO pointing, question A2;
ײ/ײַ as the ligature and וו as two letters, question A1; one word with no maqaf, A6). Each
suggestion records its unpointed and other-ligature spellings as variants.

### Words added

221 words: string שטריקל; array רײע; dictionary ווערטערבוך; set (collection) מענגע; collection זאַמלונג; sequence סדרה; element עלעמענט; item זאַך; index אינדעקס; count צאָל; number נומער; value ווערט; empty לײדיק; first ערשטער; last לעצטער; min מינימום; max מאַקסימום; sum סכום; range אינטערוואַל; character אות; text טעקסט; name נאָמען; list ליסטע; order סדר; group גרופּע; table טאַבעלע; row שורה; column זײַל; append אָנהענגען; add צולײגן; insert אַרײַנשטעלן; remove אַוועקנעמען; delete אויסמעקן; contains אַנטהאַלט; map (transform) מאַפּירן; filter פֿילטרירן; reduce צונויפֿלײגן; sort סאָרטירן; sorted סאָרטירט; reversed פֿאַרקערט; print דרוקן; equal גלײַך; compare פֿאַרגלײַכן; make מאַכן; create באַשאַפֿן; update דערהײַנטיקן; load לאָדן; reload איבערלאָדן; fetch ברענגען; send שיקן; receive באַקומען; start אָנהײבן; stop אָפּשטעלן; end סוף; next קומענדיק; previous פֿריִערדיק; search זוכן; find געפֿינען; edit רעדאַקטירן; share (give) טײלן; cancel אָפּזאָגן; confirm באַשטעטיקן; reset צוריקשטעלן; refresh דערפֿרישן; encode קאָדירן; decode דעקאָדירן; open (verb) עפֿענען; save אויפֿהיטן; close פֿאַרמאַכן; read לײענען; write שרײַבן; call רופֿן; run לויפֿן; perform אויספֿירן; sleep שלאָפֿן; show ווײַזן; hide באַהאַלטן; hidden פֿאַרבאָרגן; dismiss אַוועקשיקן; appear דערשײַנען; disappear פֿאַרשווינדן; change ענדערן; check קאָנטראָלירן; test פּראָבע; error טעות; result רעזולטאַט; success הצלחה; failure מפּלה; valid גילטיק; invalid אומגילטיק; warning וואָרענונג; alert אַלאַרם; message אָנזאָג; notification מעלדונג; description באַשרײַבונג; status סטאַטוס; progress פּראָגרעס; done פֿאַרטיק; object אָביעקט; property אײגנשאַפֿט; method מעטאָד; parameter פּאַראַמעטער; argument אַרגומענט; handler באַהאַנדלער; completion פֿאַרענדיקונג; delegate שליח; manager פֿאַרוואַלטער; controller קאָנטראָלער; service דינסט; model מאָדעל; context קאָנטעקסט; query אָנפֿרעג; store שפּײַכלער; memory זכּרון; environment סביבה; main הויפּט; task אויפֿגאַבע; action פּעולה; input אַרײַנגאַב; output אַרויסגאַב; request בקשה; response ענטפֿער; session זיצונג; network נעץ; connection פֿאַרבינדונג; server סערווער; client קליענט; directory אָרדנער; bundle בינטל; shared געמײנזאַם; formatter פֿאָרמאַטירער; format פֿאָרמאַט; version ווערסיע; date דאַטע; data דאַטן; time צײַט; day טאָג; week וואָך; month חודש; year יאָר; hour שעה; minute מינוט; second (time) סעקונדע; calendar קאַלענדאַר; now איצט; today הײַנט; duration געדויער; current איצטיק; new נײַ; old אַלט; all אַלע; random צופֿעליק; distance ווײַטקײט; speed גיכקײט; app אַפּ; scene סצענע; window פֿענצטער; view בליק; body גוף; content אינהאַלט; button קנעפּל; label צעטל; toggle שאַלטער; slider רוקער; picker אויסקלײַבער; field פֿעלד; section אָפּטײל; grid גיטער; stack קופּע; navigation נאַוויגאַציע; sheet בויגן; menu מעניו; tool געצײַג; detail פּרט; preview פֿאָרויסבליק; example בײַשפּיל; title טיטל; font שריפֿט; padding פּאָלסטער; spacing אָפּשטאַנד; frame ראַם; alignment אויסגלײַכונג; center צענטער; background הינטערגרונט; foreground פֿאָרגרונט; style סטיל; shadow שאָטן; border ראַנד; corner ווינקל; radius ראַדיוס; shape פֿאָרעם; circle קרײַז; size גרײס; width ברײט; height הײך; length לענג; animation אַנימאַציע; gesture זשעסט; tap קלאַפּ; selection אויסוואַל; chart דיאַגראַם; bar פּאַס; line ליניע; point פּונקט; mark צײכן; dark טונקל; light ליכטיק; red רויט; green גרין; blue בלוי; black שוואַרץ; white ווײַס; gray גרוי; yellow געל; from פֿון; to צו; at בײַ; with מיט; without אָן; by דורך; on אויף.

(Job 1 already covered color, file, image, key, path, source, location, available.)

### Look at these first

1. **Two senses now share an English word**: `set` (keyword שטעלן, sense `assign`; new
   collection מענגע, sense `collection`) and `open` (keyword אָפֿן, sense `access`; new verb
   עפֿענען, sense `verb`). The keyword table is unaffected (keyword entries are preferred; still
   114 rows, 0 issues), but ordinary names containing `set` or `open` are now reported as
   ambiguous by the name conversion until the per-signature maps (W07) pick the sense, as the
   format doc intends. If you would rather have one word each for now, drop one of the two.
   `map` (sense `transform`) and `second` (sense `time`) are tagged for the same reason, without
   a second entry yet.
2. **Near the keyword words** (question B5 territory, not identical, so no backticks needed):
   `on` אויף vs `if` אויב (one letter apart); `create` באַשאַפֿן next to `init` שאַפֿן (chosen to
   stay related); `app` אַפּ vs the prefix אָפּ- (only the vowel point differs). Left out on
   purpose because the natural word is a keyword's word or too close to one: `back` (צוריק =
   `return`), `wait` (וואַרטן = `await`), `function` (פֿונקציע = `func`), `other` (אַנדער ~
   אַנדערש `else`), `top`/`bottom` (אויבן ~ אויב), `failure` as דורכפֿאַל (~ `fallthrough`; מפּלה
   used instead).
3. **`data` דאַטן is also the plural of `date` דאַטע.** Common usage, but a reader may stumble;
   alternatives ידיעות, אינפֿאָרמאַציע.
4. **Coinages or stretched meanings** worth a glance: `string` שטריקל ('little cord', like
   German Zeichenkette), `set` מענגע (German Menge), `reduce` צונויפֿלײגן ('fold together'),
   `slider` רוקער, `padding` פּאָלסטער, `input`/`output` אַרײַנגאַב/אַרויסגאַב, `view` בליק,
   `bar` פּאַס, `item` זאַך, `save` אויפֿהיטן, `delegate` שליח.
5. **Not drafted, need your decision on form:** `of` (would want פֿון, already `from`), `id` /
   `ID` and the numeric type names (`int`, `double`, `bool`), `leading`/`trailing` (their
   meaning flips in a right-to-left UI; the word should say "start"/"end", not "left"/"right"),
   `top`/`bottom`.

### Results after job 2

```
$ swift build -Xswiftc -warnings-as-errors                                 Build complete!
$ gikh lexicon --check lexicon      lexicon: 339 entries, 395 candidates, no conflicts (exit 0)
$ gikh lexicon --keyword-table lexicon   114 rows (32 canonical, 82 suggested), 0 issues;
                                         byte-identical to the checked-in table
$ swift build --build-tests -Xswiftc -warnings-as-errors && swift test
Test run with 193 tests in 16 suites passed
$ bash scripts/checks/W02.9.sh      lexicon/ loads cleanly
$ bash scripts/checks/W03.7.sh      compiled keyword table is current (121 lines)
```

No Yiddish word is shared by two entries across canonical + suggested (checked by script), so
every suggested word converts back to exactly one English word.

VERDICT: JOB 1 DONE, JOB 2 DONE
