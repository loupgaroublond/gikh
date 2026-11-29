# t0101/t0102 phase 1: declarations only

Workspace: `/Users/yankee/Documents/Projects/gikh/.worktrees/t0089`. The only source file changed is `Sources/GikhCore/LexiconCheck.swift` (appended at its end). Nothing calls the new function yet; the CLI is unchanged. No jj or git command that writes was run.

## Declarations added (`Sources/GikhCore/LexiconCheck.swift`)

- **Line 60, `public struct RespellingMerge: Hashable, Sendable`**
  - Fields: `official: String`, `first: EntryReference` and `second: EntryReference`, each with a doc comment.
  - `public init(official:first:second:)`.
  - **Line 77, `public var message: String`**, implemented as specified: `two entries are both written '<official>' after respelling: <second>; earlier: <first>`. Each entry is written `<file>:<line> [<tier>] <yiddish> = <english>`, plus ` (sense: <sense>)` when it has one. If `english` is nil, ` = …` is left out, as `gikh lexicon` writes an entry.
- **Line 94, `extension LexiconCheck { public static func respellingMerges(in lexicon: Lexicon, spellings: SpellingTable) -> [RespellingMerge] }`**
  - The body returns `[]` and does not implement the rule.
  - **Why `[]` and not `fatalError`:** Swift Testing runs every test in one process. A `fatalError` in the three held tests that call the function would kill the whole run and hide every other result. With `[]`, those tests just fail their expectations.

## Build

`NO_COLOR=1 swift build --build-tests -Xswiftc -warnings-as-errors`: `Build complete!`, no warning. This held both without the held file and with it in place. The held file compiles unchanged.

## swift test with the held file in place

The held file was copied to `Tests/GikhCoreTests/W06_10_LexiconMergesCheck.swift`. `NO_COLOR=1 swift test -Xswiftc -warnings-as-errors` gave exit 1 with:

```
✘ Suite W06_10_LexiconMergesCheck failed after 2.476 seconds with 3 issues.
✘ Test run with 442 tests in 48 suites failed after 2.609 seconds with 3 issues.
```

- 442 tests ran, as expected.
- Only three held tests fail, each because the function returns no merge yet (actual list empty):
  - `theKeywordVariantsLexiconHasFourMerges`
  - `twoOrdinaryEntriesThatBecomeOneWordAreAMerge`
  - `theMessageNamesBothEntries`

  In the last one, only the list half fails; the `RespellingMerge.message` half (the hand-built merge with a sense) passes.
- The other two held tests pass.
- Every other suite passes, including the 12 active W06_9/W06_10 tests.

The log is `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/t0101-test.log`.

## After removing the copy

`rm Tests/GikhCoreTests/W06_10_LexiconMergesCheck.swift`, then:

- `shasum -a 256 -c evidence/W06/0101-tests-before-lock.sha256`: all 22 lines `OK`.
- `find Tests Spikes scripts \( -name .build -o -name .swiftpm \) -type d` is empty.
- `git status --porcelain`, compared with before (`tmp/t0101-status-before.txt`):
  - ` M Sources/GikhCore/LexiconCheck.swift` (mine);
  - ` D Tests/GikhCoreTests/W06_10_LexiconMergesCheck.swift`.

  The second is the same effect as in phase 1 of 0089: while the copy existed, something outside my session snapshotted the working copy (jj, colocated), so git's index holds the file. The working tree does not have it, and the next snapshot will record the deletion.

VERDICT: PHASE 1 DONE
