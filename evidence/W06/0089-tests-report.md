# Tests for tasks 0089 and 0090 (D-0051), written before the fix

Workspace: `.worktrees/t0089`. The work only adds new files under `Tests/`, `scripts/checks/` and `evidence/W06/`. No existing file was changed, and no jj or git command was run that writes anything.

## Result in one paragraph

There are 24 active test functions in two new suites: `W06_7_KeywordVariants` (18) and `W06_8_Operators` (6).

- **Today:** 16 of the 24 fail, each for the defect it targets. The other 8 are guards that pass. The 396 existing tests still pass (`swift test`: 420 tests, exactly the 16 below fail).
- **Held:** 5 more tests need two result fields that do not exist yet. They are held back as `Tests/Fixtures/W06/keyword-variants/held/W06_7_KeywordVariantsResults.swift.txt`.
- **Check script:** `scripts/checks/W06.7.sh` fails today at step 1. When step 1 is skipped, each of steps 2–5 fails at the reviewer's reproduction.
- **Validation:** I tested all of it against a throwaway prototype of the fix, in a scratch copy outside the repo (52 changed lines in `ABNames.swift`, `AToB.swift`, `AToBConverter.swift`, `BToAConverter.swift`, `TranspileCommands.swift`). With the prototype:
  - the 24 active tests and the 5 held tests pass;
  - the full suite passes (425 tests);
  - `W06.7.sh` passes end to end with `GIKH_ROOT` set to the copy.

So the expectations can be met together and with every locked test.

## Fixtures (`Tests/Fixtures/W06/keyword-variants/`)

The fixtures have their own tables; the W06 fixture lexicon is not touched.

- **`table/`** stands in for the compiled tables: the keyword table and the spelling table are generated from it.
  - Keywords: func, let, var, struct, static, prefix, true, and init `שאַפֿן`, false `פֿאַלש`, nil `גאָרנישט`.
  - Spelling rows: three keyword variants (`שאפן→שאַפֿן`, `פאלש→פֿאַלש`, `גארנישט→גאָרנישט`) and two ordinary ones (`צאל→צאָל`, `װערט→ווערט`).
