# Lexicon words for the W08 types and the app scan: one pair of files to merge (translator-b)

Every word here is a suggestion for the user. None is approved. Nothing in the main checkout was
edited. No jj or git command was run, and nothing under `lexicon/`, `bibliotek/`, `Sources/`,
`Tests/` or `scripts/` was touched.

## What to merge

Copy these two files over `lexicon/` in the repository:

```
19d061b5460d23f1bb6e44cebc78a954e579fb3e4449e119bee54849df84393a  /Users/yankee/.claude/jobs/7b2fa5e1/tmp/translate-b/lexicon/suggested.yaml
768e2f84172e21dbae32b436a2231c5dac3b34d06b689965f96d875e946e55d8  /Users/yankee/.claude/jobs/7b2fa5e1/tmp/translate-b/lexicon/candidates.yaml
```

They contain:
- the predecessor's pending W07 section ("Words missing from the generated library", 46 words),
  unchanged;
- one new section, "Words for the W08 chart and angle types" (7 words), at the end of each file.

`canonical.yaml` in scratch is byte-identical to the repository's:
`8fd811ad667848c731f0140d97060635ada2cd00184f118d85a7e72348a49c6e` (`cmp` exit 0).

How the files were built:
1. I checked the predecessor's prepared pair. Its hashes match the handoff exactly:
   `7065d36f…b2d3 suggested.yaml` and `302100f1…2037 candidates.yaml`.
2. The base those files were built from (`translate-w07/*.orig`) has the same hashes as the
   repository's current `lexicon/` files (`2b9b660e…` and `ab4e3c3d…`). So the repository has not
   changed since that preparation, and copying the files over is safe.
3. I appended the new section with the predecessor's generator, copied to `translate-b/gen.py`.
   Only its section marker and header changed. It replaces only its own section, and it counts
   the W07 section as "claimed" when it checks for collisions.
4. A byte-prefix `cmp` shows that both new files start with the whole prepared pair, unchanged.
   The diff removes no line (`grep -c '^-[^-]'` gives 0 against both bases).

Diffs:
- `translate-b/vs-predecessor.diff` (111 lines): the new section only;
- `translate-b/vs-repository.diff` (693 lines): the W07 section and the new section.

## The 45 words from the app scan: all already covered

The 45 words are the predecessor's 46 W07 words minus `coding`. Each has exactly one `english:`
entry in the prepared `suggested.yaml`, and none is in the repository's current files. They
appear missing only because the W07 pair has not been merged yet. No new entry is needed for any
of them.

How the lexicon treats inflected forms: lookups compare exact scalars and no form is derived
(docs/lexicon-format.md, "Lexicon lookups compare exact scalars"). So plurals and other forms are
separate entries (`bound` גרענעץ and `bounds` גרענעצן, `name` נאָמען and `names` נעמען). The
plurals and derived forms among the scan words (names, aliases, edges, modifiers, splits,
replacements, subsequences, omitting, parsing, wrapping, antialiased) each have their own entry
for that reason.

Senses. I checked where each word comes from in `bibliotek/selection.yaml`. The apps' own sources
under `.mode-a/` do not contain these words: they come from the labels of selected SDK symbols.
- `eo` is the even-odd fill rule: `SwiftUI.View contentShape(_:eoFill:)`, selection line 790.
- `era` is the calendar era: `Foundation.DateComponents init(calendar:timeZone:era:…)`, line 220.
- `weekday`, `quarter`, `nanosecond` and `ordinal` come from the same `DateComponents` initializer.
- Others: `wrappingComponents` from `Calendar.date(byAdding:value:to:wrappingComponents:)`
  (line 186), `preset` from `AxisMarks init(preset:…)` (92), `span` from
  `position(by:axis:span:)` (110), `priority` from `task(name:priority:…)` (835), `design` from
  `Font.system(size:weight:design:)` (655), `miter` and `join` from `StrokeStyle` (739), `blend`
  from `Animation.spring(…blendDuration:)` (589), `backup` from `FileManager.replaceItemAt` (235),
  `multi` from `AxisValueLabel` (96), `user` from `CocoaError init(_:userInfo:)` (195), `splits`
  from `Collection.split(maxSplits:…)` (373), `maximum` from `LongPressGesture` (686), `include`
  from `tag(_:includeOptional:)` (834), `usage`, `display` and `aliases` from
  `CommandConfiguration` (53), `migration` and `plan` from `ModelContainer` (465), `comparator`
  from `SortDescriptor` (268).

