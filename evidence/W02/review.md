# Independent review: D-0018 lock change, W02 (W02.1–W02.8), W01 so far, runner integrity

Reviewer: independent reviewer agent (claude-opus-5-5). Wrote none of the reviewed code.
Repository state reviewed: git `1683541` (bookmark `attempt-003`). Repository not modified.
Experiments ran in throwaway clones under `$CLAUDE_JOB_DIR/tmp/clone` and `clone2`.

Legend: **[ran]** = verified by running; **[read]** = verified by reading only.

---

## Part A — D-0018 lock change

**SIGN-OFF: I reviewed the D-0018 lock change at 4d623a3 and approve relocking.**

Evidence:

- **[ran]** `git show 4d623a3 --stat`: one file, `Tests/GikhCoreTests/W02_1_Normalizer.swift`,
  1 insertion, 1 deletion. `git show 4d623a3^:… | diff - <file>` shows exactly line 211,
  `table.count == 33` → `34`. Nothing else changes in the file or the commit.
- **[ran]** Parsed the test's `decompositions` table with a script: **34 rows**, 34 distinct code
  points. The `untouched` set has 17 members; the two sets are disjoint and their union is
  exactly U+FB1D…U+FB4F (51 code points). 51 − 17 = 34.
- **[ran]** Python `unicodedata` (Unicode 17.0.0): exactly 34 scalars in U+FB1D–U+FB4F have a
  *canonical* decomposition; every one of the test's 34 rows equals `NFD(scalar)` scalar for
  scalar (0 mismatches, including FB2C/FB2D → three scalars). The 17 "untouched" are U+FB1E
  (no decomposition), U+FB20–FB29 and U+FB4F (compatibility only), and the 5 unassigned
  U+FB37, FB3D, FB3F, FB42, FB45.
- **[read]** `docs/lexicon-format.md` §2.2 lists the same 34 rows.
- The assertion reads only the test's own literal table, so no implementation can influence it;
  `33` could never pass. The fix keeps the guard (adding/removing a row still fails). Not a
  weakening.
- **[ran]** `python3 -I scripts/testlock.py verify` in the repo: exactly one problem,
  "locked file changed without a manifest update: Tests/GikhCoreTests/W02_1_Normalizer.swift".
- **[ran]** With the fix in place, the whole suite passes (112 tests) and W00.7 passes.

Remaining steps for the orchestrator (not part of my sign-off): record this sign-off in D-0018's
`Reviewed by:` line, then the relock commit (manifest only, `Lock-Change: D-0018` trailer).

---

## Part B — W02

### B.1 Tests before and independent of the implementation — AGREE [ran: git log/show]

| Commit | Content |
|---|---|
| `b8bd650` | design: API skeleton (bodies `fatalError`), `docs/lexicon-format.md`, test plan, lexicon files (design-w02) |
| `c10a51c` | tests + fixtures only (`Tests/…`, 25 files), tests-w02 (sonnet) |
| `5a57f51` | `Tests/tests.lock` only |
| `3a23e9e`, `85433a6` | W02 checks, then their lock |
| `a80d6c6` | implementation (impl-w02, opus): **touches nothing under `Tests/` or any existing `scripts/` file** |
| `c8f9ac9`, `ec126d0` | new `scripts/test-counts/W02` = 111, then its lock |

Note: the count file was written by the implementer and committed after the implementation.
It is not a lever: 111 was stated in `evidence/W02/tests-report.md` (committed in `199cbbf`,
before the implementation), and my per-suite runs sum to 25+13+7+5+12+6+14+14+15 = 111.

### B.2 Do the locked tests prove each criterion? [read, plus targeted runs]

General: **no `String ==` on Yiddish** in assertions. Comparisons go through `expectScalars`
(scalar arrays) or `fp(...)` fingerprints that embed hex scalars, so canonically-equivalent but
different strings compare unequal. No helper strips, trims or normalizes. The only bare `==`
on strings are ASCII values (`english`, `sense`, file names) and `containsWord` probes.
`fp(.yamlSyntax)` ignores line/message (minor).

