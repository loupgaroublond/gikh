# W02 design report

## Files created (nothing else touched; `Package.swift` unchanged)

- `docs/lexicon-format.md`: the format, orthography rules, the casing algorithm, the name maps, `לעקסיקאן.yaml`, every validation rule and its exact error.
- `docs/w02-test-plan.md`: W02.1–W02.8 with API calls, complete fixture file contents (with line numbers), and expected results, plus loader-validation cases.
- `lexicon/canonical.yaml`: the 29 v4.1 keywords, byte-for-byte from the design doc (all already decomposed; no presentation forms), plus ביבליאָטעק and יסוד. The header says "canonical pending the user's spelling review". `property` is not included.
- `lexicon/suggested.yaml`: only the design doc's own two acronym suggestions, `URL` ↔ ור״ל and `url` ↔ ורל.
- `lexicon/candidates.yaml`: `entries: []` with an explanatory header.
- `Sources/GikhCore/{Errors,Orthography,Lexicon,NameMap,NameConverter,VariantRewriter,LexiconCheck}.swift`: the skeleton. Every behaviour body is `fatalError("unimplemented: W02")`; plain value-type inits are real.

Verified: `swift build --build-tests -Xswiftc -warnings-as-errors` is clean, and `swift test` runs 1 test, which passes. Every YAML file, and every YAML block in both docs (fixtures included), parses with Ruby's Psych. A Python mimic of my own rules (stored form, Y3, final forms, English casing) passes on the real lexicon and on all fixtures.

## Decisions to record (choice, alternatives, reason)

1. **Location.** `lexicon/canonical.yaml`, `suggested.yaml` and `candidates.yaml`, one file per tier, each declaring `format: 1` and `tier:`. Unknown keys are errors. *Alternatives:* one file with sections; SwiftPM resources. *Reason:* each tier has a different writer (the user, or agents), so agents never open the user's file, and a mismatched `tier:` catches a file in the wrong place.
2. **English casing is recorded by how `english` is spelled.** All lower case means a word (written `session` or `Session` depending on position). Two or more capitals means an acronym (always written as stored). Anything else is invalid. *Alternatives:* an explicit `casing:` field; a third "fixed mixed-case" class for `iOS`/`macOS`. *Reason:* there is no redundant field that could disagree with the spelling. Mixed-case names split into words (`mac`+`OS`) and still round-trip exactly.
3. **Lower-case acronyms are separate entries** with their own Yiddish (`url` ↔ ורל, `URL` ↔ ור״ל), following the design doc.
4. **Sense identity is the pair (`english`, optional `sense` tag).** An entry without `sense` claims every meaning of its English word. The same pair twice in one tier is an error. *Alternatives:* a required unique `id` per entry; comparing free-text notes. *Reason:* this is the smallest addition that makes "one English word, several senses" checkable.
5. **Yiddish-only entries.** `english` is optional, and `sense` is then required. This is needed for ביבליאָטעק, which has no stated English (Mode A) name.
6. **יסוד ↔ English `foundation`** (word class). So `Foundation` ↔ ״יסוד, which matches the design doc's `אימפּאָרט ״יסוד`.
7. **A lexicon word is one word**: no maqaf, `_`, digits or Latin. ״ is allowed only inside a word, for acronyms. *Alternative:* maqaf compounds for one English word. *Reason:* the reverse conversion splits on maqaf.
8. **Normalization is Hebrew-only.** It (a) decomposes the canonical presentation forms U+FB1D–U+FB4E and (b) puts marks after a Hebrew letter in canonical order. Latin and everything else stay byte-identical. *Alternative:* NFC or NFD on the whole text. *Reason:* the stored-form rule is about Hebrew, and untranslated English must survive A→B→A unchanged.
9. **Ligature vs two letters is a spelling question, not normalization.** It is handled only by explicitly recorded variants; nothing is auto-derived. *Alternative:* auto-generate variants (pointed ↔ unpointed, ligature ↔ letters). *Reason:* the design says "variants are recorded in the lexicon entry", and canonically inequivalent spellings are different names to Swift.
10. **Official spellings are strict** (only the 16 single-key pointed letters, one mark each, correct final forms). **Variants are loose** (any Hebrew marks, any final forms), because variants are what people type or paste; for example ייַ has a patah under a yud.
11. **Forbidden format characters**: the design's ranges plus U+200E LRM and U+200F RLM, which makes 200B–200F, 202A–202E and 2060–206F. *Reason:* these are Gikh's own markers and must never be inside a name.
12. **Positions are 0-based offsets in Unicode scalars**, used for format characters, disallowed characters and variant rewrites. *Alternatives:* UTF-8 offset; `Character` index. *Reason:* independent of encoding, and marks count individually.
13. **Final forms are applied mechanically to bare letters only.** A pointed last letter (פּ פֿ כּ כֿ) is left alone, and no mark is ever added or removed. An acronym's internal ״ does not end a word, so the letter after it does get its final form (רמב״ם). The lexicon validator requires `yiddish == applyingFinalForms(yiddish)`.
14. **How English names are split into words.**
    - `_` splits a name into independent parts, and a ״ goes after the `_` (`_״שפייכלער`).
    - Digit runs are their own segments.
    - An upper-case run followed by lower case splits before its last capital (`URL|Session`).
    - A single capital is a word (`X` → the word `x`).
    - A maqaf marks a case hump only. Digit boundaries join with nothing (`base64Encoded` → באזע64־קאדירט; `base64encoded` → באזע64קאדירט).
    - Known limit: `URLs` splits as `UR|Ls` (it stays English and still round-trips).
