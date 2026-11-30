# Lexicon words for W09: the harness words and the ArgumentParser labels (translator-c)

Every word here is a suggestion for the user. None is approved. Nothing in the main checkout was
edited, and no jj or git command was run. Nothing under `lexicon/`, `bibliotek/`, `Sources/`,
`Tests/`, `scripts/` or `.mode-a/` was touched.

## What to merge

Copy these two files over `lexicon/` in the repository, after (or instead of) translate-b's pair:

```
05b799bcd51cdadb1f8ffa5cb8165884c579fcfe4b87109f899c769bad2c71ec  /Users/yankee/.claude/jobs/7b2fa5e1/tmp/translate-c/lexicon/suggested.yaml
a18a288127d7847c236161fd16b437841d49e1e056ef15f495e35a8b4524dba7  /Users/yankee/.claude/jobs/7b2fa5e1/tmp/translate-c/lexicon/candidates.yaml
```

- Both files begin byte for byte with translate-b's prepared pair, whose hashes I verified
  (`19d061b5…93a` suggested, `768e2f84…5d8` candidates). Checked in Python with
  `new.startswith(old)`: True for both. The diff removes no line (`grep -c '^-[^-]'
  vs-translate-b.diff` gives 0).
- They add one section, "Words for the W09 harness and ArgumentParser", at the end of each file:
  18 suggestions and 18 candidate entries.
- `canonical.yaml` in scratch is byte-identical to the repository's:
  `8fd811ad667848c731f0140d97060635ada2cd00184f118d85a7e72348a49c6e` (`cmp` exit 0).
- `vs-translate-b.diff` (245 lines) is the new section only.

The section was written by `translate-c/gen.py`: translate-b's generator with only the section
marker and header changed. It validates the stored form (NFD), the sixteen allowed pointed
letters, final forms and no ״ in lower-case words, refuses any word or variant that equals a
keyword spelling (165 checked), records unpointed and ligature variants, and drops a variant
another entry claims (none was dropped). Its input is `translate-c/data.txt`.

## How the missing words were found

