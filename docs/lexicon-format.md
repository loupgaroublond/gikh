# The lexicon file format (W02)

This document specifies the lexicon files, the per-project dictionary `לעקסיקאן.yaml`, and the
character and name rules that the W02 code implements. The Swift API is in `Sources/GikhCore/`
(doc comments there point back here). The tests for W02 are planned in
[`w02-test-plan.md`](w02-test-plan.md).

**About the Yiddish words in this document.** Every Yiddish word below that is not in
`lexicon/canonical.yaml` is a **placeholder** chosen to illustrate the format. None of them is
a translation, approved or suggested.

---

## 1. Where the files live

| Path | What | Who writes it |
|---|---|---|
| `lexicon/canonical.yaml` | canonical tier | the user only |
| `lexicon/suggested.yaml` | suggested tier | agents |
| `lexicon/candidates.yaml` | candidates tier | agents |
| `<project root>/לעקסיקאן.yaml` | dictionary 3, one per Gikh project | the project (and `gikh lexicon --add`, W08) |
| `Tests/Fixtures/W02/…` | small fixture lexicons and dictionaries for the locked tests | the test writer |

`Lexicon.load(directory:)` reads the three tier files from one directory, so a fixture lexicon
is just a directory with the same three file names.

All files are YAML 1.1 as read by Yams, UTF-8, no byte-order mark.

---

## 2. Orthography rules the code enforces

### 2.1 Letters and allowed pointed letters

Hebrew letters are U+05D0–U+05EA (including the finals ך ם ן ף ץ) and the ligatures
װ U+05F0, ױ U+05F1, ײ U+05F2. The only pointed letters (design doc, "Characters") are these
sixteen, each stored as base letter + one mark:

| Letter | Stored scalars | Presentation form that normalizes to it | Layer |
|---|---|---|---|
| אַ | U+05D0 U+05B7 | U+FB2E | plain |
| אָ | U+05D0 U+05B8 | U+FB2F | plain |
| פּ | U+05E4 U+05BC | U+FB44 | plain |
| פֿ | U+05E4 U+05BF | U+FB4E | plain |
| ײַ | U+05F2 U+05B7 | U+FB1F | plain |
| כּ | U+05DB U+05BC | U+FB3B | shift |
| שׂ | U+05E9 U+05C2 | U+FB2B | shift |
| תּ | U+05EA U+05BC | U+FB4A | shift |
| וּ | U+05D5 U+05BC | U+FB35 | shift |
| יִ | U+05D9 U+05B4 | U+FB1D | shift |
| בּ | U+05D1 U+05BC | U+FB31 | shift |
| בֿ | U+05D1 U+05BF | U+FB4C | shift |
| דּ | U+05D3 U+05BC | U+FB33 | shift |
| גּ | U+05D2 U+05BC | U+FB32 | shift |
| תֿ | U+05EA U+05BF | (none in Unicode) | option |
| כֿ | U+05DB U+05BF | U+FB4D | option |

Marks involved, with their canonical combining classes (used for ordering): hiriq U+05B4 (14),
patah U+05B7 (17), qamats U+05B8 (18), dagesh U+05BC (21), rafe U+05BF (23), shin dot U+05C1
(24), sin dot U+05C2 (25).

A *Hebrew mark* anywhere in this document means a scalar in U+0591–U+05C7 whose canonical
combining class is not 0. (Maqaf U+05BE, paseq U+05C0, sof pasuq U+05C3 and U+05C6 have class 0
and are not marks.)

### 2.2 Normalization to the stored form (`Orthography.normalize`)

The stored form is what the Yiddish – QWERTY keyboard types: base letter, then marks in
canonical order. `normalize` makes exactly two changes and copies every other scalar:

1. **Decompose Hebrew presentation forms.** Each scalar in U+FB1D–U+FB4E that has a *canonical*
   decomposition is replaced by its full canonical decomposition:

   | From | To | From | To |
   |---|---|---|---|
   | FB1D | 05D9 05B4 | FB3B | 05DB 05BC |
   | FB1F | 05F2 05B7 | FB3C | 05DC 05BC |
   | FB2A | 05E9 05C1 | FB3E | 05DE 05BC |
   | FB2B | 05E9 05C2 | FB40 | 05E0 05BC |
   | FB2C | 05E9 05BC 05C1 | FB41 | 05E1 05BC |
   | FB2D | 05E9 05BC 05C2 | FB43 | 05E3 05BC |
   | FB2E | 05D0 05B7 | FB44 | 05E4 05BC |
   | FB2F | 05D0 05B8 | FB46 | 05E6 05BC |
   | FB30 | 05D0 05BC | FB47 | 05E7 05BC |
   | FB31 | 05D1 05BC | FB48 | 05E8 05BC |
   | FB32 | 05D2 05BC | FB49 | 05E9 05BC |
   | FB33 | 05D3 05BC | FB4A | 05EA 05BC |
   | FB34 | 05D4 05BC | FB4B | 05D5 05B9 |
   | FB35 | 05D5 05BC | FB4C | 05D1 05BF |
   | FB36 | 05D6 05BC | FB4D | 05DB 05BF |
   | FB38 | 05D8 05BC | FB4E | 05E4 05BF |
   | FB39 | 05D9 05BC | | |
   | FB3A | 05DA 05BC | | |

   U+FB1E, U+FB20–U+FB29 and U+FB4F (compatibility-only) are **not** changed. Normalization is
   not validation: a decomposed letter that is not on the allowed list (such as שּׂ from FB2D)
   is still produced; the lexicon validator rejects it.