15. **Mixed names are translated word by word** (the design says "Words not found stay English"). A maqaf or ״ is written only next to Hebrew output, so a name with no known word comes back byte-identical. **Flag for W06:** for Apple API names, partial translation produces a name that Mode C can't resolve. W06 should translate API names only through dictionary 2.
16. **A word with several entries is never guessed.** It stays as written and is reported as `.ambiguous` with every candidate entry. Declaration context is resolved by the name maps or W06.
17. **W02.6 applies to name maps (dictionaries 1, 2, 3, 5), not to lexicon words.** The lexicon has no namespaces, and the same Yiddish word for different English words is legal (פון for `from`/`of`).
    - A namespace is a dotted English path, or `#keyword`.
    - A signature is a base name plus optional labels. The Yiddish initializer has an empty base, `(פון:)`, as in the design table.
    - The map also rejects a duplicate English signature in one namespace and identical duplicates. The first collision in input order is the one thrown.
18. **Tier conflict kinds.** `sameSense` (canonical wins), `duplicate`, and `spellingClash` (one tier's official spelling is the other tier's variant). Every conflicting suggested entry is dropped and reported. A shared Yiddish word with a different English word is not a conflict.
19. **Candidates.**
    - `origin` is exactly one of the design's five values: germanic, hebrew, aramaic, slavic, loanword.
    - `register` is free text.
    - There are no cross-entry rules, and candidates are never used for lookups.
20. **`לעקסיקאן.yaml` holds names only** (`format`, `names: [{namespace, english, yiddish, note?}]`). Its words must be in the global canonical or suggested tier. *Alternative:* a project-level `words:` section. *Reason:* the design says every word in dictionary 3 must be in canonical or suggested; this keeps one word list.
21. **The lexicon check** counts canonical plus surviving suggested entries. Variants, candidates, Latin segments and digits don't count as words.
22. **Keywords** are marked by `keyword: true` on lower-case entries. Compound or capitalized keywords (`Self`, `willSet`, `didSet`) are left to W03 as names built from words.
23. **Errors.** There is one `GikhError` enum, and the first problem found is thrown in a documented order. Entry-level locations use the line of the entry's `-`.
24. **Swift `String` equality (canonical equivalence)** is used for lookups and maps. Stored form is enforced at load time, so it is never relied on for distinctions.
25. **YAML scalars are read as their literal text**, so `english: on` is the string `on`, avoiding the YAML 1.1 boolean trap. `keyword` accepts only `true`/`false`.
26. **Yams is NOT added.** No public signature needs it, so the implementer adds it. **Warning:** D-0015 item 2 says the W01 spike fixtures resolve the root package without the network. Adding Yams to the root `Package.swift` may break that, so the implementer or orchestrator should check W01.4 and W01.5 after adding it.
27. **Canonical-file notes** ("Swift keyword `func`." and the descriptions of ביבליאָטעק and יסוד) were written by me as descriptions, not translations. The user owns the file and may reword them.

