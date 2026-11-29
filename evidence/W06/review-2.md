# W06 re-review: the fixes for F1, F2, F4 (tasks 0089, 0090; D-0051–D-0053)

Reviewer: reviewer-w06 (claude-opus). Workspace `.worktrees/w06-review` at `6ba4e1f2`. Scratch:
`/Users/yankee/.claude/jobs/7b2fa5e1/tmp/w06-review/` (`$S`). Same rules as the first review: no jj or
git write, no tracked edit except this file, no GUI, no `check.sh`, no `.build`/`.swiftpm` left
under `Tests/`, `scripts/`, `Spikes/` (checked: none).

## 1. What I ran and what I saw

| What | Result |
|---|---|
| `swift build --build-tests -Xswiftc -warnings-as-errors` | `Build complete!`, 0 warnings |
| `swift test -Xswiftc -warnings-as-errors` | `Test run with 425 tests in 45 suites passed`, exit 0 |
| `shasum -a 256 -c evidence/W06/0089-tests-before-lock.sha256` | 22/22 OK |
| `python3 -I scripts/testlock.py verify` | `lock: 395 locked file(s) verified` |
| Commit order | `2b46142` declarations only (`AToB.swift` +14, no behaviour) → `becd825` tests and fixtures (22 files, nothing under `Sources/`) → `a8a8c54` lock → `efac5c7` `W06.7.sh` + count → `fa1eedb` lock → `e245fbd` fix (only `Sources/`, `docs/a-to-b.md`, the report) → `6ba4e1f` decisions. The fix touches nothing under `Tests/` or `scripts/`. |
| `W06.1` … `W06.7` | all exit 0, each with its pass line (`W06.7`: `A↔B never turns a name into a keyword through a spelling change, and asks no entry for operators or names left as written`) |
| Five apps, my script `$S/apps/run2.sh`, new binary | 42/42 byte-exact back, `verify` 0 problems everywhere, `swiftc -parse` 0 errors, 10 names stay English (the same `set`/`Set`), no keyword line in any stderr. **The Mode B of all five apps is byte-identical to my first-review run** (`diff -rq $S/apps/run1/<app>/b $S/apps/run/<app>/b`). |

## 2. The new tests (question 1)

The hashes match the delivery and the tests were committed before the fix, after a
declarations-only commit (two result fields, needed for the 5 held tests to compile). I read
`0089-tests-report.md` and the fixtures. The 29 tests are strict: goldens are byte-equal
comparisons, warnings are compared as exact line lists with positions, keyword uses of the output
are compared as exact lists, additions as exact entry lists, and each of the 16 tests that failed
before the fix failed for the defect it targets. Coverage of D-0051:

| Item | Covered by |
|---|---|
| 1 collision on the written form (variant and exact word, dictionary entry) | `aToBKeepsANameEnglish…`, `aToBWarnsKeywordCollision…`, `aNameExactlyAKeywordsWord…`, `aDictionaryEntryWhoseYiddishIsAKeywordsVariant…` |
| 2 keyword-aware final step | `aToBOutputHasOnlyTheKeywordsOfTheInput`, `…FixedPointOfTheKeywordAwareFormatter`, `aModeANameSpelledAsAKeywordsVariant…`; the CLI's Mode B path in `W06.7.sh` |
| 3 B→A keyword-aware | `bToAKeepsAKeywordsVariantAsTheName…`, `bToAOutputNeverHoldsAKeyword…`, `bToAOfAModeANameSpelledAsAVariantRoundTrips` |
| 4 no respelling onto a keyword in lookups | `bToAReadsALexiconWordSpelledAsAKeywordsVariant…`, `bToAReadsADictionaryEntrySpelledAsAKeywordsVariant…` |
| 5 a non-empty spelling table (closes T8) | all of `W06_7_`; `anOrdinaryVariantInTheLexiconAndInADictionaryEntryRoundTrips`, `bToARespellsTheLexiconAndTheEntry…` |
| 6 operators, kept names | all of `W06_8_Operators` (`==`, `+`, `prefix -`, `postfix ++`, `café`, plus the one entry that must still be asked for) |

Not covered by a locked test: **D-0053** (finding R1).

## 3. The first review's reproductions, new binary (question 2)

| Repro | Before | Now |
|---|---|---|
| F1 `to-english h.gikh` (`פֿונקציע שאפן() {}`) | `func init() {}`, no warning | `func שאפן() {}` / `שאפן()`, exit 0, the two keyword-variant lines as `verify` gives them, plus `no English for "שאפן"` |
| F1 `to-yiddish h.gikh -o ty` | rewrote to the keyword | output keeps `שאפן`, same two warning lines as `gikh fmt` |
| F1 A→B with unpointed `--lexicon` | `init`/`false`/`nil`, verify passes | `create`/`wrong`/`nothing` stay English with 7 collision warnings naming the keyword's own word; `verify` clean; A→B→A byte-exact |
| F2 `static func ==` (`$S/p4`) | exit 1 with or without `--project` | exit 0, no entry asked, no dictionary written |
| F2 `let café = 1` (`$S/p2`) | exit 1 | exit 0, one `untranslatedWord` warning |

**Trying to break it** (`$S/r2`, `$S/r4`; the `kw` lexicon plus `produce = מאַכן`,
`initial = שאַפֿן`):
- keyword variant inside a compound (`isCreate`, `createWidth`): written `איז־שאַפֿן`,
  `שאַפֿן־ברײט` (official, D-0053); not a keyword; `verify` clean.
- backticked (`` `create` ``) and as a label (`make(create:)`): stay English with the collision
  warning. Conservative: Swift would accept the keyword's word there in backticks/as a label, but
  nothing breaks (note N1).