2. **Order the marks on each Hebrew letter.** A *mark run* is the maximal sequence of scalars
   with a non-zero canonical combining class immediately after a Hebrew letter (U+05D0–U+05EA,
   U+05F0–U+05F2). Each run is stably sorted by canonical combining class.

Nothing else changes. In particular:

- **Ligatures are never split and two letters are never joined.** װ and וו, ײ and יי, ײַ and
  ייַ are different names to Swift and stay different after `normalize`. The official spelling
  of a word writes the ligature (D-0141); the lexicon records the two-letter spelling as a
  variant and `VariantRewriter` (`gikh fmt`) rewrites it. Normalization is mechanical and
  meaning-preserving; spelling is lexical.
- Final and non-final forms, ״ vs `"`, and every non-Hebrew scalar (including Latin letters with
  combining marks in any order) are left exactly as they are.
- `normalize` is idempotent.

**Swift `String` equality is canonical equivalence.** `"\u{FB2E}" == "\u{05D0}\u{05B7}"` is
`true`, and so is equality of two different mark orders. Anything that asserts a stored form
compares `Array(s.unicodeScalars)`, never `String ==`. Ligature vs two letters, final vs
non-final, and pointed vs unpointed are *not* canonically equivalent, so `String ==` does tell
those apart.

**Lexicon lookups compare exact scalars (W02.14).** `Lexicon.containsWord(_:)`,
`entries(yiddish:)` and `officialSpelling(ofVariant:)` match only a text with exactly the scalars
of the stored word (or variant): a presentation form or another mark order does not match.
Callers normalize first (`Orthography.normalize`). The lexicon check (§9) compares the same way.

### 2.3 Forbidden format characters (`Orthography.validateName`)

A name must not contain any of:

| Range | Characters |
|---|---|
| U+200B–U+200F | ZWSP, ZWNJ, ZWJ, LRM, RLM |
| U+202A–U+202E | LRE, RLE, PDF, LRO, RLO |
| U+2060–U+206F | word joiner, invisible operators, LRI, RLI, FSI, PDI, deprecated format characters (U+2065 is unassigned but in the range) |

The design doc lists U+200B–U+200D; this format adds LRM and RLM (U+200E, U+200F), the marks
Gikh's own bidi rule uses, so that they can never end up inside a name either.

**Also forbidden (W02.11):** every scalar Unicode marks as a default-ignorable code point or a
bidi control, for example U+061C ALM, U+00AD soft hyphen, U+FEFF, U+180E, U+034F, the Hangul
fillers U+115F, U+1160, U+3164, U+FFA0, the variation selectors U+FE00–U+FE0F and
U+E0100–U+E01EF, and U+E0000–U+E0FFF. Swift reads a name containing one as a different name than
the reader sees. `Orthography.isForbiddenInName` is this whole set;
`Orthography.isForbiddenFormatCharacter` stays exactly the three ranges of the table. Same error
and position rule as below.

The error is `GikhError.formatCharacterInName(name:scalarOffset:scalar:)` for the **first**
forbidden scalar. **Positions are 0-based offsets in Unicode scalars** of the name as given
(not normalized): independent of encoding, and the same unit `ValueProblem.disallowedCharacter`
and `VariantRewrite.scalarOffset` use. (W04's diagnostics convert to editor columns
separately.)

### 2.4 Words and final forms (`Orthography.applyingFinalForms`)