Binary: `/Users/yankee/Documents/Projects/gikh/.worktrees/t0116/.build/debug/gikh` (built
22:40 local; `.worktrees/verify` has no build, and the main checkout's binary is from 19:45).
It has no `lexicon --scan`, so I converted every app's sources with `to-yiddish` and the scratch
lexicon (`--lexicon`, which replaces the compiled one, docs/a-to-b.md §3.2), in a scratch root
(`translate-c/root/`: `lexicon` linked to the scratch lexicon, `bibliotek` to the repository's,
read only). Charts, swiftdata and viewer ran with `--project` on scratch copies of their
`.mode-a` folders, so their `לעקסיקאן.yaml` dictionaries applied (the copies are deleted).

With translate-b's pair, before my words:

| Sources | Result |
|---|---|
| cli | 7 files, 0 names stay English |
| swiftui | 8 files, 0 names stay English |
| charts (with its dictionary) | 3 names stay English: `set`/`Set` (two senses) |
| swiftdata (with its dictionary) | 1 name stays English: `set` |
| viewer (with its dictionary) | 6 names stay English: `set`/`Set`, `setAttributedString` |
| viewer `Harness/main.swift` | 49 names stay English; untranslated words: describe, expect, actual, rlm, lri, rli, fsi, pdi, failures, samples, covered, gaps, are |

The only untranslated words are the harness's 13, exactly the plan's E3 list. The remaining
`set` warnings are not missing words: they are framework names whose sense the library chooses
(`bibliotek/manifest.yaml`: `Swift.Set` → ״מענגע, `NSMutableAttributedString.setAttributedString(_:)`
→ שטעלן־…, `Binding.init(get:set:)` → `(קריגן:שטעלן:)`; `selection.yaml` lines 261 and 595
give `senses: {set: assign}`). `to-yiddish` without an index store cannot resolve them; the real
conversion resolves them through dictionary 2. Without `--project`, `reading` and `open` also
showed as ambiguous; the apps' dictionaries settle those.

For P3 and P4 I converted a probe file (`translate-c/probe/probe.swift`) that declares every
name in question: the Darwin math functions, the labels of all `Option`, `Flag` and `Argument`
initializers in `bibliotek/interfaces/ArgumentParser.swiftinterface` (lines 36–420), the
`NameSpecification` members, and the related type names.
- Already covered: `sin` (סינוס), `customLong` (צוגעפּאַסט־לאַנג), `withSingleDash`
  (מיט־אײנציק־שטריכל), `shortAndLong` (קורץ־און־לאַנג), `customShort`, `long`, `short`, and
  the labels `name`, `parsing`, `help`, `completion`, `wrappedValue`, `valueName`,
  `discussion`, `visibility`, `argumentType`, `arrayLiteral`, `stringLiteral`; and the types
  `Option`, `Flag`, `Argument`, `NameSpecification`, `ArgumentHelp`, `CompletionKind`,
  `SingleValueParsingStrategy`, `ArrayParsingStrategy`.
- Missing, now added: `transform` (label of the `Option` and `Argument` families), `inversion`
  and `exclusivity` (labels of the `Flag` family, and the words of `FlagInversion` and
  `FlagExclusivity`), `allowing` (`customShort(_:allowingJoined:)`, the sibling of
  `customLong`), and `elements` (`NameSpecification.init(arrayLiteral elements:)`).
- The cli itself uses only the labels `help` and `name` and the members `shortAndLong` and
  `customLong(_:)`; all were covered already. The other labels matter once task 0110 selects
  the whole overload families (P4 b).
- Not added: `char` (the parameter name in `customShort(_ char:…)`). A parameter name is not a
  label, the apps do not use `customShort`, and the obvious word אות is already `character`'s.
  If it is ever needed, it needs its own word.

## The 18 words

Sources: my knowledge of YIVO-standard Yiddish (Weinreich's dictionary conventions, YIVO
spelling) and analogy with existing entries, as for the earlier drafters. No dictionary was
consulted online. Senses come from the harness source (`.mode-a/viewer/Harness/main.swift`) and
from the ArgumentParser interface.

| English | Sense | Yiddish | Origin | Confidence | Alternatives | Reason and source |
|---|---|---|---|---|---|---|
| describe | Verb: render a text's tokens as a printable list (`func describe(_:)`) | באַשרײַבן | germanic | high | שילדערן, דערציילן | Infinitive; the verb of the suggested `description` באַשרײַבונג |
| expect | Verb: check that a text yields the expected tokens (`func expect(_:_:)`) | דערוואַרטן | germanic | high | רעכענען, האָפֿן | Infinitive; the suggested `expected` דערוואַרט is its participle |
| actual | Adjective as a name: the tokens actually produced (`let actual`) | פֿאַקטיש | loanword | high | ווירקלעך, אמתדיק, טאַקעדיק | The usual opposite of דערוואַרט in "expected vs actual"; ווירקלעך leans to "real" |
| failures | Noun plural: the count of failed checks (`var failures`) | מפּלות | hebrew | high | דורכפֿאַלן, פֿעלערן | Hebrew plural of the suggested `failure` מפּלה |
| samples | Noun plural: the folder of sample files (`samplesURL`) | פּראָבשטיקער | germanic | high | פּראָבעס, מוסטערן | Plural of the suggested `sample` פּראָבשטיק (שטיק → שטיקער) |
| covered | Participle as a name: how far the tokens cover the text (`var covered`) | באַדעקט | germanic | high | צוגעדעקט, געדעקט | Participle of באַדעקן, "to cover" |
| gaps | Noun plural: the stretches between tokens (`gapsAreBlank`) | לוקעס | slavic | medium | שפּאַלטן, ריסן, צווישנרוימען | Plural of לוקע, "gap, lacuna"; `gapsAreBlank` reads לוקעס־זענען־פּוסט |
| are | Verb, 3rd person plural, in the Boolean name `gapsAreBlank` | זענען | germanic | medium | זײַנען | Plural partner of the suggested `is` איז; YIVO allows both forms |
| rlm | Abbreviation: RIGHT-TO-LEFT MARK, U+200F (`let rlm`) | רלם | loanword | medium | רל״ם, רעכטסלינקסצײכן | Letter for letter (see the question below) |
| lri | Abbreviation: LEFT-TO-RIGHT ISOLATE, U+2066 (`let lri`) | לרי | loanword | medium | לר״י, לינקסרעכטסאיזאָלירונג | Same scheme; a final I is י, as in UUID וּוּי״ד |
| rli | Abbreviation: RIGHT-TO-LEFT ISOLATE, U+2067 (`let rli`) | רלי | loanword | medium | רל״י, רעכטסלינקסאיזאָלירונג | Same scheme; the mirror of לרי |
| fsi | Abbreviation: FIRST STRONG ISOLATE, U+2068 (`let fsi`) | פֿסי | loanword | medium | פֿס״י, ערשטשטאַרקאיזאָלירונג | Same scheme; F is פֿ |
| pdi | Abbreviation: POP DIRECTIONAL ISOLATE, U+2069 (`let pdi`) | פּדי | loanword | medium | פּד״י, איזאָלירונגסוף | Same scheme; P is פּ |
| transform | Verb as a label: the closure that turns argument text into a value (`Option`/`Argument` `init(…transform:)`) | טראַנספֿאָרמירן | loanword | medium | איבערמאַכן, איבערפֿורעמען | פֿאַרוואַנדלען is already `convert`'s word, and one Yiddish word may not serve two English words |
| inversion | Noun as a label: how a flag's negated form is spelled (`Flag` `init(…inversion:…)`, `FlagInversion`) | אומקערונג | germanic | medium | אינווערסיע, איבערקערונג | Same root as the suggested `inverse` אומגעקערט |
| exclusivity | Noun as a label: how mutually exclusive flags resolve (`Flag` `init(…exclusivity:…)`, `FlagExclusivity`) | אויסשליסלעכקײט | germanic | medium | עקסקלוסיוויטעט, אויסשליסיקײט | אויסשליסלעך "exclusive" + ‑קײט |
| allowing | Participle as a label: `customShort(_:allowingJoined:)` | דערלויבנדיק | germanic | high | צולאָזנדיק | The ‑נדיק label convention; same root as the suggested `allows` דערלויבט |
| elements | Noun plural: `NameSpecification.init(arrayLiteral elements:)` | עלעמענטן | loanword | high | (none) | Plural of the suggested `element` עלעמענט |

Each word also has a `candidates.yaml` entry with origin, register, etymology and alternatives.

### How the five bidi abbreviations are written

The lexicon treats abbreviations three ways today:
1. **Letter for letter in Hebrew script.** In upper case the acronym gets ״ before its last
   letter (A5: `URL` ור״ל, `UTF` וט״ף, `UUID` וּוּי״ד); in lower case the same letters with no ״
   (`url` ורל, `utf` וטף, `uuid` וּוּיד). This is the design doc's pattern for acronyms.
2. **As pronounced**, where the letters would make a word that already exists: `id` אײַדי (איד
   means "Jew"), `json` דזשסאָן, `bidi` בידי.
3. **Spelled out**: `eo` גראָדאומגראָד ("even-odd"), drafted with low confidence.

`rlm`, `lri`, `rli`, `fsi` and `pdi` are Unicode's own abbreviations (the character names are
RIGHT-TO-LEFT MARK and so on), used in lower case as variable names. I chose scheme 1: רלם, לרי,
רלי, פֿסי, פּדי. None of the five spells an existing Yiddish word, so scheme 2 is not needed. A
reader who knows the Unicode names recognises them, as with ורל. The upper-case forms would be
רל״ם, לר״י, רל״י, פֿס״י, פּד״י; I did not add them, because nothing uses them yet.

