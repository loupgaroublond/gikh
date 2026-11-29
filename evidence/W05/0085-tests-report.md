# t0085 tests report (workspace /Users/yankee/Documents/Projects/gikh/.worktrees/t0085; only new files added)

## Result in one paragraph
Everything that can compile against today's API is in `Tests/GikhCoreTests/W05_9_KeywordVariants.swift` (10 tests; 3 fail now, 7 guards pass). The `fmt` tests need a declaration that does not exist, so they are HELD BACK in `Tests/Fixtures/W05/keyword-variants/held/W05_9_KeywordVariantsFmt.swift.txt` (7 tests, complete source, not in the test target). The check script is `scripts/checks/W05.9.sh`. I validated all of it against a throwaway prototype of the fix in `$CLAUDE_JOB_DIR/tmp/proto` (a copy; not in the repo): with the prototype, the 10 + 7 tests pass and the script passes end to end. Without it, 333 existing tests pass, 3 of mine fail, the script fails.

## API assumed (exact declarations the implementer adds; no existing signature changes)
```swift
// GikhCore, ModeBFormatter.swift
public struct KeywordVariant: Hashable, Sendable {
    public var variant: String          // as written (stored form)
    public var official: String         // the keyword's Yiddish word (KeywordRow.yiddish)
    public var keyword: String          // the keyword's English word, e.g. "init"
    public var position: TextPosition   // position of the variant's first scalar, in the input text
    public var message: String          // the exact text below
}
public struct FormattedModeB {          // new stored property; init gains a defaulted last parameter
    public let keywordVariants: [KeywordVariant]      // input order
    public init(text: String, changes: [FormatChange], keywordVariants: [KeywordVariant] = [])
}
extension ModeBFormatter {
    public static func format(_ text: String, spellings: SpellingTable, keywords: KeywordTable) throws(ModeBError) -> FormattedModeB
}
// Verify.swift
public struct VerifyProblem {
    public var keyword: String?         // nil except for a keyword variant; init(kind:position:keyword: String? = nil)
    // message: when keyword != nil and kind == .spellingVariant, the keyword-variant text below
}
```
Rule: in the new overload and in `Verifier.verify` (which already has `keywords`), a word inside a code word whose official spelling equals (exact scalars) a `KeywordRow.yiddish` is not rewritten; unless its token is in backticks it is listed in `keywordVariants` / reported by verify. Backticked: neither rewritten nor reported. Other variants: as before (including inside backticks). `gikh fmt` uses the new overload with `KeywordTable.compiled` and prints each as `<path>:<line>:<col>: warning: <message>` on stderr; exit status unchanged.
The OLD `format(_:spellings:)` must not change: locked fixture `W05/fmt/spelling` expects `װעקסל` (a variant of the keyword `switch`) to be rewritten, and `W05.fmt(...)` uses it. One of my guards (`theTableOnlyOverloadOfFmtStillRewritesEverything`) pins that.

## Conflict with locked tests: VerifyProblem.Kind
`Tests/GikhCoreTests/W05Support.swift:302` `fp(_ k: VerifyProblem.Kind)` (and `:285` `fp(_ k: FormatChange.Kind)`) switch exhaustively with no default, so a NEW CASE in either enum would not compile. Hence no new case: the keyword variant is the existing `.spellingVariant(variant:official:)` plus the new `VerifyProblem.keyword` property. Everything else locked still compiles (checked: only these two helpers switch).

## Exact wording the tests expect
Keyword variant (verify line text after `<file>:<line>:<column>: `, and fmt warning text after `<file>:<line>:<column>: warning: `), ASCII quotes, `<english>` the keyword's English word:
`"<variant>" is a spelling variant of the keyword "<official>" (<english>); write it as "<official>" if the keyword is meant, or in backticks if it is a name`
Unchanged ordinary variant: `non-official spelling "<variant>"; the official spelling is "<official>"`.
Verify summary lines unchanged (`N problems in M of K files`). The script expects fmt's stderr to be exactly the warning lines (nothing else) and verify's stdout exactly the problem lines plus the summary.
The doc §6.2 should get the new line.

## Files added
- Tests/GikhCoreTests/W05_9_KeywordVariants.swift (suite `W05_9_KeywordVariants`, helper `enum KV`)
- scripts/checks/W05.9.sh (executable; `# name:` on line 2)
- Fixtures under Tests/Fixtures/W05/keyword-variants: lexicon/{canonical,suggested,candidates}.yaml (6 keywords: func, let, return, true without variants; init with variant שאפן; false with variant פאלש; non-keyword value with variant װערט), code.gikh (input), code.expected (fmt output, byte exact), verify-mixed.gikh, verify-clean.gikh, held/W05_9_KeywordVariantsFmt.swift.txt

