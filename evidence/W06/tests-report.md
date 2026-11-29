# W06 tests: report

Workspace: `/Users/yankee/Documents/Projects/gikh/.worktrees/w06-tests`. Only new files were added under `Tests/`. Nothing under `Sources/`, `scripts/` or `Spikes/` changed, no existing file changed, and no jj or git command wrote anything.

## Files added (26)

| Directory | Files |
|---|---|
| `Tests/GikhCoreTests/` | 7: `W06Support.swift`, `W06_0_Parts.swift`, `W06_1_Golden.swift`, `W06_2_RoundTrip.swift`, `W06_3_Index.swift`, `W06_4_BestEffort.swift`, `W06_5_Missing.swift` |
| `Tests/Fixtures/W06/corpus/` | 10: `{names,syntax,senses,missing,rewrites}.swift` and the matching `.gikh.expected` files |
| `Tests/Fixtures/W06/lexicon/` | 3: `canonical.yaml`, `suggested.yaml`, `candidates.yaml` |
| `Tests/Fixtures/W06/store/` | 4: `main.swift`, `main.gikh.expected`, `prelude.swift`, `לעקסיקאן.yaml.expected` |
| `Tests/Fixtures/W06/broken/` | 2: `main.gikh`, `main.swift.expected` |

`python3 -I scripts/testlock.py verify --tree-only` reports 26 problems. Each one is `file is not locked` for one of these 26 files, and there is nothing else.

## New test functions per suite (`swift test list`)

| Suite | Functions | Cases with arguments |
|---|---|---|
| W06_0_Parts | 8 | 19 |
| W06_1_Golden | 8 | 25 |
| W06_2_RoundTrip | 2 | 5 |
| W06_3_Index | 1 | 1 |
| W06_4_BestEffort | 4 | 4 |
| W06_5_Missing | 4 | 4 |
| **Total** | **27** | **58** |

There is no `W06_6_` suite because the plan gives W06.6 a script only (§8).

## Build and regression

- `NO_COLOR=1 swift build --build-tests -Xswiftc -warnings-as-errors` finished clean: "Build complete!" with no warnings.
- `NO_COLOR=1 swift test --skip '\.W06_' --skip '\.W04_7_'` printed: "Test run with 275 tests in 25 suites passed".
- Three of the new tests use only implemented code (the lexer, W03, and B→C plus `swiftc`). I ran them as a sanity check of the fixtures and helpers, and all three passed:
  - `W06_1_Golden/capitalizedNameGetsGershayimAndHumpsGetMaqaf`
  - `W06_1_Golden/everyWordOfEveryNameIsInFinalForms` (2 cases)
  - `W06_4_BestEffort/theBrokenProjectDoesNotTypecheck`

  None of the other W06 tests was run.

## How the fixtures were made and verified

1. `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/w06-tests/copy_fixtures.py` copied the files byte for byte from `evidence/W06/prototype-fixtures/`. It applied the renames of design report §9:
   - `mode-b/<n>.gikh.txt` → `corpus/<n>.gikh.expected`
   - `mode-a/<n>.swift` → `corpus/<n>.swift`
   - `store/main.gikh.txt` → `store/main.gikh.expected`
   - `store/לעקסיקאן.yaml` → `store/לעקסיקאן.yaml.expected`
   - `prelude.swift` → `store/prelude.swift`
   - `broken/main.gikh.txt` → `broken/main.gikh`
   - `broken/main.best-effort.swift` → `broken/main.swift.expected`
   - the lexicon files under the same names

   No fixture was generated from the plan, because all 19 were in `prototype-fixtures/`.
2. `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/w06-tests/verify_fixtures.py` rebuilt every fixture independently from `docs/w06-test-plan.md`, using the fenced blocks and the derivation rules of §1:
   - **canonical:** the W04 file without its last comment line, plus the three listed lines.
   - **candidates:** the W04 file with `W04` replaced by `W06`.
   - **broken/main.gikh:** the store's Mode B plus the listed line.
   - **broken/main.swift.expected:** lines 1–19 of `store/main.swift` plus the three listed lines.

   It compared each rebuilt file byte for byte with the copy and dumped scalars at the first difference. Result: **ALL SAME** for all 19 files. The plan and the prototype files do not differ anywhere.

   The same script also checked these, and all passed:
   - Every file ends in exactly one `\n` and has no `\r`.
   - No stored file contains an invisible (Cf) scalar.
   - Every Mode B file decodes strictly. Marker counts: names 66, syntax 93, senses 31, missing 33, rewrites 15, store 55, broken 58.
   - `rewrites.gikh.expected` contains `\u{2F}` only in the braced form.
