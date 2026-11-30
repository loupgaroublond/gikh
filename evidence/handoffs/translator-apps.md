# Handoff: translator-apps (Yiddish translation drafter)

The agent who wrote this drafted Yiddish suggestions for Gikh's lexicon. Its context grew too large,
so it was retired. This note is for whoever drafts the next words. Read `CLAUDE.md`, the
"Orthography", "Casing round trip" and "The lexicon" sections of `gikh-design_5.md`,
`docs/lexicon-format.md`, and `QUESTIONS.md` A1–A8, B4–B6 and C1–C6 first.

## Rules that never bend

- **Never edit `lexicon/canonical.yaml`.** Only the user puts words there.
- Never write that a word is "approved". Every word an agent adds is a suggestion.
- Add **no `keyword: true` entries**. The compiled keyword table must stay byte-identical, and
  `scripts/checks/W03.7.sh` proves it.
- The most recent job (W07) said not to edit the main checkout's `lexicon/`. Work in a scratch copy
  and hand over the two files for the orchestrator to merge.
- No jj or git writes, no GUI apps, no helper agents, foreground only.

## What was done (all of it drafts)

| Job | Where | State |
|---|---|---|
| Swift keywords (66) | `evidence/translations/keywords-report.md` | merged earlier |
| Compound-keyword words (18) and 221 common API words | `evidence/translations/compound-keywords-report.md` | merged earlier |
| Example-app words: 612 suggestions covering all 845 words of the five apps | `evidence/translations/example-app-words-report.md` | merged (commit `9070e7c`, QUESTIONS C5) |
| W07: 46 words `gikh bridge --missing-words` reported | `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/translate-w07/report.md` | **prepared, not merged** (see below) |

## Pending merge (W07)

The prepared files are in `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/translate-w07/lexicon/`. They
are copies of the main checkout's `lexicon/` (as of 2026-11-29) with one section, "Words missing
from the generated library", appended to `suggested.yaml` and to `candidates.yaml`. Everything
before the new section is byte-identical to the main checkout's files, and `canonical.yaml` is
unchanged.

```
7065d36f1cc1d7360344adeea9473fa501a33ac7600da51fb3aa2abb94f2b2d3  suggested.yaml
302100f1f72e292e80f5e5124aa0c7bce6e9f736046e1aa3381ff09a0da42037  candidates.yaml
```

Checks run with the scratch lexicon:
- `gikh lexicon --check`: 1008 entries, 1064 candidates, no conflicts.
- `gikh bridge --missing-words`: 0 lines (46 before).
- `gikh bridge --lexicon-check`: 0 missing.
- Keyword table: byte-identical.

The bridge checks ran in a scratch root (`translate-w07/root/`) whose `lexicon` links to the
scratch lexicon and whose `bibliotek` links to the repository's, which they only read. The
bridge commands read `lexicon/` and `bibliotek/` relative to the current directory, so a
scratch root is how you test a scratch lexicon without touching the repository.

**If the main checkout's `lexicon/` changed after 2026-11-29, do not copy the files over it.**
Instead, append the new section to the current files: copy `suggested.orig`/`candidates.orig`
aside, then re-run `gen.py`, which replaces only its own section, against a fresh copy.

The report has 6 open questions for the user: span vs stride, minimum vs maximum, priority,
design, weekday, and 4 low-confidence words.

## Scripts (reuse them)

- `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/translate3/`:
  - `extract.py`: builds the word list from WORDS.md and SYMBOLS.md using the §5.1 casing
    split; it skips SF Symbol literals, program output and prose lines.
  - `data1.txt`–`data8.txt`: one line per word, in the format
    `english|sense|yiddish|origin|register|etymology|meaning|why|alternatives`.
  - `gen.py`: writes the section. It validates stored form (NFD), the sixteen allowed pointed
    letters, final forms, and ״ only in acronyms. It records unpointed and other-ligature
    variants, and drops a variant that another entry already claims.
  - `check.py`: coverage, no Yiddish word shared by two English words, and near-collisions
    (unpointed edit distance ≤ 1) with keyword words.
  - `rt/`: a throwaway SwiftPM package that runs the real `GikhCore.NameConverter` round trip
    on name lists. It needs `swift-tools-version: 6.4` and `.macOS("27.0")`.
- `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/translate-w07/gen.py`: the same generator with a
  10th field (confidence) and a hard check against every keyword spelling (`yiddish` and
  `variants` of `keyword: true` entries; D-0056 item 10 makes the generator refuse such names).
