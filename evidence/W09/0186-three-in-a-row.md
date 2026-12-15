# Spellings with three or more of ו and י in a row (task 0186, criterion 1)

For the user to read. D-0141 reading 1 says these words are decided per word. The pass did not
decide them one by one: it applied one rule to all of them (`ligaturize` in
`tools/respell/spelling.py`): pairs are joined greedily from the left (וו → װ, וי → ױ, יי → ײ,
ייַ → ײַ); a letter that carries a point (וּ, יִ) is never the first half of a pair. The reviewer read
all 59 and found no wrong join (`evidence/W09/0186-review.md`, finding 3). Nothing here is decided
by this list; a row the user wants split differently is a change to the lexicon.

The 59 are the distinct official words and `alternatives` of the three tiers (variants not
counted). By tier now: 2 canonical, 37 suggested, 20 candidates. The review's "1, 38, 20" counts the
tiers before the pass, when `than` was still suggested. A word that stands in several tiers is
listed once, under the highest; "alternative only" means it is no entry's own word.

## 1. The 59 spellings

"How it was split" shows the run of ו/י as the old spelling wrote it and the letters the new
spelling writes for it. "Other way to join" lists the other ways to write the same run in which
every pair that can be joined is joined; "none" means the rule had no choice. English is the
lexicon entry's `english` key.