## Tests (new test functions: 10 active + 7 held; `swift test list | grep -c W05_9_` = 10)
Active, FAIL now (3), all through `Verifier.verify`: verifyReportsEveryUnbacktickedKeywordVariantInFileOrder (5 problems, positions by scalar scan, file order, same-line order); aNonKeywordVariantKeepsItsOldMessageNextToKeywordVariants; aBackticksWordIsNeverReported (today the backticked variant is reported as ordinary).
Active, PASS now (guards, 7): theFixtureLexiconHas...; thePositionsAreWhatTheHandCountSays (11 and 15); aFileWithoutKeywordVariantsHasNoProblem (exact spellings, variant in comment and string, non-keyword official); aVariantInACommentOrAStringIsNotReported; theKeywordsExactSpellingAndANonKeywordsOfficialSpellingAreNotVariants; theFormattedFileRoundTripsByteForByte (B→C→B of code.expected and verify-clean); theTableOnlyOverloadOfFmtStillRewritesEverything (8 changes).
Held (need the new overload; validated against the prototype): aNameSpelledAsAKeywordsVariantIsLeftAloneAndTheRestIsFormatted (byte-exact code.expected: declaration, references, exact spelling, backticks, comment, string, non-keyword variant rewritten incl. in backticks), fmtIsIdempotentOnSuchAFile, onlyTheNonKeywordVariantsAreChanges, theKeywordVariantsAreListedWithTheirPositionsAndMessages, aFileWithoutKeywordVariantsListsNone, theFormattedFileStillRoundTripsByteForByte, verifyOnTheFormattedFileReportsTheSameWordsFmtWarnedAbout. To activate: `cp Tests/Fixtures/W05/keyword-variants/held/W05_9_KeywordVariantsFmt.swift.txt Tests/GikhCoreTests/W05_9_KeywordVariantsFmt.swift` once the declarations exist (lock both together; the script's `W05_9_` filter picks it up; with it the script expects 17 tests).

## Commands run (NO_COLOR=1)
- `swift build --build-tests -Xswiftc -warnings-as-errors`: Build complete, no warnings.
- `swift test -Xswiftc -warnings-as-errors`: 343 tests; the 333 existing pass; failing: exactly the 3 listed above.
- Script today (`bash scripts/checks/W05.9.sh`): last line `the W05_9_ tests failed or crashed (swift test exit 1)`, exit 1. Step 2 alone (script minus step 1, run against today's code), to show the reproducer: `before gikh fmt: compiles and prints 7` then `<tmp>/prog/prog.gikh:1:12: error: keyword 'שאַפֿן' cannot be used as an identifier here` and last line `the program after gikh fmt does not compile (gikh compile exit 1)`.
- With the prototype the full script ends `a variant of init's word stays a name through gikh fmt, is reported by fmt and verify, and is accepted in backticks`.
- Nothing left behind: no `.build`/`.swiftpm` under Tests, scripts, Spikes; `git status --porcelain` shows only the 10 new files (9 under the paths above + the script).
- The script's program: words read from the compiled tables (init's variant = the first spelling row whose official is init's word), program `func N() -> Int { return 7 }` + `print(N())` formatted by fmt with a placeholder name, then the name substituted (so the build form is the tool's own markers); compiled via `gikh compile` before and after fmt, fmt stderr and verify stdout compared to exactly the expected lines (positions found by scalar scan), then the name in backticks.

## sha256
356d84d3eefcc0bef7892077e99a261455933a18d954180d78850040f62c816d  Tests/GikhCoreTests/W05_9_KeywordVariants.swift
253fd72c3d96151d4f3518ef41076df8c68be58550dcc1909519dfb4af8a3ac6  scripts/checks/W05.9.sh
849be76a92ab83e1b1d5365d00a6c621363586c24e82fd5c5705fe8435ce61c5  Tests/Fixtures/W05/keyword-variants/code.expected
73bb857b6d19f5e542c2d9cd40ed89e8069ea718a161841c1a1369ade1c91d8f  Tests/Fixtures/W05/keyword-variants/code.gikh
f19f649c809846f5cda5e4752cb3e90ce4e8fb29c1491315b239e275baf25c9c  Tests/Fixtures/W05/keyword-variants/verify-clean.gikh
2897e9c789d5e5fa19cda16ebb3448ea8f68a9d707d6594377e07e875a734d52  Tests/Fixtures/W05/keyword-variants/verify-mixed.gikh
e915bde016a9174c923124722c5f64a53ed093b1cc0686b0ca62ce4dbe0f8808  Tests/Fixtures/W05/keyword-variants/held/W05_9_KeywordVariantsFmt.swift.txt
d3c373412178913f7f0c77bc0f244c86ce4524cc1bf3221c0f99c41212c40b56  Tests/Fixtures/W05/keyword-variants/lexicon/candidates.yaml
dd8689c14fd6e6364c98a86ab1e209c9f601bb6d41b5caf091ba48635f07032b  Tests/Fixtures/W05/keyword-variants/lexicon/canonical.yaml
f7e211a7551480f5f8abe7358cb9a886f0b504835381d771fd69e3a0d7e90a25  Tests/Fixtures/W05/keyword-variants/lexicon/suggested.yaml

VERDICT: TESTS WRITTEN, SOME HELD BACK
