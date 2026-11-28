# W02 test plan

For the test writer. It says, for each acceptance criterion W02.1–W02.8, which API calls prove
it, which inputs to use and what must come out. The behaviour is specified in
[`lexicon-format.md`](lexicon-format.md) (cited as §N) and in the doc comments of
`Sources/GikhCore/*.swift`. Tests use Swift Testing (D-0008).

**Every Yiddish word in this plan is a placeholder** for testing only, except the words copied
from `lexicon/canonical.yaml`. Mark fixture files with a header comment saying so.

---

## 0. Ground rules for these tests

1. **Compare scalars, not strings, for anything Yiddish.** Swift `String ==` is canonical
   equivalence: `"\u{FB2E}" == "\u{05D0}\u{05B7}"` is `true`, and so are two mark orders. Assert
   `Array(result.unicodeScalars) == Array(expected.unicodeScalars)` (a small helper such as
   `func scalars(_ s: String) -> [UInt32]` keeps failures readable). This applies to
   `normalize`, `applyingFinalForms`, `NameConverter`, `VariantRewriter` results and any string
   inside an expected error. For whole `GikhError`/`TierConflict`/`MissingWord` values, `==` is
   fine **only** when no field differs by presentation form or mark order; where a field's
   exact scalars matter (`notStoredForm(storedForm:)`), additionally pattern-match and compare
   that field's scalars.
2. **Write pointed letters, presentation forms and invisible characters as `\u{…}` escapes** in
   Swift source and as `"\u…"` escapes in double-quoted YAML. Editors and tools may normalize
   literal text. Unpointed Hebrew letters, maqaf and ״ are safe as literals, but escapes are
   never wrong.
3. **Fixture files** live under `Tests/Fixtures/W02/` (D-0011: nothing compiled there). Find
   them from the test file with
   `URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../Fixtures/W02/…")`.
   Load lexicons with `Lexicon.load(canonical:suggested:candidates:)` and `SourceText(text:file:)`
   using the **bare file name as the label** (`"canonical.yaml"`), so expected
   `SourceLocation`s are `SourceLocation(file: "canonical.yaml", line: N)`. Also call
   `Lexicon.load(directory:)` once on the `words` fixture to prove it works (assert entry count
   only, since its labels are paths).
4. **Entries are written in YAML flow style, one entry per line**, so an entry's line is the
   line of its `-`. In the fixtures below every file starts with `format: 1` on line 1, the tier
   (or `names:`) on line 2, `entries:` on line 3 and the first entry on line 4 (project files:
   `names:` on line 2, first entry on line 3). Keep fixture header comments **after** the data
   or account for them in line numbers; the simplest is no comments above line 4 and a trailing
   comment block at the end of the file.
5. Small one-error cases (§9) can be YAML string literals inside the test file instead of
   fixture files; use the label `"t.yaml"` and the same line conventions.
6. Nothing in these tests reads `lexicon/` (the real lexicon); its contents will change.

---

## 1. Fixtures

In every listing below, the numbers on the left are line numbers, not part of the file.

### 1.1 `Tests/Fixtures/W02/words/` — the main fixture lexicon

`canonical.yaml` (line numbers on the left are not part of the file):

```yaml
 1 format: 1
 2 tier: canonical
 3 entries:
 4   - {yiddish: דאטן, english: data, note: placeholder}
 5   - {yiddish: זיצונג, english: session, note: placeholder}
 6   - {yiddish: נעץ, english: net, note: placeholder}
 7   - {yiddish: איז, english: is, note: placeholder}
 8   - {yiddish: ליידיק, english: empty, note: placeholder}
 9   - {yiddish: באזע, english: base, note: placeholder}
10   - {yiddish: בלויז, english: only, note: placeholder}
11   - {yiddish: נאוויגאציע, english: navigation, note: placeholder}
12   - {yiddish: שטאפל, english: stack, note: placeholder}
13   - {yiddish: שפייכלער, english: storage, note: placeholder}
14   - {yiddish: באניצער, english: user, note: placeholder}
15   - {yiddish: נאמען, english: name, note: placeholder}
16   - {yiddish: קאדירט, english: encoded, note: placeholder}
17   - {yiddish: פונקט, english: point, note: placeholder}
18   - {yiddish: ד, english: d, note: placeholder}
19   - {yiddish: "פֿונקציע", english: func, keyword: true, note: placeholder, variants: [פונקציע]}
20   - {yiddish: "צײַט", english: time, note: placeholder, variants: [צייט, "צייַט", "צײט"]}
21   - {yiddish: "װאָך", english: week, note: placeholder, variants: ["וואָך"]}
22   - {yiddish: פון, english: from, note: placeholder}
23   - {yiddish: פון, english: of, note: placeholder}
24   - {yiddish: שטעלן, english: set, sense: assign, note: placeholder}
25   - {yiddish: סכום, english: set, sense: collection, note: placeholder}
26   - {yiddish: מאדול, sense: placeholder-module, note: placeholder Yiddish-only entry}
```

In the plan below these are written פֿונקציע (19), צײַט (20, variants צייט, צייַט, צײט) and
װאָך (21, variant וואָך).

`suggested.yaml`:

