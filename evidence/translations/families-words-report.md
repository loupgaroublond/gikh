# Lexicon words for the overload families (task 0123, translate-d)

Every word here is a suggestion for the user. None is approved. Nothing in the repository was
edited except this report, and no jj or git command that writes was run. `lexicon/canonical.yaml`
was not touched.

## Summary

- **Already present (6): `parsing`, `comparator`, `maximum`, `modifiers`, `coordinate`, `edges`.**
  - All six have been in the repository's `lexicon/suggested.yaml` since fe33a75 (2026-11-30
    08:35 -0800, "The translator's 53 words"). Each has one entry and its own Yiddish word.
  - The 0110 tests report's list of 11 comes from the prototype's `manifest-h2.yaml` /
    `gen-h2.log` (tests-0110b scratch). Those were generated with the lexicon from before that
    commit: `gen-h2.log` also lists `usage`, `display`, `coding`, `design`, `delta` and `include`
    as missing, and all of them came with fe33a75.
  - So nothing is added for these six (details below).
- **New (5): `criteria`, `indicators`, `neutral`, `ticks`, `kinds`.**
  - Each is in the suggested tier.
  - Each also has a candidates-tier record with origin, register, etymology and alternatives
    (the same format as the earlier translators).

## What to merge

Copy these two files over `lexicon/` in the repository after impl-0106 has merged translate-c's
pair:

```
e38f975c9f56992cfc3ff96f0e72741e8d1a23c9cd0b9bd8c807a4821fa2e325  /Users/yankee/.claude/jobs/7b2fa5e1/tmp/translate-d/lexicon/suggested.yaml
10ccee1aa80c3be11e3c1845540301a5ac13a09ed8cf5e0240955fcc44aa8797  /Users/yankee/.claude/jobs/7b2fa5e1/tmp/translate-d/lexicon/candidates.yaml
```

- **They start from translate-c's prepared pair.** Before starting I checked its hashes
  (`05b799bc…71ec` for suggested and `a18a2881…dba7` for candidates). Both match the earlier
  report.
- **Nothing before the new section changed.** A Python `new.startswith(old)` check is True for
  both files. `vs-translate-c.diff` (83 lines) contains only the new section, and
  `grep -c '^-[^-]'` on it gives 0.
- **One new section at the end of each file:** "Words for the overload families (task 0123)",
  with 5 suggestions and 5 candidate entries.
- **`canonical.yaml` is unchanged.** The scratch copy is byte-identical to the repository's
  (`8fd811ad667848c731f0140d97060635ada2cd00184f118d85a7e72348a49c6e`).
- **How the section was generated:** `translate-d/gen.py` is translate-c's generator with only
  the section marker and its header comment changed. Its input is `translate-d/data.txt`. It
  checks for each word:
  - stored form (NFD);
  - only the sixteen allowed pointed letters;
  - correct final forms;
  - no ״ in a lower-case word;
  - no word or variant equal to a keyword spelling (165 spellings checked).

  It also refuses an official spelling that another entry claims as a variant, and leaves out
  any variant that another entry claims. Its output: `keyword spellings checked against: 165`,
  `variants left out because another entry claims the same spelling: 0 []`,
  `5 suggestions, 5 candidates`.

## The signatures (checked in the SDK interfaces)

| Word | Where it appears |
|---|---|
| criteria | `withAnimation(_:completionCriteria:_:completion:)`, parameter type `AnimationCompletionCriteria` (`.logicallyComplete`, `.removed`), SwiftUICore |
| indicators | `ScrollView.init(_ axes:showsIndicators: Bool = true, content:)`, SwiftUI |
| neutral | `Slider.init(value:in:neutralValue: V? = nil, enabledBounds:label:currentValueLabel:minimumValueLabel:maximumValueLabel:[ticks:]onEditingChanged:)` and the `step:` variants |
| ticks | the same Slider initializers, `ticks: () -> some SliderTickContent<V>` (tick marks along the track); the `step:` variant uses the singular `tick:` |
| kinds | `inputKinds: GestureInputKinds = .all` in `DragGesture`, `LongPressGesture`, `MagnifyGesture`, `SpatialTapGesture` and `View.onTapGesture(count:coordinateSpace:inputKinds:perform:)` |

## The five new words

Sources: my knowledge of YIVO-standard Yiddish (Weinreich's dictionary conventions, YIVO
spelling), and analogy with the lexicon's existing entries. This is the same method as the two
earlier reports. No dictionary was consulted online.