## Open questions for the user (orthography and translation)

1. **Ligature vs two letters in the keyword list.** The list spells every וו as two vavs (וועקסל, וואַרטן, וואַרפֿן, וואַרפֿט, פּריוואַט), and no ligature appears anywhere, although װ is a single key on the layout. Which is official?
2. **Pointing under "only where needed".** Keep the pointing in פֿונקציע, פֿאַר, אַנדערש, לאָז, טאָן and the rest, or drop some of it?
3. **ביבליאָטעק (pointed, as approved) vs ביבליאטעק** (unpointed, used everywhere else in the design doc, including the module name). Which is official? Does the library have an English (Mode A) name at all?
4. **Word-final p and f.** YIVO writes a final p-sound as non-final פּ (קאָפּ). Rule 3 says the last letter takes its final form, but ףּ is not an allowed letter. Is a final f written ף without rafe, and does a final פּ stay non-final? My rule leaves pointed last letters unchanged.
5. **Acronyms ending after ״.** Final form (רמב״ם) or not (ק״מ)? The mechanical rule makes the last letter final.
6. **One English word → a Yiddish compound.** Must it always be written as one word (no maqaf)?
7. **יסוד as the Yiddish of English `Foundation`**, so that `import Foundation` ↔ `אימפּאָרט ״יסוד` in A↔B?

## Contradictions and gaps in the design doc

- **Final forms vs allowed pointed letters and YIVO** (question 4 above). This is a genuine gap: rule 3 can't be applied to a word ending in פּ without leaving the allowed set.
- **The library's name is spelled two ways** (question 3).
- **W02.6 says "loading" entries "in the same namespace"**, but the design's lexicon has no namespaces and explicitly allows shared Yiddish words. I read W02.6 as being about the dictionary name maps (decision 17). If the user meant the lexicon itself, that conflicts with "several English words can share one Yiddish word".
- **`init(of:)` ↔ `(פון:)`** gives an initializer no Yiddish base name, while the keyword `init` will also get a Yiddish keyword. This is consistent for call sites, but W03 and W06 must decide how `init` declarations are written. It is not a W02 problem.
- **D-0014 (related):** the casing rule makes ״יסוד the Yiddish name for `Foundation`, while SwiftPM's module would be `יסוד` or `_יסוד`. That is task 0017's question, not W02's.

## What the test writer must know (not obvious from the docs)

- **Every API body is `fatalError`.** Running the locked tests before the implementation crashes the test process instead of failing individual tests. Expect that when the tests are locked.
- **Never use `String ==` for Yiddish results.** Compare `Array(s.unicodeScalars)`. In Swift, `"\u{FB2E}" == "\u{05D0}\u{05B7}"` is `true`.
- **Write pointed letters, presentation forms and invisible characters as `\u{…}`** in Swift and as `"\u…"` in double-quoted YAML.
- **Fixtures go under `Tests/Fixtures/W02/`** (D-0011 compile rule). Locate them from `#filePath`.
- **Load lexicons with `SourceText` labels equal to the bare file name**, so expected `SourceLocation`s are predictable. Use YAML flow style, one entry per line: the entry line is the `-` line, entries start on line 4 in tier files and on line 3 in project files, and there are no comments above the data.
- **Expected values.** `GikhError`, `TierConflict` and `MissingWord` are `Hashable`, and `GikhError` is used with typed throws (`throws(GikhError)`), so `#expect(throws: GikhError.…)` works. Expected `DictionaryEntry` values need `try Signature(parsing:)`. Scalars are written as `"\u{200B}" as Unicode.Scalar`.
- **Error order.** The first error wins, in the documented order: canonical before suggested before candidates, and within an entry: unknown keys, then missing keys, then values in key order.
- **`.yamlSyntax`.** Assert only the case; its message comes from Yams.
- **The real `lexicon/` must not be read by locked tests.** A "real lexicon loads cleanly" check belongs in `check.sh` if wanted.