```yaml
1 format: 1
2 tier: suggested
3 entries:
4   - {yiddish: ור״ל, english: URL, note: placeholder}
5   - {yiddish: ורל, english: url, note: placeholder}
6   - {yiddish: הטטפ״ס, english: HTTPS, note: placeholder}
7   - {yiddish: רייזע, english: trip, note: placeholder}
```

`candidates.yaml`:

```yaml
1 format: 1
2 tier: candidates
3 entries:
4   - {yiddish: קראם, english: store, note: placeholder, origin: germanic, register: common, etymology: placeholder, alternatives: ["געשעפֿט"]}
```

Expected after loading: `conflicts == []`; `entries.count == 27` (23 canonical + 4 suggested);
`candidates.count == 1` with `origin == .germanic`, `register == "common"`,
`alternatives` scalars = געשעפֿט; `keywordEntries` is exactly one entry:
`DictionaryEntry(dictionary: .keywords, namespace: .keywords, english: Signature(baseName: "func", argumentLabels: nil), yiddish: Signature(baseName: "פֿונקציע", argumentLabels: nil), location: SourceLocation(file: "canonical.yaml", line: 19))`.
`officialSpelling(ofVariant: "צייט")` → צײַט; `officialSpelling(ofVariant: "דאטן")` → nil;
`containsWord("קראם")` → false (candidates don't count); `containsWord("רייזע")` → true;
`entries(english: "set").count == 2`; `entries(yiddish: "פון").count == 2`;
`entries(english: "URL")` is the line-4 suggested entry, `casing == .acronym`;
`entries(english: "url")[0].casing == .word`; the מאדול entry has `casing == nil`.

### 1.2 `Tests/Fixtures/W02/tiers/` — tier precedence

`canonical.yaml`:

```yaml
1 format: 1
2 tier: canonical
3 entries:
4   - {yiddish: זיצונג, english: session, note: placeholder}
5   - {yiddish: דאטן, english: data, note: placeholder}
6   - {yiddish: "צײַט", english: time, note: placeholder, variants: [צייט]}
7   - {yiddish: שטעלן, english: set, sense: assign, note: placeholder}
```

`suggested.yaml`:

```yaml
1 format: 1
2 tier: suggested
3 entries:
4   - {yiddish: סעסיע, english: session, note: placeholder}
5   - {yiddish: דאטן, english: data, note: placeholder}
6   - {yiddish: צייט, english: hour, note: placeholder}
7   - {yiddish: סכום, english: set, sense: collection, note: placeholder}
8   - {yiddish: שטאפל, english: stack, note: placeholder}
9   - {yiddish: זאך, english: thing, note: placeholder, variants: [זיצונג]}
```

`candidates.yaml`: `format: 1`, `tier: candidates`, `entries: []`.

### 1.3 `Tests/Fixtures/W02/project/` — dictionary 3 files

All start `format: 1` / `names:`; entries from line 3. Quote signatures.

`same-yiddish-same-namespace.yaml`:
```yaml
3   - {namespace: App.Store, english: items, yiddish: זאכן}
4   - {namespace: App.Store, english: goods, yiddish: זאכן}
```
`same-signature-same-type.yaml`:
```yaml
3   - {namespace: App.Loader, english: "data(from:)", yiddish: "דאטן(פון:)"}
4   - {namespace: App.Loader, english: "data(of:)", yiddish: "דאטן(פון:)"}
```
`initializer-collision.yaml`:
```yaml
3   - {namespace: App.Loader, english: "init(from:)", yiddish: "(פון:)"}
4   - {namespace: App.Loader, english: "init(of:)", yiddish: "(פון:)"}
```
`same-english.yaml`:
```yaml
3   - {namespace: App.Store, english: items, yiddish: זאכן}
4   - {namespace: App.Store, english: items, yiddish: חפצים}
```
`identical-twice.yaml`:
```yaml
3   - {namespace: App.Store, english: items, yiddish: זאכן}
4   - {namespace: App.Store, english: items, yiddish: זאכן}
```
`shape-mismatch.yaml`:
```yaml
3   - {namespace: App.Loader, english: "data(from:)", yiddish: דאטן}
```
`label-count-mismatch.yaml`:
```yaml
3   - {namespace: App.List, english: "insert(_:at:)", yiddish: "אריינלייגן(_:)"}
```
`different-namespaces.yaml` (loads):
```yaml
3   - {namespace: App.Store, english: items, yiddish: זאכן}
4   - {namespace: App.Cart, english: items, yiddish: זאכן}
5   - {namespace: App.Loader, english: "data(from:)", yiddish: "דאטן(פון:)"}
6   - {namespace: App.Loader, english: "init(of:)", yiddish: "(פון:)"}
7   - {namespace: App.Loader, english: data, yiddish: דאטן}
8   - {namespace: App.Cache, english: "data(from:)", yiddish: "דאטן(פון:)"}
```
`check.yaml` (W02.8):
```yaml
3   - {namespace: ReiseApp, english: TripStore, yiddish: ״רייזע־קראם}
4   - {namespace: ReiseApp.TripStore, english: "data(from:)", yiddish: "דאטן(פון:)"}
5   - {namespace: ReiseApp.TripStore, english: "init(of:)", yiddish: "(פון:)"}
6   - {namespace: ReiseApp, english: urlSession, yiddish: ורל־זיצונג}
7   - {namespace: ReiseApp, english: point3d, yiddish: פונקט3ד}
```

Below, `P(file, line, ns, en, yi)` means
`DictionaryEntry(dictionary: .project, namespace: Namespace(ns), english: try Signature(parsing: en), yiddish: try Signature(parsing: yi), location: SourceLocation(file: file, line: line))`,
and `R(tier, file, line, yi, en, sense)` means
`EntryReference(tier: tier, location: SourceLocation(file: file, line: line), yiddish: yi, english: en, sense: sense)`.

---

## 2. W02.1 — normalization to the stored form

API: `Orthography.normalize(_:)`. Every assertion compares scalars, and every case also asserts
idempotence: `normalize(normalize(x))` has the same scalars as `normalize(x)`.

**2a. Every allowed pointed letter, both ways it can be typed.** For each row, `normalize` of
the stored form is unchanged, and `normalize` of the presentation form gives the stored form.

| Letter | Stored | Presentation |
|---|---|---|
| אַ | 05D0 05B7 | FB2E |
| אָ | 05D0 05B8 | FB2F |
| פּ | 05E4 05BC | FB44 |
| פֿ | 05E4 05BF | FB4E |
| ײַ | 05F2 05B7 | FB1F |
| כּ | 05DB 05BC | FB3B |
| שׂ | 05E9 05C2 | FB2B |
| תּ | 05EA 05BC | FB4A |
| וּ | 05D5 05BC | FB35 |
| יִ | 05D9 05B4 | FB1D |
| בּ | 05D1 05BC | FB31 |
| בֿ | 05D1 05BF | FB4C |
| דּ | 05D3 05BC | FB33 |
| גּ | 05D2 05BC | FB32 |
| תֿ | 05EA 05BF | — (stored form only) |
| כֿ | 05DB 05BF | FB4D |

Also each presentation form inside a word: `[FB4E, 05D5, 05E0, 05E7, 05E6, 05D9, 05E2]` →
`[05E4, 05BF, 05D5, 05E0, 05E7, 05E6, 05D9, 05E2]`; and `[05E6, FB1F, 05D8]` →
`[05E6, 05F2, 05B7, 05D8]`.

**2b. Marks in any order.** None of the sixteen allowed letters carries two marks, so the
"any order" part is proven on letters with two or three marks (normalization orders marks on
every Hebrew letter, allowed or not):

| Input | Output |
|---|---|
| 05E9 05C2 05BC | 05E9 05BC 05C2 |
| 05E9 05BC 05C2 | unchanged |
| FB2D | 05E9 05BC 05C2 |
| FB2C | 05E9 05BC 05C1 |
| 05E9 05C1 05BC | 05E9 05BC 05C1 |
| FB44 05B7 | 05E4 05B7 05BC |
| 05D0 05BC 05B8 | 05D0 05B8 05BC |
| 05D1 05BF 05BC 05B4 | 05D1 05B4 05BC 05BF |
| 05D1 05BC 05BF 05B4 | 05D1 05B4 05BC 05BF |
| 05F2 05BC 05B7 | 05F2 05B7 05BC |

**2c. What does not change** (output scalars = input scalars):

- ligatures and letter pairs: `05F0`, `05F1`, `05F2`, `05D5 05D5`, `05D9 05D9`,
  `05D9 05D9 05B7` (two yuds + patah is not turned into ײַ);
- compatibility-only presentation forms: `FB20`, `FB21`, `FB28`, `FB29`, `FB4F`, and `FB1E`;
- final/non-final letters: `05E0 05E2 05E6` (נעצ stays non-final);
- ״ and `"` side by side: `05F4 0022 05D3`;
- Latin with marks out of canonical order: `0065 0301 0323` (stays: only marks on Hebrew letters
  are reordered);
- a Hebrew mark after a Latin letter: `0061 05BF 05BC`;
- the empty string; ASCII `isEmpty`; maqaf `05BE`.

---

## 3. W02.2 — format characters in names

API: `Orthography.validateName(_:)` and `Orthography.isForbiddenFormatCharacter(_:)`.

**3a. Range boundaries and members rejected.** For each scalar *s* in
200B, 200C, 200D, 200E, 200F, 202A, 202B, 202C, 202D, 202E, 2060, 2065, 2066, 2067, 2068, 2069,
206F: `validateName("א" + s + "ב")` throws
`GikhError.formatCharacterInName(name: <that name>, scalarOffset: 1, scalar: s)`.

**3b. Neighbours accepted** (no throw): the same construction with 200A, 2010, 2029, 2028,
202F, 205F, 2070.

**3c. Full sweep.** For every scalar U+2000…U+207F, `isForbiddenFormatCharacter` is true exactly
for 200B–200F, 202A–202E, 2060–206F.

**3d. Positions** (0-based Unicode-scalar offsets of the first forbidden scalar):

| Name (scalars) | Offset | Scalar |
|---|---|---|
| `200B 05D0 05D1` | 0 | 200B |
| `05D0 05D1 2069` | 2 | 2069 |
| `05E4 05BF 05D0 2067 05D1` | 3 | 2067 |
| `FB2E 200B` (not normalized first) | 1 | 200B |
| `05D0 200D 05D1 202E` (two) | 1 | 200D |
| `05D3 05D0 05D8 05DF 05BE 2066 05D6` | 5 | 2066 |

**3e. Accepted names** (no throw): `""`, דאטן, ״דאטן, נעץ־זיצונג, `_x`, `isEmpty`,
`05D0 05B7 05D1`.

---

## 4. W02.3 — final forms

API: `Orthography.applyingFinalForms(_:)` directly, and `NameConverter.toYiddish(_:)` with the
`words` fixture. Scalar comparisons; idempotence asserted for every 4a output.

**4a. `applyingFinalForms`:**

| Input | Output |
|---|---|
| נעצ | נעץ |
| נעצ־זיצונג | נעץ־זיצונג |
| ךלך | כלך |
| ןאמ | נאם |
| צ | ץ |
| דאטנ_נאמענ | דאטן_נאמען |
| דאטנ2 | דאטן2 |
| ״נעצ | ״נעץ |
| דאטנa | דאטןa |
| פונ abc | פון abc |
| מנכ״ל | unchanged |
| רמב״מ | רמב״ם |
| קאָפּ `05E7 05D0 05B8 05E4 05BC` | unchanged (pointed last letter) |
| ברעפֿ `05D1 05E8 05E2 05E4 05BF` | unchanged |
| `05DA 05BC 05D0` (ךּא) | `05DB 05BC 05D0` (marks kept) |
| abc, `""`, `_`, 123 | unchanged |
| נעץ־זיצונג | unchanged |

**4b. Conversion produces final forms** (fixture `words`; exact scalars):

| `toYiddish` of | Text |
|---|---|
| `netSession` | נעץ־זיצונג (ץ before maqaf) |
| `netData2` | נעץ־דאטן2 (ן before a digit) |
| `data_` | דאטן_ (ן before `_`) |
| `name` | נאמען (non-final נ inside, ן at end) |
| `NavigationStack` | ״נאוויגאציע־שטאפל (non-final נ, צ inside) |

**4c. Property over the whole W02.4 list:** for every Yiddish output in §5, split it into words
(§2.4 of the format) and check that no word has ך ם ן ף ץ except as its last letter and no word
ends in a bare כ מ נ פ צ.

---

## 5. W02.4 — casing round trip

API: `NameConverter(lexicon:)` on the `words` fixture; `toYiddish(_:)` and `toEnglish(_:)`.
For each row: `toYiddish(e)` has the expected text (scalars) and issues `[]`;
`toEnglish(that text)` has exactly the scalars of `e` and issues `[]`.

| Covers | English | Yiddish |
|---|---|---|
| lower case | `data` | דאטן |
| Capitalized | `Data` | ״דאטן |
| single letter | `d` | ד |
| single capital | `D` | ״ד |
| two humps | `dataSession` | דאטן־זיצונג |
| Capitalized, two humps | `NavigationStack` | ״נאוויגאציע־שטאפל |
| design-doc example | `isEmpty` | איז־ליידיק |
| three humps | `netSessionData` | נעץ־זיצונג־דאטן |
| leading underscore | `_storage` | _שפייכלער |
| leading underscore, Capitalized | `_Storage` | _״שפייכלער |
| two leading underscores | `__data` | __דאטן |
| trailing underscore | `data_` | דאטן_ |
| snake_case | `user_name` | באניצער_נאמען |
| Snake_Case | `User_Name` | ״באניצער_״נאמען |
| just `_` | `_` | _ |
| digits, then a hump | `base64Encoded` | באזע64־קאדירט |
| digits, no hump | `base64encoded` | באזע64קאדירט |
| digits, lower letter | `point3d` | פונקט3ד |
| digits, capital letter | `Point3D` | ״פונקט3־ד |
| trailing digits | `netData2` | נעץ־דאטן2 |
| acronym, upper | `URL` | ור״ל |
| acronym, lower | `url` | ורל |
| lower acronym capitalized | `Url` | ״ורל |
| acronym first | `URLSession` | ור״ל־זיצונג |
| lower acronym first | `urlSession` | ורל־זיצונג |
| acronym last | `baseURL` | באזע־ור״ל |
| lower acronym last | `baseUrl` | באזע־ורל |
| acronym inside | `isHTTPSOnly` | איז־הטטפ״ס־בלויז |
| acronym alone | `HTTPS` | הטטפ״ס |
| acronym between words | `sessionURLData` | זיצונג־ור״ל־דאטן |
| keyword word | `func` | פֿונקציע |

**5b. Words with no entry stay English and are reported** (each also round-trips to the
identical English, and `toEnglish` reports nothing, because Latin is already English):

| English | `toYiddish` text | `toYiddish` issues |
|---|---|---|
| `fooSession` | foo־זיצונג | `[.untranslated(word: "foo")]` |
| `fooData` | foo־דאטן | `[.untranslated(word: "foo")]` |
| `FooBar` | `FooBar` (identical) | `[.untranslated(word: "Foo"), .untranslated(word: "Bar")]` |
| `dataFOO` | דאטן־FOO | `[.untranslated(word: "FOO")]` |
| `foo2data` | foo2דאטן | `[.untranslated(word: "foo")]` |
| `foo2Data` | foo2־דאטן | `[.untranslated(word: "foo")]` |
| `HTTPData` | HTTP־דאטן | `[.untranslated(word: "HTTP")]` |

**5c. Ambiguity is reported, never guessed:**

- `toYiddish("setData")` → text `set־דאטן`, issues
  `[.ambiguous(word: "set", candidates: [R(.canonical, "canonical.yaml", 24, "שטעלן", "set", "assign"), R(.canonical, "canonical.yaml", 25, "סכום", "set", "collection")])]`;
  `toEnglish` of that text → `setData`, issues `[]`.
- `toYiddish("dataFrom")` → `דאטן־פון`, issues `[]` (English `from` has one entry);
  `toEnglish("דאטן־פון")` → `data־פון`, issues
  `[.ambiguous(word: "פון", candidates: [R(.canonical, "canonical.yaml", 22, "פון", "from", nil), R(.canonical, "canonical.yaml", 23, "פון", "of", nil)])]`.

**5d. Yiddish-side cases:**

| `toEnglish` of | Text | Issues |
|---|---|---|
| ״קראם (candidate only) | ״קראם | `[.untranslated(word: "קראם")]` |
| ״ור״ל (״ before an acronym) | ״ור״ל | `[.untranslated(word: "ור״ל")]` |
| מאדול (entry without English) | מאדול | `[.untranslated(word: "מאדול")]` |
| קראם־זיצונג | קראם־Session | `[.untranslated(word: "קראם")]` |

**5e. Unsupported names come back unchanged with `[.unsupportedName]`:** `toYiddish` of `""`,
`café`, `data-x`, `data x`, דאטן, `$data`; `toEnglish` of `""`, ־דאטן, דאטן־, דאטן־־זיצונג, ״,
״data, דאטן״, `דאטן.x`, `דאטן x`.

---

## 6. W02.5 — spelling variants

API: `VariantRewriter(lexicon:)` on the `words` fixture; `rewrite(_:)`. Compare the text's
scalars and the `rewrites` array (with `variant`/`official` scalars).

| Input | Output text | Rewrites (variant → official @ offset) |
|---|---|---|
| פונקציע (unpointed) | פֿונקציע | פונקציע → פֿונקציע @0 |
| צייט (two yuds, no point) | צײַט | @0 |
| צייַט `05E6 05D9 05D9 05B7 05D8` (two yuds, pointed) | צײַט | @0 |
| צײט `05E6 05F2 05D8` (ligature, no point) | צײַט | @0 |
| וואָך (two vavs) | װאָך | @0 |
| ״וואָך | ״װאָך | @1 |
| פונקציע־צייט | פֿונקציע־צײַט | @0, @8 |
| צייט_וואָך2 | צײַט_װאָך2 | @0, @5 |

Unchanged, with `rewrites == []` (scalars identical to the input):

- an unknown word: אבג;
- a variant plus a suffix: פונקציעס (whole words only);
- the official spelling itself: פֿונקציע;
- a candidate's alternative: געשעפֿט;
- Latin `func`, digits `123`, `_`;
- an un-normalized unknown word: `FB2E 05D1 05D2` (the rewriter does not normalize).

Also with the `tiers` fixture: the dropped suggested entry at line 9 lists variant זיצונג, and
`rewrite("זיצונג")` leaves it unchanged with `rewrites == []` (dropped entries' variants are not
used).

---

## 7. W02.6 — strict maps per namespace and signature

API: `ProjectDictionary.load(_:)` on the `project` fixtures (label = file name), plus
`NameMap(entries:)` and `Signature(parsing:)` directly.

**7a. Collisions fail loading and name both entries:**

| Fixture | Error |
|---|---|
| `same-yiddish-same-namespace.yaml` | `.duplicateYiddishName(namespace: Namespace("App.Store"), first: P(f, 3, "App.Store", "items", "זאכן"), second: P(f, 4, "App.Store", "goods", "זאכן"))` |
| `same-signature-same-type.yaml` | `.duplicateYiddishName(namespace: Namespace("App.Loader"), first: P(f, 3, "App.Loader", "data(from:)", "דאטן(פון:)"), second: P(f, 4, "App.Loader", "data(of:)", "דאטן(פון:)"))` |
| `initializer-collision.yaml` | `.duplicateYiddishName(namespace: Namespace("App.Loader"), first: P(f, 3, …, "init(from:)", "(פון:)"), second: P(f, 4, …, "init(of:)", "(פון:)"))` |
| `same-english.yaml` | `.duplicateEnglishName(namespace: Namespace("App.Store"), first: P(f, 3, …, "items", "זאכן"), second: P(f, 4, …, "items", "חפצים"))` |
| `identical-twice.yaml` | `.duplicateYiddishName(…, first: P(f, 3, …), second: P(f, 4, …))` (not deduplicated) |
| `shape-mismatch.yaml` | `.signatureShapeMismatch(P(f, 3, "App.Loader", "data(from:)", "דאטן"))` |
| `label-count-mismatch.yaml` | `.signatureShapeMismatch(P(f, 3, "App.List", "insert(_:at:)", "אריינלייגן(_:)"))` |

**7b. The same Yiddish in different namespaces loads.** `different-namespaces.yaml` loads; the
map's `entries` are the six entries in file order, each with `dictionary: .project`; and

- `yiddish(for: Signature(parsing: "items"), in: Namespace("App.Cart"))` → `זאכן`;
- `english(for: Signature(parsing: "זאכן"), in: Namespace("App.Store"))` → `items`;
- `english(for: Signature(parsing: "(פון:)"), in: Namespace("App.Loader"))` → `init(of:)`;
- `english(for: Signature(parsing: "דאטן"), in: Namespace("App.Loader"))` → `data`
  (plain name and method coexist);
- `english(for: Signature(parsing: "דאטן(פון:)"), in: Namespace("App.Cache"))` → `data(from:)`;
- `english(for: Signature(parsing: "זאכן"), in: Namespace("App.Other"))` → nil.

**7c. Merging dictionaries.** `NameMap(entries:)` with
`[DictionaryEntry(dictionary: .bibliotek, namespace: Namespace("Foundation.URLSession"), english: data(from:), yiddish: דאטן(פון:), location: nil), DictionaryEntry(dictionary: .macrosAndSelectors, namespace: same, english: data(of:), yiddish: דאטן(פון:), location: nil)]`
throws `.duplicateYiddishName` with the dictionary-2 entry first. The same two entries in
different namespaces, plus a keyword entry `(.keywords, .keywords, "for", "פֿאַר")` and a
project entry `(.project, Namespace("App"), "for", "פֿאַר")`, build without error.

**7d. `Signature(parsing:)`:**

| Text | `baseName` | `argumentLabels` |
|---|---|---|
| `data` | `data` | nil |
| `reload()` | `reload` | `[]` |
| `data(from:)` | `data` | `["from"]` |
| `insert(_:at:)` | `insert` | `["_", "at"]` |
| `init(of:)` | `init` | `["of"]` |
| `(פון:)` | `""` | `["פון"]` |
| `דאטן(פון:)` | `דאטן` | `["פון"]` |

and `.text` gives back the same text for each. Each of these throws
`.invalidSignature(text: <it>, location: nil)`: `""`, `data(from)`, `data(from:`, `data from`,
`data(from:)x`, `a.b`, `(`, `data(:)`, `data(from: )`.

**7e. Project-file validation** (inline YAML, label `"t.yaml"`, first entry on line 3):

| Case | Error |
|---|---|
| `namespace: "#keyword"` | `.invalidNamespace(text: "#keyword", location: t.yaml:3)` |
| `namespace: App..Store` | `.invalidNamespace(text: "App..Store", location: t.yaml:3)` |
| `namespace: 2App` | `.invalidNamespace(text: "2App", location: t.yaml:3)` |
| `english: "data(from"` | `.invalidSignature(text: "data(from", location: t.yaml:3)` |
| `english: דאטן` | `.invalidSignature(text: "דאטן", location: t.yaml:3)` |
| `yiddish: "דא​טן"` | `.invalidValue(t.yaml:3, key: "yiddish", problem: .disallowedCharacter(scalarOffset: 2, scalar: "\u{200B}"))` |
| `yiddish: "אַב"` | `.invalidValue(t.yaml:3, key: "yiddish", problem: .notStoredForm(storedForm: "\u{05D0}\u{05B7}ב"))` |
| `yiddish: "דאטן(פון"` | `.invalidSignature(text: "דאטן(פון", location: t.yaml:3)` |
| entry without `yiddish` | `.missingKey(t.yaml:3, key: "yiddish")` |
| entry with `sense: x` | `.unknownKey(t.yaml:3, key: "sense")` |
| `note: ""` | `.invalidValue(t.yaml:3, key: "note", problem: .empty)` |
| top-level `tier: canonical` on line 2 | `.unknownKey(t.yaml:2, key: "tier")` |
| `format: 2` | `.unsupportedFormat(file: "t.yaml", found: "2")` |
| no `names` | `.missingKey(t.yaml:1, key: "names")` |

---

## 8. W02.7 — tier precedence

API: `Lexicon.load(…)` on the `tiers` fixture; `conflicts`, `entries`; `NameConverter`.

`conflicts` is exactly, in this order:

1. `TierConflict(kind: .sameSense, canonical: R(.canonical, "canonical.yaml", 4, "זיצונג", "session", nil), suggested: R(.suggested, "suggested.yaml", 4, "סעסיע", "session", nil))`
2. `TierConflict(kind: .duplicate, canonical: R(.canonical, …, 5, "דאטן", "data", nil), suggested: R(.suggested, …, 5, "דאטן", "data", nil))`
3. `TierConflict(kind: .spellingClash, canonical: R(.canonical, …, 6, צײַט, "time", nil), suggested: R(.suggested, …, 6, "צייט", "hour", nil))`
4. `TierConflict(kind: .spellingClash, canonical: R(.canonical, …, 4, "זיצונג", "session", nil), suggested: R(.suggested, …, 9, "זאך", "thing", nil))`

`entries` is the four canonical entries (lines 4–7) then the suggested entries at lines 7 and 8
(`set`/collection and `stack`), in that order.

With `NameConverter` on it: `toYiddish("session")` → זיצונג (canonical wins);
`toYiddish("data")` → דאטן; `toYiddish("hour")` → `hour` with `[.untranslated(word: "hour")]`;
`toYiddish("thing")` → `thing`, untranslated; `toYiddish("stack")` → שטאפל (a suggestion is used
where no canonical word exists); `toYiddish("set")` → `set` with `.ambiguous` listing canonical
line 7 then suggested line 7 (different sense tags are not a conflict);
`toEnglish("סעסיע")` → סעסיע, untranslated.

Also with `words`: `conflicts == []`, and an entry that shares only the Yiddish word with a
canonical entry for another English word (פון for `from` and `of`, both canonical there) is not
a conflict. Add one inline case: canonical `{yiddish: פון, english: from, …}`, suggested
`{yiddish: פון, english: of, …}` → loads, `conflicts == []`, both entries present.

---

## 9. Loader validation (supports W02.5–W02.8)

Inline YAML, label `"t.yaml"`, passed as the **canonical** text with a valid empty suggested
text (`format: 1\ntier: suggested\nentries: []`), unless stated. `E(n)` is
`SourceLocation(file: "t.yaml", line: n)`. Entries start on line 4.

**File level:**

| Text | Error |
|---|---|
| `format: 1\ntier: canonical\nentries: [` | `.yamlSyntax` (pattern-match the case only) |
| empty | `.notAMapping(E(1))` |
| `- a` | `.notAMapping(E(1))` |
| valid file plus `extra: 1` on line 4 | `.unknownKey(E(4), key: "extra")` |
| no `format` | `.unsupportedFormat(file: "t.yaml", found: nil)` |
| `format: 2` | `.unsupportedFormat(file: "t.yaml", found: "2")` |
| `tier: suggested` (given as canonical) | `.tierMismatch(file: "t.yaml", expected: .canonical, found: "suggested")` |
| no `tier` | `.tierMismatch(file: "t.yaml", expected: .canonical, found: nil)` |
| no `entries` | `.missingKey(E(1), key: "entries")` |
| `entries: x` on line 3 | `.wrongType(E(3), key: "entries", expected: .list)` |
| `entries:\n  - x` | `.notAMapping(E(4))` |
| valid suggested text given as `suggested:` but with `tier: canonical` | `.tierMismatch(file: <its label>, expected: .suggested, found: "canonical")` |

**One entry on line 4** (`{…}` shows the entry; `note: n` stands for a valid note):

| Entry | Error |
|---|---|
| `{yiddish: דאטן, english: data, note: n, colour: x}` | `.unknownKey(E(4), key: "colour")` |
| `{english: data, note: n}` | `.missingKey(E(4), key: "yiddish")` |
| `{yiddish: דאטן, note: n}` | `.missingKey(E(4), key: "english")` |
| `{yiddish: דאטן, english: data}` | `.missingKey(E(4), key: "note")` |
| `{yiddish: [דאטן], english: data, note: n}` | `.wrongType(E(4), key: "yiddish", expected: .string)` |
| `yiddish: ""` | `.invalidValue(E(4), key: "yiddish", problem: .empty)` |
| `yiddish: "אַב"` | `… .notStoredForm(storedForm: "\u{05D0}\u{05B7}ב")` |
| `yiddish: "שּׂ"` | `… .notStoredForm(storedForm: "\u{05E9}\u{05BC}\u{05C2}")` |
| `yiddish: דאטןx` | `… .disallowedCharacter(scalarOffset: 4, scalar: "x")` |
| `yiddish: דאטן־זיצונג` | `… .disallowedCharacter(scalarOffset: 4, scalar: "\u{05BE}")` |
| `yiddish: ״דאטן` | `… .disallowedCharacter(scalarOffset: 0, scalar: "\u{05F4}")` |
| `yiddish: דאטן״` | `… .disallowedCharacter(scalarOffset: 4, scalar: "\u{05F4}")` |
| `yiddish: "דַ"` (patah on dalet) | `… .disallowedCharacter(scalarOffset: 1, scalar: "\u{05B7}")` |
| `yiddish: "פּֿ"` (two marks) | `… .disallowedCharacter(scalarOffset: 2, scalar: "\u{05BF}")` |
| `yiddish: "דא‍טן"` | `… .disallowedCharacter(scalarOffset: 2, scalar: "\u{200D}")` |
| `yiddish: "דאטן "` | `… .disallowedCharacter(scalarOffset: 4, scalar: " ")` |
| `yiddish: נעצ` | `… .wrongFinalForms(expected: "נעץ")` |
| `yiddish: ךלב` | `… .wrongFinalForms(expected: "כלב")` |
| `english:` each of `Data`, `X`, `iOS`, `utf8`, `is_empty`, `""` | `.invalidValue(E(4), key: "english", problem: .invalidEnglishWord)` |
| `english: on` (YAML 1.1 boolean trap) | loads; the entry's `english == "on"` |
| `{yiddish: מאדול, sense: s, note: n}` | loads; `english == nil`, `casing == nil` |
| `sense: ""` | `.invalidValue(E(4), key: "sense", problem: .empty)` |
| `note: ""` | `.invalidValue(E(4), key: "note", problem: .empty)` |
| `keyword: yes` | `.wrongType(E(4), key: "keyword", expected: .boolean)` |
| `{yiddish: ור״ל, english: URL, keyword: true, note: n}` | `.invalidValue(E(4), key: "keyword", problem: .keywordNeedsLowerCaseEnglish)` |
| `{yiddish: מאדול, sense: s, keyword: true, note: n}` | same problem |
| `variants: x` | `.wrongType(E(4), key: "variants", expected: .list)` |
| `{yiddish: דאטן, …, variants: [דאטן]}` | `… key: "variants", problem: .variantIsOfficialSpelling` |
| `variants: [דאטנ, דאטנ]` | `… .duplicateVariant` |
| `variants: ["אַ"]` | `… .notStoredForm(storedForm: "\u{05D0}\u{05B7}")` |
| `variants: [data]` | `… .disallowedCharacter(scalarOffset: 0, scalar: "d")` |
| `variants: [דאטנ]` (non-final) | loads; `officialSpelling(ofVariant: "דאטנ")` → דאטן |
| `{yiddish: "צײַט", english: time, note: n, variants: ["צייַט"]}` (patah on yud) | loads |

**Across entries (lines 4 and 5):**

| Entries | Error |
|---|---|
| `{דאטן, data}`, `{דאטע, data}` | `.duplicateSense(first: R(.canonical, "t.yaml", 4, "דאטן", "data", nil), second: R(…, 5, "דאטע", "data", nil))` |
| `{שטעלן, set, sense: a}`, `{סכום, set, sense: b}` | loads |
| `{שטעלן, set}`, `{סכום, set, sense: b}` | `.duplicateSense(…4…, …5…)` |
| `{מאדול, sense: m}`, `{פאקעט, sense: m}` | `.duplicateSense(…4…, …5…)` |
| `{פון, from}`, `{פון, of}` | loads |
| `{צײַט, time, variants: [צייט]}`, `{צייט, hour}` | `.variantConflict(variant: "צייט", first: R(…4…), second: R(…5…))` |
| `{צײַט, time, variants: [צייט]}`, `{צײַטן, times, variants: [צייט]}` | `.variantConflict(variant: "צייט", first: …4…, second: …5…)` |
| `{פון, from, variants: [פֿון]}`, `{פון, of, variants: [פֿון]}` | loads (same official spelling) |
| the duplicate-sense pair in the **suggested** text | same error with `.suggested` references |

**Candidates** (given as `candidates:` with `tier: candidates`; valid canonical and suggested
texts):

| Entry | Error |
|---|---|
| the `words` candidate | loads |
| `origin: celtic` | `.invalidValue(E(4), key: "origin", problem: .unknownOrigin("celtic"))` |
| no `etymology` | `.missingKey(E(4), key: "etymology")` |
| `register: ""` | `.invalidValue(E(4), key: "register", problem: .empty)` |
| `alternatives: [נעצ]` | `.invalidValue(E(4), key: "alternatives", problem: .wrongFinalForms(expected: "נעץ"))` |
| `keyword: true` | `.unknownKey(E(4), key: "keyword")` |
| the same candidate twice | loads (no cross-entry rules) |

**Error precedence** (first problem wins): an entry with both an unknown key and a missing
`note` → `unknownKey`; an entry with an invalid `yiddish` and an invalid `english` → the
`yiddish` error; a file where entry 4 has an invalid value and entries 5–6 are duplicates →
the entry-4 error; a canonical file with an error and a suggested file with an error → the
canonical one.

---

## 10. W02.8 — the lexicon check

API: `LexiconCheck.yiddishWords(of:)`, `LexiconCheck.missingWords(in:lexicon:)`,
`Lexicon.keywordEntries`, `ProjectDictionary.load(_:)`. Lexicon: the `words` fixture.

**10a. The criterion.** Build the input in dictionary order:

1. dictionary 1: `lexicon.keywordEntries`;
2. dictionary 2: `[DictionaryEntry(dictionary: .bibliotek, namespace: Namespace("Foundation.URLSession"), english: data(from:), yiddish: דאטן(פון:), location: nil)]`;
3. dictionary 3: `ProjectDictionary.load(check.yaml).entries`;
4. dictionary 5: `[DictionaryEntry(dictionary: .macrosAndSelectors, namespace: Namespace("SwiftUI"), english: Stack, yiddish: ״שטאפל, location: nil)]`.

`missingWords` returns exactly
`[MissingWord(word: "קראם", usedBy: [P("check.yaml", 3, "ReiseApp", "TripStore", "״רייזע־קראם")])]`.
(קראם is only a candidate; every other word, including the acronym ורל, is canonical or
suggested.)

**10b. More cases:**

- an empty input → `[]`; dictionary 1 alone → `[]`;
- two entries both using קראם → one `MissingWord` whose `usedBy` lists both, in input order;
- two different missing words → two results in order of first use;
- a variant spelling (`yiddish: פונקציע`) → reported missing (variants don't count);
- with the `tiers` lexicon: a word only in a dropped suggested entry (סעסיע) → missing; one only
  in a surviving suggested entry (שטאפל) → not missing.

**10c. `yiddishWords(of:)`:**

| Signature | Words |
|---|---|
| `״רייזע־קראם` | רייזע, קראם |
| `דאטן(פון:)` | דאטן, פון |
| `(פון:)` | פון |
| `שטעלן(_:פון:)` | שטעלן, פון |
| `ור״ל־זיצונג2` | ור״ל, זיצונג |
| `_שפייכלער` | שפייכלער |
| `ורל־Foo` | ורל |
| `דאטן־דאטן` | דאטן, דאטן |
| `Foo` | (none) |

---

## 11. Not covered here

- The real `lexicon/` files are not tested by locked tests (their contents change). Loading them
  without error belongs in a `check.sh` check if the orchestrator wants it.
- `Lexicon.load(directory:)` with a missing file → `.fileUnreadable(path:)`; test it with a
  temporary directory holding only `canonical.yaml` if desired (the path is the full path of
  the missing `suggested.yaml`).