- type name with ״ (`struct Create` → `״שאַפֿן`): not a keyword; parses.
- dictionary entry spelled as a variant: covered by the locked tests; passes.
- a word that is a keyword's variant and has an ordinary reading, and a lexicon with both the
  pointed and the unpointed word: see R2.
- Mode B input to `to-yiddish`: identical to `gikh fmt`.
- `to-hybrid` after `to-yiddish`: `swiftc -parse` OK.
- A→B output is a fixed point of `gikh fmt` (`cmp` after `gikh fmt` of a copy) and passes `verify`.

I found **no path where a spelling change makes or reads a keyword**, and no A→B output that fails
`verify` or is changed by `gikh fmt`. The real lexicon loader also refuses a word that is a
recorded variant of another entry (`spelling 'שאפן' is claimed by two entries`, `$S/r3`), so with
the real lexicon the cases below cannot arise; they need a `--lexicon` like the W06 fixtures.

## 4. D-0053's two-spelling lookup (question 3)

The second key (official spelling) cannot fold a *whole* name onto a keyword: a whole token
spelled as a keyword's word is a keyword to the lexer, and a backticked or contextual one is read
through its keyword spelling before any lookup. So the lookup itself is sound with respect to
keywords.

It can make different words meet, and in one case it reads the wrong English silently (R2). That
merge is not new: before the fix, `fmt` did the same respelling and the old lookup keyed only the
official spelling; the old binary gives the identical wrong result (`$S/r4`). The fix neither
causes nor cures it.

## 5. Findings

**R1 (should-fix). D-0053 has no locked test; only `W06.2.sh` catches it.** Tamper T9 (A→B writes
the lexicon's spelling instead of the official one, `AToBConverter.swift`, the
`spelling.official(yiddish)` replacement): 425/425 tests pass and `W06.7.sh` passes; only W06.2.sh
fails (`gikh verify proj/b exited 1: 3 problems`). Tamper T10 (B→A drops the official key in
`ABWords` and `ABEntryIndex`, `ABNames.swift` / `BToAConverter.swift`): 425/425 pass; only W06.2.sh
fails (`no English for "אָפֿן" … in "איז־אָפֿן"`). This is the same kind of gap the T8 tamper showed
in the first review. A locked test with a compound that holds a keyword's variant (`isCreate` with
`create = שאפן` → `איז־שאַפֿן`, verify-clean, read back) would close it.

**R2 (should-fix; it was there before the fix). With a `--lexicon` whose words the compiled table
respells onto another entry's word, two different names become one Yiddish name with no warning, and
B→A can read the wrong English silently.** The locked fixture lexicon
`Tests/Fixtures/W06/keyword-variants/lexicon` is enough (`$S/r4`):

```
func load() { let initCount = 1; let createCount = 2; print(initCount, createCount) }   (one per line)
gikh to-yiddish a.swift --lexicon <that lexicon>
  → לאָז שאַפֿן־צאָל = 1 / לאָז שאַפֿן־צאָל = 2   (exit 0; only "print" is warned about)
gikh verify → no problems
gikh to-english → let createCount = 1 / let createCount = 2 / print(createCount, createCount)   (exit 0, 0 warnings)
```

`init`'s word `שאַפֿן` (a keyword entry, used as a word inside a compound) and `create = שאפן`
(official spelling `שאַפֿן`) meet. B→A's readings of `שאַפֿן` are [init (keyword), create]. D-0052
item 2 drops the keyword reading, so the result is `create` with no ambiguity warning. Here the Mode B
redeclares one local and would not compile. In nested scopes it would shadow and compile with a
different meaning. With two non-keyword words (`make = מאכן`, `produce = מאַכן`, `$S/r2`) B→A at
least warns `could be make, produce` and A→B asks for entries for the declarations, but locals
still merge silently in A→B. The old binary gives the same results.
Suggested rule: when a `--lexicon` is loaded with the compiled spelling table, refuse it (or warn)
if a word's official spelling is another entry's word, as the real lexicon loader already does for
recorded variants. Then neither A→B nor B→A ever meets a merged word.

**N1 (note).** A backticked name or an argument label whose Yiddish would be a keyword's word stays
English (`` `create` ``, `make(create:)`), where Swift would accept the keyword's word. That is safe and
consistent with D-0051 item 1, but it is more English in Mode B than strictly needed. It is for E8.

**N2 (note).** B→A's `ABWarning` positions are in the text after its own `fmt`, while its
keyword-variant lines are in the input. The fix's report says so, and task 0091 records it. On a
formatted file they agree (`$S/kw/h.gikh`: both at 1:12 and 2:3).

**N3 (note).** D-0052 records the 13 choices (F3). D-0047 is corrected (F6). F5, N1, N2 and N4 of the
first review are in task 0091 with acceptance criteria. Nothing else changed for the worse:
the apps' Mode B is byte-identical, the earlier checks pass, and the tool is as fast as before
(about 0.6 s for a small file).

## 6. Was anything bent?

No. The 22 new test files match their delivery hashes. They were committed and locked before the
fix, and the fix touches no test, fixture or script. `W06.7.sh` is unchanged since its author
delivered it, and the implementer reports no test was edited. My F1 and F2 reproductions now give
the right results.

VERDICT: AGREE WITH FINDINGS — F1 and F2 are fixed and verified (425 tests, W06.1–W06.7, 42/42 apps with Mode B unchanged); should-fix R1 (D-0053 has no locked test) and R2 (a --lexicon that the compiled table respells onto another word merges names and B→A reads the wrong English silently; this predates the fix)
