# Tests for tasks 0088 (D-0049) and 0086, before any code

Workspace `.worktrees/t0085` at `b2300ca`. Only new files; nothing existing touched; no jj/git write. All new SHA-256 in `evidence/W05/0088-tests-before-lock.sha256` (`shasum -c` format, Tests/ and scripts/ only).

## Validation
Everything was validated against throwaway prototypes outside the repo (`$CLAUDE_JOB_DIR/tmp/proto2`): with a prototype of the 0088 rule and of the verify seam below, all 18 W05_10_ tests pass and `W05.10.sh` passes end to end. Against today's code: 425 existing tests pass (439 total, 14 new), 7 of the 14 fail, the script fails.

## Files (new)
- Tests/GikhCoreTests/W05_10_HashKeywordVariants.swift (suite `W05_10_HashKeywordVariants`, 14 tests, helper `enum HK` with its own keyword table {let, #available, #colorLiteral, #if} and spelling table {פאראן, קאליר, ליטעראל, נאמען variants})
- Tests/Fixtures/W05/hash-keywords/{code.gikh, code.expected, edge.gikh, edge.expected, verify-clean.gikh}
- Tests/Fixtures/W05/hash-keywords/held/W05_10_VerifyByteComparison.swift.txt (HELD, 4 tests, needs the seam)
- scripts/checks/W05.10.sh
- evidence/W05/0088-tests-before-lock.sha256, this report

No new API is needed for part (A): the keyword-aware overload and `KeywordVariant` exist.

## (A) Task 0088 tests, status today (`swift test --filter '\.W05_10_'`: 14 run, 7 fail)
FAIL today (they prove the defect):
1. aNameThatWouldBecomeAHashKeywordIsLeftAsWrittenAndTheRestIsFormatted: byte-exact code.gikh to code.expected (`#פאראן`, `#קאליר־ליטעראל`, one-word-variant combinations stay; the rest formatted).
2. eachSuchNameIsListedWithTheHashKeyword: 6 `keywordVariants` (line 10 holds two) with position, message, `keyword`, `variant`, `official`.
3. onlyTheOrdinaryRewritesAreChanges: `changes` holds exactly the three ordinary rewrites (lines 5, 6, 7), at the word's position.
4. fmtOutputIsAFixedPointWithTheSameListing: fmt(expected) == expected, no changes, 6 listed; fmt(fmt(x)) == fmt(x).
5. fmtNeverProducesAHashKeywordTextTheInputLacked: mini-sweep with the test table.
6. verifyReportsEachSuchNameWithTheKeywordVariantMessage: verify on code.expected, 6 problems, exact line:column:message, positions by scalar scan.
7. verifyOnTheFormattedFileReportsWhatFmtWarnedAbout: non-vacuous (list non-empty), same messages.
PASS today (guards, 7): theTablesAreWhatTheFixturesAssume; thePositionsAreWhatTheHandCountSays (`#` at 9 / 11); aNameThatIsNotExactlyAKeywordsTextIsRewrittenAsBefore (lines 5 to 7: only some words match, a single word of a two-word keyword, a macro name with an ordinary variant: rewritten, nothing listed); theExactKeywordTextAndAStringAndACommentAreNeitherChangedNorListed (also verify-clean); hashFollowedByBackticksOrASpaceFollowsTheOrdinaryRules; theTableOnlyOverloadStillRewritesEveryVariant (11 changes); theFormattedFilesRoundTripByteForByte (B to C to B on code.expected and on fmt(code.gikh)).

## (B)(1) Task 0086, verify's byte comparison
Not reachable through the public API, precisely: when step 5 runs, steps 1 to 4 have established that the file's markers are exactly fmt's and that its tokens carry no problem; C→B then re-annotates its own output with the same annotator over the restored tokens, so a C→B that restores the same tokens returns fmt's markers, and one that restores different tokens is a token difference (named by the token walk). A marker-only difference cannot occur, so a mutation that strips markers before the comparison stays green.
Smallest seam (assumed, public):
```swift
extension Verifier {
    public func verify(_ text: String, gikhPath: String,
        restoring restore: (ModeCFile, KeywordTable) throws(CToBError) -> String) -> [VerifyProblem]
}
```
`verify(_:gikhPath:)` calls it with `CToB.transpile(modeC.text, sourceMap: modeC.sourceMap, keywords: keywords)`. Held tests (4, in `held/W05_10_VerifyByteComparison.swift.txt`; passed against the prototype; to be copied to Tests/GikhCoreTests/W05_10_VerifyByteComparison.swift once the seam exists): identical restore gives no problem; a restore that drops the first PDI gives exactly one problem `roundTripChanges(from: "", to: "")`, message `B→C→B changes "" to ""` at the scalar where the texts first differ (computed by scanning); a restore that replaces the first RLI by LRI gives the same problem at 1:2; a changed token is still named by the token walk. With them the `W05_10_` count is 18.

## (B)(2) scripts/checks/W05.10.sh
Runs three parts always, then fails with one line naming what failed.
- (a) every one of the 115 rows of the compiled keyword table in a context (templates in the script, Hebrew names): `gikh fmt` (no stderr), `gikh verify` (exit 0), `transpile-for-build`, `to-yiddish`, bytes equal; and the English keyword must be a token of the Mode C (so the row was really used as a keyword). Explicit waivers, printed, each with its reason: the English-token check for `precedence` (no context exists in current Swift), `nonsending`, `safe`, `unsafe` (B→C leaves the word in Yiddish there, review section 5; the byte round trip is still required). `#sourceLocation` is not skipped: the script requires the refusal (exit 1, message `#sourceLocation cannot be used in a .gikh file`, no output file). Today: PASSES.
- (b) from the two generated table FILES, with the script's own parser: every spelling variant alone and after `#`, and for every multi-word `#` keyword every combination of variant or official per word (1885 candidates); one `gikh fmt -`; fails when the output of a candidate, markers and whitespace stripped, is exactly a keyword row's text that the input was not. Today: FAILS, 11 candidates, 8 spelling rows (the eight of D-0049):
  `#פאראן` → #available; `#נישטא` → #unavailable; `#קאליר־ליטעראל`, `#קאליר־ליטעראַל`, `#קאָליר־ליטעראל` → #colorLiteral; `#בילד־ליטעראל` → #imageLiteral; `#טעקע־ליטעראל` → #fileLiteral; `#אנדערשאויב` → #elseif; `#שליסל־װעג` → #keyPath; `#סעלעקטאר` → #selector; `#מקור־ארט` → #sourceLocation. The rows involved: פאראן, נישטא, קאליר, ליטעראל, אנדערשאויב, װעג, סעלעקטאר, ארט. With the prototype it prints 0.
- (c) `swift test --filter '\.W05_10_'` with its count (today fails: 14 run, 7 fail; with the prototype and the held file 18 pass).
Last line today: `W05.10 failed: (b) gikh fmt turns a spelling variant into a keyword's text (listed above); (c) the W05_10_ tests failed or crashed (swift test exit 1);`. Passing last line: `every keyword row round-trips through the real tool, gikh fmt makes no keyword text out of any spelling variant, and the W05_10_ suites pass`. The script leaves nothing under Tests/, scripts/, Spikes/ (checked); git status shows only the new files.

## Decisions I had to make (D-0049 is short)
1. The name is the word token directly after `#` (a maqaf joins words inside one token). `#` + backticked word, and `#` + space + word, are not `#` keywords: ordinary rules (the variant inside is rewritten, nothing listed). This is a guard that passes today; if the user later wants `# name` to count, it changes.
2. "Would be exactly the keyword's text": `#` + the name with all variants rewritten (and normalized) equals a `#` row's Yiddish text by scalars, AND the name as written differs from it (a name already exact is untouched and not listed).
3. In that case the whole name stays as written, no `changes` entry for any of its words (also the words that are not variants), only normalization-free text copy; this includes a name with only one word a variant (`#קאליר־ליטעראַל`).
4. `KeywordVariant` for a `#` keyword: `variant` = `#` + the name as written; `official` = the keyword row's Yiddish text including `#` (as D-0045: official is KeywordRow.yiddish); `keyword` = the row's English text including `#` (`#available`); `position` = the `#` scalar (first scalar of `variant`, as in D-0045); `message` = the D-0045 template unchanged. verify reports the same via `.spellingVariant(variant:official:)` with the keyword property, at the same position, one problem per name.
5. A name that is not exactly a keyword's text (a macro's name, a name where the rewritten whole is not a row's text, a single word of a two-word keyword) is rewritten word by word as before and is not listed; recorded in `changes` at the word's position (after the `#`).
6. D-0045's whole-word rule keeps working for a name after `#` that is a variant of a non-`#` keyword's word; I did not test that interaction (the order of the two rules is for the implementer).
7. The table-only overload `format(_:spellings:)` is unchanged and pinned (11 changes, nothing listed).
8. Script (b) judges "produced a keyword's text" on the whole candidate line (a candidate is a name alone), not on substrings, so a keyword's text inside a longer name does not count.
9. Script (a) uses Hebrew names and one context per row; contexts are lexical, B→C needs the swift-syntax parse to read the word as a keyword, so the English-token check is what makes the check non-vacuous.

VERDICT: DONE
