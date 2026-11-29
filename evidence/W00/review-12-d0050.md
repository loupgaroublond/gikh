# Review 12: D-0050, a lock change to `scripts/checks/W05.4.sh`

Reviewer: claude-opus-5-5. This review is independent of the script's author. It was read-only apart from this file. I checked the facts myself: I decoded the scalars from the generated tables with Python, and I ran the check once in the workspace `.worktrees/checks` at head `4ad0e40`.

## Correction to review 11

Review 11, item 2, said that row 0 of the compiled spelling table, `מיטטיפ`→`מיטטיפּ`, "is not a keyword word". **That was wrong.**

- The keyword row is at `Sources/GikhCore/Generated/CompiledKeywordTable.swift:6`: `KeywordRow(english: "associatedtype", yiddish: "\u{05DE}\u{05D9}\u{05D8}\u{05D8}\u{05D9}\u{05E4}\u{05BC}")`.
- Its scalars are exactly the scalars of row 0's official spelling. I decoded both sides; they are equal.
- I had not checked the keyword table. The fragility that review 11 called hypothetical is real, and it is the cause of this failure.

## 1. Is the failure a defect in the script or in the tool?

It is a defect in the script's choice of row. The tool behaves correctly.

- **The log.** `evidence/W05/check-non-gui-4ad0e40.log` (the FAIL W05.4 line) shows what `verify` printed for `לאז מיטטיפ = 1`: `1:7: "מיטטיפ" is a spelling variant of the keyword "מיטטיפּ" (associatedtype); write it as "מיטטיפּ" if the keyword is meant, or in backticks if it is a name`.
- **Why that output is right.** The variant `מיטטיפ` is U+05DE 05D9 05D8 05D8 05D9 05E4. Its official spelling, with U+05BC added, is the Yiddish word of `associatedtype`. The word is not in backticks.
- **Who requires it.** D-0045 item 2 (`DECISIONS.md:1361-1363`) requires the keyword-variant message for exactly this case, and so does the locked template `KV.keywordMessage` (`Tests/GikhCoreTests/W05_9_KeywordVariants.swift:73-75`). The wording, the ASCII quotes, `(associatedtype)` and position 1:7 all match.
- **Where the script went wrong.** The script took the first row of the table without condition and expected the ordinary message. That expectation has been wrong since D-0045.
- **Scale.** This was not a one-off: I counted 70 of the 939 spelling rows whose official spelling is a keyword's Yiddish word, and rows 0 to 4 are all of that kind.

## 2. Does the diff change only how the row is chosen?

Yes. `git diff -- scripts/checks/W05.4.sh` shows three changes:

- a new `KWTABLE` path;
- a file-exists precondition for that path;
- inside `variant`: it parses the keyword table, skips rows whose unescaped official spelling is in the set of keyword Yiddish words, and fails if no row is left or if the keyword table yields no rows.

Everything else is unchanged:

- the spelling-row regex;
- the file written (`RLM RLI לאז <v> = 1 PDI`);
- the `.var` file;
- `expect-variant`, which still checks the exact ordinary line `<path>:1:7: non-official spelling "<v>"; the official spelling is "<o>"` and the summary count;
- the exit-status-1 check;
- every other step.

**The keyword-table regex** is `KeywordRow\(english: "[^"]*", yiddish: "((?:[^"\\]|\\.)*)"`. It fits the real format (`CompiledKeywordTable.swift:6` onwards, as written by `KeywordTable.swift:194-196`). I counted the rows independently:

| | Rows in the file | Rows the regex matched |
|---|---|---|
| Keyword table | 115 (`KeywordRow(` occurrences) | 115 |
| Spelling table | 939 | 939 |

So it does not silently match too few rows. Every Yiddish field uses only `\u{...}` escapes, and `unescape` fails on any other escape (`W05.4.sh:89-93`). The comparison is exact on scalars, as Python `str` equality on the decoded text. That is the same whole-word, exact-scalar rule that D-0045 states and the tool implements (`ModeBFormatter.swift`, the official-to-keyword map). A keyword table that yields no rows fails with a message; it cannot let a keyword variant through.

