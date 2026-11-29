# t0089 phase 1: declarations only

Workspace: `/Users/yankee/Documents/Projects/gikh/.worktrees/t0089`. No behaviour changed and nothing fills the new properties yet. Nothing under `Tests/`, `scripts/` or `Spikes/` is changed, apart from the temporary copy described below, which was removed. No jj or git command that writes was run; `git status --porcelain` was only read.

## Declarations added

The only file changed is `Sources/GikhCore/AToB.swift`.

`AToBResult`, lines 19–32:

```swift
    /// == ModeBFormatter.format(text, spellings: dictionaries.spellings, keywords: dictionaries.keywords).keywordVariants
    /// (positions in the Mode B output, where `verify` reports them)
    public let keywordVariants: [KeywordVariant]

    public init(
        text: String, warnings: [ABWarning], untranslatedWords: [String], projectAdditions: [DictionaryEntry],
        keywordVariants: [KeywordVariant] = []
    ) {
        ...
        self.keywordVariants = keywordVariants
    }
```

`BToAResult`, lines 62–69:

```swift
    /// step 1's keyword-aware fmt keywordVariants (positions in the Mode B input)
    public let keywordVariants: [KeywordVariant]

    public init(text: String, warnings: [ABWarning], keywordVariants: [KeywordVariant] = []) {
        self.text = text
        self.warnings = warnings
        self.keywordVariants = keywordVariants
    }
```

`KeywordVariant` is task 0085's existing type (`Sources/GikhCore/ModeBFormatter.swift:29`). No existing signature changed, and every existing call compiles unchanged.

## Build

`NO_COLOR=1 swift build --build-tests -Xswiftc -warnings-as-errors`: `Build complete!`, with no warning. This held both without the held file and with it in place.

## swift test with the held file in place

The held file was copied with `cp Tests/Fixtures/W06/keyword-variants/held/W06_7_KeywordVariantsResults.swift.txt Tests/GikhCoreTests/W06_7_KeywordVariantsResults.swift`. Then `NO_COLOR=1 swift test -Xswiftc -warnings-as-errors` gave exit 1 with:

```
✘ Test run with 425 tests in 45 suites failed after 2.609 seconds with 34 issues.
✘ Suite W06_8_Operators failed … with 8 issues.
✘ Suite W06_7_KeywordVariantsResults failed … with 4 issues.
✘ Suite W06_7_KeywordVariants failed … with 22 issues.
```

There were 425 tests, as expected. 20 test functions fail, and every other suite passes.

**The 16 known failures**, exactly the FAIL rows of `evidence/W06/0089-tests-report.md`:

- `W06_7_KeywordVariants`:
  - aToBKeepsANameEnglishWhenItsWrittenFormWouldBeAKeyword
  - aToBWarnsKeywordCollisionAtEveryPlaceWithTheKeywordsWord
  - aDictionaryEntryWhoseYiddishIsAKeywordsVariantLeavesTheNameEnglish
  - theseNamesRoundTripByteForByte
  - aToBOutputHasOnlyTheKeywordsOfTheInput
  - aModeANameSpelledAsAKeywordsVariantIsNotRespelledIntoTheKeyword
  - bToAKeepsAKeywordsVariantAsTheNameWhenNoWordReadsIt
  - bToAOfAModeANameSpelledAsAVariantRoundTrips
  - bToAOutputNeverHoldsAKeywordTheModeBDidNotHave
  - bToAReadsALexiconWordSpelledAsAKeywordsVariantAsThatWord
  - bToAReadsADictionaryEntrySpelledAsAKeywordsVariantAsThatEntry
- `W06_8_Operators`:
  - operatorsAndAKeptNameGetNoEntryAndTheFunctionBesideThemDoes
  - theAdditionsAppendAndLoad
  - operatorsRoundTripByteForByte
  - anOperatorAloneAsksForNothing (4 cases)
  - aTopLevelNonASCIINameAsksForNothing

**The held suite `W06_7_KeywordVariantsResults`:** 4 of its 5 tests fail, because nothing fills `keywordVariants` yet:

- bToAReportsEveryKeywordVariantItReadAsAName
- bToAReportsThemAlsoWhenALexiconWordReadsThem
- bToAReportsThemWhenADictionaryEntryReadsThem
- aToBReportsAKeptNameThatIsAKeywordsVariant

The fifth, aToBAndBToAReportNoneWhereNoVariantIsLeft, passes; it expects empty lists.

Nothing else fails. The log is `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/t0089-test.log`.

## After removing the copy

`rm Tests/GikhCoreTests/W06_7_KeywordVariantsResults.swift`, then:

- `shasum -a 256 -c evidence/W06/0089-tests-before-lock.sha256`: every line `OK`; 0 lines not OK.
- The working tree's `Tests/` and `scripts/` hold exactly the author's files. `find Tests Spikes scripts \( -name .build -o -name .swiftpm \) -type d` is empty.
- **One thing to know.** `git status --porcelain` now also lists ` D Tests/GikhCoreTests/W06_7_KeywordVariantsResults.swift`: git's index holds that file, but the working tree does not.
  - Before my copy, the status did not list it (saved in `tmp/t0089-status-before.txt`).
  - This workspace is a colocated jj repository. While the copy existed, something outside my session snapshotted the working copy, which also puts the snapshot into git's index. My session ran no jj or git command that writes.
  - The next jj snapshot will record the deletion. Apart from that line and ` M Sources/GikhCore/AToB.swift`, the status is identical to before.

VERDICT: PHASE 1 DONE