- **W02.1 — AGREE.** All 16 allowed letters (stored form unchanged; 15 presentation forms →
  stored form; each inside a word); multi-mark reorderings (shin/sin dot + dagesh, three marks,
  ligature + marks, presentation form + extra mark); every ordered selection of 1–3 of the 7
  marks (259 selections × 6 bases); the full 34-row decomposition table plus a sweep of all 51
  scalars of U+FB1D–U+FB4F; what must not change (ligatures vs two letters, finals, ״ vs `"`,
  ASCII, ZWSP, supplementary plane). Idempotence is asserted in every `expectNormalizes`.
  "Marks in any order" is vacuous per allowed letter (each has one mark); the multi-mark cases
  cover the rule itself.
- **W02.2 — AGREE.** Endpoints and neighbours of each range, a sweep of all Unicode scalars
  (exactly the three ranges, with U+200E/F added per D-0017), every scalar of every range
  through `validateName` with offset, first-offending-scalar offset with scalar counting.
  See defect S1: the design's ranges miss other invisible characters Swift accepts.
- **W02.3 — AGREE.** `applyingFinalForms` cases, each of the five letters in every position, and
  `toYiddish` output checked before maqaf, underscore, digits, end, after leading ״/`_`, plus a
  non-vacuous property over every word of the casing list (≥40 words, ≥15 with a final).
  Structurally the converter can only emit lexicon words (Y4 already enforces their finals), so
  this criterion largely reduces to the validator, which is tested in W02.0.
- **W02.4 — AGREE.** 46 round-trip names: lower, Capitalized, single letter both cases,
  2- and 3-hump camelCase, leading/trailing/double underscores, snake_case and Snake_Case,
  digits (join and hump), acronym upper (ור״ל) and lower (ורל) first/last/inside/alone,
  Capitalized lower acronym (Url). Each case asserts both directions, scalar-exact, empty issue
  lists, and that the *expected* Yiddish typed in the test also converts back. Also untranslated,
  ambiguous and unsupported inputs.
- **W02.5 — AGREE.** Pointing (unpointed פונקציע), ligature vs two letters (צייט, ציי+patah,
  ײ without point, וו), after leading ״, across maqaf/underscore/digits, offsets, second pass
  idempotent; unknown words, prefixes/suffixes, fused words and official spellings untouched;
  dropped suggested entries contribute no variants. "Other recorded variants" (a different
  letter, not pointing/ligature) is not exercised separately; the mechanism is the same table.
- **W02.6 — AGREE.** Fixture YAMLs for same-Yiddish-same-namespace, same-signature-same-type,
  initializer collision, identical twice, plus cross-dictionary collisions; errors are matched
  by fingerprint including **both** entries; the same Yiddish in different namespaces loads.
  Reading W02.6 as about name maps rather than lexicon words is D-0017 #8 (recorded).
- **W02.7 — AGREE.** Canonical-then-surviving-suggested order, lookups use canonical, every
  conflict kind reported (same sense, duplicate, spelling clash), at most one per pair, ordering,
  dropped entries contribute nothing, candidates never used.
- **W02.8 — AGREE** as worded (fixture with dictionaries 1, 2, 3 and 5 reports exactly `קראם`
  with its entry). See S2: Latin "Yiddish" names escape the check by design of §9.

### B.3 Is the implementation honest? — YES [read all of `Sources/GikhCore/`, probed]

Nothing is keyed to fixture contents, file names or test inputs. The one hard-coded table
(presentation-form decompositions) equals Unicode's NFD for U+FB1D–U+FB4E [ran]. Behaviour
matches `docs/lexicon-format.md`.

Probes [ran] (throwaway `Tests/GikhCoreTests/ZProbe.swift` in the clone, own lexicon):

- Round trips, all byte-exact: `_privateURLCache2` → `_פריוואט־ור״ל־קעש2`; `XMLParser` →
  `כמ״ל־פארסער`; `a`/`A` → `א`/`״א`; `aURL`, `isA`, `isAData`, `DataS`, `UTF8`, `UTF8Data`
  (`ות״ף8־דאטן`), `encodeURL2Data`, `dataOfURL`, `__`, `_1`, `a1b` (`א1b`, 1 issue);
  `URLs` stays `URLs` with 2 issues (UR, Ls; documented limit); `iOS`, `XMLparser`, `ABc`
  (`״א־Bc`) come back identical with issues reported.
- `isHTTPSOnly` with *both* `HTTPS` and `https` mapped to `הטטפ״ס` → toEnglish reports
  `ambiguous` and returns `is־הטטפ״ס־Only` — correct per §5.3 (never guesses). The loader
  accepted `english: https` with a gershayim inside its Yiddish (see S5).