**The row now chosen** is index 70: `טיפ`→`טיפּ`, official U+05D8 05D9 05E4 05BC.

- That text is not the Yiddish word of any keyword row; I checked the decoded set. Three keyword words contain it as a substring: `מיטטיפּ` (associatedtype), `״טיפּ` (Type, `:101`) and `טיפּנאָמען` (typealias). None is equal to it, and the rule is whole-word.
- D-0049 (the `#` keywords) applies only to a name after `#`, so it does not reach `לאז טיפ = 1`.
- My own run printed `variant: found '<f>:1:7: non-official spelling "טיפ"; the official spelling is "טיפּ"'`.

## 3. Is anything weakened?

No. The `expect-variant` code is unchanged:

- If `verify` stopped reporting ordinary variants, the required line would be missing, so the step fails.
- If it reported the word at the wrong position, the line `:1:7:` would not match, so the step fails.
- If it printed the keyword message for a non-keyword word, the ordinary line would be missing, so the step fails. The author's mutation run shows this (report, "Mutation evidence"), and the code path agrees.
- If `verify` exited 0, the exit-status check fails.

The step now covers a narrower class of rows: it no longer tests keyword variants. Those are covered by W05.9.sh and the W05_9 tests, so the class has moved to another check rather than lost coverage.

One limit was already there before this change: the summary check accepts any count equal to the number of problem lines, not exactly 1.

## 4. Is there a better alternative?

I see none.

- **Accept either message.** That would weaken the check.
- **Hard-code a word.** That breaks when the lexicon changes, which is worse than deriving the row.
- **Expect the keyword message for keyword rows.** That would duplicate W05.9.

Filtering by the real keyword table is the smallest correct change. It keeps the original intent: a real non-official spelling from the real lexicon gets the ordinary message.

## 5. Other findings

- **I ran the check myself.** `NO_COLOR=1 bash scripts/checks/W05.4.sh` in `.worktrees/checks` exited 0. Its last line was `gikh verify named all four problems, a real non-official spelling, passed on fmt output and rejected both usage errors with 64`. Afterwards there was no `.build` or `.swiftpm` under `Tests/`, `scripts/` or `Spikes/`, and `git status --porcelain` showed only ` M scripts/checks/W05.4.sh`.
- **D-0050 is not yet recorded.** `DECISIONS.md` has D-0048 and D-0049 but no D-0050. The record must say this is a lock change caused by D-0045 (not by code), name the row that is now chosen, and note that review 11 was wrong.
- **The lock entry must be updated.** It is still `e426fab0…` for `scripts/checks/W05.4.sh` (`Tests/tests.lock:322`), and needs to become `38aa4bdd…` through the lock procedure.
- **Other locked scripts and tests do not have the same dependence.** I grepped `scripts/checks` and `Tests` for `CompiledSpellingTable`, `SpellingTable.compiled`, `compiledRows` and `SpellingRow(`:
  - `W05.2.sh:44-45` uses the table only for a precondition (no variant made only of U+05D0). No row is chosen.
  - `W05.8.sh` only checks that the generated table is up to date.
  - `W05.9.sh` targets keyword variants on purpose.
  - `W05_8_SpellingTable.swift` and `W03_1_KeywordTable.swift` use their own literal rows from the fixture lexicon, not the real table.
  - `W05Support.swift:14` only mentions the compiled tables in a comment.
  - No other check takes "row 0" or any row of the real table and expects the ordinary message.
- **A side note, not a defect.** If task 0088 (D-0049) later widens the keyword rule beyond whole words, this filter would have to widen with it. Otherwise it might pick a row the tool then treats as a keyword variant. That would make the step fail loudly, not pass falsely.

## File reviewed

`.worktrees/checks/scripts/checks/W05.4.sh`, SHA-256 `38aa4bddadf2b6a26d0e82f9b2495d834f619c348c06f1f35125abd3d72e5308`. I recomputed the hash with `shasum -a 256`, and it matches the brief.

VERDICT: AGREE WITH FINDINGS — genuine D-0045 fallout in the script's row choice, nothing weakened; record D-0050 and re-hash tests.lock:322 before committing