| English | Sense | Yiddish | Origin | Confidence | Alternatives |
|---|---|---|---|---|---|
| criteria | Noun plural: when an animation counts as complete | קריטעריעס | loanword | medium | קריטעריומען, קענצײכנס |
| indicators | Noun plural: a scroll view's scroll indicators (scroll bars) | אינדיקאַטאָרן | loanword | medium | אָנווײַזערס, ווײַזערס |
| neutral | Adjective: a slider's neutral (resting) value | נײטראַל | loanword | high | מיטלער, אומפּאַרטייִש |
| ticks | Noun plural: tick marks along a slider | קרעסלעך | germanic | high | צײכנדלעך, שטריכלעך |
| kinds | Noun plural: kinds of input device a gesture accepts | סאָרטן | germanic | high | מינים, אַרטן |

Why each word:

- **criteria קריטעריעס.**
  - It is the usual Yiddish plural of קריטעריום/קריטעריע.
  - The native options are taken: באַדינגען is already `conditions`' word, and מאַסשטאַב is
    `scale`'s.
  - `completionCriteria` reads פֿאַרענדיקונג־קריטעריעס.
  - No variants (the word has no point and no ligature).
- **indicators אינדיקאַטאָרן.**
  - It is a technical loan, the same pattern as the suggested מאָדיפֿיקאַטאָרן and קאָאָרדינאַט.
  - The native אָנווײַזער would make `showsIndicators` read ווײַזט־אָנווײַזערס ("shows
    showers"), and its stem is already `prompt`'s word, אָנווײַז.
  - Variant: אינדיקאטארן.
- **neutral נײטראַל.**
  - It is the standard adjective (YIVO נייטראַל).
  - The official spelling uses the ligature ײ, like the lexicon's other official spellings
    (צײכן, אויסשליסלעכקײט).
  - Variants: נײטראל, נייטראַל, נייטראל.
  - `neutralValue` reads נײטראַל־ווערט.
- **ticks קרעסלעך.**
  - It is the plural of the suggested `tick` קרעסל. Nouns in ‑ל take the plural ‑עך.
- **kinds סאָרטן.**
  - It is the plural of the suggested `kind` סאָרט, with the YIVO plural ‑ן.
  - `inputKinds` reads אַרײַנגאַב־סאָרטן.
  - Variant: סארטן.

## The six that already exist (nothing added)

| English | Existing suggested entry | Its note |
|---|---|---|
| parsing | צעגלידערונג | `Argument(parsing:)`, `Option(parsing:)` |
| comparator | פֿאַרגלײַכער | `SortDescriptor(_:comparator:)` |
| maximum | מאַקסימאַל | `maximumDistance` (also covers `maximumValueLabel`) |
| modifiers | מאָדיפֿיקאַטאָרן | `keyboardShortcut(_:modifiers:)` |
| coordinate | קאָאָרדינאַט | `coordinateSpace` |
| edges | קאַנטן | `ignoresSafeAreaEdges` |

- Each is the only entry for its English word in the canonical and suggested tiers. It has
  one candidates-tier record.
- In the Yiddish-to-English direction, each Yiddish word belongs to one English word only. The
  merge check found 0 cases of one written word serving two English words.
- The senses match the 0110 signatures, so none needs a second sense.

## Collisions checked

- **Keywords:** none of the 5 words or their variants equals one of the 165 keyword spellings
  (`gen.py`).
- **Existing entries:** no official spelling equals another entry's spelling or variant, and no
  variant is dropped (`gen.py`).
- **Respelling merges (D-0054), `merge_check.py` over 1037 entries:**
  - 0 hard problems;
  - one informational unpointed collision, ראם (`frame`/`rom`), which is old and unrelated.
- **Near-collisions (`near.py`: unpointed edit distance ≤ 1, for all 11 words):** the only pairs
  are intended plurals: `kinds` סאָרטן / `kind` סאָרט, `edges` קאַנטן / `edge` קאַנט, and
  `modifiers` / `modifier`. סאָרטן is distinct from `sort` סאָרטירן and `sorted` סאָרטירט.
- **Related words I checked and avoided:** `conditions` באַדינגען, `scale` מאַסשטאַב,
  `prompt` אָנווײַז, `shows` ווײַזט, `show` ווײַזן, `mark(s)` צײכן/צײכנס, `index` אינדעקס.

## Checks

Binary: `/Users/yankee/Documents/Projects/gikh/.worktrees/verify/.build/debug/gikh`, built
09:10 local. All commands ran with `NO_COLOR=1`. The scratch root
`translate-d/root/` links `lexicon` to the scratch lexicon and `bibliotek` to the repository's,
read only.

```
$ gikh lexicon --check /Users/yankee/.claude/jobs/7b2fa5e1/tmp/translate-d/lexicon
/Users/yankee/.claude/jobs/7b2fa5e1/tmp/translate-d/lexicon: 1038 entries, 1094 candidates, no conflicts
exit 0
$ gikh lexicon --check lexicon            # the repository's, for comparison
/Users/yankee/Documents/Projects/gikh/lexicon: 1015 entries, 1071 candidates, no conflicts
exit 0
$ cd translate-d/root && gikh lexicon --keyword-table lexicon > ../kwtable.swift
keyword table: 115 rows (32 canonical, 83 suggested) of 115 keywords, 0 issues
$ cmp ../kwtable.swift Sources/GikhCore/Generated/CompiledKeywordTable.swift
(identical)
```

`translate-d/probe/probe.swift` declares names that use all 11 words in the labels' own
camel-case forms (`completionCriteria`, `showsIndicators`, `neutralValue`, `ticks`, `inputKinds`,
`maximumDistance`, `maximumValueLabel`, `coordinateSpace`, `modifiers`, `ignoresSafeAreaEdges`,
`parsing`, `comparator`).

- **With translate-c's lexicon** it reports
  `9 names stay English; untranslated words: probe, k, animate, criteria, indicators, neutral, ticks, kinds`.
- **With translate-d's lexicon** it reports `4 names stay English; untranslated words: probe, k, animate`.
  Those three are the probe's own scaffolding names.
- **Converted back with `to-english`:** `0 ambiguous places`, and `diff` with the original is
  empty (round trip identical).
- The converted labels:

```
פֿונקציע אַרגומענט(צעגלידערונג: ״גאַנץ)
פֿונקציע סאָרטירן־באַשרײַבער(_ k: ״גאַנץ, פֿאַרגלײַכער: ״גאַנץ, סדר: ״גאַנץ)
פֿונקציע animate(פֿאַרענדיקונג־קריטעריעס: ״גאַנץ)
פֿונקציע בלעטערן(ווײַזט־אינדיקאַטאָרן: ״בול)
פֿונקציע רוקער(נײטראַל־ווערט: …, מינדסטער־ווערט־צעטל: …, מאַקסימאַל־ווערט־צעטל: …, קרעסלעך: …, קרעסל: …)
פֿונקציע זשעסט(קאָאָרדינאַט־רוים: …, אַרײַנגאַב־סאָרטן: …, מאַקסימאַל־ווײַטקײט: …)
פֿונקציע קיצורדרך(_ k: ״גאַנץ, מאָדיפֿיקאַטאָרן: ״גאַנץ)
פֿונקציע איבערלײג(_ ווע: ״גאַנץ, איגנאָרירט־זיכער־שטח־קאַנטן: ״גאַנץ)
```

**Library checks**, run in `translate-d/root` with the scratch lexicon (09:15–09:19 local):

```
$ gikh bridge --missing-words > ../missing-after.txt
exit 0; 0 lines; stderr empty
$ gikh bridge --lexicon-check
647 distinct Yiddish words checked in 852 entries of dictionaries 2 and 5; 0 missing   (exit 0)
```


- These cover only the current selection. Task 0110 (family completion) is not implemented at
  head, so the added siblings are not selected yet.
- The probe file above is the evidence that the words resolve.
- D-0084 item 7's acceptance ("`--missing-words` lists none of them after the families are
  completed") can only be shown after 0110 lands. Run `gikh bridge --missing-words` then.

## Questions for the user

1. **`indicators`: the loan אינדיקאַטאָרן, or the native אָנווײַזערס?** The native word echoes
   `shows` ווײַזט in `showsIndicators` (ווײַזט־אָנווײַזערס), and its stem is `prompt`'s
   אָנווײַז.
2. **`criteria`: is קריטעריעס the plural you want?** The alternatives are קריטעריומען and a
   native word such as קענצײכנס ("distinguishing marks"). The native באַדינגען is taken by
   `conditions`.
3. **`neutral`: the ligature spelling נײטראַל (official) with נייטראַל as a variant?** This
   follows the lexicon's other ײ words.
4. **`minimum` and `maximum` are not parallel.** `minimum` is the native מינדסטער, while
   `maximum` is the loan מאַקסימאַל (both suggested earlier, not by me). So Slider reads
   מינדסטער־ווערט־צעטל next to מאַקסימאַל־ווערט־צעטל. Should one of them change, to
   מינימאַל/מאַקסימאַל or to מינדסטער/מערסטער? I changed neither.

## Choices no decision settles (for the orchestrator)

- **The six existing words are not added again.** D-0084 item 7 and task 0123 list all 11. The
  0110 report's list was made against a lexicon from before fe33a75. After that commit, plus the
  5 words here, none of the 11 is missing.
- **Loans for `indicators` and `neutral`** follow the lexicon's pattern for technical terms
  (questions 1 and 3).
- **New section name:** "Words for the overload families (task 0123)". It is a separate section,
  so `gen.py` can regenerate it alone.

## Files

All are in `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/translate-d/`:

- **Deliverables:**
  - `lexicon/suggested.yaml` and `lexicon/candidates.yaml`;
  - `hashes.txt`;
  - `vs-translate-c.diff`.
- **`lexicon/canonical.yaml`:** a copy of the repository's file.
- **Scripts and their data:**
  - `gen.py` and `data.txt`; `gen.out`;
  - `near.py` and `near.txt`;
  - `merge_check.py` and `merge-check.txt`;
  - `lexmap.py`, copied from translate-c and not used.
- **Command output:**
  - `kwtable.swift` and `kwtable.err`;
  - `missing-after.txt` and `missing-after.err`;
  - `lexicon-check-bridge.txt`.
- **Probe:**
  - `probe/probe.swift`;
  - `out-before/` and `out-after/`, the conversions;
  - `out-en/`, the round trip.
- **`root/`:** the scratch root with its two links.

In the repository: only this report. No build directories were created. Scratch is about 0.5 MB.

## Task 0125

This follows task 0125 and D-0089. The example apps' `App.init()` contains
`UserDefaults.standard.set(true, forKey: "AppleTextDirection")`. The method and rules are the
same as above, and nothing in the repository was edited except this report.

### What to merge (replaces the hashes above)

The prepared files were extended by a pure append:

```
1e31f014b833ef63a179d9a2dcdf840e35e1da557380e48ebda65f4f2fc46962  /Users/yankee/.claude/jobs/7b2fa5e1/tmp/translate-d/lexicon/suggested.yaml
8a99ad8fc8514aa93817f28d267c5469fc76d277e29302dabb0eb8204384f5a2  /Users/yankee/.claude/jobs/7b2fa5e1/tmp/translate-d/lexicon/candidates.yaml
```

- **Pure append.** Each file begins byte for byte with the task 0123 version I delivered
  (`e38f975c…a8797` suggested, `10ccee1a…a8797` candidates). Copies are kept as
  `prev-suggested.yaml` and `prev-candidates.yaml`, and `new.startswith(old)` is True for both.
  The appends are 695 and 1014 bytes.
- **One more section at the end of each file:** "Words for task 0125 (UserDefaults)", with 1
  suggestion and 1 candidate entry.
- **How it was generated:** by `gen-0125.py`, which is `gen.py` with its own marker and the input
  `data-0125.txt`. Output: `keyword spellings checked against: 165`,
  `variants left out …: 0 []`, `1 suggestions, 1 candidates`.
- `canonical.yaml` is still `8fd811ad…c49c6e`.

### (1) `Defaults`

| English | Sense | Yiddish | Origin | Confidence | Alternatives |
|---|---|---|---|---|---|
| defaults | Noun plural: a user's stored default settings (the `UserDefaults` database) | געוויינטלעכקייטן | germanic | low | אײַנשטעלונגען, פּרעפֿערענצן, אָנגענומענע |

- **Absent before:** none of the three tiers has `defaults`.
- **`default` already has a word:** the suggested keyword-and-member entry
  `default` → געוויינטלעך (`keyword: true`, variant געװיינטלעך). `defaults` is a different
  English word, so it needs its own entry.
- **Why this word.** It is the plural of געוויינטלעכקייט ("the usual, the customary"), derived
  from `default`'s own word. Three reasons:
  - default and defaults stay one family;
  - a reader can predict the English from the Yiddish;
  - no other likely English word loses its natural Yiddish word.
- **Why not the more idiomatic options.**
  - **אײַנשטעלונגען ("settings")** is what a Yiddish reader would call this store. But SwiftUI
    has `Settings` and `SettingsLink`, which will want that word, and one Yiddish word should not
    serve two English words.
  - **פּרעפֿערענצן** would take the natural word for SwiftUI's `preference(key:value:)` and
    `PreferenceKey`.
- **Spelling.** The stem keeps `default`'s two-yud spelling (‑ויי‑), so the shared stem is visible.
  For the suffix I wrote ‑קייט with two yuds too, rather than the lexicon's usual ligature ‑קײט,
  so the word does not mix the two. The variant generated is געװיינטלעכקייטן. Question 1 below
  covers this.
- **How the compound reads:** `UserDefaults` → ״באַניצער־געוויינטלעכקייטן ("user's usual
  [settings]"). `user` is the suggested באַניצער (note: `userInfo`).
- **Collisions:**
  - no keyword spelling (165 checked);
  - no other entry's spelling or variant;
  - merge check: 0 hard problems;
  - `near.py`: nothing within unpointed edit distance 1.

### (2) The sense of `set` in `set(_:forKey:)`

- **The lexicon cannot settle this.** `set` has two suggested entries:
  - `set`/`assign` → שטעלן (`keyword: true`, also the setter keyword);
  - `set`/`collection` → מענגע.

  A lexicon entry is a word's sense, not a symbol's. Word-level conversion of `set` is therefore
  ambiguous by design (docs/lexicon-format.md §3.2, §5.1 step 3).
- **The probe confirms it.** With the prepared lexicon, `to-yiddish` of a probe declaring
  `func set(_ value: Bool, forKey defaultName: String)` warns
  `"set" has several senses (שטעלן, מענגע) and no dictionary entry chooses one; it stays English in "set"`.
- **The choice is made per symbol in `bibliotek/selection.yaml`, the input of dictionary 2.** Each
  item may carry `senses: {<english word>: <sense tag>}` (docs/a-to-b.md, "W07" paragraph, R§6;
  the format is pinned in docs/w07-test-plan.md, amendment 1). The generator applies it when it
  converts that symbol's name. Existing examples:
  - `selection.yaml:265` `{namespace: Foundation.NSMutableAttributedString, english: "setAttributedString(_:)", senses: {set: assign}}`;
  - `selection.yaml:600` `{namespace: SwiftUI.Binding, english: "init(get:set:)", senses: {set: assign}}`;
  - `selection.yaml:139`, `:152`, `:326`, `:596` and `:637` choose `collection` for `CharacterSet`,
    `IndexSet` and the `Set` types.
- **This belongs in a bibliotek/ file, not the lexicon,** so I did not prepare it as a file.
  These are the proposed `bibliotek/selection.yaml` items for the library lane (task 0125's
  owner). They go in the file's sorted order, next to the other `Foundation` /
  `Foundation.U…` items:

```yaml
  - {namespace: Foundation, english: UserDefaults}
  - {namespace: Foundation.UserDefaults, english: standard}
  - {namespace: Foundation.UserDefaults, english: "set(_:forKey:)", senses: {set: assign}}
```

  The resulting manifest entry would be
  `{namespace: "Foundation.UserDefaults", english: "set(_:forKey:)", yiddish: "שטעלן(_:פֿאַר־שליסל:)", kind: func}`.
  So the line reads:
  `״באַניצער־געוויינטלעכקייטן.סטאַנדאַרט.שטעלן(אמת, פֿאַר־שליסל: "AppleTextDirection")`.
- **Notes for the library lane:**
  - **`set(_:forKey:)` is an overload family.** `NSUserDefaults` declares `setObject:forKey:`,
    `setInteger:forKey:`, `setFloat:`, `setDouble:`, `setBool:` and `setURL:forKey:`, and all
    are imported as `set(_:forKey:)`. One selection item names the English signature they
    share. Under D-0084 R1 every overload of it is wrapped. The sense choice must reach all of
    them: the 0110 report lists "the sense choices of added siblings" as open, and the prototype
    inherits the family's choice.
  - **`standard` needs no sense.** It has one entry, סטאַנדאַרט.
  - **The `for` in `forKey` is not the keyword.** Inside the label it is the word of the
    canonical keyword `for` (פֿאַר), used as a name part. That is allowed, because a keyword and
    a name with the same English share the Yiddish word (design doc, Keywords).

### (3) The other words: all present (nothing added)

| Word | Entry | Tier |
|---|---|---|
| for (in `forKey`) | פֿאַר (keyword `for`) | canonical |
| key / Key | שליסל ("a key: of a dictionary, a key path, a keyboard key") | suggested |
| standard | סטאַנדאַרט | suggested |
| user | באַניצער | suggested |
| navigation | נאַוויגאַציע | suggested |
| split | צעשפּאַלטן | suggested |
| view | בליק | suggested |
| column | זײַל | suggested |
| width | ברײט | suggested |
| min | מינימום | suggested |
| ideal | אידעאַל | suggested |
| max | מאַקסימום | suggested |

- Each word has one entry, and none is ambiguous.
- `navigationSplitViewColumnWidth(min:ideal:max:)` is already selected
  (`bibliotek/selection.yaml:817`). It is already wrapped:
  `bibliotek/manifest.yaml:839` gives
  `נאַוויגאַציע־צעשפּאַלטן־בליק־זײַל־ברײט(מינימום:אידעאַל:מאַקסימום:)`.
- The probe converts it to the same name.

### Checks (task 0125)

```
$ gikh lexicon --check /Users/yankee/.claude/jobs/7b2fa5e1/tmp/translate-d/lexicon
/Users/yankee/.claude/jobs/7b2fa5e1/tmp/translate-d/lexicon: 1039 entries, 1095 candidates, no conflicts
exit 0
$ cd translate-d/root && gikh lexicon --keyword-table lexicon > ../kwtable-0125.swift
keyword table: 115 rows (32 canonical, 83 suggested) of 115 keywords, 0 issues
$ cmp ../kwtable-0125.swift Sources/GikhCore/Generated/CompiledKeywordTable.swift
(identical)
$ python3 -I merge_check.py lexicon     →  hard problems: 0
$ gikh to-yiddish probe-0125/probe.swift -o out-0125 --lexicon translate-d/lexicon
probe.swift:3:10: warning: "set" has several senses (שטעלן, מענגע) and no dictionary entry chooses one; it stays English in "set"
to-yiddish: 1 files, 1 names stay English; untranslated words: none
```

The probe's output, with bidi marks stripped:

```
סטרוקטור ״באַניצער־געוויינטלעכקייטן
    סטאַטיש באַשטימען סטאַנדאַרט = ״באַניצער־געוויינטלעכקייטן()
    פֿונקציע set(_ ווערט: ״בול, פֿאַר־שליסל געוויינטלעך־נאָמען: ״שטריקל)
    פֿונקציע נאַוויגאַציע־צעשפּאַלטן־בליק־זײַל־ברײט(מינימום: ״טאָפּל, אידעאַל: ״טאָפּל, מאַקסימום: ״טאָפּל)
```

The only English left is `set`. The selection item in (2) settles it. A probe file cannot carry
a selection, so the end-to-end line conversion is the library lane's acceptance check.

New scratch files (in `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/translate-d/`):
- `gen-0125.py`, `data-0125.txt`, `gen-0125.out`, `rows-0125.json`, `dropped-0125.json`;
- `prev-suggested.yaml` and `prev-candidates.yaml`;
- `kwtable-0125.swift` and `kwtable-0125.err`;
- `probe-0125/`, `out-0125/`.

No build directories were created.

### Questions for the user (task 0125)

5. **`Defaults`: which word?**
   - געוויינטלעכקייטן, derived from `default` געוויינטלעך (my choice, low confidence);
   - אײַנשטעלונגען, "settings": the idiomatic word, but SwiftUI's `Settings` would then need
     another word;
   - פּרעפֿערענצן, "preferences".
6. **Two yuds or the ligature in געוויינטלעך and its derivatives?** `default`'s word is one of
   only two official spellings in the lexicon with יי instead of ײ. I kept it, and the new word
   follows it. If `default` moves to געווײנטלעך, `defaults` should move with it.
7. **min/max next to minimum/maximum.** This extends question 4: `min` is מינימום, `max` is
   מאַקסימום, `minimum` is מינדסטער and `maximum` is מאַקסימאַל. Four words for two ideas;
   should they be aligned?

VERDICT: DONE