The predecessor's senses are right. I reviewed its words against the existing entries
(`min`/`max` מינימום/מאַקסימום, `stride`/`spans` שפּאַן/שפּאַנען, `show`/`displayed`
ווײַזן/געוויזן, `uses` ניצט, `connection` פֿאַרבינדונג) and changed none of them. `eo`
גראָדאומגראָד is consistent with Yiddish גראָד/אומגראָד for even/odd. Its open questions (span
vs stride, maximum vs minimum, priority, design, weekday, and the low-confidence preset,
wrapping, miter and eo) are still open and are already in QUESTIONS.md C7. They are not repeated
below.

The binary has no `gikh lexicon --scan`: its usage does not list it, and `--scan` is a W08
skeleton in `Sources/GikhCore/LexiconTools.swift`. So I checked coverage by exact `english:`
lookup and by `gikh bridge --missing-words`, which printed 0 lines (see Validation).

## The seven words the four new types need

I read the members in the SDK interfaces at `/Library/Developer/CommandLineTools/SDKs/MacOSX.sdk`,
which is what `xcrun --show-sdk-path` points to:
- Charts lines 836–837, 1029–1067, 1412–1417 and 2185–2229;
- SwiftUICore lines 21276–21292.

Sources: my knowledge of YIVO-standard Yiddish (Weinreich's dictionary conventions) and analogy
with existing entries, as for the predecessor. No dictionary was consulted online.

| English | Sense in the API | Yiddish | Origin | Confidence | Alternatives considered | Reason and source |
|---|---|---|---|---|---|---|
| radians | Noun plural, angle unit: `Angle.radians`, `init(radians:)`, `.radians(_:)` | ראַדיאַנען | loanword | high | ראַדיאַנס, ראַדיאַן | The international unit, plural in -ען, beside `degrees` גראַדן and `radius` ראַדיוס. Same as the predecessor's proposal. |
| desired | Participle, the target count: `automatic(desiredCount:)`, `init(range:desiredCount:)` | געוווּנטשן | germanic | medium | געווינטשט, געוואָלט, באַגערט | Participle of ווינטשן ("to wish"). Weinreich gives the strong participle געוווּנטשן; check it in a dictionary. געוואָלט, from `want` וועלן, means "wanted", which is weaker. Same as the predecessor's proposal. |
| fixed | Participle, a fixed size in points: `MarkDimension.fixed(_:)` | פֿיקסירט | loanword | high | פֿעסט, באַשטימט | Follows the lexicon's -ירן/-ירט participle convention. פֿעסט ("firm") is the native alternative, but it is also a noun ("feast"). Same as the predecessor's proposal. |
| pad | Verb, to add room to the scale: `Strategy.padScale` | פּאָלסטערן | germanic | medium | אויספֿילן, פֿאַרברייטערן, צוגעבן | The verb of the suggested `padding` פּאָלסטער, so the two stay one family. The noun and the verb are one letter apart (see the checks). Same as the predecessor's proposal. |
| boundary | Noun, the region an annotation must stay inside (values `chart`, `plot`, `automatic`): `Strategy.fit(to boundary:)`, the type `AnnotationOverflowResolution.Boundary` | תּחום | hebrew | medium | גרענעצליניע, באַגרענעצונג, ראַם | **Changed from the predecessor's** גרענעצליניע ("border line"). The API means a bounded area, not a line. תּחום is the plain Yiddish word for a bounded domain or limit, as in תּחום־שבת. גרענעץ is taken by `bound`, and ראַם by `frame`. |
| integer | Noun: `MarkDimension.init(integerLiteral:)` (ExpressibleByIntegerLiteral) | גאַנצצאָל | germanic | high | אינטעגער | גאַנץ (`int`) + צאָל (`count`). Yiddish says גאַנצע צאָל, and A6 makes it one word, so `integerLiteral` is גאַנצצאָל־ליטעראַל. Same as the predecessor's proposal. |
| hasher | Noun, the Hasher a Hashable type feeds: `Angle.hash(into hasher:)` | האַשירער | loanword | high | האַשער | The -ער agent noun on the stem of `hashable` האַשירבאַר, like `comparator` פֿאַרגלײַכער. Same as the predecessor's proposal. |

Each word also has a `candidates.yaml` entry with origin, register, etymology and alternatives.
No word was left for the user to settle, so nothing went to candidates alone.

These seven words are not yet needed by the selection in the main checkout: `--missing-words`
reports 0 lines with the scratch lexicon. The four types' members are evidently selected only in
the W08 work. Confirm with `gikh bridge --missing-words` once that selection lands.

## Validation

The binary is `/Users/yankee/Documents/Projects/gikh/.build/debug/gikh`, built at 19:45 local
time. Two source files are newer than the binary: `GikhBaseNames.swift` and
`BuildCommands.swift`. Neither mentions the lexicon, so the binary is current for these checks,
and I built nothing.

The scratch root `translate-b/root/` has `lexicon` linked to my scratch lexicon and `bibliotek`
linked, read only, to the repository's.

```
$ cd /Users/yankee/Documents/Projects/gikh && NO_COLOR=1 .build/debug/gikh lexicon --check /Users/yankee/.claude/jobs/7b2fa5e1/tmp/translate-b/lexicon
/Users/yankee/.claude/jobs/7b2fa5e1/tmp/translate-b/lexicon: 1015 entries, 1071 candidates, no conflicts
exit 0
$ cd translate-b/root && NO_COLOR=1 gikh lexicon --keyword-table lexicon
keyword table: 115 rows (32 canonical, 83 suggested) of 115 keywords, 0 issues
exit 0; cmp with Sources/GikhCore/Generated/CompiledKeywordTable.swift: identical
$ cd translate-b/root && NO_COLOR=1 gikh bridge --missing-words
exit 0; 0 lines; stderr empty
$ cd translate-b/root && NO_COLOR=1 gikh bridge --lexicon-check
573 distinct Yiddish words checked in 808 entries of dictionaries 2 and 5; 0 missing
exit 0
$ python3 -I gen.py translate-b      (keyword-spelling hard check, NFD, pointing, final forms)
keyword spellings checked against: 165
variants left out because another entry claims the same spelling: 0 []
7 suggestions, 7 candidates
```

The disk was full at about 05:44–05:50Z, and the first `--missing-words` run (05:49–05:54Z)
overlapped it. I reran everything after space was back, from 05:57 to 06:03Z:
- `--missing-words`: exit 0, 0 lines, empty stderr;
- `lexicon --check`: unchanged;
- the keyword table: still identical;
- the hashes of the three scratch files: OK with `shasum -c hashes.txt`, run in `translate-b/`.

Respelling merges (D-0054): `translate-b/merge_check.py`, with its output in `merge-check.txt`.
Over all 1014 entries that have an English word (canonical + suggested), it checks for:
- a variant that two official words claim;
- an official word that is another entry's variant;
- one written word for two English words.

It found **0** of each. If a project lexicon dropped all pointing and wrote ײ/וו the other way,
there would be one collision, and it is old: ראם (`frame` ראַם / `rom` ראָם). None involves a new
word.

Near-collisions (`near.py`, unpointed edit distance ≤ 1 against every entry, `near.txt`):
- `pad` פּאָלסטערן is one letter from `padding` פּאָלסטער. They are the same root on purpose,
  and this is legal.
- No new word is near a keyword word.

## Questions for the user (new; the W07 ones are QUESTIONS.md C7)

1. **`boundary` תּחום.** I replaced the predecessor's גרענעצליניע ("border line") because the API
   means an area (chart or plot), not a line. Is תּחום acceptable in a technical sense, or do you
   prefer a word on the root of `bound` גרענעץ, such as באַגרענעצונג?
2. **`desired` געוווּנטשן.** Is the strong participle right, or do you prefer געווינטשט?
3. **`pad` פּאָלסטערן** beside `padding` פּאָלסטער: is a verb made from the noun acceptable, or
   should `padScale` use a plain verb such as אויספֿילן?

## Choices no decision settles (for the orchestrator)

- **`boundary`:** I departed from the predecessor's proposal. The reason is above.
- **No changes to the predecessor's 46 words:** I reviewed them and changed none, so the W07
  section stays byte-identical to the prepared pair.
- **New section name:** "Words for the W08 chart and angle types". It is a separate section, so
  `gen.py` can regenerate it without touching the W07 section.

## Files added (all in scratch `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/translate-b/`)

- `lexicon/suggested.yaml` and `lexicon/candidates.yaml`: the deliverables.
- `lexicon/canonical.yaml`: a copy of the repository's file.
- `base-pred/` and `base-repo/`: copies of the two bases.
- `vs-predecessor.diff` and `vs-repository.diff`.
- `hashes.txt`.
- `data.txt` and `gen.py`.
- `merge_check.py` and `merge-check.txt`; `near.py` and `near.txt`.
- `kwtable.swift`, `kwtable.err`, `missing-after.txt`, `missing-after.err` and
  `lexicon-check-bridge.txt`.
- `rows.json` and `dropped.json`, written by `gen.py`.
- `root/`, the scratch root with its two links.
- `report.md`.

Nothing was changed outside scratch.

VERDICT: DONE