3. The B6, M6 and P6 tables in `W06Support.swift` are equal row for row to `prototype-fixtures/dicts.tsv` (10 rows, checked by script).
4. Every Yiddish literal in the Swift test files occurs verbatim in `docs/w06-test-plan.md` or `docs/a-to-b.md`, checked by script. The one exception is deliberate: `לאדןx(פון:)`, the invalid entry for §7.3. No Swift file contains `\u` without braces.
5. Two files in `prototype-fixtures/` were not copied, because they are not plan fixtures:
   - `broken/main.swift`: the broken Mode A source. W06.4.sh builds it by appending a line.
   - `dicts.tsv`: the plan builds these tables in code.

## Ambiguities and the reading chosen

1. **`HebrewText.wordRanges` is internal**, and no existing test uses `@testable import`. The §2 final-forms check therefore splits words with the public `LexiconCheck.yiddishWords(of: Signature(baseName: <token text>, argumentLabels: nil))`, whose body is exactly `HebrewText.wordRanges`. Name tokens are the `ModeBLexer(keywords: T6)` tokens of kind `.word` with `keywordSpelling == nil`.
2. **§6 item 4 says "four `.untranslatedWord`, one `.keywordCollision`"**, but §6's listing (and W06.5.sh's "the five `untranslatedWord` lines") has five untranslated-word warnings and one collision. The test asserts the exact list of six kinds, in order, derived from the six listed lines: Widget, frobnicate, http, collision(list, רשימה, enum), widget, Widget.
3. **§7.1 says "the five A→B kinds of §2/§6"**, but there are six (untranslatedWord, ambiguousWord, keywordCollision, compilationCondition, bareRegexRewritten, slashParenRewritten). The test covers every kind:
   - those six, with the messages taken from the §2/§6 expected lines;
   - the three listed in §7.1;
   - `indexNotUsable`, with the message of §5.1 step 3;
   - one extra case: the group form of `ambiguousYiddish`, using the §5.1 message.

   That makes 11 cases. Each checks `message` and `line(file: "f")`.
4. **§5.1 step 1, "`-typecheck` instead of `-index-file -index-file-path …` (no store)":** I read "(no store)" as also dropping `-index-store-path`. The command is `swiftc -typecheck main.swift prelude.swift -parse-as-library -swift-version 6 -module-name Store`.
5. **§2, the store's additions:** besides the namespace path and the two signature texts compared by bytes, the test also asserts `dictionary == .project` and `location == nil`. The plan does not ask for this, but the `AToBResult.projectAdditions` doc comment in the skeleton promises both. This goes beyond the plan; drop it if the orchestrator disagrees.
6. **§2, "With `D6(project: <those two entries>)`":** the test uses the entries loaded from `store/לעקסיקאן.yaml.expected` with `ProjectDictionary.load`, so they carry locations, as in §4.1. It does not reuse the implementation's own `projectAdditions`.
7. **§2, "present" on names and syntax:** `״באניצער־זיצונג` and `באזע64־קאדירט` occur only in `names.gikh.expected`, so presence is asserted there. The final-forms check runs on both files.
8. **Paths:** temporary directories are symlink-resolved (`/var` → `/private/var`) before any path goes to `swiftc`, so the paths the index records are spelled the way the test spells them. `swiftPath` and occurrence files are compared as standardized-path bytes.
9. **"whose map equals `c.sourceMap`":** the maps are compared as `serialized()` bytes rather than with `SourceMap ==`, because `String ==` is canonical equivalence and not byte equality.
10. **§5.1 step 3, "exactly as §4.1 steps 2–4":** the test asserts that `swiftc` exits 0 and that `modeCFiles(forGikhPath:)` has exactly one element, through the helper. The `swiftPath` and map assertions of step 4 stay in W06_3.
11. **§5.1 step 4:** the test asserts that the output has at least 21 lines, that lines 1–20 are byte-equal to those of `broken/main.swift.expected`, that line 21 is `let both = [box, box].map {`, and that the warnings include the 19:25 and 20:27 lines. It asserts nothing else, as the plan says.
12. **W06.1 is split into four parameterized tests** over the five corpus files: text, fmt form, warnings, and additions with untranslated words. A failure therefore names the property. Each test runs A→B itself.
13. **Not done, because writing them would change `scripts/`:** `scripts/checks/W06.2.sh`, `W06.3.sh`, `W06.4.sh`, `W06.5.sh`, `W06.6.sh` and `scripts/test-counts/W06`. The plan (§0.6, §3–§6, §8, §9) asks for these to be locked with the tests, and the brief forbids changing `scripts/`. They are still owed by whoever is allowed to write there. If every function is locked, the test-count value is 27 functions (58 cases).

