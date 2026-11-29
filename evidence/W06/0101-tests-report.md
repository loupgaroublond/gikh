# Tests for tasks 0101 (D-0053) and 0102 (D-0054), written before any code

Workspace: `.worktrees/t0089` at the branch head. I only added new files: 22 under `Tests/` and `scripts/checks/`, plus this report and its `.sha256` file. No existing file was changed, and no jj or git command that writes was run.

## Result

- **Active tests: 12, all passing today.**
  - `W06_9_Compounds` has 9. They pin D-0053, as asked.
  - `W06_10_LexiconMerges` has 3 fixture guards. They show the lexicon loader accepts the merging lexicons, so the refusal has to come from a new check.
- **Held tests: 5.** `Tests/Fixtures/W06/merges/held/W06_10_LexiconMergesCheck.swift.txt` holds the tests of the D-0054 check. They need one new type and one new function.
- **Full suite today:** 437 tests pass (the 425 existing plus the 12 new).
- **`scripts/checks/W06.8.sh` fails today for the right reason.** At step 2, `gikh to-yiddish with the merging --lexicon exited 0, expected 1`. Steps 1 and 3 pass today.
- **Tampering:** on a scratch copy of the tree, the reviewer's two experiments T9 and T10, and their halves, each turn W06_9 tests red. So does removing the other lookup key (T11).
- **Prototype of D-0054** (scratch copy only, about 40 lines):
  - all 17 tests pass;
  - the full suite passes (442 tests);
  - W06.8.sh passes end to end;
  - the locked W06.2, W06.3, W06.4, W06.5 and W06.7 still pass.

## Fixtures

All Yiddish in the fixtures is real characters, written by a Python script from code points. The only format characters are the bidi markers, and they appear only in the two Mode B files, in the W06 notation. The markers were placed by `ModeBFormatter.format(_, spellings: .none)`, and the script checked that removing them gives the hand-written text back exactly.

**`Tests/Fixtures/W06/compounds/`** (task 0101):

- `table/`: the keywords struct, var, let, true and false, plus `open = אָפֿן` with the variant `אפן` (the same code points as the real table). It also has one ordinary row, `צאל→צאָל`.
- `lexicon/`: the `--lexicon` words: door `טיר`, is `איז`, open `אפן`, count `צאל`, half `האלב`. There is no keyword entry for open, so the words do not merge (D-0054-clean).
- `mode-a/compounds.swift`: `Door` with `isOpen`, `ajar` and `openCount`, a `door` constant, and `isOpen = door.isOpen`.
- `mode-b/compounds.gikh.expected`: A→B's output, with every word in official spelling: `איז־אָפֿן`, `האלב־אָפֿן`, `אָפֿן־צאָל`.
- `mode-b/handwritten.gikh`: the same file as a person might write it, with `אפן` unpointed in every compound.
- Dictionary 3 is built in code: `Shop.Door.ajar ↔ האלב־אפן`, a compound holding the keyword's variant. Its English is not what its words read (`halfOpen`), so the entry's own lookup keys are what is being tested.

**`Tests/Fixtures/W06/merges/`** (task 0102):

- `table/`: func and let, `make = מאַכן` with the variant `מאכן`, and `count = צאָל` with `צאל`.
- `lexicon-merged/`: make = `מאכן` and produce = `מאַכן` (the plain non-keyword merge), and count = `צאל`.
- `lexicon-clean/`: entries that must stay legal:
  - set twice under one word with two senses;
  - from and of sharing `פון`;
  - make = `מאכן` alone;
  - count = `צאל`, which is respelled but merges with nothing.