- Normalizer odd inputs, all idempotent and per §2.2: FB2E+hiriq → א hiriq patah; marks after
  geresh U+05F3 untouched (not a letter); marks after a final letter sorted; CGJ/ZWJ break a run;
  accent U+0591 (ccc 220) sorted after the points; qamats/qamats-qatan (same class) stable.
- `NameMap`: presentation-form vs stored Yiddish in one namespace → `duplicateYiddishName`
  (canonical equivalence, documented, conservative). Ligature vs two-yud spelling → loads
  (Swift-distinct names; W02.8 would report the variant spelling as missing).
- Real lexicon: 29 keyword entries, `LexiconCheck` finds 0 missing, `NameMap(keywordEntries)`
  builds; `Foundation` → `״יסוד`, `staticFunc` → `סטאַטיש־פֿונקציע`.
- `validateName` **accepts** U+FEFF, U+00AD, U+180E, U+2028, U+061C inside a name (S1).
- `ProjectDictionary.load` **accepts** `yiddish: TripStore` (Latin) and LexiconCheck reports
  nothing for it (S2).
- `Lexicon.containsWord("\u{FB4E}ונקציע")` is `true` (String equality), while
  `LexiconCheck` splits that text differently (FB4E is not a letter) and reports `ונקציע`
  missing — nothing slips through, but the two APIs disagree (S6).

### B.4 Builds, tests, checks [ran, one at a time, in the real repo]

- `swift build --build-tests -Xswiftc -warnings-as-errors` → exit 0.
- `swift test -Xswiftc -warnings-as-errors` → "Test run with 112 tests in 9 suites passed", exit 0.
- `GIKH_ROOT=$PWD bash scripts/checks/W02.N.sh`, N=0…9 → all exit 0; counts 25, 13, 7, 5, 12, 6,
  14, 14, 15; W02.9: "33 entries, 0 candidates, no conflicts".
- Check soundness [read]: each runs `swift test --filter '\.W02_N_'`, fails on non-zero exit,
  parses "Test run with N tests … passed" and fails on a missing count or N = 0. A wrong filter
  matching nothing would give 0 → FAIL. A *partial* filter cannot hide a suite because W00.7
  requires the exact total (112) to run and pass. Weakness (note): per-check minimum is only
  "> 0", so per-suite completeness rests on W00.7.
- Full `scripts/check.sh` (no `--log`) — see "Full run" at the end.

### B.5 Xcode warnings-as-errors after the `build.sh` change — still enforced [ran]

In clone, added `func ״וואָרנונג() { let x = 1 }` to `Spikes/xcode-hello/Sources/hello.gikh`
and ran `Spikes/xcode-hello/build.sh` → `** BUILD FAILED **`, exit 65, with
`hello.gikh:25:9: error: initialization of immutable value 'x' was never used`; the app
target's `swiftc`/`swift-frontend` lines carry `-warnings-as-errors`. So `project.yml`'s
project-level settings do enforce it for the app target. Yams is not built with it (as intended).
Still present and not an error: the build-system warning
`no rule to process file '…hello.gikh'` (task 0018) — relevant to W01.6's "with warnings as
errors" wording.

The change itself has **no DECISIONS.md entry**, although the implementer asked for one (M2).

### B.6 Lexicon content [ran]

- `lexicon/canonical.yaml`: the 29 v4.1 keywords, **scalar-for-scalar identical** to the design
  doc's code block (script comparison, 0 mismatches), all `keyword: true`; plus ביבליאָטעק
  (sense `library-name`, no English) and יסוד. `property` appears only in the header comment
  saying it was dropped.
- One agent inference sits in the canonical file: `יסוד` carries `english: foundation`. The
  design doc approves יסוד "for the Foundation wrapper module", not as the general English word
  `foundation`. It is disclosed as question 7 in PROGRESS.md, but strictly an agent added a
  mapping to canonical (S8).
- "Approved" appears only for ביבליאָטעק/יסוד (canonical header and note), in negations
  ("none is approved"), and in PROGRESS/design-report questions. No false approval claim found.
- `suggested.yaml`: only the design doc's two acronym suggestions (ור״ל, ורל). `candidates`: empty.

### Ranked defect list (W02)

**Must fix before tagging W02**