- **`lexicon/`** is the "`--lexicon`": the same keyword entries without variants, plus these words:
  - create = `שאפן`, wrong = `פאלש`, nothing = `גארנישט` (each a variant of a keyword's word);
  - none = `גאָרנישט` (exactly nil's word);
  - count = `צאל` (an ordinary variant);
  - point, x, left, right, equatable, int, bool, load, start;
  - from and of, which share `פון`.
- **`mode-a/*.swift`:** plain text.
- **`mode-b/*`:** stored in the W06 notation. The only format characters in them are the bidi markers `⟨RLM⟩ ⟨RLI⟩ ⟨LRI⟩ ⟨PDI⟩`. All Yiddish is real characters.
- **How they were made:**
  - The YAML files and the Mode A files were written by a Python script from explicit code points, so no mark could be altered.
  - The Mode B scalars were written by hand. The markers were placed by `ModeBFormatter.format(_, spellings: .none)` (W05, locked), and the script checked that removing the markers gives the hand-written text back exactly.

## The tests (name → D-0051 item → what it asserts; status today)

### `W06_7_KeywordVariants`

All of these call `AToB.transpile` or `BToA.transpile` with a non-empty spelling table.

| Test | Item | Asserts | Today |
|---|---|---|---|
| theTablesHoldKeywordVariantsAndOrdinaryVariants | 5 | The spelling rows are exactly the five above. The keyword words map to init/false/nil, and the variants map to none. The lexicon words are as listed. | pass (guard) |
| theHandCountedPositionsAreWhereTheWordsAre | — | The B→A positions used below match a scalar scan of the fixtures. | pass (guard) |
| aToBKeepsANameEnglishWhenItsWrittenFormWouldBeAKeyword | 1 | A→B of `names.swift` is byte-equal to `names.gikh.expected`: create, wrong, nothing and none stay Latin, and count becomes `צאָל`. | **FAIL**: line 1 is `פונקציע שאַפֿן() {` (a name rewritten into init) |
| aToBWarnsKeywordCollisionAtEveryPlaceWithTheKeywordsWord | 1 | The warnings are exactly 7 `keywordCollision` lines (1:6, 4:5, 4:13, 5:5, 5:15, 6:5, 6:12), each with the keyword's own word. `untranslatedWords` is empty and there are no additions. | **FAIL**: only the `none` line is printed; there is an addition `Shop nothing גארנישט` |
| aNameExactlyAKeywordsWordStillCollides | 1 | `let none = 1` gives the collision, and its keyword uses are `[let]`. | pass (guard) |
| anOrdinaryRespelledWordStillBecomesItsOfficialSpelling | 1 | `let count = 1` writes `צאָל`, never `צאל`, with no warning. | pass (guard) |
| aDictionaryEntryWhoseYiddishIsAKeywordsVariantLeavesTheNameEnglish | 1 | With the entry `build()↔שאפן()`, `entry.swift` gives `entry.gikh.expected` (`build` stays Latin) and two collision warnings, with no additions. | **FAIL**: it writes `שאַפֿן`, with no warning |
| theseNamesRoundTripByteForByte | 1 | `names.swift` and `entry.swift` go A→B→A byte-exact, with no warnings. | **FAIL**: back is `func init()` / `let false = init()` |
| aToBOutputHasOnlyTheKeywordsOfTheInput | 2 | The lexer's keyword uses in the output are `[func, let×4]`, `[func]`, `[func]`. | **FAIL**: init, false and nil appear |
| aToBOutputIsAFixedPointOfTheKeywordAwareFormatter | 2 | `format(_:spellings:keywords:)` of the output (names, entry, respelling) gives the same bytes, with no changes and no keyword variants. | pass. It is still needed: once the output keeps a variant, this pins that A→B ends in keyword-aware fmt form. |
| aModeANameSpelledAsAKeywordsVariantIsNotRespelledIntoTheKeyword | 2 (and 6) | A Mode A name `שאפן` stays `שאפן` in the output (`yiddish-name.gikh.expected`). Warnings: the two `untranslatedWord` lines (D-0052 item 6). No addition. Keyword-aware fmt finds the variant at 1:11 and 4:3. | **FAIL**: it is respelled to `שאַפֿן`, and the addition `Shop שאפן() שאפן()` is asked for |
| bToAKeepsAKeywordsVariantAsTheNameWhenNoWordReadsIt | 3 | B→A of `variant-names.gikh` with table words gives `variant-names.swift` (`func שאפן()`, `let פאלש = שאפן()`, `let גארנישט = פאלש`). Warnings: exactly 5 `untranslatedYiddish` lines (1:11, 4:7, 4:14, 5:7, 5:17). | **FAIL**: it gives `func init()`, `let false = init()`, `let nil = false`, with no warning |
| bToAOfAModeANameSpelledAsAVariantRoundTrips | 3 | `yiddish-name.swift` goes A→B→A byte-exact, with `untranslatedYiddish` warnings at 1:11 and 4:3. | **FAIL** |
| bToAOutputNeverHoldsAKeywordTheModeBDidNotHave | 3 | Line 1 is `func שאפן() {`, and there is no init, false or nil in the output. | **FAIL** |
| bToAReadsALexiconWordSpelledAsAKeywordsVariantAsThatWord | 4 | With the words lexicon, B→A of `variant-names.gikh` gives `func create()`, `let wrong = create()`, `let nothing = wrong`, with no warning. | **FAIL**: init/false/nil |
| bToAReadsADictionaryEntrySpelledAsAKeywordsVariantAsThatEntry | 4 | B→A of `yiddish-name.gikh.expected` with the entry `build()↔שאפן()` gives `entry.swift`, with no warning. | **FAIL**: `func init()` |
| anOrdinaryVariantInTheLexiconAndInADictionaryEntryRoundTrips | 5 (T8) | count = `צאל` (lexicon) and total = `װערט` (dictionary 3). A→B writes `צאָל`/`ווערט` (`respelling.gikh.expected`) with no warnings and no additions, and B→A gives the source back byte-exact. | pass. It is still needed: it is the respelling path that tamper T8 broke with no locked test noticing. |
| bToARespellsTheLexiconAndTheEntryToMatchAFileWrittenWithVariants | 5 (T8) | B→A of a Mode B text written with the variants (`צאל`, `װערט`), and of one written in official spelling, both give `respelling.swift`, with no warnings. | pass. It is still needed for the same reason. |

### `W06_8_Operators` (task 0090, item 6)

| Test | Asserts | Today |
|---|---|---|
| operatorsAndAKeptNameGetNoEntryAndTheFunctionBesideThemDoes | `operators.swift` (`==`, `+`, `prefix -`, `let café`, `load(from:)`): `projectAdditions` is exactly `[Shop load(from:) ↔ לאדן(פון:)]`. | **FAIL**: it also asks for `==(left:right:)`, `+(left:right:)`, `-(point:)` and `café` |
| theOnlyWarningIsTheKeptName | The warnings are exactly `operators.swift:17:5 … "café"`. | pass (guard) |
| theAdditionsAppendAndLoad | `ProjectDictionary.appending(additions, to: nil)` is byte-equal to the one-entry file, loads, and `missingWords` is empty. | **FAIL**: `.invalidResult(invalidSignature "==(left:right:)")` |
| operatorsRoundTripByteForByte | With the `load` entry present: no additions; the output is keyword-aware fmt form; the keyword uses are exact; A→B→A is byte-exact; B→A warns only `kv.gikh:17:8 no English for "café"`. | **FAIL**: additions are not empty |
| anOperatorAloneAsksForNothing (4 cases: `==`, `+`, `prefix -`, `postfix ++`) | No additions, and A→B→A is byte-exact. | **FAIL**: 4 issues, one per case |
| aTopLevelNonASCIINameAsksForNothing | `let café = 1`: no additions, one `untranslatedWord` warning, round trip exact. | **FAIL**: `Shop café café` |

### Counts

- **Active:** 24 test functions (`swift test list | grep -cE 'W06_(7|8)_'` = 24). 16 fail today and 8 pass.
- **Held:** 5. The total is 29 once the held file is activated.

## Held tests and the API they assume

Item 3 says the variant "is warned about as `verify` does". Item 2 says A→B must "print its keyword-variant warnings as `gikh fmt` does". No existing `ABWarning.Kind` carries that message.

A new case cannot be added. The locked `Tests/GikhCoreTests/W06Support.swift` (`fp(_: ABWarning.Kind)`) switches over every kind with no default, so a new case would stop it compiling. That is the same constraint the 0085 tests met for `VerifyProblem.Kind`.

I therefore assume two new stored properties, each with a defaulted init parameter. No existing signature changes:

```swift
public struct AToBResult {
    /// == ModeBFormatter.format(text, spellings: dictionaries.spellings, keywords: dictionaries.keywords).keywordVariants
    /// (positions in the Mode B output, where `verify` reports them)
    public let keywordVariants: [KeywordVariant]
    public init(text: String, warnings: [ABWarning], untranslatedWords: [String],
                projectAdditions: [DictionaryEntry], keywordVariants: [KeywordVariant] = [])
}
public struct BToAResult {
    /// step 1's keyword-aware fmt keywordVariants (positions in the Mode B input)
    public let keywordVariants: [KeywordVariant]
    public init(text: String, warnings: [ABWarning], keywordVariants: [KeywordVariant] = [])
}
```

The command line prints each one as `<file>:<line>:<column>: warning: <message>`, the same line `gikh fmt` prints. `W06.7.sh` checks this through the CLI.

The held tests are:

- bToAReportsEveryKeywordVariantItReadAsAName
- bToAReportsThemAlsoWhenALexiconWordReadsThem
- bToAReportsThemWhenADictionaryEntryReadsThem
- aToBReportsAKeptNameThatIsAKeywordsVariant
- aToBAndBToAReportNoneWhereNoVariantIsLeft

Between them they assert the exact position, keyword, variant, official word and verify message of each variant.

**How to activate them:** once the two properties exist, run

```
cp Tests/Fixtures/W06/keyword-variants/held/W06_7_KeywordVariantsResults.swift.txt Tests/GikhCoreTests/W06_7_KeywordVariantsResults.swift
```

and lock it together with the rest. `W06.7.sh` then expects 29 tests instead of 24: it switches automatically when that file exists. I checked that the held file compiles under `-warnings-as-errors` and passes against the prototype.

## Decisions I had to make (D-0051 does not settle them)

1. **Item 1's two cases.** "A word whose fmt spelling is a keyword's word" and "a variant of a keyword's word" are one mechanism in the tables: a spelling row whose official spelling is a keyword's word. The fixture covers:
   - three such words, for init, false and nil;
   - the exact-word case (`none`, a guard);
   - a dictionary entry whose Yiddish is a variant (`build()↔שאפן()`).
2. **`keywordCollision`'s `yiddish` field is the keyword's own word** (the table's exact spelling, e.g. `שאַפֿן`), even when the lexicon's spelling is the variant `שאפן`. The message says "would be written "y", the word of the keyword". The prototype gets this by comparing the table-only fmt form with the keyword table.
3. **Item 1 applies to names A→B translates.** A name A→B keeps exactly as written (a non-ASCII Mode A name) gets no `keywordCollision`. It keeps D-0052 item 6's `untranslatedWord` warning, and if it is a keyword's variant, it is reported in `AToBResult.keywordVariants` (held).
4. **Item 3, B→A.** A keyword's variant is read as a name; it is never turned into the keyword.
   - If no lexicon word or entry reads it, it is written as it stands, with the existing `untranslatedYiddish` warning (AB §6.2 step 2) *and* the verify-style keyword-variant line (held field).
   - If a lexicon word or dictionary entry has that exact spelling (item 4), its English is written, with no `ABWarning`, and the keyword-variant line is still reported.
5. **Item 4.** The words lexicon and dictionary entries are keyed in keyword-aware fmt spelling. A name word `שאפן` stays `שאפן` and is not folded into `שאַפֿן`. The ordinary respelling (`צאל→צאָל`, `װערט→ווערט`) is unchanged; the T8 tests pin it.
6. **Item 6.**
   - "A name it left exactly as written" covers both the operator bases and a base whose Yiddish equals its English (`café`, and a Mode A Yiddish name).
   - An operator's labels (`left:right:`) are translated, but the entry is still skipped: the labels read back word by word.
   - B→A of `café` without an entry warns `no English for "café"`, exactly as AB §6.2 step 2 says for a name with no reading. I assert that warning rather than its absence.
7. **A word inside a compound** (e.g. `שאפן־ווערט`) is not tested. D-0045's fmt leaves a keyword's variant unrewritten even inside a compound, where it cannot become a keyword. For A→B that would leave a variant (and a `verify` problem) in output that could have been written in official spelling. D-0051 says nothing on this. It is a question for the orchestrator, related to `QUESTIONS.md` E8.
8. **Positions.**
   - A→B warnings are Mode A positions.
   - B→A warnings and B→A `keywordVariants` are positions in the Mode B input, with markers counted.
   - A→B `keywordVariants` are positions in the Mode B output (what `verify` of the output reports).

## The script `scripts/checks/W06.7.sh`

It follows the `W05.9.sh` conventions: `# name:` on line 2; honours `GIKH_ROOT`; builds and uses the real `gikh`; uses the real compiled tables, reading the words and variants of init, false and nil from `CompiledKeywordTable.swift` and `CompiledSpellingTable.swift`; uses a temporary directory; removes only the build directories it created; no GUI.

1. Runs `swift test --filter '\.W06_(7|8)_'`. The test count must be 24, or 29 with the held file activated.
2. F1 reproduction 1: `to-english h.gikh` (Mode B `פֿונקציע שאפן() {}` / `שאפן()`). It expects exit 0, stdout exactly `func שאפן() {}\nשאפן()\n`, and the verify-style warning at both places.
3. F1 reproduction 2: `to-yiddish h.gikh -o ty`. It expects exit 0, output byte-equal to `gikh fmt` of the same file, and the same warning lines as `fmt`.
4. F1 reproduction 3: `to-yiddish a/main.swift --lexicon <copy of the W06 fixture lexicon + create/wrong/nothing as the variants>`. It expects:
   - exit 0;
   - no keyword word in the output, and the English names present;
   - exactly the 5 `keywordCollision` lines;
   - `gikh verify` exit 0;
   - `to-english` byte-exact;
   - `to-hybrid`, then `swiftc -parse` of the Mode C, exit 0.
5. F2: `to-yiddish` of `point.swift` (`Equatable`, `==`, `+`) and of `cafe.swift`, without `--project`. It expects exit 0 and no "needs a project dictionary entry". Then the directory with `--project --lexicon <W06 fixture>` adds `load.swift`. It expects:
   - exit 0;
   - `לעקסיקאן.yaml` exactly the `load(from:)` entry;
   - `to-english --project` byte-exact for all three files;
   - a second run leaves the dictionary unchanged.

**Today:** `bash scripts/checks/W06.7.sh` exits 1 at step 1, with the last line `the W06_7_/W06_8_ tests failed or crashed (swift test exit 1)`. With step 1 removed and each failure made non-fatal (a scratch copy), every later step fails at the reviewer's reproduction:

- **Step 2:** `to-english wrote 'func init() {}\ninit()\n', expected 'func שאפן() {}\nשאפן()\n'`.
- **Step 3:** `to-yiddish of the Mode B file differs from gikh fmt of it`, and `to-yiddish warned [], gikh fmt warned [h.gikh:1:10 …, h.gikh:2:1 …]`.
- **Step 4:**
  - `b/main.gikh holds the word of the keyword init`;
  - `printed the collision warnings [], expected exactly [5 lines]`;
  - `A→B→A … is not byte-exact`;
  - `the Mode C … does not parse`.
  - `gikh verify` passes today, as the reviewer saw.
- **Step 5:**
  - `point.swift` and `cafe.swift` ask for a project dictionary entry and exit 1;
  - with `--project`, the run exits 1 with `the entries to add do not load: … invalid signature 'café'`, and no project dictionary is written.

**Against the prototype:** every step passes and the last line is `A↔B never turns a name into a keyword through a spelling change, and asks no entry for operators or names left as written`.

## Commands run (`NO_COLOR=1`)

- `swift build --build-tests -Xswiftc -warnings-as-errors`: Build complete, no warnings.
- `swift test`: 420 tests. The 396 existing tests pass; exactly the 16 tests marked FAIL above fail.
- `python3 -I scripts/testlock.py verify --tree-only`: 22 problems, all `file is not locked` for the 22 new files.
- No `.build` or `.swiftpm` was left under `Tests/`, `scripts/` or `Spikes/`.
- **Two clean-ups to note:**
  - A temporary probe file (`Tests/GikhCoreTests/ZZScratch0089.swift`) was added and then deleted. It placed the markers and recorded today's behaviour.
  - I ran `jj st` once to list the changes. It is read-only in intent, but jj snapshots the working copy when it runs.

## SHA-256 of every new file

These are also in `evidence/W06/0089-tests-before-lock.sha256` (`shasum -c` format; checked OK).

```
60544936dc53af1c88dda31b2727ab8e11d96d39b93534640ea71e3e17a99ff5  Tests/Fixtures/W06/keyword-variants/held/W06_7_KeywordVariantsResults.swift.txt
1a19e33b9d1bd82065bb95f534d5291e89908f286dbadc89adf30aa922e7ef21  Tests/Fixtures/W06/keyword-variants/lexicon/candidates.yaml
1f0402dd5b5716a8f36b02ef7d5634bfc5e997a966b8417cfd3a601f5e560e31  Tests/Fixtures/W06/keyword-variants/lexicon/canonical.yaml
45291a11644e49de6be0af03902fef195675410a11ad5ceb2592c4b0efd5741d  Tests/Fixtures/W06/keyword-variants/lexicon/suggested.yaml
4a09622bdf0e513de90a52dea663c78fe4ddfb57ca88f504f35cc080255ca9e7  Tests/Fixtures/W06/keyword-variants/mode-a/entry.swift
ad412031a68004ec67273e0e13d124d4422082b699ed4d894cb77fec55d91077  Tests/Fixtures/W06/keyword-variants/mode-a/names.swift
41efd664279de2bb353ef119181d443a86d32cfdc6d99c2cdd29ec5bc7d8e4fd  Tests/Fixtures/W06/keyword-variants/mode-a/operators.swift
a84e0736f03aab80a7af324a8de960354304a8abba9ed388161c9f8f7c0be51f  Tests/Fixtures/W06/keyword-variants/mode-a/respelling.swift
13f6eb3640d21c29ae24086e8e590acb63c86029b463da172aeadf99f422765b  Tests/Fixtures/W06/keyword-variants/mode-a/variant-names-read.swift
384beb2a26c1411c3baca4d5e39f8af810b4465f93c30661a45129355fc4937a  Tests/Fixtures/W06/keyword-variants/mode-a/variant-names.swift
1cadafe0980edbe0d3f11dc2c2447413507e1431fd73264b3765ca11abd401c8  Tests/Fixtures/W06/keyword-variants/mode-a/yiddish-name.swift
7e24c185b30799448a51459a1a640dd5b5c161a5f25497f4e35807e91f91685a  Tests/Fixtures/W06/keyword-variants/mode-b/entry.gikh.expected
a82b4b2d13d1420e26695e2d3fb8d9101650ee72a0a1943407d899aea48d696d  Tests/Fixtures/W06/keyword-variants/mode-b/names.gikh.expected
055e9a67f13aa38a45c9c0e102a2307647ce8e0ec34063e02d0da83c0c9d6efe  Tests/Fixtures/W06/keyword-variants/mode-b/respelling.gikh.expected
16298c2a0f1287ce8f784869091ed84c95c1f6c6dcb91686df88dd591bc9c34c  Tests/Fixtures/W06/keyword-variants/mode-b/variant-names.gikh
744f393dfbd06a30c4ef639e29e82459c776df358bf4a8180ec6d7b4beaa706b  Tests/Fixtures/W06/keyword-variants/mode-b/yiddish-name.gikh.expected
1a19e33b9d1bd82065bb95f534d5291e89908f286dbadc89adf30aa922e7ef21  Tests/Fixtures/W06/keyword-variants/table/candidates.yaml
63f46626bdc06dd91d8f35704d396a8714d7fbfcb854101b3d94f558624644e6  Tests/Fixtures/W06/keyword-variants/table/canonical.yaml
3f77b96692df2a86fb7d21464bf01a073cf548f116b977eef50c88e3551ce0e9  Tests/Fixtures/W06/keyword-variants/table/suggested.yaml
22d496a593c058cbcca51c183bb04f13ec875c809ef331000fde8c74e59cca61  Tests/GikhCoreTests/W06_7_KeywordVariants.swift
3262aabe9036b82b7b6775eac266e0e76c7b236fdc7a53855e1799e35e43362d  Tests/GikhCoreTests/W06_8_Operators.swift
0c58fa94858854a886aa4da6be2505c65e788ec14d7face96a97b46ec92a2115  scripts/checks/W06.7.sh
```

The prototype diff (for the implementer's reference only; not in the repo) is `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/t0089/prototype-fix.diff`.

VERDICT: DONE