The alternatives in `candidates.yaml` are the upper-case forms (used in lower case too) and
descriptive Yiddish compounds (scheme 3), such as רעכטסלינקסצײכן. They are long, and they are
coinages.

## Darwin math functions

`sin` already has a suggestion, סינוס, the full mathematical term. The apps call no other Darwin
function, so I added nothing for them. The probe shows 23 of them untranslated (cos, tan, asin,
acos, atan, atan2, sqrt, pow, exp, log, log10, log2, floor, ceil, fabs, hypot, sinh, cosh, tanh,
trunc, fmod, cbrt, expm1, log1p, remainder, copysign). When a selection first needs one, I would
use the same rule as `sin`: the full Yiddish mathematical term for the abbreviation.
- cos קאָסינוס, tan טאַנגענס;
- asin אַרקסינוס, acos אַרקקאָסינוס, atan אַרקטאַנגענס;
- sinh היפּערבאָלישער סינוס, which becomes one word by A6;
- log לאָגאַריטם, with `log10` and `log2` taking digits (לאָגאַריטם10);
- sqrt קוואַדראַטוואָרצל, cbrt קובוואָרצל;
- pow, a verb or noun of raising to a power;
- floor and ceil as the rounding senses, kept apart from the room words.

`exp` needs care, because עקספּאָנענט is already `exponent`'s word. Each of these needs its own
check against the lexicon at that time.

## Checks (with the final scratch lexicon)

```
$ gikh lexicon --check …/translate-c/lexicon
…/translate-c/lexicon: 1033 entries, 1089 candidates, no conflicts           (exit 0)
$ cd translate-c/root && gikh lexicon --keyword-table lexicon > ../kwtable.swift
keyword table: 115 rows (32 canonical, 83 suggested) of 115 keywords, 0 issues
$ cmp ../kwtable.swift /Users/yankee/Documents/Projects/gikh/Sources/GikhCore/Generated/CompiledKeywordTable.swift
(identical)
$ python3 -I gen.py translate-c
keyword spellings checked against: 165
variants left out because another entry claims the same spelling: 0 []
18 suggestions, 18 candidates
```