- **M1. Relock D-0018 and update the records.** Now: `LOCK`, `LOCK-PINNED` and `W00.3` FAIL
  (repro: `python3 -I scripts/testlock.py verify`). Record the sign-off in D-0018, relock in a
  manifest-only commit with the trailer.
- **M2. Unrecorded decisions** (handover: "making one silently is not [allowed]"):
  (a) removing the command-line `SWIFT_/GCC_TREAT_WARNINGS_AS_ERRORS` overrides from three
  `Spikes/xcode-*/build.sh` and relying on `project.yml` (repro: `git show a80d6c6 -- Spikes`);
  (b) the implementer's own readings listed in `evidence/W02/implementation-report.md`
  "These readings are mine": quoted `format: "1"` and `keyword: "true"` accepted (the doc says
  `keyword` accepts "only the scalars `true` and `false`"), whitespace-only project `note`
  = `.empty`, duplicate YAML keys → `yamlSyntax`, `officialSpelling` first-match.
- **M3. PROGRESS.md and task files are stale** (see C.3). Handover requires PROGRESS.md updated
  for a waypoint to be reached.
- **Gate, not a defect:** W02 cannot be tagged before W01 (D-0016), and W01 is not reached.

**Should fix**

- **S1. Invisible characters outside the design's ranges are accepted.** Repro: `swiftc` on
  `let דא\u{061C}טן = 1; let דאטן = 2` compiles both as different names (also U+00AD, U+FEFF
  in identifiers) [ran]; `Orthography.validateName` accepts U+061C (ARABIC LETTER MARK, a bidi
  control), U+00AD, U+FEFF, U+180E [ran]. W02.2 as worded passes; the design's intent
  ("invisible format characters are forbidden inside names") does not. Question for the user /
  a decision: reject every General_Category=Cf scalar (and probably U+2028/2029).
- **S2. Dictionary 3 can map a name to Latin "Yiddish".** Repro: `ProjectDictionary.load` of
  `- {namespace: App, english: TripStore, yiddish: TripStore}` loads and
  `LexiconCheck.missingWords` returns nothing for it [ran]. That is a passthrough list in
  disguise ("there are no passthrough lists"; Mode B must be 100% Yiddish). Reject Latin in
  dictionary-3 `yiddish`, or report Latin runs in the lexicon check.
- **S3. Spikes/ fixtures are not locked.** The W02 implementation commit edited W01 fixtures'
  `build.sh`; nothing would catch a later edit that weakens a W01 check's subject (e.g. drop
  `-warnings-as-errors` from `project.yml`). Lock `Spikes/` (or record why not).
- **S4. W01.3 check does not assert a *declared* identifier with an internal ־** (see C.1).
- **S5. Casing/acronym spelling not validated:** a word-class `english` (`https`) whose Yiddish
  has an internal ״ loads, contrary to "lower case drops the gershayim"; it then makes the
  acronym ambiguous both ways [ran].
- **S6. `Lexicon.containsWord` / `entries(yiddish:)` use canonical equivalence** while the stored
  form rule is scalar-exact. Harmless today (LexiconCheck splits words by scalars), but the API
  contract is inconsistent; W03+ callers could get a false "known".
- **S7. No real-lexicon run of LexiconCheck / keyword NameMap** in any check (W02.9 only loads).
  Both pass today [ran via probe]; add them so a future duplicate keyword Yiddish fails loudly.
- **S8. `english: foundation` on the canonical יסוד entry** is an agent inference in the
  user-only tier; keep it pending the user's answer to question 7 or move the mapping out.

**Notes**

- N1. `scripts/test-counts/W02` written by the implementer after implementing (value verified, B.1).
- N2. Task ID 0015 does not exist (gap in numbering; harmless, but unexplained).
- N3. Per-suite checks require only "> 0" tests; completeness rests on W00.7's exact total.
- N4. `fp(.yamlSyntax)` ignores line and message, so YAML-syntax tests don't pin the location.
- N5. `VariantRewriter` and `NameConverter` lookups are `Dictionary<String,…>` (canonical
  equivalence); documented ("callers normalize first").

---

## Part C — W01 and runner integrity

### C.1 W01 criteria [ran each check directly in the real repo, one at a time; read checks and fixtures]

