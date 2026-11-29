# Review 11 — D-0048: lock change to `Tests/GikhCoreTests/W05_4_Verify.swift`

Reviewer: reviewer (claude-opus-5-5), independent of the implementer and orchestrator. Read-only apart from this file; nothing was built or run except grep/python comparisons.

## 1. Do the old W05_4 expectation and W05_9 really conflict?

Yes, for any implementation that does not special-case a fixture or lexicon.

- Both tests drive the same API, `Verifier.verify(_:gikhPath:)`, with a keyword table and a spelling table that come from the test's own lexicon. W05_4 uses `W05.verifier()` = `Verifier(keywords: W05.keywords(), spellings: W05.spellings(), ...)` (`Tests/GikhCoreTests/W05Support.swift:128,131,144-145`). W05_9 uses `KV.verifier()` over its own lexicon (`Tests/GikhCoreTests/W05_9_KeywordVariants.swift:35-48`).
- In the W05 lexicon, `וועקסל` (U+05D5 05D5 05E2 05E7 05E1 05DC) is the keyword word for `switch`, and its listed variant is `װעקסל` (U+05F0 05E2 05E7 05E1 05DC) (`Tests/Fixtures/W05/lexicon/canonical.yaml:18`; I checked the scalars). So this row is exactly D-0045's case: a variant whose official spelling is a keyword's word (`DECISIONS.md:1354-1365`).
- `Tests/Fixtures/W05/verify/variant.gikh` line 2 is `⟨RLM⟩⟨RLI⟩װעקסל ווייט־ווערט {⟨PDI⟩`. The word has no backticks and starts at column 3, after the two markers.
- W05_9 requires the keyword message for an unbackticked keyword variant (`W05_9_KeywordVariants.swift:108-122`, `:132-144`). It also requires the ordinary message for a non-keyword variant in the same file (`:139`). That forces the implementation to decide between the two messages from the keyword table.
- The old W05_4 line 2 expectation, the ordinary message for a keyword variant, could only hold alongside W05_9 if the rule depended on something other than "the official spelling is a keyword word". Examples would be the W05 lexicon, the `switch` keyword, or the ligature-versus-unpointed shape of the variant. Each of these is special-casing that contradicts D-0045's wording. The conflict is real and comes from D-0045, not from the code.
- Line 1 of the fixture (`װערט`→`ווערט`) is not a keyword in W05 (`ווערט` is not a keyword row in `canonical.yaml`), so it correctly keeps the ordinary message.

## 2. Is the diff scoped to the message?

Yes. The diff (`/Users/yankee/.claude/jobs/7b2fa5e1/tmp/d0048.diff`) changes exactly two lines:

- `W05_4_Verify.swift:50`: the `message:` of the second `"variant"` entry.
- `W05_4_Verify.swift:74`: the matching literal in `theExpectedMessagesAreThePlansWords`.

Everything else is unchanged:

- line 2, column 3, and the kind `.spellingVariant(variant: "װעקסל", official: "וועקסל")` (`:49,51-52`);
- the number of entries (2);
- the first entry and every other file's entries;
- all test functions.

`git diff --stat` shows no other change to a tracked file except this report.

Other places that still encode the old expectation:

- **`docs/w05-test-plan.md:960`** still has the row ``| `variant.gikh` | 2 | 3 | `non-official spelling "װעקסל"; the official spelling is "וועקסל"` |``. The test comment at `W05_4_Verify.swift:72` says the literals are "against the plan's text", so after the change the test no longer matches its plan. The plan is not code and nothing fails, but it goes stale silently. **It should be updated in the same change** (and the D-0048 record should mention it). It is a doc, so this is not a lock matter unless the project locks the plan.
- `scripts/checks/W05.4.sh` does not use `variant.gikh`:
  - its `expect` table covers only unformatted, misplaced, inside-token and presentation-form (`:132-145`, `:206`);
  - its `realvariant` step builds a file from row 0 of the real compiled spelling table (`:121-131`, `:220-228`) and expects the ordinary message at 1:7 (`:189-191`). Row 0 is `מיטטיפ`→`מיטטיפּ` (`CompiledSpellingTable.swift:6`), not a keyword word, so it is unaffected. It is fragile, though: if the table ever sorts a keyword variant (one of the 70 rows D-0045 counts) into row 0, that step fails for the same reason this test did. This is not part of this change; note it for the future.