A **Yiddish word** inside a name or text is a maximal run of Hebrew letters, Hebrew marks, and
gershayim ״ that has a Hebrew letter or mark immediately before it and a Hebrew letter
immediately after it (an acronym's internal ״, which does not end the word). Maqaf, `_`, digits,
Latin letters, a leading ״, any other scalar and the ends of the text all end a word. The same
definition is used by `applyingFinalForms`, `VariantRewriter`, `LexiconCheck.yiddishWords(of:)`
and the Yiddish side of `NameConverter`.

In each word, `applyingFinalForms`:

- turns every final letter (ך ם ן ף ץ) that is not the word's last letter into its non-final
  form (כ מ נ פ צ), keeping any marks after it;
- turns the last letter, if it is a **bare** כ מ נ פ צ (no mark after it), into its final form.

A last letter that carries a mark (פּ פֿ כּ כֿ) is left as it is: the function never adds or
removes a mark, and the allowed pointed letters have no final counterparts. (How a word ending
in a p- or f-sound is spelled is the user's orthography decision; this rule leaves the lexicon's
spelling alone.) Finals before a maqaf, an underscore, digits or the
end of the name are all word ends: `נעצ־זיצונג` → `נעץ־זיצונג`. Inside an acronym, the letter
before ״ is not a word end: `הטטפ״ס` is unchanged.

---

## 3. Lexicon tier files

### 3.1 Top level

```yaml
format: 1            # required; the integer 1
tier: canonical      # required; must be the file's tier: canonical | suggested | candidates
entries:             # required; a list (may be empty: entries: [])
  - ...
```

No other top-level keys are allowed. Comments (`#`) are free and are how each file carries its
header (they are not read by the loader).

### 3.2 Canonical and suggested entries

Both tiers use the same entry shape. Each entry is one **sense**.

| Key | Required | Value |
|---|---|---|
| `yiddish` | yes | the official spelling: one word, or the words of a compound joined by maqaf that together stand for the one English word (`fallthrough` דורך־פֿאַלן; D-0144 item 2); stored form, allowed characters only, final forms correct (§6.2) |
| `non-final` | no | `true`: the entry's last letter is a bare כ מ נ פ צ on purpose (D-0144 item 1, D-0156 item 2) and is written so everywhere. Canonical and suggested tiers only. A boolean; on a word whose last letter is no bare כ מ נ פ צ it is refused (`invalidValue`, key `non-final`) |
| `english` | yes, unless the entry is Yiddish-only | one English word; its spelling records its casing (§3.3) |
| `sense` | only if `english` is absent, or to tell two senses of one English word apart | a short tag, e.g. `source` or `keyword` |
| `note` | yes | which meaning is meant, in a sentence |
| `keyword` | no (default `false`) | `true` if `english` is also a Swift keyword spelled exactly that way |
| `variants` | no (default none) | list of recorded alternative spellings that `gikh fmt` rewrites to `yiddish` |

No other keys are allowed in an entry.

**Several English words may share one Yiddish word** (two entries with the same `yiddish`), and
**one English word may have several Yiddish words** (two entries with the same `english` and
different `sense` tags). Word-level conversion of a word with more than one entry is reported
as ambiguous (§5.3); the per-signature maps (§7) settle which sense a declaration uses.

### 3.3 English casing

The design doc says each word's English capitalization is recorded in its entry. The record
is the spelling of `english`, which must be one of:

| `english` | Casing class | Written in a name as |
|---|---|---|
| all lower-case ASCII letters: `session`, `data`, `id`, `url`, `x` | **word** | `session` where it starts a name part with no ״, or follows digits with no maqaf; `Session` everywhere else |
| two or more upper-case ASCII letters: `URL`, `HTTPS`, `ID` | **acronym** | always exactly as stored: `URL` |

Anything else (`Session`, `iOS`, `utf8`, `will_set`, an empty string) is
`ValueProblem.invalidEnglishWord`. A capitalized single letter (`X`) is the word `x`.
Mixed-case English names such as `iPad` or `macOS` are not single words: they split into words
(`i`+`Pad`, `mac`+`OS`) and round-trip through those.

An acronym in lower case is an ordinary word with its own entry and its own Yiddish (design
doc: `URL` ↔ ור״ל, `url` ↔ ורל). The two entries are independent.

### 3.4 Sense keys

Two entries **have the same sense key** when

- both have `english`, the two `english` values are equal, and either one has no `sense` or the
  two `sense` values are equal; or
- neither has `english` and their `sense` values are equal.

So an entry without `sense` claims every meaning of its English word. Two entries of one tier
with the same sense key fail loading (`GikhError.duplicateSense`). Across tiers this is how a
suggested entry conflicts with a canonical one (§4).

### 3.5 Variants

`variants` lists spellings of *this* word that `gikh fmt` rewrites to `yiddish`: pointed vs
unpointed (`פונקציע` for `פֿונקציע`), two letters vs ligature (`וואָך` for `װאָך`, `צייַט` for
`צײַט`), or any other common variant. Variants are recorded explicitly; none are derived
automatically.

**The official spelling (D-0141, D-0142).** `yiddish` carries full YIVO pointing, as the Yiddish –
QWERTY layout types it (this replaces "pointing only where needed"), and writes the digraphs as
the ligatures װ ױ ײ (ײַ = U+05F2 U+05B7). A letter that carries a point is not half of a digraph:
ייִדיש, רויִק and װוּ keep it as a letter of its own. Acronyms (a ״ inside the word) are not joined:
each letter stands for itself. Every entry whose spelling holds a ligature records its two-letter
spelling as a variant. No official spelling outside the canonical tier uses בּ דּ גּ תֿ כֿ (the
keyboard types them, the YIVO standard does not write them), and none holds an unpointed פ.
`Tests/GikhCoreTests/T0187_LexiconSpelling.swift` pins all of this on the real lexicon;
`tools/respell/respell.py audit` reports it.

A variant must be non-empty, in stored form and made of Hebrew script (§6.2 rules Y1, Y2,
Y3v), but it may use pointing outside the sixteen allowed letters (`ייַ`, the two-yud spelling
of `ײַ`, has a patah under a yud) and need not have correct final forms: variants are what
people actually type or paste, and only official spellings follow the Gikh orthography. A variant that is
only a presentation-form or mark-order difference is pointless (normalization already handles
it) and is rejected by Y2. A variant may not equal its own `yiddish`, may not be listed twice,
and may not be claimed by two entries with different official spellings, nor be another
entry's `yiddish` (`GikhError.variantConflict`).

### 3.6 Keywords

`keyword: true` marks an entry whose `english` is a Swift keyword token spelled exactly that
way (`func`, `return`, `default`). The keyword and the ordinary word share the entry (design
doc: "a keyword and a member with the same English name share the Yiddish word"). It requires
a lower-case (word-class) `english`. `Lexicon.keywordEntries` turns these into dictionary 1
entries in namespace `#keyword`; W03 generates the compiled keyword table from them.

Keywords that are not a single lower-case word (`Self`, `willSet`, `didSet`, `#if`, `@escaping`)
are not marked in W02. They are names made of words (`Self` = ״ + the word for `self`,
`willSet` = the words for `will` and `set`), and W03 decides how its table covers them.

### 3.7 Examples

Canonical (the first entry is from the design doc's keyword list; the rest are placeholders
showing the shape):

```yaml
format: 1
tier: canonical
entries:
  - yiddish: פֿונקציע
    english: func
    keyword: true
    note: Swift keyword `func`.

  - yiddish: ביבליאָטעק           # a Yiddish-only entry: no English counterpart
    sense: library-name
    note: Name of Gikh's framework wrapper library.

  - yiddish: צײַט                 # placeholder; shows variants
    english: time
    note: A point or span of time.
    variants: [צייט, צייַט, צײט]
```

Suggested (placeholders, except the two acronym suggestions taken from the design doc):

```yaml
format: 1
tier: suggested
entries:
  - yiddish: ור״ל
    english: URL
    note: The acronym URL in upper case (design doc's suggestion pattern).

  - yiddish: ורל
    english: url
    note: url written in lower case, an ordinary word.

  - yiddish: פון                  # one Yiddish word, two English words
    english: from
    note: Source of a motion or of data (argument label `from:`).
  - yiddish: פון
    english: of
    note: Belonging or relation (argument label `of:`).

  - yiddish: שטעלן                # one English word, two senses
    english: set
    sense: assign
    note: To give a value to something.
  - yiddish: סכום
    english: set
    sense: collection
    note: An unordered collection without duplicates.
```

---

## 4. Tier precedence and the conflict report

Loading merges the tiers like this:

1. Each tier file is validated on its own (§6), in the order canonical, suggested, candidates.
   Any error fails the whole load.
2. For each suggested entry S (file order), against each canonical entry C (file order), at
   most one conflict per pair is recorded:
   - S and C have the same sense key (§3.4) and the same `yiddish` → `TierConflict.Kind.duplicate`;
   - same sense key, different `yiddish` → `.sameSense`;
   - otherwise, a **spelling clash** → `.spellingClash`: S's `yiddish` is one of C's variants,
     or C's `yiddish` is one of S's variants, or S and C have different `yiddish` and share a
     variant.
3. Every suggested entry with at least one conflict is dropped. `Lexicon.entries` is the
   canonical entries in file order followed by the surviving suggested entries in file order.
   `Lexicon.conflicts` lists every conflict, ordered by S's position, then C's.

So canonical always wins, and nothing is dropped without a `TierConflict`. A suggested entry
that merely uses the same Yiddish word as a canonical entry for a different English word is not
a conflict (one Yiddish word may serve several English words).

Candidates never take part: they are validated and kept in `Lexicon.candidates`, and nothing
reads them for translation.

---

## 5. Names: the casing round trip (`NameConverter`)

`NameConverter` turns one English identifier into one Yiddish identifier and back, using
`Lexicon.entries` word by word. It knows nothing about namespaces or signatures (that is §7).
It does not normalize or rewrite variants; callers do that first.

### 5.1 English → Yiddish (`toYiddish`)

**Input.** One or more scalars from `[A-Za-z0-9_]`. Anything else, including the empty string,
returns the input unchanged with issues `[.unsupportedName]`.

**Step 1: parts.** Split on every `_`, keeping empty parts. The parts are converted
independently and joined again with `_`. (`_storage` → parts `""`, `storage`; `snake_case` →
`snake`, `case`.)

**Step 2: segments.** Within a part, take maximal runs of lower-case letters, upper-case
letters and digits, then form segments:

- a digit run is a **digits** segment;
- a lower-case run not preceded by an upper-case run is a **lower word** (`data`);
- an upper-case run *U* of length *n* followed by a lower-case run *L*: if *n* = 1, *U*+*L* is
  one **capitalized word** (`Session`); if *n* ≥ 2, the first *n*−1 letters are one segment (an
  **acronym** if that is two or more letters, a capitalized word if it is one) and the last
  upper-case letter + *L* is a capitalized word (`URLSession` → `URL`, `Session`;
  `XValue` → `X`, `Value`);
- an upper-case run not followed by a lower-case run is an **acronym** if it has two or more
  letters, a capitalized word if it has one (`baseURL` → `base`, `URL`; `makeX` → `make`, `X`).

Between two consecutive segments the boundary is a **hump** if the second segment starts with
an upper-case letter, and a **join** otherwise (before digits, and a lower word after digits).

| English part | Segments and boundaries |
|---|---|
| `isHTTPSOnly` | `is` ^ `HTTPS` ^ `Only` |
| `base64Encoded` | `base` + `64` ^ `Encoded` |
| `base64encoded` | `base` + `64` + `encoded` |
| `Point3D` | `Point` + `3` ^ `D` |

(^ hump, + join.) Known limit: a plural acronym such as `URLs` splits as `UR`, `Ls`; it stays
English unless the lexicon happens to cover those segments, and still round-trips.

**Step 3: look up.**

- lower word *w*: entries with `english == w`;
- capitalized word *W*: entries with `english == W.lowercased()`;
- acronym *A*: entries with `english == A`;
- digits: copied, never looked up.

Exactly one entry: the segment is **translated** to that entry's `yiddish`, passed through
`applyingFinalForms`. None: it stays as written and `.untranslated(word:)` is reported with the
segment's text (`Foo`, `HTTP`). Several: it stays as written and
`.ambiguous(word:candidates:)` is reported with every matching entry. Issues are listed in
segment order.

**Step 4: assemble the part.**

- Segments are written in order: translated ones in Yiddish, the others exactly as in the
  English.
- At a hump, a maqaf ־ is written **if at least one of the two segments is written in Hebrew
  letters**; otherwise nothing. At a join nothing is written.
- A leading ״ is written if the part's first segment is a capitalized word that was translated.
  An acronym first gets no ״ (design doc: the internal ״ already marks it), and an untranslated
  first segment keeps its own Latin capital.

A name with no translated segment therefore comes back byte-identical.

### 5.2 Yiddish → English (`toEnglish`)

**Input grammar.** The empty string is unsupported. Scalars allowed: Hebrew letters, Hebrew marks, ״, maqaf, `_`, ASCII digits,
ASCII letters. Split on `_` into parts (keeping empty parts). A part is: an optional leading ״,
which must be followed by a Hebrew letter; then tokens — **Yiddish words** (§2.4), **Latin
runs** `[A-Za-z]+`, **digit runs** `[0-9]+` — with single maqafs only *between* two tokens. A
disallowed scalar, a ״ that is neither leading nor internal, a leading ״ not followed by a
Hebrew letter, or a maqaf at the start or end of a part or next to another maqaf makes the
whole name `[.unsupportedName]`, returned unchanged.

**Rendering each token.**

- A Yiddish word *h*: the entries with `yiddish == h` and an `english`.
  - Exactly one, an **acronym**: write its `english`. (If *h* is first in a part with a
    leading ״, treat it as untranslated instead: `toYiddish` never writes ״ before an acronym.)
  - Exactly one, a **word**: write it **capitalized** if it is the first token of a part with a
    leading ״, or the token before it is a maqaf; otherwise write `english` as stored (lower
    case).
  - None: write *h* unchanged, report `.untranslated(word: h)`. Several: write *h* unchanged,
    report `.ambiguous(word: h, candidates:)`.
- Latin and digit runs: copied.
- A maqaf: written if the token before or after it is written in Hebrew letters (an
  untranslated or ambiguous word); otherwise dropped (the English capital shows the hump).
- A leading ״: written if the part's first token is written in Hebrew letters; otherwise
  dropped (the capital letter carries it).

**Compound entries and non-final entries (task 0189, D-0144 items 1 and 2).**

- `toYiddish` writes the matched entry's `yiddish` as it is when the entry is marked
  `non-final: true`, and with final forms otherwise. A compound entry's word is written with its
  maqaf: `fallthrough` → `דורך־פֿאַלן`, `fallthroughCount` → `דורך־פֿאַלן־צאָל`.
- `toEnglish` joins words before it looks them up, **longest match first**: among all runs
  `word ־ word (־ word)*` of a part whose joined text is the `yiddish` of an entry with an
  `english`, it takes the longest (the leftmost of equal ones), treats it as one word, and does
  the same on what is left to each side. Then the rules above apply. So `דורך־פֿאַלן` is
  `fallthrough` even when `דורך` and `פֿאַלן` have entries of their own.
- The cost: a name whose words are written exactly like a compound entry (a project's
  `throughFall`, were `through` דורך and `fall` פֿאַלן) would read back as the entry's English,
  and in Mode B it would be the same name as the entry's own (`throughFall` and `fallthrough`
  one Yiddish name). **A→B does not write such a name** (D-0158 item 3, task 0206; AB §4.2
  step 4a): it stays English, with a warning at every place it stands, on every run, whatever
  kind of name it is (local, global, a label, a member, a type, a case, a generic parameter).
  The same holds when the compound stands inside a longer name (`countThroughFall`).