## Deferred tests

None. Every planned test compiles against the existing signatures.

## Index-API declarations the tests depend on

The index API is used only in `W06_3_Index.swift` and in `W06.buildIndex` in `W06Support.swift`. W06_4 reaches it only through that helper's result, plus the `index:` argument of `BToA.transpile`. The tests depend on these declarations:

- `CompilerIndex` (the type name, also the `index: CompilerIndex?` parameter of `BToA.transpile(_:gikhPath:module:dictionaries:index:)`)
- `static func CompilerIndex.load(storePath: String) throws(CompilerIndexError) -> CompilerIndex` (only `throws` is relied on)
- `func CompilerIndex.modeCFiles(forGikhPath: String) -> [(swiftPath: String, map: SourceMap)]`
- `let CompilerIndex.occurrences: [CompilerIndexOccurrence]`
- `CompilerIndexOccurrence.file: String`, `.line: Int`, `.column: Int`, `.roles: UInt64` (bit 2 is definition, bit 32 is call), `.usr: String`, `.name: String`

These are not used: `occurrence(file:line:column:)`, `definition(usr:)`, `libraryPath()`, `CompilerIndexOccurrence.module`, `.kind`, `.childOf`, and `CompilerIndexError`'s cases. If task 0079 renames the types, only `W06_3_Index.swift` and `W06.buildIndex` / `W06.BuiltIndex` need editing.

Other W04, W05 and W06 API used:

- W04: `BToC.transpile`, `ModeCDictionaries`, `FallbackTable(entries:)`, `SourceMap.serialized()`
- W05: `ModeBFormatter.format(_:spellings:)` (`.text`)
- W06:
  - `AToB.transpile(_:module:dictionaries:)` and `AToBResult.{text, warnings, untranslatedWords, projectAdditions}`
  - `BToA.transpile` and `BToAResult.{text, warnings}`
  - `ABDictionaries.init(keywords:lexicon:bibliotek:project:macrosAndSelectors:spellings:)`
  - `ABWarning(kind:position:)`, `.message`, `.line(file:)`, and all ten `ABWarning.Kind` cases
  - `SourceMode.detect(path:text:mapExists:)`
  - `ProjectDictionary.appending(_:to:)`, `ProjectDictionaryWriteError.{cannotAppend, invalidResult}`

## SHA-256 of the Swift test files

```
c631535b311e974a91717e79dab2c82361e4e709f3ce3c7709e41f423db46658  Tests/GikhCoreTests/W06Support.swift
9e583030a64ea49dbaec55df3c644e2d112ea3c2357b905b615771a04224e67f  Tests/GikhCoreTests/W06_0_Parts.swift
e67898a74764a7b191585083397082a78c5b9bf460a852493b8f5e749f14c0e1  Tests/GikhCoreTests/W06_1_Golden.swift
3cde59b6f6d20ce191f0698609566e7e01e20b2809a483af7266d9ee50cfaef6  Tests/GikhCoreTests/W06_2_RoundTrip.swift
e9f888d9c5cd5d3f0e5c63dde24735088af8f694262fa1a3fcd8a7d63c89119a  Tests/GikhCoreTests/W06_3_Index.swift
e2fb8bc90fa3031aa60ff76a2b1faea8e8512e49619562ce3b9a1a7b94e40635  Tests/GikhCoreTests/W06_4_BestEffort.swift
10d34961e6f93280c99505461659cabfd87a3dc4f4b21a6de4b1564e7a0f366d  Tests/GikhCoreTests/W06_5_Missing.swift
```

VERDICT: TESTS WRITTEN