- **Pitfall:** writing `open(p, "w").write(f(open(p).read()))` truncates the file before it is
  read. This happened once and was caught. Read first, then write.
- **Pitfall:** agent file tools turn `\uXXXX` into the character. Write Hebrew directly, then
  check the scalars with the script.

## Working method and sources

- For each word: read the real symbol in the SDK `.swiftinterface` to get the part of speech
  and the sense the API means. `design` in `Font.system(size:weight:design:)` is a typeface cut;
  `display` in `shouldDisplay` is a verb; `translation` in a drag gesture is displacement.
- Sources were the drafter's own knowledge of YIVO-standard Yiddish (Weinreich's dictionary
  conventions, YIVO spelling) and **analogy with existing entries**. No dictionary was consulted
  online. Each candidates.yaml entry records origin, register, etymology and the reason for the
  pick. Words to check in a real dictionary are listed below and in each report.
- Prefer, in order:
  1. a plain common word;
  2. a transparent compound of words already in the lexicon (`database` דאַטנבאַזע on `data`
     דאַטן, `subsequences` אונטערסדרות on `sequence` סדרה);
  3. an internationalism for technical terms (אָריענטאַציע, מיגראַציע, טראַנזאַקציע);
  4. a coinage, which is flagged.

## Conventions settled (all defaults pending the user)

- **Spelling:** full YIVO pointing (A2). ײ and ײַ are written as the ligature, וו as two letters
  (A1); the other spelling is recorded as a variant. Final forms go only on bare letters, so a
  pointed last letter such as פּ stays (A4). The stored form is NFD, with base letter then mark.
- **One English word is one Yiddish word, with no maqaf** (A6): `weekday` וואָכנטאָג, `eo`
  גראָדאומגראָד. The maqaf ־ only ever marks a camelCase hump, and the leading ״ only marks an
  English capital. A lower-case word entry may never contain ״.