- The keyword case (the reviewer's `initCount`/`createCount`) uses the locked `Tests/Fixtures/W06/keyword-variants/lexicon`, read-only, through `KV7`. That lexicon is exactly the reviewer's R2 input.

## Tests

### `W06_9_Compounds` (task 0101; all pass today)

| Test | Asserts |
|---|---|
| theTablesHoldTheKeywordVariantAndAnOrdinaryVariant | The spelling rows are exactly `אפן→אָפֿן` and `צאל→צאָל`. Keyword open is `אָפֿן`. The words lexicon has open = `אפן`, and no keyword entry for it. |
| aToBWritesTheCompoundsInOfficialSpelling | A→B gives `compounds.gikh.expected` byte for byte, with no warnings, no additions and no `keywordVariants`. |
| noWordOfAnyNameInTheOutputIsARecordedVariant | This check does not use the golden file. All 14 Yiddish words of the output's name tokens are found, and none is a recorded variant. |
| theOutputPassesVerifyAndIsAFixedPointOfTheKeywordAwareFormatter | `Verifier.verify` of the output finds no problems. Keyword-aware `format` returns the same bytes, with no changes and no variants. |
| theCompoundsRoundTripByteForByte | A→B→A is byte-exact, with no warnings and no `keywordVariants`. |
| aDictionaryEntryCompoundIsWrittenInOfficialSpellingAndReadBack | `var ajar` is written `האלב־אָפֿן` (never `האלב־אפן`), with no warnings and no addition. Verify is clean and the round trip is exact. |
| withoutTheEntryTheSameCompoundReadsAsItsWords | Guard: without the entry, `האלב־אָפֿן` reads `halfOpen`. So `ajar` comes from the entry. |
| bToAReadsTheOfficialSpellingInsideACompound | B→A of `compounds.gikh.expected` gives `compounds.swift` with no warnings. This exercises the **official** lookup key, in both the words and the entries. |
| bToAReadsTheVariantAsWrittenInsideACompound | B→A of `handwritten.gikh` gives `compounds.swift` with no `ABWarning`. This exercises the **as-written** key. `keywordVariants` are exactly 2:17, 3:18, 4:13, 8:11 and 8:25, with keyword open and the verify message. |

### `W06_10_LexiconMerges` (task 0102; active guards, pass today)

| Test | Asserts |
|---|---|
| theTableRespellsMakesVariantOntoItsWord | The first row is `מאכן→מאַכן`, and there are 2 rows. |
| theLoaderAcceptsTheMergingLexiconsAsWritten | `Lexicon.load` accepts `lexicon-merged` (make `מאכן` at suggested:4, produce `מאַכן` at :5, count at :6) and the keyword-variants lexicon (create and init). The loader's rules see no conflict, so a new check is needed. |
| theLoaderAcceptsTheCleanLexicon | It loads, with the six entries as listed. |

### `W06_10_LexiconMergesCheck` (held; 5 tests)

| Test | Asserts |
|---|---|
| theKeywordVariantsLexiconHasFourMerges | Exactly these merges, in order: init (canonical:11) + create (suggested:4) on `שאַפֿן`; false (:12) + wrong (:5); nil (:13) + nothing (:6); nothing (:6) + none (:7) on `גאָרנישט`. The first is the R2 pair behind `initCount`/`createCount`. |
| twoOrdinaryEntriesThatBecomeOneWordAreAMerge | Exactly one merge, make (suggested:4) + produce (:5) on `מאַכן`. |
| theMessageNamesBothEntries | The exact message text. It is checked once on the fixture, and once on a hand-made merge whose first entry has a sense. |
| aLexiconWhoseRespellingMergesNothingIsAccepted | `lexicon-clean` gives `[]`: two senses of one word, two English words on one word, and respelled words that meet no other entry. |
| otherFixtureLexiconsMergeNothing | The compounds words lexicon, the keyword-variants table lexicon, and the keyword-variants words lexicon with `.none` spellings all give `[]`. |

### Counts

| | Today | With the held file activated |
|---|---|---|
| W06_9_ | 9 active | 9 |
| W06_10_ | 3 active | 8 |
| **Total** | **12** (all pass) | **17** |

## Tampering evidence (task 0101)

I made a scratch copy of the tree outside the repository, at `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/t0101/tamper`, and applied each tamper by script to the pristine sources. For each one I ran `swift test --filter '\.W06_'`, which covers all 68 W06 test functions including the new ones.

| Tamper | Change | Red tests |
|---|---|---|
| none | — | 0 (68 pass) |
| **T9** (reviewer) | A→B writes the name's lexicon spelling: `decorated.written(spelling.official(yiddish))` → `decorated.written(yiddish)` in `AToBConverter.swift` | 5: aToBWritesTheCompoundsInOfficialSpelling, noWordOfAnyNameInTheOutputIsARecordedVariant, theOutputPassesVerifyAndIsAFixedPointOfTheKeywordAwareFormatter, theCompoundsRoundTripByteForByte, aDictionaryEntryCompoundIsWrittenInOfficialSpellingAndReadBack |
| **T10** (reviewer) | B→A drops the official key: `ABWords` keys `[formatted]` only, and `ABEntryIndex` `respellings: [spelling.formatted]` | 3: bToAReadsTheOfficialSpellingInsideACompound, theCompoundsRoundTripByteForByte, aDictionaryEntryCompoundIsWrittenInOfficialSpellingAndReadBack |
| T10, words only | only the `ABWords` half of T10 | 2: bToAReadsTheOfficialSpellingInsideACompound, theCompoundsRoundTripByteForByte |
| T10, entries only | only the `ABEntryIndex` half | 3: bToAReadsTheOfficialSpellingInsideACompound, theCompoundsRoundTripByteForByte, aDictionaryEntryCompoundIsWrittenInOfficialSpellingAndReadBack |
| T11 | B→A drops the as-written key (official only, in both places) | 4: bToAReadsTheVariantAsWrittenInsideACompound, aToBWritesTheCompoundsInOfficialSpelling, plus the locked bToAReadsALexiconWordSpelledAsAKeywordsVariantAsThatWord and bToAReadsADictionaryEntrySpelledAsAKeywordsVariantAsThatEntry |
| T11, words only | | 3: bToAReadsTheVariantAsWrittenInsideACompound, aToBWritesTheCompoundsInOfficialSpelling, bToAReadsALexiconWordSpelledAsAKeywordsVariantAsThatWord |
| T11, entries only | | 2: bToAReadsTheVariantAsWrittenInsideACompound, bToAReadsADictionaryEntrySpelledAsAKeywordsVariantAsThatEntry |

Under T9 and T10, every red test is one of the new W06_9 tests. Before them, the locked tests stayed green under both tampers, as the reviewer found. Each of the four keys is therefore needed by at least one new test: official and as-written, for words and for entries.

## Assumed API (task 0102)

The held file depends on one new type and one new function. Nothing that exists changes.

```swift
public struct RespellingMerge: Hashable, Sendable {
    public var official: String          // the word both entries end as (official spelling)
    public var first: EntryReference     // earlier entry, Lexicon.entries order
    public var second: EntryReference    // later entry
    public init(official: String, first: EntryReference, second: EntryReference)
    /// "two entries are both written '<official>' after respelling: <second>; earlier: <first>"
    /// each entry: "<file>:<line> [<tier>] <yiddish> = <english>" + " (sense: <sense>)" if it has one
    public var message: String
}
extension LexiconCheck {
    public static func respellingMerges(in lexicon: Lexicon, spellings: SpellingTable) -> [RespellingMerge]
}
```

**The rule.** For each entry `e` of `lexicon.entries`, in order: if an earlier entry's word and `e`'s word are equal after respelling (exact scalars) but differ as written (exact scalars), that is one merge. The merge pairs `e` with the *first* such earlier entry.

- "Respelled" means what `fmt` without the keyword exception makes of the word: `Orthography.normalize`, then every recorded variant replaced by its official spelling. This is `ABSpelling.official`, the spelling A→B writes since D-0053.
- Entries that have the same word as written (two senses, or two English words) are never a merge.
- Candidate entries are not checked.

**The command line.** `to-yiddish`, `to-english` and `to-hybrid` call it in `setup` right after the lexicon is loaded, with `SpellingTable.compiled`. That is before any input is read.

- Each merge is printed as `<second.location>: error: <message>`.
- The command exits 1, and no output is written.
- The message mirrors `gikh lexicon`'s `variantConflict` line.

**Why not a new error case.**

- A `GikhError` case would break the locked `W02Support.swift` `fp(_: GikhError)`, which switches over every case with no default.
- A throw from `AToB.transpile`/`BToA.transpile`, or at `ABDictionaries` construction, would break the 29 locked W06_7/W06_8 tests. They convert with the keyword-variants lexicon, which merges (4 merges).

So the check is a separate function, in the shape of `LexiconCheck.missingWords`, called by the command line. No locked test switches over `ABError`.

## Held file and activation

```
cp Tests/Fixtures/W06/merges/held/W06_10_LexiconMergesCheck.swift.txt Tests/GikhCoreTests/W06_10_LexiconMergesCheck.swift
```

Run this once the declarations above exist, and lock the new file together with them. `W06.8.sh` then expects 17 tests instead of 12; it switches automatically when the file is present. I checked that the held file compiles under `-warnings-as-errors` and passes against the prototype.

## The script `scripts/checks/W06.8.sh`

It follows the conventions of `W06.7.sh`: `# name:` on line 2, honours `GIKH_ROOT`, builds the real `gikh`, uses the real compiled tables and a scratch `--lexicon`, removes only the build directories it created, and launches no GUI.

1. Runs `swift test --filter '\.W06_(9|10)_'`. It must pass with exactly 12 tests, or 17 with the held file activated.
2. **R2.** The locked keyword-variants lexicon is copied as `--lexicon`, with `a.swift` holding `initCount` and `createCount`.
   - `gikh to-yiddish r2/a.swift -o r2/out --lexicon lex` must exit 1 and write no `r2/out/a.gikh`.
   - `gikh to-english` of a Mode B file with the same lexicon must also exit 1 and write no output.
   - For both commands, the merge lines are compared against merges the script computes itself, from the lexicon files and `CompiledSpellingTable.swift`: same count, same order, at the later entry's `file:line`, naming both entries in the message format above. It also checks that the init/create pair is among them.
3. **D-0053.** The compound fixture's Mode A and words, plus a `לעקסיקאן.yaml` holding `Main.Door ajar ↔ האלב־אפן`. These must hold:
   - `to-yiddish --project --module Main` exits 0 with no warning;
   - the output holds `איז־` followed by the real official spelling of `אפן`, and no unpointed `אפן` in any compound;
   - `gikh verify` exits 0;
   - `to-english` exits 0 with no warning and is byte-exact.

**Today:** the script exits 1 at step 2:

```
gikh to-yiddish with the merging --lexicon exited 0, expected 1
```

Step 1 passes today (12 tests), and so does step 3, run alone from a scratch copy with step 2 removed.

**Against the prototype:** the script passes end to end. Its last line is `a merging --lexicon is refused before any output, and compounds with a keyword's variant are written officially and read back`.

## Decisions I had to make

1. **Where D-0054 surfaces:** a pure check function plus the command line's `setup`, not a thrown error. The reasons are in "Why not a new error case" above. This also makes the CLI refuse before reading any input, so nothing is written.
2. **What counts as a merge:** two words that differ as written but are equal in official spelling, which is what A→B writes inside compounds (D-0053). Comparing whole names in keyword-aware spelling would miss R2: `שאפן` stays `שאפן` as a whole name, and merges only inside `שאַפֿן־צאָל`.
   - The pairing is with the first earlier entry, so a word that meets two entries is reported once.
   - This yields the fourth merge, nothing + none, both on `גאָרנישט`. That is right by the rule, and the test expects it.
3. **Keyword table words are not compared, only the lexicon's own entries.** The merge with a keyword's word in the *compiled* table is D-0051's `keywordCollision`, which is already handled. Including it would make the locked `W06.7.sh` step 4 refuse its lexicon. I computed that lexicon, and the W06 and W04 fixture lexicons, under the real compiled table: none of them has a merge by this rule, so the locked W06.2–W06.7 scripts stay green. I confirmed this by running all of them against the prototype.
4. **The message** mirrors `gikh lexicon`'s `variantConflict` line, and is reported at the later entry.
5. **W06_9 uses its own words lexicon without a keyword entry for open.** A words lexicon with both the keyword `open = אָפֿן` and the word `open = אפן` is invalid at load (`duplicateSense`, same English). One with the pointed keyword word under another English word would be a D-0054 merge. The compound tests must stay valid after 0102.
6. **I did not use a whole name that is the keyword's own English** (`let open = …`, written `אָפֿן` and read back through the keyword spelling). It is not D-0053's subject, and pinning it would decide something D-0051 left alone.

## Commands run (`NO_COLOR=1`)

- `swift build --build-tests -Xswiftc -warnings-as-errors`: Build complete, no warnings.
- `swift test`: 437 tests pass.
- `python3 -I scripts/testlock.py verify --tree-only`: 22 problems, all `file is not locked`, all for the new files.
- No `.build` or `.swiftpm` was left under `Tests/`, `scripts/` or `Spikes/`.
- A temporary probe test (`Tests/GikhCoreTests/ZZScratch0101.swift`) placed the markers and recorded today's behaviour. It was deleted afterwards.
- On the prototype (scratch copy):
  - `swift test`: 442 tests pass;
  - W06.2, W06.3, W06.4, W06.5, W06.7 and W06.8 all exit 0.

## SHA-256 of every new file under `Tests/` and `scripts/`

These are also in `evidence/W06/0101-tests-before-lock.sha256` (22 lines, `shasum -c`: all OK).

```
595a55b5af0be5c87166350d8c1bcad22772f520d22bfc2525fe77acecaf6a26  Tests/Fixtures/W06/compounds/lexicon/candidates.yaml
80ea3983a9f48dabdce4705f2222a6ff553aeb65c6662bc74b7e3c6369aae7dc  Tests/Fixtures/W06/compounds/lexicon/canonical.yaml
fe19d8b8ce19f645db054d8e70ff3fdb2f20cb0b2e00ce2381d24351ed388a64  Tests/Fixtures/W06/compounds/lexicon/suggested.yaml
ea7f3261abb6fb82a14a1565daeb01a0ca3b74f30cb52d16219ae96c9b75c520  Tests/Fixtures/W06/compounds/mode-a/compounds.swift
1a673044b7492d192b1d0db5365d4355d83219db0494f167d7e4206d1df52dc2  Tests/Fixtures/W06/compounds/mode-b/compounds.gikh.expected
3d470fd102bd2200e5adefb1a36d941cc2be56063b3c795f6ecee15b04e01398  Tests/Fixtures/W06/compounds/mode-b/handwritten.gikh
595a55b5af0be5c87166350d8c1bcad22772f520d22bfc2525fe77acecaf6a26  Tests/Fixtures/W06/compounds/table/candidates.yaml
3193a5ee54c75005e670fb53e0b881e48ea8a36f8841ebfecd21ecd979e08dc1  Tests/Fixtures/W06/compounds/table/canonical.yaml
6a9166b8b97d2a78d919dce871d22d557ef677aa11e7f7e162ea34c1f1823d46  Tests/Fixtures/W06/compounds/table/suggested.yaml
45b9d735ddf758008f098c29946a5af237149f7ac1a5de65333eecce089ff70c  Tests/Fixtures/W06/merges/held/W06_10_LexiconMergesCheck.swift.txt
595a55b5af0be5c87166350d8c1bcad22772f520d22bfc2525fe77acecaf6a26  Tests/Fixtures/W06/merges/lexicon-clean/candidates.yaml
f40a224f884ecbe2d32f5f9706e244a9b3dfb5c4d21c333acb39247f629dab09  Tests/Fixtures/W06/merges/lexicon-clean/canonical.yaml
5b5cc00659d72601e0fddf3330eb741af7ce69b139b30ab6d60814470b52df01  Tests/Fixtures/W06/merges/lexicon-clean/suggested.yaml
595a55b5af0be5c87166350d8c1bcad22772f520d22bfc2525fe77acecaf6a26  Tests/Fixtures/W06/merges/lexicon-merged/candidates.yaml
f40a224f884ecbe2d32f5f9706e244a9b3dfb5c4d21c333acb39247f629dab09  Tests/Fixtures/W06/merges/lexicon-merged/canonical.yaml
0aeb396a7219c9a256fa5b079d2c0fd64a98f7c059fe702423424cec41190127  Tests/Fixtures/W06/merges/lexicon-merged/suggested.yaml
595a55b5af0be5c87166350d8c1bcad22772f520d22bfc2525fe77acecaf6a26  Tests/Fixtures/W06/merges/table/candidates.yaml
f40a224f884ecbe2d32f5f9706e244a9b3dfb5c4d21c333acb39247f629dab09  Tests/Fixtures/W06/merges/table/canonical.yaml
b915e6cf28e9f2aa320575f29e0f687da30939d91bf30f616e72ac3ea1722801  Tests/Fixtures/W06/merges/table/suggested.yaml
1209edc8508bc00c40a5f7f4c2745df24e3a2d29815bdf6675400106dbb1e2ae  Tests/GikhCoreTests/W06_10_LexiconMerges.swift
912d585ddf36fb10af6a051b0a5159647025866ca4abcd323735b6d5e36d945d  Tests/GikhCoreTests/W06_9_Compounds.swift
e47a038cf10cfa0330c62592a156fdd5bba6e46dbeaf92406b9463d955d562d3  scripts/checks/W06.8.sh
```

The prototype's sources (for reference only; not in the repo) are in `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/t0101/tamper`: `Sources/GikhCore/LexiconCheck.swift` (appended) and `Sources/gikh/TranspileCommands.swift` (`setup`).

VERDICT: DONE
