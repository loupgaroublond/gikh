# Task 0085, phase 2: implementation report (D-0045)

Workspace: `.worktrees/t0085`, on head `84d0059` (the locked tests and W05.9). I ran no jj or git command that writes. Nothing under `Tests/`, `scripts/` or `Spikes/` changed.

## Blocking finding: two locked tests contradict each other

`Tests/GikhCoreTests/W05_4_Verify.swift:84`, test `eachFileHasExactlyItsProblemsWithTheirMessages(name: "variant")`, uses the fixture `Tests/Fixtures/W05/verify/variant.gikh`. Its line 2 is `װעקסל ווייט־ווערט {`. The word `װעקסל` is a recorded variant of `וועקסל`, which is the Yiddish word of the keyword `switch` in the W05 test lexicon (`W05.keywords()`). W05_4 expects the old message:

    2:3: non-official spelling "װעקסל"; the official spelling is "וועקסל"

D-0045 and the locked W05_9 tests require the keyword-variant message for exactly this case: a variant whose official spelling is a keyword's word, outside backticks. With the fix, `verify` prints:

    2:3: "װעקסל" is a spelling variant of the keyword "וועקסל" (switch); write it as "וועקסל" if the keyword is meant, or in backticks if it is a name

Both tests call `Verifier.verify` with a keyword table and a spelling table, and both words are used outside backticks. No rule can satisfy both short of special-casing a lexicon or a fixture, and I did not do that. D-0045 says "if an existing locked test expects a keyword variant to be rewritten, that test is reported, not worked around", so I am reporting it here.

The test writer's report covered the matching fmt fixture (`W05/fmt/spelling`, still satisfied through the unchanged table-only overload). It missed this verify expectation.

**The fix I would make** needs a reviewed lock change, which is not mine to make. In `W05_4_Verify.swift`, change the second expected entry under `"variant"` to the keyword-variant message above, with the same line, column and kind (`.spellingVariant(variant: "װעקסל", official: "וועקסל")`; the kind is unchanged). Also update the matching line in `theExpectedMessagesAreThePlansWords`. The plan text in `docs/w05-test-plan.md` would change accordingly. `eachProblemHasItsKind` keeps passing, because the kind does not change.

This is the **only** failing test, which also makes `W05.4.sh` fail.

## What changed, per file

- **`Sources/GikhCore/ModeBFormatter.swift`**
  - `ModeBFormatter.format(_:spellings:keywords:)` is implemented. It lexes like the old overload and spells with the keyword table, then annotates. It returns `keywordVariants`.
  - `spell(_:spellings:keywords:)` gains an optional `keywords: KeywordTable? = nil`. With nil, the behaviour is exactly as before (the old overload, the build-form check and C→B all pass nil).
  - With a table, the words are mapped from `KeywordRow.yiddish` scalars to `english`.
  - In `spellWord`, a Yiddish word range whose official spelling (exact scalars) is a key of that map is not rewritten. It is returned as `(index, variant, official, keyword)`, and `changes` gets no `.spellingVariant` for it.
  - Normalization (presentation forms, mark order) still applies to such a word.
  - `spell` turns these into `KeywordVariant` values, with the position computed exactly as for `FormatChange` (same line, column + scalar index), but only when the token's text does not start with a backtick. A backticked word is neither rewritten nor listed. Every other variant is rewritten as before, inside backticks too.
  - The message is built by the new internal `KeywordVariant.message(variant:official:keyword:)`, using the exact wording of the test report.
  - The position-computing code was folded into a local `position(_:)` helper, with the same arithmetic.
- **`Sources/GikhCore/Verify.swift`**
  - `Verifier.verify` spells with `keywords: keywords`.
  - Each keyword variant is appended as `VerifyProblem(kind: .spellingVariant(variant:official:), position: repaired.inputPosition(of:), keyword: <english>)`. Ordering uses the existing sort (offset, rank 4, index).
  - `VerifyProblem.message` returns the keyword-variant text when `keyword != nil` for `.spellingVariant`. Every other case is unchanged.
  - About the synthesized `Hashable` that now includes `keyword`: every producer passes nil except this one, which sets it consistently. No locked test compares a `VerifyProblem` by `==`; they compare kinds and messages.
  - Steps 4 and 5 are unaffected. A keyword variant is a problem, so the round trip is skipped as for any other problem.