- **A project dictionary entry that writes a name so by hand is an error** (D-0160 item 4): it
  maps a second English name onto the Yiddish of the lexicon's compound entry, and a program that
  holds both names would mean something else. `LexiconCheck.namesWrittenLikeCompoundEntries`
  finds such entries (a base name or a label; the compound alone or inside a longer name), and
  `to-yiddish`, `to-english` and `to-hybrid` given that `--project` print for each, on standard
  error,
  `<dictionary>:<line>: error: "<english>" is written <yiddish>, which holds a compound entry of the lexicon and reads back as "<other english>"`,
  convert nothing and exit 1, whatever the program holds. An entry for the compound's own English
  name written as the compound is no error. `transpile-for-build` and `compile` take no project
  dictionary.
- `gikh lexicon --check` does not report a compound entry whose words are entries of their own;
  that is no conflict in the lexicon, only in a program that uses both names.

### 5.3 Round-trip guarantee

For an English name *e* in the input grammar, if every word segment of *e* has exactly one
entry, and every resulting Yiddish word has exactly one entry with an `english`, then
`toEnglish(toYiddish(e).text).text` has exactly the scalars of *e* and both issue lists are
empty. With untranslated words the text still comes back identical (Latin is copied), but the
issues are reported each way.

| English | Yiddish (placeholder words) |
|---|---|
| `data` | דאטן |
| `Data` | ״דאטן |
| `NavigationStack` | ״נאוויגאציע־שטאפל |
| `isEmpty` | איז־ליידיק |
| `_storage` | _שפייכלער |
| `user_name` | באניצער_נאמען |
| `base64Encoded` | באזע64־קאדירט |
| `URL` | ור״ל |
| `url` | ורל |
| `URLSession` | ור״ל־זיצונג |
| `urlSession` | ורל־זיצונג |
| `baseURL` | באזע־ור״ל |
| `isHTTPSOnly` | איז־הטטפ״ס־בלויז |
| `fooSession` (`foo` unknown) | foo־זיצונג, reported |

