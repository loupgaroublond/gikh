# t0075 tests report (private(set) and other modifier details)

## Experiments (scratch under /Users/yankee/.claude/jobs/7b2fa5e1/tmp/t0075/; swift-syntax 604 token dump, Swift 6.4.2, real gikh built in the workspace)

All Yiddish forms were written from the real CompiledKeywordTable words; `gikh compile ... -- -I lib -L lib -l_פרוב_יסוד` with the W04 wrapper.

| modifier detail | keyword row in real table | swift-syntax 604 tokens | today's Mode C (transpile-for-build) | compiler today |
|---|---|---|---|---|
| private(set) | private, set: yes | `private` keyword, `(`, `set` IDENTIFIER, `)` | `private(שטעלן)`, detail is a `name` map entry | error: expected 'שטעלן' as subject of 'פּריוואַט' modifier |
| fileprivate(set) | yes | same | `fileprivate(שטעלן)` | same error |
| internal(set) | yes | same | `internal(שטעלן)` | same error (English form compiles, only a "redundant" warning) |
| public(set) | yes | same | `public(שטעלן)` | same error (English `public(set)` on an internal property is a semantic error; use it only on public declarations) |
| package(set) | yes (suggested tier) | same | `package(שטעלן)` | same error (English needs -package-name) |
| open(set) | yes (suggested tier) | `open` keyword in member position (identifier at top level, a parse error there), `(`, `set` identifier | `open(שטעלן)` | same error (English `open(set)` on a non-open property is rejected: "internal property cannot have an open setter") |
| unowned(safe) | unowned, safe: yes | `unowned` keyword, `safe` identifier | `unowned(זיכער)` | error: unknown option 'זיכער' for attribute 'הפֿקר' |
| unowned(unsafe) | yes | `unsafe` identifier | `unowned(אומזיכער)` | same kind of error |
| nonisolated(unsafe) | nonisolated, unsafe: yes | `nonisolated` keyword, `unsafe` identifier | `nonisolated(אומזיכער)` | error: consecutive statements on a line must be separated by ';' |
| nonisolated(nonsending) | nonsending: yes | `nonsending` identifier | `nonisolated(אומשיקנדיק) func` | same error as nonisolated(unsafe) |

In every case the detail is a plain `identifier` token and today's B→C records it as a `name` entry. The English forms of all of these compile with swiftc 6.4.2 (checked in a scratch file; `open(set)`, `public(set)` have the semantic limits noted above).

## Files added (only these; `git status --porcelain` shows nothing else)