- **`Sources/gikh/FormatCommands.swift`**
  - `gikh fmt <path>...` and `gikh fmt -` use `format(_:spellings: .compiled, keywords: .compiled)`.
  - The new `printKeywordVariants` writes `<path>:<line>:<col>: warning: <message>` to stderr for each variant, in input order (`<stdin>` for `-`).
  - The exit status is unchanged and the file is still formatted and written as before.
- **`docs/fmt-and-verify.md`**
  - §3.2 states D-0045's rule and removes the old sentence saying keyword words are rewritten into keywords.
  - §6.1 item 3 gains the keyword-variant problem.
  - §6.2 gains the new message row.
  - §10 adds the warnings for `gikh fmt <path>` and `gikh fmt -`.

## Callers of `format(_:spellings:)`

- **Switched to the new overload:** both uses in `gikh fmt` (`FormatCommands.swift`, file mode and stdin mode), as the brief requires.
- **`Verifier.verify`** never called `format`. It calls `spell` directly and now passes its own `keywords`. So `verify` reports exactly the words that `fmt` warns about, at the same positions in the input. The held test `verifyOnTheFormattedFileReportsTheSameWordsFmtWarnedAbout` passes.
- **Left unchanged**, because they all use `SpellingTable.none`, where no word is a variant and both overloads give identical output:
  - `BuildForm.firstDifference` (the build-form check of `transpile-for-build`, `compile` and the plugin);
  - `CToB.transpile`'s final step, which `to-yiddish` also goes through.

  So `gikh fmt` output is still a fixed point of fmt, and of the build-form check. B→C→B stays byte-exact: the held test `theFormattedFileStillRoundTripsByteForByte` and W05.3 both pass.
- **The old table-only overload** keeps its behaviour, as the locked `W05/fmt/spelling` fixture and `theTableOnlyOverloadOfFmtStillRewritesEverything` require.

## Results

- `NO_COLOR=1 swift build --build-tests -Xswiftc -warnings-as-errors`: `Build complete!`, no warnings or errors.
- `NO_COLOR=1 swift test -Xswiftc -warnings-as-errors` (2026-11-29, after the fix): `✘ Test run with 369 tests in 36 suites failed after 4.075 seconds with 1 issue.`
  - The count is right: 369 tests.
  - The only failure is `W05_4_Verify.eachFileHasExactlyItsProblemsWithTheirMessages(name: "variant")`, the conflict above.
  - All 17 W05_9_ tests pass.
- Scripts (`NO_COLOR=1 bash scripts/checks/<ID>.sh`), last line of each:
  - W05.9 exit 0: `a variant of init's word stays a name through gikh fmt, is reported by fmt and verify, and is accepted in backticks` (also `17 W05_9_ tests ran and passed`)
  - W05.1 exit 0: `81 files: the second run changed none; the first run changed all 20 fmt inputs`
  - W05.2 exit 0: `gikh fmt - reproduced the .expected bytes of 19 fixtures (letters replaced by U+05D0 on both sides)`
  - W05.3 exit 0: `all four W04 build fixtures round-trip byte for byte through the real tool`
  - **W05.4 exit 1**: `the W05_4_ tests failed or crashed (swift test exit 1)` (only the one issue above: `Test run with 10 tests in 1 suite failed ... with 1 issue`)
  - W05.5 exit 0: `prepared text: 12 U+05F4 and 12 U+0022 in order, output is the input plus markers only`
  - W05.6 exit 0: `the unformatted file was rejected by swift build, transpile-for-build and compile with the fmt message; the repository is unchanged`
  - W05.8 exit 0: `compiled spelling table is current (946 lines)`
  - W04.1 exit 0: `6 goldens type-check against the prelude modules`
  - W04.2 exit 0: `negative control: problems.yaml was refused with exit 1`
  - W04.3 exit 0: `source map verified: 65 entries, 10 keyword/module entries exact, every Mode C token mapped, one directive line, 15 lines`
  - W04.4 exit 0: `the Mode B hello printed exactly expected-output.txt through swift build (no new warnings) and gikh compile; nothing left behind`
  - W04.5 exit 0: `gikh reported the error at .gikh:4:23 with the Yiddish names; xcodebuild reported it at main.gikh:13`
  - W04.6: started in my background batch, no result yet (unfinished).
  - W04.7, W04.8, W04.9, W01.4, W01.5, W01.7: not run yet. They come after W04.6 in the same batch; the orchestrator will run them.
  - `python3 -I scripts/testlock.py verify --tree-only`: not run.
  - The `.build`/`.swiftpm` cleanup check under `Tests/`, `scripts/`, `Spikes/`: not run after the batch. The batch is still running.