---

## 6. Validation rules and errors

Errors are `GikhError` values (`Sources/GikhCore/Errors.swift`). The **first** problem found is
thrown. Locations are `SourceLocation(file:line:)` with a 1-based line:

- for anything inside an entry: the line of the entry's `-`;
- for a top-level key: the line of that key;
- for the document as a whole: line 1.

**Reading scalars.** A string-valued key accepts any YAML scalar and uses its text as written
(so `english: on`, `english: no` and `english: null` are the strings `on`, `no`, `null`, never
booleans or null). `keyword` accepts only the scalars `true` and `false`. `format` accepts only
the scalar `1`. A list or mapping where a scalar is expected, or the reverse, is `wrongType`.
An empty scalar (`english:` with nothing after it) is the empty string, so it fails the `empty`
rule. Quote a scalar that starts with a YAML indicator character.

### 6.1 File level, in this order

| Rule | Error |
|---|---|
| The text parses as YAML | `yamlSyntax(file:line:message:)` |
| The document is a mapping (an empty document is not) | `notAMapping(<file>:1)` |
| Every top-level key is a known one (`format`, `tier`, `entries` for tier files; `format`, `names` for the project dictionary), in document order | `unknownKey(<key line>, key:)` |
| `format` is present and is `1` | `unsupportedFormat(file:found:)` (`found` nil if absent) |
| (tier files) `tier` is present and equals the file's role | `tierMismatch(file:expected:found:)` |
| `entries` / `names` is present | `missingKey(<file>:1, key:)` |
| …and is a list | `wrongType(<key line>, key:, expected: .list)` |
| every item is a mapping | `notAMapping(<item line>)` |