| # | Old spelling | New spelling | How it was split | Other way to join | English | Tier |
|---|---|---|---|---|---|---|
| 1 | פּריוואַט | פּריװאַט | יוו → י + װ | none | `private` | canonical |
| 2 | ווי | װי | ווי → װ + י | ו + ױ | `than` | canonical |
| 3 | טעקעפּריוואַט | טעקעפּריװאַט | יוו → י + װ | none | `fileprivate` | suggested |
| 4 | ווײַטערוואַרפֿט | װײַטערװאַרפֿט | ווײַ → װ + ײַ | ו + ױ + יַ | `rethrows` | suggested |
| 5 | געוויינטלעך | געװײנטלעך | וויי → װ + ײ | ו + ױ + י | `default` | suggested |
| 6 | וווּ | װוּ | וווּ → װ + וּ | none | `where` | suggested |
| 7 | אַסאָציִאַטיוויטעט | אַסאָציִאַטיװיטעט | יווי → י + װ + י | י + ו + ױ | `associativity` | suggested |
| 8 | ווײַזן | װײַזן | ווײַ → װ + ײַ | ו + ױ + יַ | `show` | suggested |
| 9 | פֿאַרשווינדן | פֿאַרשװינדן | ווי → װ + י | ו + ױ | `disappear` | suggested |
| 10 | ווײַטקײט | װײַטקײט | ווײַ → װ + ײַ | ו + ױ + יַ | `distance` | suggested |
| 11 | נאַוויגאַציע | נאַװיגאַציע | ווי → װ + י | ו + ױ | `navigation` | suggested |
| 12 | ווינקל | װינקל | ווי → װ + י | ו + ױ | `corner` | suggested |
| 13 | ווײַס | װײַס | ווײַ → װ + ײַ | ו + ױ + יַ | `white` | suggested |
| 14 | (same) | וּוּי״ד | not joined (acronym) | see the second table | `UUID` | suggested |
| 15 | (same) | וּוּיד | וּוּי → וּ + וּ + י | none | `uuid` | suggested |
| 16 | אינעווײניק | אינעװײניק | ווײ → װ + ײ | ו + ױ + י | `inner` | suggested |
| 17 | ווינקלמאָס | װינקלמאָס | ווי → װ + י | ו + ױ | `angle` | suggested |
| 18 | ווינקלדיק | װינקלדיק | ווי → װ + י | ו + ױ | `angular` | suggested |
| 19 | געוויזן | געװיזן | ווי → װ + י | ו + ױ | `displayed` | suggested |
| 20 | עקוויוואַלענט | עקװיװאַלענט | וויוו → װ + י + װ | ו + ױ + װ | `equivalent` | suggested |
| 21 | צווישנדיק | צװישנדיק | ווי → װ + י | ו + ױ | `intermediate` | suggested |
| 22 | קלאַוויאַטור | קלאַװיאַטור | ווי → װ + י | ו + ױ | `keyboard` | suggested |
| 23 | אָנווײַז | אָנװײַז | ווײַ → װ + ײַ | ו + ױ + יַ | `prompt` | suggested |
| 24 | (same) | דרײונג | ײו → ײ + ו | none | `rotation` | suggested |
| 25 | צווײטראַנגיק | צװײטראַנגיק | ווײ → װ + ײ | ו + ױ + י | `secondary` | suggested |
| 26 | ווײַזנדיק | װײַזנדיק | ווײַ → װ + ײַ | ו + ױ + יַ | `showing` | suggested |
| 27 | ווײַזט | װײַזט | ווײַ → װ + ײַ | ו + ױ + יַ | `shows` | suggested |
| 28 | צווישנרוים | צװישנרױם | ווי → װ + י | ו + ױ | `spacer` | suggested |
| 29 | צײַטווײַליק | צײַטװײַליק | ווײַ → װ + ײַ | ו + ױ + יַ | `temporary` | suggested |
| 30 | געוויכט | געװיכט | ווי → װ + י | ו + ױ | `weight` | suggested |
| 31 | אײַנגעוויקלט | אײַנגעװיקלט | ווי → װ + י | ו + ױ | `wrapped` | suggested |
| 32 | פּרימיטיוו | פּרימיטיװ | יוו → י + װ | none | `primitive` | suggested |
| 33 | באַוויזן | באַװיזן | ווי → װ + י | ו + ױ | `shown` | suggested |
| 34 | אײַנוויקל | אײַנװיקל | ווי → װ + י | ו + ױ | `wrapper` | suggested |
| 35 | אָביעקטיוו | אָביעקטיװ | יוו → י + װ | none | `objective` | suggested |
| 36 | פֿאָרווײַזן | פֿאָרװײַזן | ווײַ → װ + ײַ | ו + ױ + יַ | `display` | suggested |
| 37 | אויסנווײניק | אױסנװײניק | ווײ → װ + ײ | ו + ױ + י | `outer` | suggested |
| 38 | געוווּנטשן | געװוּנטשן | וווּ → װ + וּ | none | `desired` | suggested |
| 39 | געוויינטלעכקייטן | געװײנטלעכקײטן | וויי → װ + ײ | ו + ױ + י | `defaults` | suggested |
| 40 | פֿײַלפּריוואַט | פֿײַלפּריװאַט | יוו → י + װ | none | `fileprivate` | candidates |
| 41 | פֿרײַוויליק | פֿרײַװיליק | ײַווי → ײַ + װ + י | ײַ + ו + ױ | `optional` | candidates |
| 42 | יעדווידער | יעדװידער | ווי → װ + י | ו + ױ | `any` | candidates |
| 43 | קלאַוויש | קלאַװיש | ווי → װ + י | ו + ױ | `key` | candidates |
| 44 | מאַסיוו | מאַסיװ | יוו → י + װ | none | `array` | candidates (alternative only) |
| 45 | ווײַטער | װײַטער | ווײַ → װ + ײַ | ו + ױ + יַ | `next` | candidates (alternative only) |
| 46 | (same) | וווי״ד | not joined (acronym) | see the second table | `UUID` | candidates (alternative only) |
| 47 | סוויפֿט | סװיפֿט | ווי → װ + י | ו + ױ | `swift` | candidates (alternative only) |
| 48 | וויערך | װיערך | ווי → װ + י | ו + ױ | `top` | candidates (alternative only) |
| 49 | צווײריכטיק | צװײריכטיק | ווײ → װ + ײ | ו + ױ + י | `bidi` | candidates (alternative only) |
| 50 | אָבדזשעקטיוו | אָבדזשעקטיװ | יוו → י + װ | none | `objective` | candidates (alternative only) |
| 51 | אַרויסווײַזן | אַרױסװײַזן | ווײַ → װ + ײַ | ו + ױ + יַ | `display` | candidates (alternative only) |
| 52 | וויכטיקייט | װיכטיקײט | ווי → װ + י | ו + ױ | `priority` | candidates (alternative only) |
| 53 | געווינטשט | געװינטשט | ווי → װ + י | ו + ױ | `desired` | candidates (alternative only) |
| 54 | ווירקלעך | װירקלעך | ווי → װ + י | ו + ױ | `actual` | candidates (alternative only) |
| 55 | צווישנרוימען | צװישנרױמען | ווי → װ + י | ו + ױ | `gaps` | candidates (alternative only) |
| 56 | עקסקלוסיוויטעט | עקסקלוסיװיטעט | יווי → י + װ + י | י + ו + ױ | `exclusivity` | candidates (alternative only) |
| 57 | אָנווײַזערס | אָנװײַזערס | ווײַ → װ + ײַ | ו + ױ + יַ | `indicators` | candidates (alternative only) |
| 58 | ווײַזערס | װײַזערס | ווײַ → װ + ײַ | ו + ױ + יַ | `indicators` | candidates (alternative only) |
| 59 | אומבאַוווּסט | אומבאַװוּסט | וווּ → װ + וּ | none | `unknown` | candidates (alternative only) |

Rows 15 and 24 were not changed by the pass: וּוּיד has no pair to join (both vovn carry a point),
and דרײונג already had its ײ.

## 2. Acronyms, deliberately not joined

A word with a gershayim (״) inside is an acronym: each letter stands for itself, so the pass joined
nothing in it (`respelled` in `tools/respell/respell.py`). No ruling says this yet; the review asks
for a `DECISIONS.md` entry (finding 3). These are all the acronym spellings in the three tiers that
the rule would have changed, and the one with three in a row that it would not have.

| Spelling (kept) | What the rule would have written | English | Where |
|---|---|---|---|
| וווי״ד | װױ״ד | `UUID` | candidates, alternative of וּוּי״ד (row 46) |
| ווי״ד | װי״ד | `UUID` | suggested, variant of וּוּי״ד (a variant, so not among the 59) |
| וּוּי״ד | וּוּי״ד (no pair: both vovn carry a point) | `UUID` | suggested, the entry's word; also in candidates (row 14) |