The checks of the app sources were run again with the final lexicon. The harness converts with
`0 names stay English; untranslated words: none`; its line 67 now reads
`באַשטימען לוקעס־זענען־פּוסט = אמת`. `gikh verify` on the converted harness gives
"verified 1 files: no problems". `to-english` back gives the original except lines 35, 36 and
44. On those lines the converter wrote `/(` inside string text as `\u{2F}(`, and its own warning
says so. That is the plan's E2 change to the original, and nothing to do with the lexicon. Every
name round-trips. The other apps are unchanged (cli 0, swiftui 0, charts 3, swiftdata 1, viewer
6, all `set`, as above). The probe now lists only the Darwin functions and `char`.

Respelling merges (D-0054). `merge_check.py` runs over all 1032 entries that have an English word
and checks for:
- a variant claimed by two official words;
- an official word that is another entry's variant;
- one written word for two English words.

It finds 0 of each (`merge-check.txt`). The one informational unpointed collision is the old ראם
(`frame`/`rom`).

Near-collisions (`near.py`: unpointed edit distance ≤ 1 against every entry; `near.txt`). None of
the new words is near a keyword word. Pairs to note:
- `expect` דערוואַרטן / `expected` דערוואַרט: the same verb on purpose;
- `elements` עלעמענטן / `element` עלעמענט: a plural;
- the abbreviations: `rlm` רלם next to `frame` ראַם, `rom` ראָם and `rli` רלי; `rli` next to
  `raw` רוי; `fsi` פֿסי and `pdi` פּדי next to each other and to `pi` פּי. Three-letter
  abbreviations sit close to other short words by nature. All are distinct when written.

Library checks, run in the scratch root with the final lexicon (06:45–06:59Z):

```
$ cd translate-c/root && gikh bridge --missing-words > ../missing-after.txt
exit 0; 0 lines; stderr empty
$ gikh bridge --lexicon-check
573 distinct Yiddish words checked in 808 entries of dictionaries 2 and 5; 0 missing   (exit 0)
```

These checks cover only the current selection in `bibliotek/selection.yaml`. The P2–P4 symbols
are not selected yet, so the probe file is the evidence that their words exist. Run
`gikh bridge --missing-words` again once those selections land.

## Questions for the user

1. **The bidi abbreviations.** Write them letter for letter (רלם, לרי, רלי, פֿסי, פּדי), as `url`
   ורל and `utf` וטף are? Or keep the acronym's ״ even in lower case (רל״ם …)? Or use descriptive
   Yiddish words (רעכטסלינקסצײכן …)?
2. **`are` זענען or זײַנען?** YIVO accepts both; I chose the unpointed, commoner זענען.
3. **`gaps` לוקעס** (Slavic, "lacunae"), or a Germanic word such as שפּאַלטן?
4. **`transform` טראַנספֿאָרמירן.** The native פֿאַרוואַנדלען is `convert`'s word. Keep the loan,
   or move `convert` to another word?
5. **`exclusivity` אויסשליסלעכקײט or the loan עקסקלוסיוויטעט**, and **`inversion` אומקערונג or
   אינווערסיע?**

## Choices no decision settles (for the orchestrator)

- **The bidi abbreviations** follow the design's acronym pattern in its lower-case form (question
  1 above).
- **Extra words beyond the cli's use:**
  - `transform`, `inversion` and `exclusivity` come from the whole `Option`/`Flag`/`Argument`
    families (P4 b, task 0110);
  - `allowing` and `elements` come from `NameSpecification`.
  - They cost nothing if unused.
- **`char` is not drafted**, for the reason above.
- **No Darwin words beyond `sin`.** The plan for them is above.
- **New section name:** "Words for the W09 harness and ArgumentParser". It is a separate section,
  so `gen.py` can regenerate it alone.

## Files (all in `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/translate-c/`)

- Deliverables:
  - `lexicon/suggested.yaml` and `lexicon/candidates.yaml`;
  - `hashes.txt`;
  - `vs-translate-b.diff`;
  - `report.md`.
- `lexicon/canonical.yaml`: a copy of the repository's file.
- Scripts and their data:
  - `gen.py` and `data.txt`;
  - `lexmap.py`;
  - `merge_check.py` and `merge-check.txt`;
  - `near.py` and `near.txt`;
  - `rows.json` and `dropped.json`.
- Command output:
  - `kwtable.swift` and `kwtable.err`;
  - `missing-after.txt` and `missing-after.err`;
  - `lexicon-check-bridge.txt`.
- Conversion probes:
  - `probe/probe.swift`, the name list;
  - `out/`, the conversion logs with translate-b's lexicon;
  - `out2/`, the same with the final lexicon, plus the harness converted and converted back.
- `root/`, the scratch root with its two links.

Nothing outside scratch was changed.

VERDICT: DONE