### 6.2 Yiddish words

Applied to `yiddish` and to every item of `alternatives` (Y1–Y4), and to every item of
`variants` (Y1, Y2, Y3v), in this order. The error is `invalidValue(<entry line>, key: <key>, problem:)`.

| Rule | Problem |
|---|---|
| **Y1** not empty and not only whitespace | `.empty` |
| **Y2** in stored form: same scalars as `Orthography.normalize` of it | `.notStoredForm(storedForm:)` |
| **Y3** every scalar is allowed: a Hebrew letter; a mark right after its base forming one of the sixteen pointed letters of §2.1 (one mark per letter); or ״ with a letter or mark right before it and a letter right after it. A maqaf is allowed with a letter or mark right before it and a letter right after it (a compound entry, D-0144 item 2). Everything else (Latin, digits, a maqaf that joins nothing, `_`, space, format characters, a leading or trailing ״, a second mark, a mark on the wrong letter) is rejected at its 0-based scalar offset | `.disallowedCharacter(scalarOffset:scalar:)` |
| **Y3v** (variants only, instead of Y3) every scalar is a Hebrew letter, a Hebrew mark right after a letter or another mark, or ״ with a letter or mark right before it and a letter right after it | `.disallowedCharacter(scalarOffset:scalar:)` |
| **Y4** final forms correct: same scalars as `Orthography.applyingFinalForms` of it (each word of a compound by itself); for an entry marked `non-final: true`, the same with the last letter in its non-final form, so the mark excuses the last letter only | `.wrongFinalForms(expected:)` |

