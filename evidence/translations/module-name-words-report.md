# Module name words: drafts for the user's review

Task 0077. Files changed: `lexicon/suggested.yaml` and `lexicon/candidates.yaml` only (a new section
"Module name words" appended to each; every earlier byte of both files is unchanged, checked by
comparing each file's prefix with a copy taken before). Nothing is in `canonical.yaml`, no
`keyword: true` entry was added, and the compiled keyword table is unchanged. Every word below is
a suggestion for you to accept, change or reject.

Scripts (in `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/translate4/`): `missing.py` (splits each
module name by docs/lexicon-format.md §5.1 and lists lookup keys without an entry), `data.txt`
(the drafts), `gen.py` (writes the two YAML sections, validates every scalar against the
orthography rules; re-running replaces only its own section), `check.py` (sharing and
near-collisions with keyword words), `rt/` (a throwaway package that runs the real
`GikhCore.NameConverter` on the module names).

## Which words were missing

The 18 module names split into 24 distinct lookup keys. 13 already had an entry: `swift` גיך,
`foundation` יסוד (canonical), `UI` ו״י, `charts` דיאַגראַמען, `data` דאַטן, `observation`
באַאָבאַכטונג, `app` אַפּ, `type` טיפּ, `argument` אַרגומענט, `c` צע, `string` שטריקל, `regex`
רעגעקס, `builder` בויער. **11 were missing** and are drafted here: `core`, `kit`, `graphics`,
`uniform`, `identifiers`, `parser`, `objective`, `symbols`, `combine`, `concurrency`,
`processing`.

## The module names (these appear on every `import` line)

Produced by the real `NameConverter.toYiddish`; every name converts with no issue and
round-trips back to the English exactly. The compiled name replaces ״ and ־ with `_` (BG §8.2;
`compiledModuleName` itself is not implemented on this tree yet, so the script applies the rule).

| Framework | Yiddish module name | Compiled name |
|---|---|---|
| `Swift` | ״גיך | `_גיך` |
| `Foundation` | ״יסוד | `_יסוד` |
| `SwiftUI` | ״גיך־ו״י | `_גיך_ו_י` |
| `SwiftUICore` | ״גיך־ו״י־קערן | `_גיך_ו_י_קערן` |
| `Charts` | ״דיאַגראַמען | `_דיאַגראַמען` |
| `SwiftData` | ״גיך־דאַטן | `_גיך_דאַטן` |
| `Observation` | ״באַאָבאַכטונג | `_באַאָבאַכטונג` |
| `AppKit` | ״אַפּ־כּלים | `_אַפּ_כּלים` |
| `CoreGraphics` | ״קערן־גראַפֿיק | `_קערן_גראַפֿיק` |
| `CoreFoundation` | ״קערן־יסוד | `_קערן_יסוד` |
| `UniformTypeIdentifiers` | ״אײנהײטלעך־טיפּ־אידענטיפֿיקאַטאָרן | `_אײנהײטלעך_טיפּ_אידענטיפֿיקאַטאָרן` |
| `ArgumentParser` | ״אַרגומענט־צעגלידערער | `_אַרגומענט_צעגלידערער` |
| `ObjectiveC` | ״אָביעקטיוו־צע | `_אָביעקטיוו_צע` |
| `Symbols` | ״סימבאָלן | `_סימבאָלן` |
| `Combine` | ״קאָמבינירן | `_קאָמבינירן` |
| `_Concurrency` | _״גלײַכצײַטיקײט | `__גלײַכצײַטיקײט` |
| `_StringProcessing` | _״שטריקל־פֿאַראַרבעטונג | `__שטריקל_פֿאַראַרבעטונג` |
| `RegexBuilder` | ״רעגעקס־בויער | `_רעגעקס_בויער` |

(`_Concurrency`, `_StringProcessing`, `SwiftUICore`, `CoreFoundation` are wrapped inside the
`Swift`, `SwiftUI` and `Foundation` groups (BG §4), so they name namespaces rather than wrapper
modules of their own; their words are needed all the same.)

## Look at these first

1. **`kit` → כּלים** ("implements, tools", Hebrew plural of כּלי), so `AppKit` = ״אַפּ־כּלים
   ("app tools"). A collective plural for an English singular, like kit itself; `tool` is
   געצײַג. Alternatives: געצײַגקאַסטן, זאַץ (but זאַץ is `sentence`), the loan קיט.
2. **`core` → קערן** (kernel, core). The scientific יאָדער (nucleus) is the alternative.
   קערן is one letter from `can` קען (not a keyword word).
3. **`objective` → אָביעקטיוו**, the ordinary Yiddish adjective, so `ObjectiveC` = ״אָביעקטיוו־צע.
   Two inconsistencies to settle together: the C is the existing `c` → צע (letter name), while
   the earlier `objc` suggestion is אָבדזשסי (English sounds). If you want the language name to
   sound English, the alternative is אָבדזשעקטיוו, and `c` stays as it is or gets its own
   decision.
4. **`graphics` → גראַפֿיק** has no plural: the English is a mass noun, and so is the Yiddish.
   The other plurals are real plurals: `identifiers` אידענטיפֿיקאַטאָרן, `symbols` סימבאָלן.
5. **`UniformTypeIdentifiers` is long:** ״אײנהײטלעך־טיפּ־אידענטיפֿיקאַטאָרן. `uniform` →
   אײנהײטלעך is built on `unit` אײנהײט; גלײַכפֿאָרמיק is the alternative. A shorter module
   name would need a different group name in `bibliotek/config.yaml`, not a different word.
6. **`concurrency` → גלײַכצײַטיקײט** ("simultaneity"). The look-alike קאָנקורענץ means
   *competition* in Yiddish and was avoided.
7. **`combine` → קאָמבינירן** (infinitive, matching `combined` קאָמבינירט), so the framework is
   ״קאָמבינירן. פֿאַראײניקן (unite) is the native alternative.

No Yiddish word is shared with another entry, and none of the eleven is within one unpointed
letter of a keyword word (check.py). Nearest neighbours that are not keywords: קערן ~ `can`
קען; the plurals and `combine` sit one letter from their own singulars / `combined`, as
expected.

## Every new word

The candidates.yaml entry of each word also records origin, register and etymology.

| Word | Suggestion | Alternatives | Reasoning |
|---|---|---|---|
| core | קערן | יאָדער, קערנדל | The plain Germanic word (German Kern); יאָדער is the scientific 'nucleus'. |
| kit | כּלים | געצײַגקאַסטן, זאַץ, קיט | Hebrew collective 'implements'; געצײַג is already `tool`. |
| graphics | גראַפֿיק | גראַפֿיקן | International (German Grafik); a mass noun in both languages. |
| uniform | אײנהײטלעך | גלײַכפֿאָרמיק, אוניפֿאָרם | The adjective 'uniform'; אוניפֿאָרם is the garment. |
| identifiers | אידענטיפֿיקאַטאָרן | קענצײכנס | Plural of the existing `identifier` אידענטיפֿיקאַטאָר (-אָר → -אָרן, as מאָטאָרן). |
| parser | צעגלידערער | פּאַרסער, אַנאַליזירער | Agent noun of the existing `parse` צעגלידערן. |
| objective | אָביעקטיוו | אָבדזשעקטיוו | The ordinary Yiddish adjective; the transliteration would match `objc` אָבדזשסי. |
| symbols | סימבאָלן | צײכנס | Plural of the existing `symbol` סימבאָל. |
| combine | קאָמבינירן | פֿאַראײניקן, צונויפֿשטעלן | Same stem as the existing `combined` קאָמבינירט. |
| concurrency | גלײַכצײַטיקײט | מיטלויפֿיקײט, פּאַראַלעליזם | גלײַכצײַטיק + -קײט (German Gleichzeitigkeit); קאָנקורענץ means competition. |
| processing | פֿאַראַרבעטונג | באַאַרבעטונג, פּראָצעסירונג | פֿאַראַרבעטן + -ונג (German Verarbeitung), as `encoding` קאָדירונג; פּראָצעס is `process`. |

Orthography as in the earlier drafts: full YIVO pointing, ײ/ײַ as the ligature, וו as two letters,
one word with no maqaf, final forms only on bare letters. Each suggestion records its unpointed
and other-ligature spellings as variants; none had to be left out (no other entry claims them).

## Verification (all in the foreground, `NO_COLOR=1`, in the translate3 workspace)

| Check | Result |
|---|---|
| `swift build -Xswiftc -warnings-as-errors` | exit 0, Build complete |
| `gikh lexicon --check lexicon` | exit 0: 962 entries, 1018 candidates, no conflicts |
| `bash scripts/checks/W02.9.sh` | exit 0: lexicon/ loads cleanly |
| `bash scripts/checks/W02.10.sh` | exit 0: the keyword entries build a table with no collision and no missing word |
| `bash scripts/checks/W03.7.sh` | exit 0: 115 rows of 115 keywords, 0 issues; compiled keyword table is current |
| `swift build --build-tests -Xswiftc -warnings-as-errors` | exit 0, no warnings |
| `missing.py` after the draft | all 24 lookup keys have exactly one entry |
| `rt` (real `NameConverter`) on the 18 module names | 18 OK, `ALL TRANSLATED`, exit 0 (the original lexicon gave 11 not translated) |
| `jj diff --stat` | only `lexicon/suggested.yaml`, `lexicon/candidates.yaml` and this report |

The full test suite was not run (the W04 follow-up tests fail on this tree by design).

VERDICT: ALL MODULE NAMES COVERED — 11 new suggestions
