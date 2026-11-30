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

VERDICT: DONE