### 6.3 Entries, in this order

1. Unknown keys, in document order → `unknownKey(<entry line>, key:)`.
2. Missing required keys, in this order: `yiddish`; then `english` when both `english` and
   `sense` are absent; `note`; for candidates `origin`, `register`, `etymology` →
   `missingKey(<entry line>, key:)`.
3. Values, key by key in this order: `yiddish`, `english`, `sense`, `note`, `keyword`,
   `variants`, `origin`, `register`, `etymology`, `alternatives`. For each: the type
   (`wrongType`), then:

| Key | Rule | Problem |
|---|---|---|
| `yiddish` | Y1–Y4 | as §6.2 |
| `english` | lower-case ASCII letters, or two or more upper-case ASCII letters | `.invalidEnglishWord` |
| `yiddish` (again, after `english`) | if `english` is word-class (lower case), `yiddish` contains no ״: the internal ״ is for acronyms in capitals (`URL` ↔ ור״ל, `url` ↔ ורל). Not checked for an entry without `english` (W02.13) | `invalidValue(<entry line>, key: "yiddish", problem: .disallowedCharacter(<offset of the first ״>, ״))` |
| `sense`, `note`, `register`, `etymology` | not empty and not only whitespace | `.empty` |
| `keyword` | if `true`, `english` is present and word-class | `.keywordNeedsLowerCaseEnglish` |
| `variants` | each item Y1, Y2, Y3v | as §6.2 |
| | not equal to the entry's `yiddish` | `.variantIsOfficialSpelling` |
| | not listed twice in this entry | `.duplicateVariant` |
| `origin` | one of `germanic`, `hebrew`, `aramaic`, `slavic`, `loanword` | `.unknownOrigin(<value>)` |
| `alternatives` | each item Y1–Y4 | as §6.2 |

### 6.4 Across entries of one tier (canonical and suggested files only)

After every entry of the file is valid, each entry (as *second*, in file order) is compared
with each earlier entry (as *first*, in file order); the first failure is thrown:

| Rule | Error |
|---|---|
| no two entries with the same sense key (§3.4) | `duplicateSense(first:second:)` |
| for two entries with different `yiddish`: neither's `yiddish` is a variant of the other, and they share no variant | `variantConflict(variant:first:second:)` — `variant` is the first clashing spelling in *second*'s order: its `yiddish`, then its `variants` |

Entry references are `EntryReference(tier:location:yiddish:english:sense:)` with values exactly
as written in the file.

Candidates have no cross-entry rules: several options for one sense are the point of the tier.

### 6.5 Project dictionary entries

See §8.

---

## 7. Dictionaries as data: namespaces, signatures and strict maps

The lexicon holds words. Dictionaries 1, 2, 3 and 5 hold **names**: an English declaration
and its Yiddish name, in a namespace. All of them are represented by the same value type, so
dictionaries 2 and 5 (which do not exist yet) plug in later by producing these values.

- **`Namespace`**: the scope a name is looked up in, as text. `#keyword` for dictionary 1.
  Otherwise a dotted path of English names: a module (`Foundation`) for its top-level
  declarations, a type (`Foundation.URLSession`) for its members. Components are ASCII letters,
  digits and `_`, not starting with a digit.
- **`Signature`**: a base name plus optional argument labels.

  | Text | `baseName` | `argumentLabels` |
  |---|---|---|
  | `data` | `data` | nil (a plain name) |
  | `reload()` | `reload` | `[]` |
  | `data(from:)` | `data` | `["from"]` |
  | `insert(_:at:)` | `insert` | `["_", "at"]` |
  | `init(of:)` | `init` | `["of"]` |
  | `(פון:)` | (empty) | `["פון"]` — the design doc's Yiddish form of an initializer |

  Grammar: `base [ "(" { label ":" } ")" ]`, no whitespace; base and labels contain no `(`
  `)` `:` `.` `,` or whitespace; the base may be empty only when the parentheses are present.
- **`DictionaryEntry`**: `dictionary` (1, 2, 3 or 5), `namespace`, `english` signature,
  `yiddish` signature, optional location.

**Strict map (`NameMap(entries:)`, W02.6).** Entries are checked in the order given; for each:

1. its two signatures must have the same shape (both plain, or both with the same number of
   labels) → else `signatureShapeMismatch(entry)`;
2. no earlier entry in the **same namespace** may have an equal **Yiddish signature** →
   else `duplicateYiddishName(namespace:first:second:)`;
3. no earlier entry in the same namespace may have an equal **English signature** →
   else `duplicateEnglishName(namespace:first:second:)`.