## Fixed-point check (copies under the job's scratch directory, the new `gikh fmt`, then `cmp`)

- **The six spike files** (`Spikes/compile-hello/hello.gikh`, `Spikes/xcode-error/Sources/error.gikh`, `Spikes/xcode-hello/Sources/hello.gikh`, `Spikes/xcode-yiddish/Sources/אפליקאציע.gikh`, `Spikes/plugin-error/Sources/hello/main.gikh`, `Spikes/plugin-hello/Sources/hello/main.gikh`): fmt exit 0, byte-identical, no warning.
- **The four W04 build fixtures** (error-compile, hello-package, hello-app, error-app) are not fixed points of `gikh fmt`. This was so before the fix too: docs §8.1 records that they are in build form but not fmt form, because of variants against the real lexicon.
  - For each, the new fmt's output is byte-identical to the output of the old binary (main checkout, built before the fix). So the new rule changes nothing in them.
  - No keyword-variant warning.
  - The output is itself a fixed point (fmt run twice, `cmp` equal, no warnings).

## Choices that D-0045 and the tests did not settle

1. **"In backticks"** means the word token's text starts with a backtick. The lexer includes the backticks in a backticked word's token.
2. **Matching is per Yiddish word**, as for all spellings (`HebrewText.wordRanges`, which splits at maqaf, `_`, digits and Latin). So a part of a compound name whose official spelling is a keyword's word is left alone and reported (for example `שאפן_x`). That is D-0045's wording: "a word whose official spelling is a keyword's word".
3. **Normalization still applies to a keyword variant** (presentation forms and mark order are fixed and reported as before). Only the variant-to-official rewrite is skipped.
4. **`gikh fmt -`** prints the warnings on stderr with `<stdin>` as the path, as for its errors.
5. **Not covered, open:** the word after `#` of a `#` keyword. Fmt lexes with the empty table, so `#` and the word are separate tokens. No `KeywordRow.yiddish` equals the word alone, because the `#` rows include the `#`. So these are still rewritten into a `#` keyword. This is the same class of problem as F1, but outside the literal rule. Today the compiled table has 8 such rows:
   - `פאראן`→`פֿאַראַן` (`#available`)
   - `נישטא`→`נישטאָ` (`#unavailable`)
   - `קאליר`→`קאָליר` and `ליטעראל`→`ליטעראַל` (parts of `#colorLiteral`/`#imageLiteral`/`#fileLiteral`)
   - `אנדערשאויב`→`אַנדערשאויב` (`#elseif`)
   - `װעג`→`וועג` (part of `#keyPath`)
   - `סעלעקטאר`→`סעלעקטאָר` (`#selector`)
   - `ארט`→`אָרט` (part of `#sourceLocation`)

   For example, `#פאראן` becomes `#פֿאַראַן` = `#available`. Every non-`#` keyword's Yiddish word is a single word, so no other compound case exists. I did not extend the rule; it needs a decision (recorded in docs §3.2 as not covered).

## Anything wrong in a test or in W05.9.sh

- **`W05_4_Verify.swift` "variant"** contradicts D-0045, as described above.
- **W05.9.sh** ran to its pass line; I found nothing wrong in it.
- **The W05_9 tests**: nothing wrong found.

VERDICT: NOT DONE — 368 of 369 tests pass; locked W05_4_Verify "variant" expects the old message for `װעקסל` (a variant of `switch`'s word), which contradicts D-0045 and W05_9 and needs a reviewed lock change; W05.4.sh fails for that reason; W04.6–W04.9, W01.4/5/7 and testlock not run by me