- `Tests/Fixtures/W05/fmt/spelling.gikh:4` → `spelling.expected:4` still rewrites `װעקסל` to `וועקסל`. That fixture tests the table-only `format(_:spellings:)` overload, which the fix deliberately leaves unchanged and W05_9 asserts still rewrites everything (implementer report, "The old table-only overload"). It does not conflict with this diff, but see item 5.
- No other `.expected`, script or test under `Tests/` or `scripts/` contains the old message for `װעקסל`. I grepped for the literal word, the escaped scalar form `05E7}\u{05E1}\u{05DC}`, `variant.gikh` and `"variant"`. `W05_6_BuildForm.swift:39` uses `variant` only for the build form, which has no spelling step.

## 3. Is the new text exactly D-0045's wording?

Yes. I unescaped both changed literals (line 50 with `\(ligatureAyin)`/`\(vav2Ayin)` expanded, and line 74) and compared them scalar by scalar with W05_9's template `KV.keywordMessage` (`W05_9_KeywordVariants.swift:73-75`), instantiated with variant `װעקסל`, official `וועקסל` and English `switch`. Both are equal (`True True`).

- The quotation marks are ASCII U+0022.
- The keyword's English word is `switch`, which matches `canonical.yaml:18`.
- The punctuation (`(switch);`, `,`) and the absence of a trailing period match.

The same text is in the fix (`.worktrees/checks/Sources/GikhCore/ModeBFormatter.swift:52`) and in the updated design text (`.worktrees/checks/docs/fmt-and-verify.md:596`).

## 4. Alternatives and weakening

Alternatives that leave the locked test file alone:

- Change `variant.gikh` to use a non-keyword variant, or put the word in backticks. This would also modify a locked file (the fixture is in `Tests/tests.lock:216`). It would also drop W05_4's only keyword-variant `verify` case and change what the fixture tested. That is less honest, not more.
- Leave both tests as they are. That is impossible (item 1).

Changing the expected message is the smallest change that keeps the fixture's intent: a known variant at a known position is reported with its kind.

There is no weakening. The assertions are still strict equality of the full ordered `(line, column, message)` list and of the kind list (`:84-86`, `:94`). After the change the test still fails if `verify`:

- stops reporting this word (the list is shorter);
- reports it at another position (the column changes);
- uses the ordinary message (the string differs);
- reports an extra problem.

The test is now stricter in one respect: it pins the keyword-variant wording.

## 5. Other observations

- **D-0048 is not yet recorded.** `DECISIONS.md` has no `## D-0048` in the main checkout or in any worktree. The project rule requires the decision record. It must state:
  - the reason (the conflict with D-0045/W05_9, not making code pass);
  - the two lines changed;
  - the stale plan row in `docs/w05-test-plan.md:960`.
- **The lock entry still needs updating.** `Tests/tests.lock:259` holds `ca11084a…` for `W05_4_Verify.swift`. It needs updating to the new hash, `cb03f584…`, through the project's lock procedure. Otherwise `testlock.py verify` will flag the file.
- **The D-0045 reasoning was applied correctly.** D-0045 (`DECISIONS.md:1375-1376`) says an existing locked test that expects the old behaviour "is reported, not worked around". The implementer reported it and did not touch the test (`0085-implementation-report.md`, "Blocking finding"). That is the right process, and this review is the independent check.
- **Outside this diff, an asymmetry worth noting:** the table-only `ModeBFormatter.format(_:spellings:)` still rewrites keyword variants into keywords. The tests' `W05.fmt` and the `W05/fmt/spelling` fixture use that overload. `gikh fmt` uses the new one. This is consistent with the locked W05_9 tests. Still, a future caller of the old overload would bring back F1, so the overload's doc comment should say so. This needs no action for D-0048.
- **Outside this diff:** the implementer's open point about `#`-keyword parts (for example `#פאראן` → `#available`) is still unresolved and needs its own decision.

## File reviewed

`Tests/GikhCoreTests/W05_4_Verify.swift`, SHA-256 `cb03f58439fafdde90d3e7fd9dd7ae4a5dc95d2f19cac9f6074f7f57afa7d1f3`. I recomputed it with `shasum -a 256` and it matches the hash given in the brief.

VERDICT: AGREE WITH FINDINGS — the change is a genuine conflict fix that weakens nothing, but D-0048 must be recorded, tests.lock re-hashed, and docs/w05-test-plan.md:960 updated to the new message