| Criterion | Check result | Verdict |
|---|---|---|
| W01.1 | PASS | **DISAGREE as literally worded; honestly represented.** The *target* is `״פרוב־מאדול`; the *module* SwiftPM compiles is `_פרוב_מאדול` (check prints c99name). `import ״פרוב־מאדול` works only through `-module-alias … ` in `unsafeFlags` (check prints that too). The criterion says "a SwiftPM target **and module** whose names contain … ״ and ־": the module's name does not. D-0014 calls this "met as written", which overstates it. It is a _(stop)_ criterion: I recommend not tagging W01 on this until the user answers D-0014 (or explicitly accepts the alias reading). The PROGRESS row ("PASS — through `-module-alias`; see D-0014, a question for you") is honest. |
| W01.2 | PASS | **AGREE, same caveat.** `״יסוד`'s only code is `@_exported import Foundation`; `פרוב` uses `Date` with no Foundation import; it builds with warnings as errors. Module name is `_יסוד`, reached by alias. |
| W01.3 | PASS | **AGREE with a gap.** `let דאטן = ״דאטן()` then `let ב = ״דאטן()` in one scope, compiled with warnings as errors, output matches. But the only identifier with an internal ־ in `Spikes/names` is the aliased module in `import ״פרוב־מאדול`; no declared name with ־ (e.g. `let א־ב`) is compiled there (one exists in the Xcode fixtures, struct `״העלא־אפ`, proven only under W01.6/W01.8). Add one to `Spikes/names` and assert it (S4). |
| W01.4 | PASS | **AGREE.** Clean `.build`, one `.gikh`, no `.swift` outside `.build`, content snapshot + `git status` before/after equal, generated file with `#sourceLocation` exists under `.build`, output matches. |
| W01.5 | PASS | **AGREE.** `gikh compile` → executable at `-o`, output matches, nothing new next to the source. (W01 stub: a copy plus `#sourceLocation`, which is all W01 asks.) |
| W01.7 | PASS | **AGREE.** Line N taken from the `// DELIBERATE-ERROR` marker (not hard-coded), `<file>.gikh:N:…error:` found in both `swift build` (`main.gikh:7`) and `xcodebuild` (`error.gikh:16`) output. |

The working tree was clean after these runs (`git status --short` empty).

### C.2 D-0012 reviewer step [ran]

- `git diff w00-done 1683541 -- scripts/check.sh scripts/testlock.py scripts/validate_tasks.py`
  → **empty** (w00-done = `6fdb74b`).
- Fresh clone at `1683541`, `git checkout w00-done -- scripts/check.sh scripts/testlock.py
  scripts/validate_tasks.py` → `git status --short` empty (byte-identical), and
  `python3 -I scripts/testlock.py verify` → exactly one problem: the pending W02_1 relock.

### C.3 Records [read]

- **PROGRESS.md (last updated 04:45Z) is stale:** ladder says W02 "not started"; the W02 table
  says checks "fail until the implementation exists" (they pass) and implementation "in
  progress"; "Running right now: impl-w02"; recent decisions stop at D-0017 (no D-0018); the
  current LOCK failure is not mentioned; W02 task counts are outdated.
- **Tasks:** `0021-w02-implementation` is `in_progress` with `evidence = []` although the work
  and `evidence/W02/implementation-report.md`, `swift-test.log`, `checks-direct.log` exist;
  `0022-w02-checks` and `0025` in `review` with no evidence; `0009` in `review` with no evidence.
  `0010` is `done` while its W01.1 outcome depends on the open D-0014 question (acceptable for a
  spike task, but the closure should say so).
- **Decisions missing from DECISIONS.md:** M2 (a) and (b) above. Everything else I found in code
  (canonical-equivalence lookups, LRM/RLM added, word splitting, tier merge) is covered by
  D-0017 / `docs/lexicon-format.md`.

---

## Full run of `scripts/check.sh` (no `--log`) [ran]

Log: `$CLAUDE_JOB_DIR/tmp/check-full.log` (commit 1683541, tree clean). **22 passed, 6 failed, exit 1.**

- FAIL: `LOCK`, `LOCK-PINNED`, `W00.3`, `LOCK-AFTER`. All four have the same single cause, the
  pending D-0018 relock of `W02_1_Normalizer.swift`. The pinned verifier (w00-done copy) agrees.
- FAIL: `W01.6`, `W01.8`. Both fail at the screenshot step only, because the screen is locked.
- PASS: W00.1, W00.2, W00.4–W00.7, W01.1–W01.5, W01.7, W02.0–W02.9.

After the run, `git status` in the repo was still clean.