"The same Yiddish form in the same namespace" is rule 2 with plain signatures; "the same
Yiddish signature in the same type" is rule 2 with argument labels (`data(from:)` and
`data(of:)` both → `דאטן(פון:)`; `init(from:)` and `init(of:)` both → `(פון:)`). Identical
entries are duplicates too: nothing is deduplicated. The same Yiddish signature in two
different namespaces is fine, and so are `data` and `data(from:)` in one namespace (different
signatures). Signatures are compared field by field with Swift `String` equality.

Dictionaries 1, 2, 3 and 5 are merged by passing all their entries to one `NameMap`.

---

## 8. The project dictionary `לעקסיקאן.yaml` (dictionary 3)

One file at the root of each Gikh project, named exactly `לעקסיקאן.yaml` (U+05DC U+05E2 U+05E7
U+05E1 U+05D9 U+05E7 U+05D0 U+05DF). It maps the project's own declarations. It holds **names
only**: every Yiddish word it uses must be in the canonical or suggested lexicon (§9).

```yaml
format: 1
names:
  - namespace: ReiseApp                      # placeholder project and words throughout
    english: TripStore
    yiddish: ״רייזע־קראם
    note: The app's store of trips.

  - namespace: ReiseApp.TripStore
    english: "add(trip:)"
    yiddish: "צולייגן(רייזע:)"

  - namespace: ReiseApp.TripStore
    english: "init(from:)"
    yiddish: "(פון:)"

  - namespace: ReiseApp.TripStore
    english: "remove(_:)"
    yiddish: "אוועקנעמען(_:)"
```

| Key | Required | Rule, in this order | Error |
|---|---|---|---|
| `namespace` | yes | valid namespace text (§7), not `#keyword` | `invalidNamespace(text:location:)` |
| `english` | yes | parses as a signature; base (non-empty) and labels other than `_` are ASCII identifiers `[A-Za-z_][A-Za-z0-9_]*` | `invalidSignature(text:location:)` |
| `yiddish` | yes | no scalar forbidden in a name (§2.3, the whole set including W02.11) and no Latin letter (ASCII or any other letter of a Latin block, such as é or ł; W02.12), the first such scalar reported at its scalar offset in the whole value, labels included; digits stay allowed | `invalidValue(<entry line>, key: "yiddish", problem: .disallowedCharacter(...))` |
| | | in stored form | `invalidValue(..., problem: .notStoredForm(...))` |
| | | parses as a signature | `invalidSignature(text:location:)` |
| `note` | no | not empty | `invalidValue(..., problem: .empty)` |

Entry keys are checked as in §6.3 (unknown keys, then missing keys in the order `namespace`,
`english`, `yiddish`, then values in the table's order). Then all entries, in file order, go
through the strict map rules of §7 with `dictionary: .project`.
`ProjectDictionary.load(_:)` returns the resulting `NameMap`.

Signatures in YAML should be quoted: `english: "add(trip:)"`.

---

## 9. The lexicon check (W02.8)

`LexiconCheck.yiddishWords(of:)` lists the Yiddish words (§2.4) of a signature's base name and
then of each label, in order; `_` labels, digits, Latin letters, maqaf, a leading ״ and `_`
contribute nothing. `LexiconCheck.missingWords(in:lexicon:)` returns every such word, from the
`yiddish` signature of every entry passed in, for which `Lexicon.containsWord` is false (not the
`yiddish` of any canonical or surviving suggested entry; variants and candidates do not count).
Each missing word appears once, in order of first use, with every entry that uses it.

Callers pass the entries of dictionary 1 (`Lexicon.keywordEntries`), dictionary 2, dictionary 3
(`ProjectDictionary.load(_:).entries`) and dictionary 5. Until W07 there is no dictionary 2 or
5; tests construct `DictionaryEntry` values for them directly.

**What `gikh lexicon --check` refuses besides loader errors and conflicts (task 0189).**

- **A reserved keyword's word on another English word** (the user's ruling B5, D-0144 item 8).
  `LexiconCheck.reservedWordSharings(in:)`: for each reserved keyword (`LexiconCheck.reservedKeywords`:
  the spellings of `SwiftKeywords.all` before the first `#` keyword) that has a Yiddish word in
  the lexicon, every other canonical or suggested entry with exactly the same `yiddish` and a
  different `english`, or none. One line per entry,
  `<its location>: error: <word> is the word of the reserved keyword <keyword> (<location>) and may not stand for another English word: …`,
  and exit status 1. Only this command refuses: `Lexicon.load` and `KeywordTable.generate` accept
  such a lexicon as before (the generator lists it as `sharedYiddish`, ML §7.2), so fixtures that
  share a word still load. Contextual keywords are not covered; `open`, `borrowing`, `consuming`
  and `nonisolated` are covered, because the reserved set is every spelling of `SwiftKeywords.all`
  before its `#` keywords and they stand there among the declaration keywords. The lexicon of this repository
  has no such sharing.
- **A marked entry whose final typing is another word** (`LexiconCheck.nonFinalClashes(in:)`): an
  entry marked `non-final: true` whose last word, typed with a final letter, is the official word
  or a variant of another entry. `fmt` could not tell the two apart, so the spelling table would
  have no row for it (FV §9).