- Tests/GikhCoreTests/W04_9_ModifierDetails.swift (suite `W04_9_ModifierDetails`)
- Tests/Fixtures/W04/modifier-details/lexicon/{canonical,suggested,candidates}.yaml (copy of the W04 fixture lexicon plus placeholder rows private, fileprivate, internal, public, package, open, unowned, safe, unsafe, nonisolated, nonsending, async in suggested.yaml; the W04 table has `set` but none of these)
- Tests/Fixtures/W04/modifier-details/corpus/details.gikh and details.expected (escaped notation; the golden Mode C was derived from today's output with only the detail words changed)
- scripts/checks/W04.9.sh

## Test functions: 19 (`swift test list | grep -c W04_9_` gives 19; 5 are parameterised over 9 cases, so 62 failing expectations today)

Failing today (10 functions), all because the detail stays Yiddish in Mode C / is not restored by C→B:
- modeCOfTheDetailsFixtureIsTheGoldenFileByteForByte
- theDetailsFixtureHasExactlyTheExpectedMap
- theDetailsOfDeclarationModifiersAreKeywordEntriesWithTheEnglishText
- theGoldenModeCGivesTheModeBFileBackByteForByteWithOnlyModuleAndFallbackEntries (C→B with an empty map: the English `set` must come back as the Yiddish word by role alone, as §5.3 says only module/fallback entries are used)
- theGoldenModeCGivesTheModeBFileBackWithTheFullMapAndThroughTheMapFile
- bToCWritesTheDetailInEnglish(c:) x9, theSourceMapHasAKeywordEntryForTheDetailAtTheRightPositions(c:) x9, cToBWritesTheYiddishDetailBack(c:) x9 (cases: private/fileprivate/internal/public/package/open(set), unowned(safe), unowned(unsafe), nonisolated(unsafe); positions computed independently in the test)
- aMemberNamedLikeTheDetailKeepsItsNameWhileTheDetailBecomesEnglish (`private(set) var set = 1`: detail English + keyword entry, member stays a name)
- aLatinDetailIsReportedByVerifyLikeAnyLatinKeyword (see assumption 1)

Guards, pass today and must keep passing (9): theDetailsFixtureIsInFmtForm, bToCThenCToBGivesTheDetailsFixtureBackByteForByte, verifyReportsNothingOnTheDetailsFixture, verifyReportsNothingOnEachGeneratedCase, bToCToBIsByteExact(c:) (also asserts fmt form), aDetailThatIsNotAKeywordRowsWordIsLeftAsWritten, theWordOfADetailUsedAsAnOrdinaryNameIsStillAName, aGetterAndSetterStayKeywordsInAccessorPosition, aLatinSetUsedAsAMemberOrArgumentIsNotTouchedByTheRoundTrip.

Full run: `swift build --build-tests -Xswiftc -warnings-as-errors` clean; `swift test -Xswiftc -warnings-as-errors`: 352 tests, the 333 existing pass, only W04_9_ tests fail (62 issues).

## Script today (the real tool first, then the suite)

`scripts/checks/W04.9.sh` exits 1 at the compile step, last lines:
```
.../prog.gikh:4:7: error: expected 'שטעלן' as subject of 'פּריוואַט' modifier
    private(שטעלן) var א = "ערשט"
.../prog.gikh:5:7: error: expected 'שטעלן' as subject of 'טעקעפּריוואַט' modifier
...
gikh compile of the private(set) program exited with status 1 (the compiler's message is above)
```
It writes private(set), fileprivate(set) and nonisolated(unsafe) with words read from the real CompiledKeywordTable and explicit code points (python3 -I), formats with the real `gikh fmt` (fails if fmt changes nothing), compiles with `gikh compile`, runs and compares three lines, runs `gikh verify`, then the W04_9_ suite with a count check (>= 19). Temp dir removed by an EXIT trap; nothing left under Tests/, scripts/, Spikes/.

## Conflicts with locked tests

None found: all 333 existing tests pass with the new files present.

## Assumptions

1. aLatinDetailIsReportedByVerifyLikeAnyLatinKeyword: a Latin `set` inside `private( )` in Mode B makes verify report exactly one `roundTripChanges(from: "set", to: <Yiddish set>)`, by fmt-and-verify §5.4 ("a keyword typed in Latin"). It follows if C→B restores the detail by role (which the §5.2 rule that C→B ignores keyword entries forces). If the owner decides otherwise, this one test is the one to revisit.
2. Mode C for a detail that is not a keyword row's word stays a `name` entry (`private(אנדערע)`).
3. Placeholder Yiddish words in the fixture lexicon are not translations. The tests use `async` as a row only so that `nonisolated(nonsending) func ... async` is writable in Mode B.
4. `open(set)` is tested at the transpile level only (never compiled); the script compiles private, fileprivate and nonisolated(unsafe).
5. `internal(set)` and `package(set)` are not in the script's program (redundant-modifier warning; package needs -package-name).

## SHA-256

506035cef8ea0dc04172402eadef4d78e9454741d3991643f72d62eefb27060b  Tests/GikhCoreTests/W04_9_ModifierDetails.swift
c2d2d570c5846f35301b4db5ef6e04db6f7aea123d6152ac162f4b28366725b3  scripts/checks/W04.9.sh
b3cb08d6550ae2b1c5a8bb638ef407a2219767d83c1541cdff4457e49d4d666c  Tests/Fixtures/W04/modifier-details/corpus/details.expected
975feea0a9ca7ecbf029856c3a3d267b0b515657518bdbd792711f217c2906e3  Tests/Fixtures/W04/modifier-details/corpus/details.gikh
837d0bcfb59cd41e3703ff6e629275ada352fe65d77e9ff0925889c07a3486b6  Tests/Fixtures/W04/modifier-details/lexicon/candidates.yaml
a158b13d0eace18f2b6cb54313fcb37e0e60df2af20ae7d8f243a5892f4eb48d  Tests/Fixtures/W04/modifier-details/lexicon/canonical.yaml
ffa697dd8799d6e4c32cd74ffc85a8f4ecba447391b8557a575995d19afbab7a  Tests/Fixtures/W04/modifier-details/lexicon/suggested.yaml

VERDICT: TESTS WRITTEN