- **Acronyms** (each is the user's own decision): Hebrew letters, ״ before the last letter, and
  the last letter in final form (A5); upper-case English and no leading ״. Where the lower-case
  form occurs in a name, it gets its own entry without ״ (`JSON` דזשסאָ״ן / `json` דזשסאָן).
  Point only where it is needed (`UUID` וּוּי״ד). `ID` אי״ד, but `id` אײַדי, because the pattern
  form איד means "Jew".
- **Single Latin letters** are written as their Yiddish letter names: x איקס, y איגרעק, z צעט,
  h האַ, t טע, c צע, u אוּ. `v` is ווע, because פֿאַו is one letter from `for`/`case`.
- **Verb forms:**
  - verbs are infinitives;
  - 3rd person singular names such as `uses`, `exists`, `allows` use -ט;
  - participles use גע-…ט/ן (`selected` אויסגעקליבן);
  - an -ing form used as a label or adjective is a -נדיק participle (`replacing` פֿאַרבײַטנדיק,
    `coding` קאָדירנדיק);
  - an -ing form that is a noun takes -ונג (`encoding` קאָדירונג, `parsing` צעגלידערונג);
  - an -er agent noun takes -ער (`comparator` פֿאַרגלײַכער);
  - an -able adjective takes -באַר.
- **Plurals** are separate entries (the lookup is exact), each with its Yiddish plural (`book`
  בוך / `books` ביכער, `step` טראָט / `steps` טריט).
- **Superlatives** take the adjective ending, as `first` ערשטער does: `highest` העכסטער,
  `minimum` מינדסטער.
- **Type names:** `Int` = ״גאַנץ, `Double` טאָפּל, `Bool` בול, `Float` שוועבצאָל, `Void` תּוהו,
  `Swift` גיך (the project's name).
- `leading` אָנהײבזײַט and `trailing` ענדזײַט mean start side and end side, never left/right.
  `top` is שפּיץ and `bottom` is דנאָ (אויבן is one letter from `if` אויב); `of` is פֿונעם
  (פֿון is `from`).
- **No Yiddish word may serve two English words** (except senses of one English word). Avoid
  words one letter from a keyword's word where an equal alternative exists, and list the ones
  that remain.
- **Two senses** of one English word go in two entries with `sense:` tags (`set`, `open`,
  `reading`). Names containing them convert as "ambiguous" until the selection or
  per-signature map picks a sense.

## Words the drafter was unsure of (see the reports for the full lists)

- **Keyword drafts:** `any` אַבי, `super` סופּער, `unowned` הפֿקר, `default` געוויינטלעך; `will`
  פֿאַרן, which is near `for` פֿאַר.
- **App words:**
  - `angle` ווינקלמאָס: ווינקל is taken by `corner`;
  - `interval` משך: אינטערוואַל is `range`;
  - `function` פֿונקציאָן: near `func` פֿונקציע;
  - `library` ביכערײַ: ביבליאָטעק is the canonical library-name entry, question A3;
  - `cased` געשריבן, `donut` בײגל, `spring` פֿעדער, `harness` געשפּאַן, `pound` פֿונט, `tick`
    קרעסל, `upper` אויבערשט.
- **W07:** `preset` פֿאָרויסשטעלונג, `wrapping` אַרומדרײענדיק, `miter` מיטרע, `eo`
  גראָדאומגראָד (all low confidence); `priority` פֿאָרצוג (פּריאָריטעט is the keyword
  `precedence` word); `design` פֿאַסאָן.
- **Known inconsistencies to put to the user:**
  - `stride` שפּאַן / `spans` שפּאַנען vs `span` פֿאַרנעם;
  - `min` מינימום / `minimum` מינדסטער vs `maximum` מאַקסימאַל.
- **Spellings to check in a dictionary:** אָנפֿאַנגיק, דורכגײענדיק, אָנגעהויפֿט, געשפּײַכלערט,
  צעקאַליעט, באַרויִקט, פֿראַקציע, לאָקאַל, אַסאָציִאַטיוויטעט, אָפּציאָנעל.

## Next: four more types need words (proposed here, not written to any file)

The type names themselves are already covered by existing suggestions:
- `Angle` = ״ווינקלמאָס;
- `AxisMarkValues` = ״אַקס־צײכן־ווערטן;
- `MarkDimension` = ״צײכן־דימענסיע;
- `AnnotationOverflowResolution.Strategy` = ״אָנמערקונג־איבערפֿלוס־לײזונג . ״סטראַטעגיע.

So the missing words are in their **members**. I read them in the SDK 27.2 interfaces: Charts
lines 832, 1408 and 2177, and SwiftUICore line 21276. Against the prepared W07 lexicon,
these words have no entry:

| English | Sense in the API | Proposed Yiddish | Origin | Justification | Confidence | Needed by |
|---|---|---|---|---|---|---|
| radians | noun plural: angle unit | ראַדיאַנען | loanword | plural of ראַדיאַן, the international unit; next to `degrees` גראַדן and `radius` ראַדיוס | high | `Angle.radians`, `init(radians:)`, `.radians(_:)` |
| desired | participle: wished-for | געוווּנטשן | germanic | participle of ווינטשן (to wish), YIVO; alternative געוואָלט (from `want` וועלן) | medium | `AxisMarkValues.automatic(desiredCount:…)` |
| fixed | participle: fixed size | פֿיקסירט | loanword | participle of פֿיקסירן; alternative פֿעסט (firm) | high | `MarkDimension.fixed(_:)` |
| pad | verb: pad, extend | פּאָלסטערן | germanic | verb from the suggested `padding` פּאָלסטער | medium | `Strategy.padScale` |
| boundary | noun: the bounding area | גרענעצליניע | germanic | גרענעץ (the suggested `bound`) + ליניע (`line`); one word, A6 | medium | `Strategy.fit(to boundary:)` (label), `AnnotationOverflowResolution.Boundary` |
| integer | noun: integer | גאַנצצאָל | germanic | גאַנץ (`int`) + צאָל (`count`), "whole number", as Yiddish says גאַנצע צאָל | high | `MarkDimension.init(integerLiteral:)` (ExpressibleByIntegerLiteral) |
| hasher | noun: a hasher | האַשירער | loanword | האַשירן + -ער, like `hashable` האַשירבאַר | high | `Angle.hash(into hasher:)` (Hashable; label `_`, but the parameter name may be listed) |

All the other member words already have entries: automatic, stride, count, bound, round,
calendar, component, minimum, step, ratio, inset, fit, disabled, zero, degrees, plot, chart,
literal, float, encoder, decoder, into, animatable, hash. Before adding these seven:
- confirm them with `gikh bridge --missing-words` after the W07 merge;
- check each against the keyword spellings with `translate-w07/gen.py`.

By eye, none is one letter from a keyword word. The ones most worth the user's eye are
`desired` (וווּ, the `where` word, appears inside it, but it is not the whole word) and `pad`
(a verb made from the noun).

HANDOFF: COMPLETE
